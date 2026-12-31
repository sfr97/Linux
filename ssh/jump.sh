#!/bin/bash
# 跳板机菜单 — 把本机当跳板，编号选择目标机直接 ssh 过去
# 配置：/etc/jump-menu/hosts.conf，每行 地址|用户|端口|备注|私钥
# 目标机侧只需放行跳板机 IP：ufw allow from <跳板机IP> to any port 22 proto tcp

JP_CONF="${JUMP_MENU_CONF:-/etc/jump-menu/hosts.conf}"
JP_TIMEOUT="${JUMP_MENU_TIMEOUT:-1}"
JP_BIN="/usr/local/bin/jump-menu"

JR=$'\033[31m'; JG=$'\033[32m'; JY=$'\033[33m'; JC=$'\033[36m'
JB=$'\033[1m'; JD=$'\033[2m'; JN=$'\033[0m'

_jp_clear() { [ -n "${TERM:-}" ] && [ -t 1 ] && clear; return 0; }

_jp_load() {
    JP_HOSTS=()
    [ -r "$JP_CONF" ] || return 0
    local line
    while IFS= read -r line || [ -n "$line" ]; do
        line=${line%$'\r'}
        case "$line" in ''|'#'*) continue ;; esac
        JP_HOSTS+=("$line")
    done < "$JP_CONF"
}

_jp_probe() {
    local addr=$1 port=$2 start end rc
    start=$(date +%s%N)
    timeout "$JP_TIMEOUT" bash -c "exec 3<>/dev/tcp/$addr/$port" 2>/dev/null
    rc=$?
    end=$(date +%s%N)
    if [ "$rc" -eq 0 ]; then
        printf 'UP %d' $(( (end - start) / 1000000 ))
    elif [ "$rc" -eq 124 ]; then
        printf 'TIMEOUT 0'
    else
        printf 'REFUSED 0'
    fi
}

_jp_connect() {
    local addr=$1 user=$2 port=$3 key=$4
    local args=(-p "$port" -o StrictHostKeyChecking=accept-new -o ServerAliveInterval=30)
    [ -n "$key" ] && args+=(-i "$key")
    _jp_clear
    echo -e "${JG}  >>> 连接 ${user}@${addr}:${port}${JN}\n"
    ssh "${args[@]}" "$user@$addr"
    echo
    read -p "  已断开，按回车返回菜单" _
}

# 交互添加一台目标机
_jp_add() {
    local addr user port note key
    echo
    read -p "  目标机 IP 或域名: " addr
    case "$addr" in
        "") echo -e "${JR}  地址不能为空${JN}"; return 1 ;;
        *[!A-Za-z0-9._:-]*) echo -e "${JR}  地址含非法字符${JN}"; return 1 ;;
    esac

    read -p "  SSH 用户 [root]: " user; user=${user:-root}
    read -p "  SSH 端口 [22]: " port; port=${port:-22}
    [[ "$port" =~ ^[0-9]+$ ]] && ((port >= 1 && port <= 65535)) \
        || { echo -e "${JR}  端口不合法${JN}"; return 1; }

    read -p "  备注（菜单里显示的名字）: " note
    case "$note" in *"|"*) echo -e "${JR}  备注不能含竖线${JN}"; return 1 ;; esac

    read -p "  专用私钥路径（留空用默认密钥）: " key
    if [ -n "$key" ]; then
        [ -f "$key" ] || { echo -e "${JR}  文件不存在：$key${JN}"; return 1; }
        case "$key" in *"|"*) echo -e "${JR}  路径不能含竖线${JN}"; return 1 ;; esac
    fi

    mkdir -p "$(dirname "$JP_CONF")"
    [ -f "$JP_CONF" ] || : > "$JP_CONF"

    if awk -F'|' -v h="$addr" -v p="$port" '$1==h && $3==p {f=1} END{exit !f}' "$JP_CONF" 2>/dev/null; then
        echo -e "${JY}  已存在 $addr:$port，未重复添加${JN}"
        return 0
    fi

    printf '%s|%s|%s|%s|%s\n' "$addr" "$user" "$port" "$note" "$key" >> "$JP_CONF"
    echo -e "${JG}  已添加${JN} $addr:$port  用户 $user  ${note:+备注 $note}"

    printf '%s  探测连通性… %s' "$JD" "$JN"
    local r ms
    r=$(_jp_probe "$addr" "$port"); ms=${r#* }
    case "${r%% *}" in
        UP) echo -e "${JG}在线 ${ms}ms${JN}" ;;
        TIMEOUT) echo -e "${JR}超时（跳板机到它不通，检查白名单/安全组）${JN}" ;;
        *) echo -e "${JY}拒绝（主机可达但端口未监听）${JN}" ;;
    esac
}

_jp_del() {
    _jp_load
    if [ "${#JP_HOSTS[@]}" -eq 0 ]; then
        echo -e "${JY}  还没有配置目标机${JN}"; return 0
    fi
    local i=1 addr user port note key n
    for h in "${JP_HOSTS[@]}"; do
        IFS='|' read -r addr user port note key <<< "$h"
        printf '  %2d) %-15s %-6s %s\n' "$i" "$addr" "$port" "$note"
        i=$((i + 1))
    done
    echo
    read -p "  要删除的编号（回车取消）: " n
    [[ "$n" =~ ^[0-9]+$ ]] && ((n >= 1 && n <= ${#JP_HOSTS[@]})) || { echo "  已取消"; return 0; }
    cp -a "$JP_CONF" "${JP_CONF}.bak"
    sed -i "${n}d" "$JP_CONF"
    echo -e "${JG}  已删除第 $n 条${JN}（备份 ${JP_CONF}.bak）"
}

# 把独立的跳板菜单装成 /usr/local/bin/jump-menu，并写登录钩子
_jp_install_bin() {
    if [ "$(id -u)" -ne 0 ]; then
        echo -e "${JR}  需要 root 才能写 /usr/local/bin${JN}"; return 1
    fi

    cat > "$JP_BIN" <<'JP_MENU_EOF'
#!/usr/bin/env bash
# jump-menu — 跳板机数字菜单（带连通状态并行探测）
#   jump-menu          进入菜单
#   jump-menu --once   渲染一次（检查配置）
#   jump-menu --demo   预览版式
#   jump-menu --list   列出目标机
set -uo pipefail

CONF=${JUMP_MENU_CONF:-/etc/jump-menu/hosts.conf}
PROBE_TIMEOUT=${JUMP_MENU_TIMEOUT:-1}

R=$'\033[31m'; G=$'\033[32m'; Y=$'\033[33m'; C=$'\033[36m'
B=$'\033[1m'; D=$'\033[2m'; N=$'\033[0m'

clean() { [ -n "${TERM:-}" ] && [ -t 1 ] && clear; return 0; }

load() {
  HOSTS=()
  [ -r "$CONF" ] || return 0
  local line
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%$'\r'}
    case "$line" in ''|'#'*) continue ;; esac
    HOSTS+=("$line")
  done < "$CONF"
}

probe_one() {
  local addr=$1 port=$2 start end rc
  start=$(date +%s%N)
  timeout "$PROBE_TIMEOUT" bash -c "exec 3<>/dev/tcp/$addr/$port" 2>/dev/null
  rc=$?
  end=$(date +%s%N)
  if [ "$rc" -eq 0 ]; then
    printf 'UP %d' $(( (end - start) / 1000000 ))
  elif [ "$rc" -eq 124 ]; then
    printf 'TIMEOUT 0'
  else
    printf 'REFUSED 0'
  fi
}

render() {
  local demo=${1:-} tmp i=0 addr user port note key state ms sc st hn
  load

  if [ "${#HOSTS[@]}" -eq 0 ]; then
    clean
    printf '\n  %s跳板机菜单%s\n\n' "$B" "$N"
    printf '%s  ────────────────────────%s\n\n' "$D" "$N"
    printf '   还没有添加目标机。到主菜单 → 15 跳板机菜单 → a 添加。\n'
    printf '   或者直接编辑 %s\n\n' "$CONF"
    printf '%s  ────────────────────────%s\n' "$D" "$N"
    printf '  %sq)%s 退出\n' "$C" "$N"
    printf '  %s请输入选项：%s' "$B" "$N"
    return
  fi

  tmp=$(mktemp -d)
  if [ -n "$demo" ]; then
    for h in "${HOSTS[@]}"; do
      case $(( i % 3 )) in
        0) printf 'UP %d\n' $(( 8 + i * 7 )) > "$tmp/$i" ;;
        1) printf 'TIMEOUT 0\n' > "$tmp/$i" ;;
        *) printf 'REFUSED 0\n' > "$tmp/$i" ;;
      esac
      i=$((i + 1))
    done
  else
    for h in "${HOSTS[@]}"; do
      IFS='|' read -r addr user port note key <<< "$h"
      probe_one "$addr" "$port" > "$tmp/$i" &
      i=$((i + 1))
    done
    wait
  fi

  if [ -n "$demo" ]; then hn="${JUMP_MENU_DEMO_HOST:-jump-01}"
  else hn="$(hostname -s 2>/dev/null | cut -c1-18)"; fi

  clean
  printf '\n  %s跳板机菜单%s · %s%s%s\n' "$B" "$N" "$C" "$hn" "$N"
  printf '%s  ────────────────────────%s\n\n' "$D" "$N"

  i=0
  for h in "${HOSTS[@]}"; do
    IFS='|' read -r addr user port note key <<< "$h"
    read -r state ms < "$tmp/$i"
    case "$state" in
      UP)      sc=$G; st="● 在线 ${ms}ms" ;;
      TIMEOUT) sc=$R; st="● 超时" ;;
      *)       sc=$Y; st="● 拒绝" ;;
    esac
    printf '  %s%2d)%s %-12s %s%s%s\n' "$C" "$((i + 1))" "$N" "$addr" "$D" "$note" "$N"
    printf '      %-22s %s%s%s\n\n' "$user@$addr:$port" "$sc" "$st" "$N"
    i=$((i + 1))
  done

  printf '%s  ────────────────────────%s\n' "$D" "$N"
  printf '  %ss)%s 本机 shell    %sr)%s 重新探测    %sq)%s 退出\n' \
    "$C" "$N" "$C" "$N" "$C" "$N"
  printf '  %s请输入选项：%s' "$B" "$N"

  rm -rf "$tmp"
}

connect() {
  local addr=$1 user=$2 port=$3 key=$4
  local args=(-p "$port" -o StrictHostKeyChecking=accept-new -o ServerAliveInterval=30)
  [ -n "$key" ] && args+=(-i "$key")
  clean
  printf '%s  >>> 连接 %s@%s:%s%s\n\n' "$G" "$user" "$addr" "$port" "$N"
  ssh "${args[@]}" "$user@$addr"
  printf '\n%s  已断开%s，按回车返回菜单' "$Y" "$N"
  read -r _
}

case "${1:-}" in
  --once) render; printf '\n\n'; exit 0 ;;
  --demo) render demo; printf '\n\n'; exit 0 ;;
  --list)
    load
    if [ "${#HOSTS[@]}" -eq 0 ]; then echo "（未配置目标机）"; exit 0; fi
    i=0
    for h in "${HOSTS[@]}"; do
      IFS='|' read -r addr user port note key <<< "$h"
      printf '%2d) %-15s %-6s %s\n' "$((i + 1))" "$addr" "$port" "$note"
      i=$((i + 1))
    done
    exit 0 ;;
esac

while true; do
  render
  read -r c
  case "$c" in
    q|Q) clean; exit 0 ;;
    s|S) clean; bash -l; continue ;;
    r|R) continue ;;
    "") continue ;;
  esac
  load
  if [[ "$c" =~ ^[0-9]+$ ]] && (( c >= 1 && c <= ${#HOSTS[@]} )); then
    IFS='|' read -r addr user port note key <<< "${HOSTS[$((c - 1))]}"
    connect "$addr" "$user" "$port" "${key:-}"
  else
    printf '%s  无效选项%s\n' "$R" "$N"; sleep 1
  fi
done
JP_MENU_EOF

    chmod 755 "$JP_BIN"
    mkdir -p "$(dirname "$JP_CONF")"; [ -f "$JP_CONF" ] || : > "$JP_CONF"
    chmod 644 "$JP_CONF"

    local rc_file="${BASHRC:-/root/.bashrc}"
    if [ -f "$rc_file" ] && ! grep -q '^# >>> jump-menu hook >>>' "$rc_file"; then
        cat >> "$rc_file" <<'HOOK_EOF'

# >>> jump-menu hook >>>
if [ -n "${SSH_CONNECTION:-}" ] && [ -z "${SSH_ORIGINAL_COMMAND:-}" ] \
   && [ -z "${JUMP_MENU_SHOWN:-}" ]; then
    export JUMP_MENU_SHOWN=1
    command -v jump-menu >/dev/null 2>&1 && jump-menu
fi
# <<< jump-menu hook <<<
HOOK_EOF
        echo -e "${JG}  已安装${JN} $JP_BIN"
        echo -e "${JG}  已写入登录钩子${JN} $rc_file（下次 SSH 登录自动弹出）"
    else
        echo -e "${JG}  已安装${JN} $JP_BIN"
        echo -e "${JD}  登录钩子已存在，未重复写入${JN}"
    fi
}

_jp_uninstall_bin() {
    [ -f "$JP_BIN" ] && rm -f "$JP_BIN" && echo -e "${JG}  已删除 $JP_BIN${JN}"
    local rc_file="${BASHRC:-/root/.bashrc}"
    if [ -f "$rc_file" ] && grep -q '^# >>> jump-menu hook >>>' "$rc_file"; then
        cp -a "$rc_file" "${rc_file}.jump-menu.bak"
        awk '
            /^# >>> jump-menu hook >>>/ { skip = 1 }
            skip == 0 { print }
            /^# <<< jump-menu hook <<</ { skip = 0 }
        ' "${rc_file}.jump-menu.bak" > "$rc_file"
        echo -e "${JG}  已移除登录钩子${JN}（备份 ${rc_file}.jump-menu.bak）"
    fi
    echo -e "${JD}  配置文件保留：$JP_CONF${JN}"
}

jump_run() {
    local tmp i addr user port note key state ms sc st c
    while true; do
        _jp_load

        tmp=$(mktemp -d)
        i=0
        for h in "${JP_HOSTS[@]}"; do
            IFS='|' read -r addr user port note key <<< "$h"
            _jp_probe "$addr" "$port" > "$tmp/$i" &
            i=$((i + 1))
        done
        wait

        _jp_clear
        echo -e "${JC}========== 跳板机菜单 ==========${JN}"
        echo -e "${JD}本机 $(hostname -s 2>/dev/null | cut -c1-18) 作为跳板，目标机只需放行本机 IP${JN}"
        echo

        if [ "${#JP_HOSTS[@]}" -eq 0 ]; then
            echo -e "${JY}  还没有配置目标机，按 a 添加${JN}"
        else
            i=0
            for h in "${JP_HOSTS[@]}"; do
                IFS='|' read -r addr user port note key <<< "$h"
                read -r state ms < "$tmp/$i"
                case "$state" in
                    UP)      sc=$JG; st="● 在线 ${ms}ms" ;;
                    TIMEOUT) sc=$JR; st="● 超时" ;;
                    *)       sc=$JY; st="● 拒绝" ;;
                esac
                printf ' %s%2d)%s %-14s %-8s %s\n' "$JC" "$((i + 1))" "$JN" "$addr" "$port" "${note:-$JD无备注$JN}"
                printf '      %s%-22s%s %s%s%s\n\n' "$JD" "$user@$addr:$port" "$JN" "$sc" "$st" "$JN"
                i=$((i + 1))
            done
        fi
        rm -rf "$tmp"

        echo -e "${JD}--------------------------------${JN}"
        echo -e " ${JC}a)${JN} 添加目标机   ${JC}d)${JN} 删除目标机   ${JC}r)${JN} 重新探测"
        echo -e " ${JC}i)${JN} 登录自动弹出   ${JC}u)${JN} 取消自动弹出   ${JC}q)${JN} 返回主菜单"
        echo
        read -p "请选择: " c

        case "$c" in
            q|Q) return 0 ;;
            a|A) _jp_add; read -p "按回车继续..." _ ;;
            d|D) _jp_del; read -p "按回车继续..." _ ;;
            r|R) continue ;;
            i|I) _jp_install_bin; read -p "按回车继续..." _ ;;
            u|U) _jp_uninstall_bin; read -p "按回车继续..." _ ;;
            "")
                continue ;;
            *)
                if [[ "$c" =~ ^[0-9]+$ ]] && (( c >= 1 && c <= ${#JP_HOSTS[@]} )); then
                    IFS='|' read -r addr user port note key <<< "${JP_HOSTS[$((c - 1))]}"
                    _jp_connect "$addr" "$user" "$port" "${key:-}"
                else
                    echo -e "${JR}无效指令${JN}"; sleep 1
                fi
                ;;
        esac
    done
}
