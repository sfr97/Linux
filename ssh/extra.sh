# 用途：工具扩展模块：系统信息报告 / 安全加固 / 带宽测速 / 定时任务 / 系统清理 / 端口放行 / SSH 密钥与跨机连接，被主脚本 source
# -*- extra 模块：由 Linux.sh 拆分而来，被主脚本 source，勿单独执行 -*-

# ===== 可改配置 =====
# 「输入公钥链接」那一问的默认值：填了之后直接回车就用它，留空则每次手输。
#   1) GitHub 用户名     SSH_PUBKEY_URL="sfr97"
#   2) 用户名/仓库       SSH_PUBKEY_URL="sfr97/Linux"
#   3) raw 直链          SSH_PUBKEY_URL="https://raw.githubusercontent.com/用户名/仓库/main/ssh/authorized_keys"
#   4) blob 网页链接     GitHub / Gitee / CNB 均可，自动转 raw
SSH_PUBKEY_URL=""

# ---------- 1. 系统信息汇总报告 ----------
sys_report() {
    clear
    echo -e "${CYAN}========== 系统信息汇总 ==========${NC}"
    echo -e "${YELLOW}主机名:${NC} $(hostname)"
    echo -e "${YELLOW}系统:${NC} $(. /etc/os-release 2>/dev/null; echo "${PRETTY_NAME:-未知}")"
    echo -e "${YELLOW}内核:${NC} $(uname -r)"
    echo -e "${YELLOW}架构:${NC} $(uname -m)"
    echo -e "${YELLOW}运行时间:${NC} $(uptime -p 2>/dev/null | sed 's/^up //')"
    echo -e "${YELLOW}负载:${NC} $(uptime | awk -F'load average:' '{print $2}')"
    echo -e "${YELLOW}CPU:${NC} $(grep -c '^processor' /proc/cpuinfo) 核 $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/^ //')"
    local mem_total mem_used
    mem_total=$(free -m 2>/dev/null | awk '/Mem:/{print $2}')
    mem_used=$(free -m 2>/dev/null | awk '/Mem:/{print $3}')
    echo -e "${YELLOW}内存:${NC} ${mem_used:-?} / ${mem_total:-?} MB"
    echo -e "${YELLOW}磁盘:${NC}"
    df -h 2>/dev/null | awk 'NR==1 || $1 ~ /^\/dev\//' | sed 's/^/  /'
    echo -e "${YELLOW}公网 IP:${NC} $(curl -fsSL --connect-timeout 8 https://ifconfig.me 2>/dev/null || curl -fsSL --connect-timeout 8 https://ip.sb 2>/dev/null || echo 获取失败)"
    echo -e "${YELLOW}时区:${NC} $(timedatectl 2>/dev/null | awk '/Time zone/{print $2" "$3}')"
    echo -e "${YELLOW}虚拟化:${NC} $(systemd-detect-virt 2>/dev/null || echo 未知)"
    echo -e "${CYAN}==================================${NC}"
    read -p "按回车返回..." _
}

# ---------- 2. 一键安全加固（逐项确认，可跳过） ----------
harden() {
    require_root || return
    clear
    echo -e "${CYAN}========== 安全加固（每步单独确认，输入 y 执行，其他跳过）==========${NC}"

    # 2.1 修改 SSH 端口
    read -p "是否修改 SSH 端口？(y/N) " ans
    if [ "$ans" = "y" ] || [ "$ans" = "Y" ]; then
        read -p "请输入新的 SSH 端口(1024-65535): " new_port
        if [[ "$new_port" =~ ^[0-9]+$ ]] && [ "$new_port" -ge 1024 ] && [ "$new_port" -le 65535 ]; then
            if [ -f /etc/ssh/sshd_config ]; then
                cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak
                sed -i "s/^#\?Port .*/Port $new_port/" /etc/ssh/sshd_config
                grep -q "^Port $new_port" /etc/ssh/sshd_config || echo "Port $new_port" >> /etc/ssh/sshd_config
                echo "已写入端口 $new_port，记得放行防火墙后再重启 SSH，避免断开连接"
            fi
        else
            echo "端口无效，跳过"
        fi
    fi

    # 2.2 禁止 root 密码登录
    read -p "是否禁止 root 密码登录（保留密钥登录）？(y/N) " ans
    if [ "$ans" = "y" ] || [ "$ans" = "Y" ]; then
        if [ -f /etc/ssh/sshd_config ]; then
            cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak2
            sed -i 's/^#\?PermitRootLogin .*/PermitRootLogin prohibit-password/' /etc/ssh/sshd_config
            grep -q '^PermitRootLogin' /etc/ssh/sshd_config || echo "PermitRootLogin prohibit-password" >> /etc/ssh/sshd_config
            echo "已设置 PermitRootLogin prohibit-password"
        fi
    fi

    # 2.3 安装 fail2ban 防暴力破解
    read -p "是否安装并启用 fail2ban？(y/N) " ans
    if [ "$ans" = "y" ] || [ "$ans" = "Y" ]; then
        pkg_install fail2ban && systemctl enable --now fail2ban 2>/dev/null && echo "fail2ban 已启动" || echo "fail2ban 安装失败，请手动处理"
    fi

    echo -e "${YELLOW}提示：修改 SSH 配置后，确认新端口可连再执行 systemctl restart $SSH_SERVICE${NC}"
    read -p "按回车返回..." _
}

# ---------- 3. 带宽测速 ----------
speedtest() {
    clear
    echo -e "${CYAN}========== 带宽测速 ==========${NC}"
    if ! command -v speedtest >/dev/null 2>&1; then
        echo "未安装 speedtest，正在安装..."
        pkg_install speedtest-cli || {
            dl_retry /tmp/speedtest https://raw.githubusercontent.com/sivel/speedtest-cli/master/speedtest.py && chmod +x /tmp/speedtest
        }
    fi
    if command -v speedtest >/dev/null 2>&1; then
        speedtest
    elif [ -x /tmp/speedtest ]; then
        python3 /tmp/speedtest
    else
        echo "测速工具不可用，请手动安装 speedtest-cli"
    fi
    read -p "按回车返回..." _
}

# ---------- 4. 定时任务管理 ----------
crontab_menu() {
    while true; do
        clear
        echo -e "${CYAN}========== 定时任务管理 ==========${NC}"
        echo "1. 查看当前 crontab"
        echo "2. 编辑 crontab（vim）"
        echo "3. 清空所有定时任务"
        echo "q. 返回"
        read -p "请选择: " c
        case $c in
        1) crontab -l 2>/dev/null || echo "当前无定时任务"; read -p "按回车继续..." _ ;;
        2) crontab -e ;;
        3) read -p "确认清空？输入 yes: " y; [ "$y" = "yes" ] && crontab -r 2>/dev/null && echo "已清空" ;;
        q) break ;;
        *) echo "无效指令"; sleep 1 ;;
        esac
    done
}

# ---------- 5. 系统清理 ----------
clean_system() {
    require_root || return
    clear
    echo -e "${CYAN}========== 系统清理 ==========${NC}"
    echo "1. 清理 apt/yum/dnf 缓存"
    echo "2. 清理 systemd journal 日志（保留7天）"
    echo "3. 清理 /tmp 旧文件（>7天）"
    echo "4. 全部执行"
    read -p "请选择: " c
    case $c in
    1)
        apt-get clean 2>/dev/null; yum clean all 2>/dev/null; dnf clean all 2>/dev/null
        echo "包缓存已清理" ;;
    2) journalctl --vacuum-time=7d 2>/dev/null && echo "journal 已精简" ;;
    3) find /tmp -type f -atime +7 -delete 2>/dev/null; echo "/tmp 旧文件已清理" ;;
    4)
        apt-get clean 2>/dev/null; yum clean all 2>/dev/null; dnf clean all 2>/dev/null
        journalctl --vacuum-time=7d 2>/dev/null
        find /tmp -type f -atime +7 -delete 2>/dev/null
        echo "全部清理完成" ;;
    *) echo "取消" ;;
    esac
    read -p "按回车返回..." _
}

# ---------- 6. 常用端口放行 ----------
open_ports() {
    require_root || return
    clear
    echo -e "${CYAN}========== 常用端口放行 ==========${NC}"
    echo "可选: 22(SSH) 80(HTTP) 443(HTTPS) 3389(RDP) 8080 8888"
    read -p "输入要放行的端口(空格分隔，如 80 443): " ports
    [ -z "$ports" ] && { echo "未输入，取消"; return; }
    if command -v ufw >/dev/null 2>&1; then
        for p in $ports; do ufw allow "$p"/tcp && echo "ufw 放行 $p"; done
        ufw reload 2>/dev/null
    elif command -v firewall-cmd >/dev/null 2>&1; then
        for p in $ports; do firewall-cmd --permanent --add-port="$p"/tcp && echo "firewalld 放行 $p"; done
        firewall-cmd --reload 2>/dev/null
    elif command -v iptables >/dev/null 2>&1; then
        for p in $ports; do iptables -I INPUT -p tcp --dport "$p" -j ACCEPT && echo "iptables 放行 $p"; done
        echo "注意：iptables 规则重启后可能丢失，建议保存"
    else
        echo "未找到防火墙工具"
    fi
    read -p "按回车返回..." _
}

# ---------- SSH 密钥 / 跨机连接（原系统操作菜单 20-24 迁移至此） ----------
connect_other_server() {
    if [ "$(id -u)" -ne 0 ]; then
        echo -e "${RED}必须使用 root / sudo 执行此功能${NC}"
        sleep 2
        return 1
    fi

    local host port user auth key pubkey mode pw alias cfg ans rawl tmpf recf rname pick n e a h p u k dn
    echo -e "${CYAN}================ 连接另一台服务器 ================${NC}"
    recf=/root/.ssh/.sys-hosts
    mkdir -p /root/.ssh && chmod 700 /root/.ssh
    local -a rr=()
    if [ -s "$recf" ]; then
        while IFS='|' read -r a h p u k; do
            [ -n "$h" ] && rr+=("$a|$h|$p|$u|$k")
        done < "$recf"
    fi
    if [ ${#rr[@]} -gt 0 ]; then
        echo "  连接过的服务器（输编号直接连）："
        n=0
        for e in "${rr[@]}"; do
            n=$((n+1))
            IFS='|' read -r a h p u k <<< "$e"
            if [ "$k" != "-" ] && [ -n "$k" ]; then
                printf '    %d) %-12s %s@%s:%s  (私钥 %s)\n' "$n" "$a" "$u" "$h" "$p" "$(basename "$k")"
            else
                printf '    %d) %-12s %s@%s:%s\n' "$n" "$a" "$u" "$h" "$p"
            fi
        done
        echo "    0) 连接新服务器"
        echo "    d 删除一条记录"
        read -p "  请选择 [0]: " pick
        [ -n "$pick" ] || pick=0
        case "$pick" in
            d|D)
                read -p "  要删除的编号: " dn
                case "$dn" in
                    ''|*[!0-9]*) echo "  编号无效" ;;
                    *)
                        if [ "$dn" -ge 1 ] && [ "$dn" -le "${#rr[@]}" ]; then
                            e="${rr[$((dn-1))]}"
                            IFS='|' read -r a h p u k <<< "$e"
                            grep -vF "$e" "$recf" > "${recf}.tmp" 2>/dev/null
                            mv "${recf}.tmp" "$recf" 2>/dev/null
                            chmod 600 "$recf" 2>/dev/null
                            echo "  已删除：$a（$u@$h:$p）"
                            ssh_key_log "CONNECT-DEL 记录 $a $u@$h:$p"
                        else
                            echo "  编号无效"
                        fi
                        ;;
                esac
                read -p "按回车返回"
                return 0
                ;;
            0) : ;;
            *)
                if [ "$pick" -ge 1 ] 2>/dev/null && [ "$pick" -le "${#rr[@]}" ]; then
                    e="${rr[$((pick-1))]}"
                    IFS='|' read -r a h p u k <<< "$e"
                    echo -e "${CYAN}  连接 $a：$u@$h:$p，输入 exit 或 Ctrl-D 回来${NC}"
                    if [ "$k" != "-" ] && [ -n "$k" ] && [ -f "$k" ]; then
                        ssh -i "$k" -p "$p" "$u@$h"
                    else
                        ssh -p "$p" "$u@$h"
                    fi
                    echo -e "${YELLOW}  已从 $h 退回到本机${NC}"
                    read -p "按回车返回菜单"
                    return 0
                fi
                echo "  没有这个编号"
                read -p "按回车返回"
                return 0
                ;;
        esac
    fi
    read -p "目标 IP/主机: " host
    if [ -z "$host" ]; then
        echo "  没输入主机，退出"
        read -p "按回车返回"
        return 0
    fi
    read -p "端口 [22]: " port
    [ -n "$port" ] || port=22
    read -p "用户名 [root]: " user
    [ -n "$user" ] || user=root

    mkdir -p /root/.ssh && chmod 700 /root/.ssh
    if [ -f /root/.ssh/id_ed25519 ]; then
        pubkey=/root/.ssh/id_ed25519
    elif [ -f /root/.ssh/id_rsa ]; then
        pubkey=/root/.ssh/id_rsa
    elif [ -f /root/.ssh/id_ecdsa ]; then
        pubkey=/root/.ssh/id_ecdsa
    else
        echo "  本机还没有密钥，先生成一把 ed25519"
        ssh-keygen -t ed25519 -N '' -f /root/.ssh/id_ed25519 >/dev/null 2>&1
        pubkey=/root/.ssh/id_ed25519
    fi

    echo "  对方允许怎么登录："
    echo "    1. 用密码（把本机公钥装过去，之后免密）"
    echo "    2. 用一把已有私钥（对方已经认可这把）"
    echo "    3. 对方已认本机密钥，直接试"
    read -p "  选择 [1]: " auth
    [ -n "$auth" ] || auth=1

    local -a sshopt=( -o StrictHostKeyChecking=accept-new -o ConnectTimeout=5 )

    case "$auth" in
        2)
            local -a keys=()
            local kf
            for kf in /root/.ssh/*; do
                [ -f "$kf" ] || continue
                case "$kf" in
                    *.pub|*/known_hosts*|*/config|*/authorized_keys*|*/environment) continue ;;
                esac
                head -1 "$kf" 2>/dev/null | grep -q "PRIVATE KEY" && keys+=("$kf")
            done
            if [ ${#keys[@]} -eq 0 ]; then
                echo -e "${RED}  /root/.ssh 下没有找到私钥文件${NC}"
                echo "  如果对方加的是本机公钥，重新进第24项选 3 直接试"
                read -p "按回车返回"
                return 0
            fi
            echo "  本机私钥："
            local idx=0
            for kf in "${keys[@]}"; do
                idx=$((idx+1))
                echo "    $idx) $kf   $(ssh-keygen -lf "$kf" 2>/dev/null | awk '{print $1" "$2}')"
            done
            echo "    0) 手动填其他路径或链接"
            read -p "  选择私钥 [1]: " ans
            [ -n "$ans" ] || ans=1
            case "$ans" in
                0) read -p "  私钥路径或链接: " key ;;
                *[!0-9]*) key="$ans" ;;
                *)
                    if [ "$ans" -ge 1 ] && [ "$ans" -le "${#keys[@]}" ]; then
                        key="${keys[$((ans-1))]}"
                    else
                        key=""
                    fi
                    ;;
            esac
            key="${key%\"}"
            key="${key#\"}"
            case "$key" in
                "~/"*) key="/root/${key#\~/}" ;;
                "~")   key="/root" ;;
            esac
            case "$key" in
                http://*|https://*)
                    rawl="$key"
                    case "$rawl" in
                        *cnb.cool*/blob/*) rawl=$(printf '%s' "$rawl" | sed 's#/-/blob/#/-/git/raw/#; s#/blob/#/-/git/raw/#') ;;
                        https://github.com/*/blob/*) rawl=$(printf '%s' "$rawl" | sed -E 's#^https://github\.com/([^/]+)/([^/]+)/blob/(.+)$#https://raw.githubusercontent.com/\1/\2/\3#') ;;
                        https://gitee.com/*/blob/*) rawl=$(printf '%s' "$rawl" | sed -E 's#^https://gitee\.com/([^/]+)/([^/]+)/blob/(.+)$#https://gitee.com/\1/\2/raw/\3#') ;;
                    esac
                    echo "  实际下载地址：$rawl"
                    tmpf=$(mktemp)
                    SSH_SAVED_PRIVKEY=""
                    if curl -fsSL --connect-timeout 8 --max-time 30 "$rawl" -o "$tmpf" 2>/dev/null \
                       && [ -s "$tmpf" ] && grep -q -- '-----BEGIN .*PRIVATE KEY-----' "$tmpf"; then
                        sed -i 's/\r$//' "$tmpf" 2>/dev/null
                        apply_ssh_privkey "$tmpf" >/dev/null 2>&1
                        key="$SSH_SAVED_PRIVKEY"
                        [ -n "$key" ] && echo "  私钥已保存：$key"
                    else
                        echo -e "${RED}  下载失败，或内容不是私钥（没有 BEGIN PRIVATE KEY 行）${NC}"
                        key=""
                    fi
                    rm -f "$tmpf"
                    ;;
            esac
            if [ -z "$key" ] || [ ! -f "$key" ]; then
                echo -e "${RED}  没找到这个私钥文件${NC}"
                read -p "按回车返回"
                return 0
            fi
            chmod 600 "$key" 2>/dev/null
            echo "  这把私钥的指纹：$(ssh-keygen -lf "$key" 2>/dev/null | awk '{print $2"  "$NF}')"
            if ssh -i "$key" "${sshopt[@]}" -o BatchMode=yes -p "$port" "$user@$host" true 2>/dev/null; then
                echo -e "${GREEN}  这把私钥对方认，可以进${NC}"
                mode=key
                if [ "$key" != "$pubkey" ]; then
                    read -p "  顺手把本机自己的公钥也装进去？以后不用 -i (y/N): " ans
                    case "$ans" in
                        y|Y)
                            if [ ! -f "${pubkey}.pub" ]; then
                                ssh-keygen -y -f "$pubkey" > "${pubkey}.pub" 2>/dev/null
                            fi
                            if cat "${pubkey}.pub" | ssh -i "$key" "${sshopt[@]}" -p "$port" "$user@$host" 'mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys' 2>/dev/null; then
                                echo -e "${GREEN}  已装好，以后直接 ssh 就能进${NC}"
                                ssh_key_log "CONNECT 用已有私钥登录并追加本机公钥 $user@$host:$port"
                            else
                                echo -e "${YELLOW}  装失败，继续用 -i $key${NC}"
                            fi
                            ;;
                    esac
                fi
            else
                echo -e "${RED}  这把私钥对方不认（它 authorized_keys 里没有对应的公钥）${NC}"
                echo "  对方只开公钥、你手上又没有它认可的私钥时进不去，只能走控制台 VNC / 救援模式 / 让对方手工加"
                read -p "按回车返回"
                return 0
            fi
            ;;
        *)
            if ssh "${sshopt[@]}" -o BatchMode=yes -p "$port" "$user@$host" true 2>/dev/null; then
                echo -e "${GREEN}  本机密钥对方已经认了，不用输密码${NC}"
                mode=default
            else
                read -s -p "  目标机密码（不回显）: " pw
                echo
                if [ -z "$pw" ]; then
                    echo "  没输密码，退出"
                    read -p "按回车返回"
                    return 0
                fi
                if ! command -v sshpass >/dev/null 2>&1; then
                    echo -e "${YELLOW}  缺 sshpass（用来把密码传给 ssh-copy-id）${NC}"
                    read -p "  现在装一个？(Y/n): " ans
                    case "$ans" in
                        n|N) echo "  已取消。也可手动执行：ssh-copy-id -p $port $user@$host"; read -p "按回车返回"; return 0 ;;
                    esac
                    if command -v apt-get >/dev/null 2>&1; then
                        apt-get update -qq >/dev/null 2>&1
                        apt-get install -y sshpass >/dev/null 2>&1
                    elif command -v dnf >/dev/null 2>&1; then
                        dnf install -y sshpass >/dev/null 2>&1
                    elif command -v yum >/dev/null 2>&1; then
                        yum install -y sshpass >/dev/null 2>&1
                    fi
                    if ! command -v sshpass >/dev/null 2>&1; then
                        echo -e "${RED}  没装上。可手动执行：ssh-copy-id -p $port $user@$host（它会让你输密码）${NC}"
                        read -p "按回车返回"
                        return 0
                    fi
                fi
                echo "  正在把本机公钥装到 $user@$host ..."
                if SSHPASS="$pw" sshpass -e ssh-copy-id "${sshopt[@]}" -p "$port" -i "${pubkey}.pub" "$user@$host" >/dev/null 2>&1; then
                    pw=""
                    if ssh -o BatchMode=yes -o ConnectTimeout=5 -p "$port" "$user@$host" true 2>/dev/null; then
                        echo -e "${GREEN}  免密配置成功${NC}"
                        mode=pubkey
                        ssh_key_log "CONNECT 装公钥成功 $user@$host:$port"
                    else
                        echo -e "${YELLOW}  公钥装上去了但免密测试没过，看对方 sshd 是否允许 PubkeyAuthentication${NC}"
                    fi
                else
                    pw=""
                    echo -e "${RED}  装公钥失败：密码不对 / 对方没开密码登录 / 端口或用户名不对${NC}"
                    ssh_key_log "CONNECT 装公钥失败 $user@$host:$port"
                    read -p "按回车返回"
                    return 0
                fi
            fi
            ;;
    esac

    read -p "备注名（回车=用 $host；填了同时写进 ssh 别名，以后 ssh 名字即可）: " alias
    if [ -n "$alias" ]; then
        cfg=/root/.ssh/config
        touch "$cfg" 2>/dev/null
        chmod 600 "$cfg" 2>/dev/null
        if grep -qE "^[[:space:]]*Host[[:space:]]+${alias}$" "$cfg" 2>/dev/null; then
            echo "  别名 $alias 已存在，不重复写入"
        else
            {
                echo ""
                echo "Host $alias"
                echo "    HostName $host"
                echo "    Port $port"
                echo "    User $user"
                if [ "$mode" = key ]; then
                    echo "    IdentityFile $key"
                else
                    echo "    IdentityFile $pubkey"
                fi
            } >> "$cfg"
            echo "  已写入 $cfg，以后直接 ssh $alias"
        fi
    fi

    rname="${alias:-$host}"
    touch "$recf" 2>/dev/null
    chmod 600 "$recf" 2>/dev/null
    awk -F'|' -v h="$host" -v p="$port" -v u="$user" '!($2==h && $3==p && $4==u)' "$recf" > "${recf}.tmp" 2>/dev/null
    printf '%s|%s|%s|%s|%s\n' "$rname" "$host" "$port" "$user" "${key:--}" >> "${recf}.tmp"
    mv "${recf}.tmp" "$recf" 2>/dev/null
    chmod 600 "$recf" 2>/dev/null
    echo "  已记下：$rname（$user@$host:$port），下次第24项里输编号就直连"

    echo
    echo -e "${CYAN}  进入 $user@$host 端口 $port：里面执行的命令都在那台机器上，输入 exit 或按 Ctrl-D 回来${NC}"
    read -p "按回车进入"
    if [ "$mode" = key ]; then
        ssh -i "$key" -p "$port" "$user@$host"
    else
        ssh -p "$port" "$user@$host"
    fi
    echo -e "${YELLOW}  已从 $host 退回到本机${NC}"
    read -p "按回车返回菜单"
}

# 在 sshd 主配置里设置某项（系统没有 sshd_config.d 时用）
set_sshd_option() {
    local key="$1" val="$2" f=/etc/ssh/sshd_config
    [ -f "$f" ] || return 1
    if grep -qiE "^[[:space:]]*#[[:space:]]*${key}([[:space:]]|$)" "$f"; then
        sed -i -E "s|^[[:space:]]*#[[:space:]]*${key}([[:space:]].*)?$|${key} ${val}|" "$f"
    elif grep -qiE "^[[:space:]]*${key}([[:space:]]|$)" "$f"; then
        sed -i -E "s|^[[:space:]]*${key}([[:space:]].*)?$|${key} ${val}|" "$f"
    else
        printf '%s %s\n' "$key" "$val" >> "$f"
    fi
}

# 菜单1-23 密码登录应急开关：开着临时用，可选 N 分钟后自动关
toggle_password_login() {
    if [ "$(id -u)" -ne 0 ]; then
        echo -e "${RED}必须使用 root / sudo 执行此功能${NC}"
        sleep 2
        return 1
    fi

    local d=/etc/ssh/sshd_config.d conf=/etc/ssh/sshd_config.d/00-password-login.conf
    local pw pa pr kn pw_txt sel min yn off use_d=1
    echo -e "${CYAN}================ 密码登录开关（应急用）================${NC}"
    pw=$(passwd -S root 2>/dev/null | awk '{print $2}')
    pa=$(sshd -T 2>/dev/null | awk '$1=="passwordauthentication"{print $2; exit}')
    pr=$(sshd -T 2>/dev/null | awk '$1=="permitrootlogin"{print $2; exit}')
    kn=$(grep -cvE '^[[:space:]]*(#|$)' /root/.ssh/authorized_keys 2>/dev/null)
    [ -n "$kn" ] || kn=0
    case "$pw" in
        P)  pw_txt="${GREEN}已设置${NC}" ;;
        L)  pw_txt="${YELLOW}已锁定（不能密码登录）${NC}" ;;
        NP) pw_txt="${YELLOW}空密码（不能密码登录）${NC}" ;;
        *)  pw_txt="${YELLOW}未知${NC}" ;;
    esac
    echo "  当前状态："
    echo -e "    root 密码：$pw_txt"
    echo "    密码认证：${pa:-未知}    root 登录：${pr:-未知}"
    echo "    公钥数量：$kn 把"
    echo
    echo "  1. 开启密码登录（应急，用完记得关）"
    echo "  2. 关闭密码登录（只留公钥）"
    echo "  q. 返回"
    read -p "请选择: " sel

    if ! grep -qE '^[[:space:]]*Include[[:space:]]+/etc/ssh/sshd_config\.d/' /etc/ssh/sshd_config 2>/dev/null; then
        use_d=0
    fi

    case "$sel" in
    1)
        if [ "$pw" != "P" ]; then
            echo -e "${YELLOW}root 现在没有可用密码，先设一个才能用密码登录${NC}"
            read -p "现在给 root 设置密码？(Y/n): " yn
            case "$yn" in
                n|N) echo -e "${RED}  没设密码，开了也登不进去，已中止${NC}"; read -p "按回车返回"; return 0 ;;
                *)   passwd root ;;
            esac
        fi
        read -p "开启后多少分钟自动关闭？（回车=不自动，填数字如 30）: " min
        mkdir -p "$d" 2>/dev/null
        if [ "$use_d" = 1 ]; then
            printf 'PasswordAuthentication yes\nPermitRootLogin yes\n' > "$conf"
            chmod 600 "$conf"
            echo "已写入：$conf"
        else
            set_sshd_option PasswordAuthentication yes
            set_sshd_option PermitRootLogin yes
            echo "已改：/etc/ssh/sshd_config（这台机器没有 sshd_config.d）"
        fi
        if ! sshd -t 2>/dev/null; then
            echo -e "${RED}sshd 配置校验未通过，没有重启服务${NC}"
            sshd -t 2>&1 | head -3 | sed 's/^/  /'
            read -p "按回车返回"
            return 0
        fi
        systemctl reload "$SSH_SERVICE" 2>/dev/null || systemctl restart "$SSH_SERVICE" 2>/dev/null
        echo -e "${GREEN}密码登录已开启${NC}"
        ssh_key_log "PWDLOGIN ON ${min:+自动关=${min}分钟}"
        echo "  验证：另开一个终端 ssh root@本机IP，用刚设的密码登"
        if [ -n "$min" ] && printf '%s' "$min" | grep -qE '^[0-9]+$' && [ "$use_d" = 1 ]; then
            off=/root/.ssh-pwdlogin-off.sh
            cat > "$off" <<EOF
#!/bin/bash
printf 'PasswordAuthentication no\n' > "$conf"
sshd -t && systemctl reload $SSH_SERVICE
EOF
            chmod 700 "$off"
            if command -v systemd-run >/dev/null 2>&1 && \
               systemd-run --on-active="${min}min" --unit=ssh-pwdlogin-off --collect /bin/bash "$off" >/dev/null 2>&1; then
                echo "  已安排 $min 分钟后自动关闭"
            else
                echo -e "${YELLOW}  定时没建成，请自己记得关；也可以执行 $off${NC}"
            fi
        elif [ -n "$min" ]; then
            echo -e "${YELLOW}  这台机器没有 sshd_config.d，定时脚本不做，请自己记得关${NC}"
        fi
        echo -e "${YELLOW}  应急用完回来选 2 关掉${NC}"
        ;;
    2)
        if [ "$kn" = "0" ]; then
            echo -e "${RED}authorized_keys 里一把公钥都没有，关掉密码登录就再也进不来了${NC}"
            read -p "确定继续？(输入 yes): " yn
            [ "$yn" = "yes" ] || { echo "已取消"; read -p "按回车返回"; return 0; }
        fi
        mkdir -p "$d" 2>/dev/null
        if [ "$use_d" = 1 ]; then
            printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\nPermitRootLogin prohibit-password\n' > "$conf"
            chmod 600 "$conf"
            echo "已写入：$conf"
        else
            set_sshd_option PasswordAuthentication no
            set_sshd_option PermitRootLogin prohibit-password
            echo "已改：/etc/ssh/sshd_config"
        fi
        if ! sshd -t 2>/dev/null; then
            echo -e "${RED}sshd 配置校验未通过，没有重启服务${NC}"
            read -p "按回车返回"
            return 0
        fi
        systemctl reload "$SSH_SERVICE" 2>/dev/null || systemctl restart "$SSH_SERVICE" 2>/dev/null
        echo -e "${GREEN}密码登录已关闭${NC}，root 只能用公钥登录"
        ssh_key_log "PWDLOGIN OFF"
        ;;
    *) ;;
    esac
    read -p "按回车返回"
}

# ===== SSH 密钥操作日志 =====
# 每次替换 / 添加 / 删除密钥都记一行，事后能查谁在什么时候动了哪把
ssh_key_log() {
    local f=/var/log/ssh-key-manage.log
    printf '%s user=%s %s\n' "$(date '+%F %T')" "${SUDO_USER:-root}" "$*" >> "$f" 2>/dev/null && chmod 600 "$f" 2>/dev/null
}

# ===== SSH 密钥内部工具 =====
# 写入公钥到 /root/.ssh/authorized_keys，并按 sshd 的真实生效值补齐密钥登录配置
apply_ssh_pubkey() {
    local pub="$1" tmpkey bak cur_pub cur_root add port fp
    [ -n "$pub" ] || return 1
    tmpkey=$(mktemp)
    printf '%s\n' "$pub" > "$tmpkey"
    echo -e "${CYAN}--- 公钥指纹 ---${NC}"
    if command -v ssh-keygen >/dev/null 2>&1; then
        fp=$(ssh-keygen -lf "$tmpkey" 2>/dev/null | awk '{print $2}' | head -1)
        ssh-keygen -lf "$tmpkey" 2>/dev/null | sed 's/^/  /'
    else
        printf '%s\n' "$pub" | cut -c1-60 | sed 's/^/  /'
    fi
    mkdir -p /root/.ssh && chmod 700 /root/.ssh
    if [ -s /root/.ssh/authorized_keys ]; then
        bak="/root/.ssh/authorized_keys.bak.$(date +%Y%m%d-%H%M%S)"
        cp -a /root/.ssh/authorized_keys "$bak"
    fi
    cat "$tmpkey" > /root/.ssh/authorized_keys
    chmod 600 /root/.ssh/authorized_keys
    chown root:root /root/.ssh/authorized_keys 2>/dev/null || true
    rm -f "$tmpkey"
    command -v restorecon >/dev/null 2>&1 && restorecon -R /root/.ssh 2>/dev/null
    ssh_key_log "REPLACE 公钥 ${fp:-未知指纹} 共$(grep -cvE '^[[:space:]]*(#|$)' /root/.ssh/authorized_keys 2>/dev/null) 把"

    cur_pub=$(sshd -T 2>/dev/null | awk '$1=="pubkeyauthentication"{print $2; exit}')
    cur_root=$(sshd -T 2>/dev/null | awk '$1=="permitrootlogin"{print $2; exit}')
    add=""
    [ "$cur_pub" = "yes" ] || add="${add}PubkeyAuthentication yes"$'\n'
    case "$cur_root" in
        no|forced-commands-only) add="${add}PermitRootLogin yes"$'\n' ;;
    esac
    if [ -n "$add" ]; then
        if grep -qE '^[[:space:]]*Include[[:space:]]+/etc/ssh/sshd_config\.d/' /etc/ssh/sshd_config 2>/dev/null; then
            mkdir -p /etc/ssh/sshd_config.d
            printf '%s' "$add" > /etc/ssh/sshd_config.d/99-pubkey-login.conf
            chmod 600 /etc/ssh/sshd_config.d/99-pubkey-login.conf
            echo "sshd 已补配置：/etc/ssh/sshd_config.d/99-pubkey-login.conf"
        else
            printf '%s' "$add" >> /etc/ssh/sshd_config
            echo "sshd 已补配置：/etc/ssh/sshd_config"
        fi
    else
        echo "sshd 本来就允许公钥登录"
    fi
    if ! sshd -t 2>/dev/null; then
        echo -e "${YELLOW}sshd 配置校验未通过，公钥已写入但没重启服务${NC}"
        return 0
    fi
    if systemctl restart "$SSH_SERVICE" 2>/dev/null; then
        port=$(sshd -T 2>/dev/null | awk '$1=="port"{print $2; exit}')
        echo -e "${GREEN}公钥已写入${NC} [旧文件备份：${bak:-无}]"
        echo "  登录：ssh -p ${port:-22} root@服务器IP"
    else
        echo -e "${YELLOW}公钥已写入，但重启 $SSH_SERVICE 失败，请手动检查${NC}"
    fi
    return 0
}

# 保存私钥到 /root/.ssh/id_*，并反推打印对应公钥
apply_ssh_privkey() {
    local src="$1" keytype target bak pub i=2 existed=""
    [ -s "$src" ] || return 1
    if ! grep -q -- '-----BEGIN .*PRIVATE KEY-----' "$src" 2>/dev/null; then
        echo -e "${RED}私钥内容没有 BEGIN 行，跳过${NC}"
        return 1
    fi
    if grep -q 'BEGIN OPENSSH PRIVATE KEY' "$src"; then
        keytype=id_ed25519
    elif grep -q 'BEGIN RSA PRIVATE KEY' "$src"; then
        keytype=id_rsa
    elif grep -q 'BEGIN EC PRIVATE KEY' "$src"; then
        keytype=id_ecdsa
    else
        keytype=id_key
    fi
    mkdir -p /root/.ssh && chmod 700 /root/.ssh
    target="/root/.ssh/$keytype"
    if [ -e "$target" ]; then
        if cmp -s "$src" "$target" 2>/dev/null; then
            echo -e "${YELLOW}这把私钥已经在了：$target，不重复保存${NC}"
            existed=1
        else
            # 同类型已有别的私钥，顺延编号，不覆盖原来那把
            while [ -e "$target" ]; do
                target="/root/.ssh/${keytype}_${i}"
                i=$((i+1))
            done
        fi
    fi
    SSH_SAVED_PRIVKEY="$target"
    if [ -z "$existed" ]; then
        cat "$src" > "$target"
        chmod 600 "$target"
        chown root:root "$target" 2>/dev/null || true
        command -v restorecon >/dev/null 2>&1 && restorecon -R /root/.ssh 2>/dev/null
        echo -e "${GREEN}私钥已保存${NC}：$target"
        ssh_key_log "SAVE 私钥 $target"
        if [ "$(basename "$target")" != "$keytype" ]; then
            echo -e "${YELLOW}  注意：文件名不是默认的 $keytype，ssh/scp 不会自动用它${NC}"
            echo "        连接时指定：ssh -i $target root@目标IP"
            echo "        或写进 ~/.ssh/config：IdentityFile $target"
        fi
    fi
    if command -v ssh-keygen >/dev/null 2>&1; then
        if pub=$(ssh-keygen -y -P '' -f "$target" </dev/null 2>/dev/null); then
            echo "  对应公钥（要让它登录别的机器就把这行加到那台的 authorized_keys）："
            printf '%s\n' "$pub" | cut -c1-72 | sed 's/^/    /'
        else
            echo -e "${YELLOW}  私钥带 passphrase，连接时会提示输入短语${NC}"
        fi
    fi
    return 0
}

# 读取一个公钥，结果放在 PUB_INPUT（支持公钥串/直链/github:用户名/gitlab:用户名/纯用户名/本地路径）
read_pubkey() {
    local url line default low site guser
    PUB_INPUT=""
    echo "---------------- SSH 公钥设置 ----------------"
    echo "支持以下格式："
    echo "  1. 直接粘贴公钥字符串"
    echo "     ssh-rsa AAAAB3NzaC1yc2EAAA..."
    echo "     ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA..."
    echo "     ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAA..."
    echo "     可以一次粘多行（一行一把），粘完按一次空行结束"
    echo "  2. 公钥文件直链"
    echo "     http://example.com/id_rsa.pub"
    echo "     https://example.com/id_rsa.pub"
    echo "  3. 从代码托管平台获取"
    echo "     github:your_username"
    echo "     gitlab:your_username"
    echo "  4. 直接输入 GitHub 用户名（自动识别）"
    echo "     例如: sfr97 → 自动转换为 github:sfr97"
    echo "  5. 本地公钥文件路径"
    echo "     /root/.ssh/id_ed25519.pub"
    echo "------------------------------------------------"
    echo -e "${RED}输入 q 或 0 跳过（不换公钥，authorized_keys 保持原样）${NC}"
    echo "------------------------------------------------"
    default="${SSH_PUBKEY_URL:-}"
    read -p "请输入SSH公钥${default:+ [$default]}：" url
    [ -z "$url" ] && url="$default"
    case "$url" in
    ""|q|Q|0)
        echo -e "${YELLOW}  已跳过公钥${NC}"
        ;;
    *)
        # 1. 直接粘的公钥字符串（可多行，空行或 END 结束）
        if printf '%s' "$url" | grep -qE '^(ssh-rsa|ssh-ed25519|ecdsa-sha2-nistp(256|384|521)|sk-ssh-ed25519|sk-ecdsa-sha2-nistp256) '; then
            PUB_INPUT="$url"
            while IFS= read -r line; do
                case "$line" in
                    ""|[Ee][Nn][Dd]|$'\e[F'|$'\eOF'|$'\e[4~') break ;;
                esac
                PUB_INPUT="${PUB_INPUT}"$'\n'"$line"
            done
        # 5. 本地文件路径
        elif [ -f "$url" ]; then
            echo "  读取本地文件：$url"
            PUB_INPUT=$(cat "$url" 2>/dev/null)
            [ -n "$PUB_INPUT" ] || echo -e "${RED}  文件是空的，跳过公钥${NC}"
        else
            # 2/3/4 统一成下载地址
            low=$(printf '%s' "$url" | tr 'A-Z' 'a-z')
            case "$low" in
            gh:*|github:*|gl:*|gitlab:*)
                site="${low%%:*}"
                case "$site" in
                    gh|github) site=github ;;
                    gl|gitlab) site=gitlab ;;
                esac
                guser="${url#*:}"
                if [ -z "$guser" ]; then
                    echo -e "${RED}  缺少用户名：要写成 github:用户名${NC}"
                    url=""
                else
                    url="https://${site}.com/${guser}.keys"
                fi
                ;;
            http://*|https://*|file://*)
                ;;
            *)
                if printf '%s' "$url" | grep -qE '^[A-Za-z0-9][A-Za-z0-9._-]*$'; then
                    echo -e "${GREEN}  自动识别为 GitHub 用户名，转换为：github:$url${NC}"
                    url="https://github.com/${url}.keys"
                else
                    echo -e "${RED}  认不出这个输入。只接受：公钥字符串 / http(s) 链接 / github:用户名 / gitlab:用户名 / 纯用户名 / 本地文件路径${NC}"
                    url=""
                fi
                ;;
            esac
            if [ -n "$url" ]; then
                case "$url" in
                    *cnb.cool*/blob/*)
                        url=$(printf '%s' "$url" | sed 's#/-/blob/#/-/git/raw/#; s#/blob/#/-/git/raw/#')
                        ;;
                    https://github.com/*/blob/*)
                        url=$(printf '%s' "$url" | sed -E 's#^https://github\.com/([^/]+)/([^/]+)/blob/(.+)$#https://raw.githubusercontent.com/\1/\2/\3#')
                        ;;
                    https://gitee.com/*/blob/*)
                        url=$(printf '%s' "$url" | sed -E 's#^https://gitee\.com/([^/]+)/([^/]+)/blob/(.+)$#https://gitee.com/\1/\2/raw/\3#')
                        ;;
                esac
                echo "  下载地址：$url"
                PUB_INPUT=$(curl -fsSL --connect-timeout 8 --max-time 30 "$url" 2>/dev/null \
                    | sed 's/\r$//' | grep -vE '^[[:space:]]*(#|$)' | head -n 20)
                [ -n "$PUB_INPUT" ] || echo -e "${RED}  这个地址没取到公钥内容，跳过公钥${NC}"
            fi
        fi
        ;;
    esac
    if [ -n "$PUB_INPUT" ]; then
        PUB_INPUT=$(printf '%s\n' "$PUB_INPUT" | sed 's/\r$//' | grep -vE '^[[:space:]]*(#|$)' | head -n 20)
    fi
}

# 菜单1-21 一键添加 SSH 公钥：追加，不动现有的
add_ssh_pubkey() {
    if [ "$(id -u)" -ne 0 ]; then
        echo -e "${RED}必须使用 root / sudo 执行此功能${NC}"
        sleep 2
        return 1
    fi

    local f=/root/.ssh/authorized_keys line fp_i fp_new tmpk bak exist=0
    echo -e "${CYAN}================ 添加 SSH 公钥（追加）================${NC}"
    echo "  现有的公钥都会保留，新的一把追加到最后"
    read_pubkey

    if [ -z "$PUB_INPUT" ]; then
        echo -e "${YELLOW}没读到公钥，什么都没改${NC}"
        read -p "按回车返回"
        return 0
    fi
    if ! printf '%s\n' "$PUB_INPUT" | grep -qE '^(ssh-rsa|ssh-ed25519|ecdsa-sha2-nistp(256|384|521)|sk-ssh-ed25519|sk-ecdsa-sha2-nistp256) '; then
        echo -e "${RED}公钥格式不对（应以 ssh-rsa / ssh-ed25519 / ecdsa-sha2-nistp256 开头），什么都没改${NC}"
        read -p "按回车返回"
        return 0
    fi

    mkdir -p /root/.ssh && chmod 700 /root/.ssh
    tmpk=$(mktemp)
    printf '%s\n' "$PUB_INPUT" > "$tmpk"
    echo -e "${CYAN}--- 公钥指纹 ---${NC}"
    ssh-keygen -lf "$tmpk" 2>/dev/null | sed 's/^/  /'
    fp_new=$(ssh-keygen -lf "$tmpk" 2>/dev/null | awk '{print $2}')

    if [ -s "$f" ] && [ -n "$fp_new" ]; then
        while IFS= read -r line; do
            case "$line" in ''|'#'*) continue ;; esac
            printf '%s\n' "$line" > "$tmpk"
            fp_i=$(ssh-keygen -lf "$tmpk" 2>/dev/null | awk '{print $2}')
            [ -n "$fp_i" ] && [ "$fp_i" = "$fp_new" ] && exist=1
        done < "$f"
    fi
    rm -f "$tmpk"

    if [ "$exist" = 1 ]; then
        echo -e "${YELLOW}这把公钥已经在了，不重复添加${NC}"
        ssh_key_log "ADD 跳过 公钥已存在 ${fp_new:-未知指纹}"
    else
        if [ -s "$f" ]; then
            bak="$f.bak.$(date +%Y%m%d-%H%M%S)"
            cp -a "$f" "$bak"
            [ -n "$(tail -c1 "$f")" ] && printf '\n' >> "$f"
        fi
        printf '%s\n' "$PUB_INPUT" >> "$f"
        chmod 600 "$f"
        chown root:root "$f" 2>/dev/null || true
        command -v restorecon >/dev/null 2>&1 && restorecon "$f" 2>/dev/null
        echo -e "${GREEN}已追加 1 把公钥${NC} [旧文件备份：${bak:-新建文件}]"
        ssh_key_log "ADD 公钥 ${fp_new:-未知指纹} 共$(grep -cvE '^[[:space:]]*(#|$)' "$f" 2>/dev/null) 把"
    fi

    echo "  authorized_keys 现在共 $(grep -cvE '^[[:space:]]*(#|$)' "$f" 2>/dev/null) 把公钥"
    echo "  改动即时生效，新钥匙马上就能登录"
    read -p "按回车返回"
}

# 菜单1-21 一键删除 SSH 公钥 / 私钥：按编号挑，删前自动备份
delete_ssh_key() {
    if [ "$(id -u)" -ne 0 ]; then
        echo -e "${RED}必须使用 root / sudo 执行此功能${NC}"
        sleep 2
        return 1
    fi

    local f=/root/.ssh/authorized_keys i=0 line fp p n sel idx skip tmpk bak deleted
    local -a lines=() privs=() want=()
    echo -e "${CYAN}================ 删除 SSH 密钥 ================${NC}"

    echo -e "${YELLOW}[1/2] 现有公钥：$f${NC}"
    if [ -s "$f" ]; then
        tmpk=$(mktemp)
        while IFS= read -r line; do
            case "$line" in ''|'#'*) continue ;; esac
            i=$((i+1))
            printf '%s\n' "$line" > "$tmpk"
            fp=$(ssh-keygen -lf "$tmpk" 2>/dev/null | awk '{print $2" "$3}')
            [ -n "$fp" ] || fp="(解析不出指纹)"
            echo "  $i. $fp"
            lines+=("$line")
        done < "$f"
        rm -f "$tmpk"
        [ "$i" -gt 0 ] || echo "  （只有注释，没有可删的公钥）"
    else
        echo "  （文件不存在或为空）"
    fi

    echo
    echo -e "${YELLOW}[2/2] 现有私钥：/root/.ssh/${NC}"
    for p in /root/.ssh/id_*; do
        [ -f "$p" ] || continue
        case "$p" in *.pub) continue ;; *.bak.*|*.bak) continue ;; esac
        privs+=("$p")
        echo "  ${#privs[@]}. $(basename "$p")  $(stat -c%s "$p" 2>/dev/null) 字节  $(head -1 "$p" 2>/dev/null | grep -o 'BEGIN [A-Z ]*PRIVATE KEY' || echo '未知类型')"
    done
    [ "${#privs[@]}" -gt 0 ] || echo "  （没有私钥文件）"

    echo
    echo -e "${CYAN}------------------------------------------------${NC}"
    read -p "删除哪几把公钥（编号，逗号分隔；a=全删；回车=不动）: " sel
    if [ "$sel" = "a" ] || [ "$sel" = "A" ]; then
        want=(ALL)
    elif [ -n "$sel" ]; then
        for n in $(printf '%s' "$sel" | tr ',，' '  '); do
            case "$n" in
                ''|*[!0-9]*) echo -e "${RED}  跳过非法编号：$n${NC}" ;;
                *) [ "$n" -ge 1 ] && [ "$n" -le "$i" ] && want+=("$n") \
                     || echo -e "${RED}  编号 $n 超出范围（1-$i）${NC}" ;;
            esac
        done
    fi
    read -p "删除哪几把私钥（编号，逗号分隔；a=全删；回车=不动）: " sel

    if [ "${#want[@]}" -eq 0 ] && [ -z "$sel" ]; then
        echo -e "${YELLOW}什么都没选，退出${NC}"
        read -p "按回车返回"
        return 0
    fi

    # ---- 删公钥 ----
    deleted=0
    if [ "${#want[@]}" -gt 0 ] && [ "$i" -gt 0 ]; then
        bak="$f.bak.$(date +%Y%m%d-%H%M%S)"
        cp -a "$f" "$bak"
        tmpk=$(mktemp)
        grep -E '^[[:space:]]*#' "$f" >> "$tmpk" 2>/dev/null
        idx=0
        for line in "${lines[@]}"; do
            idx=$((idx+1))
            skip=0
            if [ "${want[0]}" != "ALL" ]; then
                for n in "${want[@]}"; do [ "$n" = "$idx" ] && skip=1; done
            else
                skip=1
            fi
            if [ "$skip" = 1 ]; then
                deleted=$((deleted+1))
            else
                printf '%s\n' "$line" >> "$tmpk"
            fi
        done
        cat "$tmpk" > "$f"
        rm -f "$tmpk"
        chmod 600 "$f"
        chown root:root "$f" 2>/dev/null || true
        command -v restorecon >/dev/null 2>&1 && restorecon "$f" 2>/dev/null
        echo -e "${GREEN}公钥已删除 $deleted 把${NC} [备份：$bak]"
        ssh_key_log "DEL 公钥 $deleted 把 备份=$bak"
        echo "  authorized_keys 现在剩 $(grep -cvE '^[[:space:]]*(#|$)' "$f" 2>/dev/null) 把公钥"
        # 全删后可能锁死自己的检查
        if [ "$(grep -cvE '^[[:space:]]*(#|$)' "$f" 2>/dev/null)" = "0" ]; then
            local pwa
            pwa=$(sshd -T 2>/dev/null | awk '$1=="passwordauthentication"{print $2; exit}')
            if [ "$pwa" = "no" ]; then
                echo -e "${RED}警告：公钥已清空，而密码登录是关闭的，退出就登不进来了${NC}"
                read -p "要还原备份吗？(y/N): " sel
                case "$sel" in
                    y|Y) cp -a "$bak" "$f"; echo -e "${GREEN}已还原${NC}" ;;
                    *) echo -e "${YELLOW}保留清空结果，请注意还有别的登录方式${NC}" ;;
                esac
            else
                echo -e "${YELLOW}  提示：公钥清空了，密码登录仍是开的，可以先用密码登录${NC}"
            fi
        fi
    fi

    # ---- 删私钥 ----
    if [ -n "$sel" ]; then
        deleted=0
        if [ "$sel" = "a" ] || [ "$sel" = "A" ]; then
            for p in "${privs[@]}"; do
                cp -a "$p" "$p.bak.$(date +%Y%m%d-%H%M%S)" && rm -f "$p" && deleted=$((deleted+1))
            done
        else
            for n in $(printf '%s' "$sel" | tr ',，' '  '); do
                case "$n" in ''|*[!0-9]*) echo -e "${RED}  跳过非法编号：$n${NC}" ;; esac
                [ "$n" -ge 1 ] 2>/dev/null && [ "$n" -le "${#privs[@]}" ] 2>/dev/null || continue
                p="${privs[$((n-1))]}"
                [ -f "$p" ] || continue
                cp -a "$p" "$p.bak.$(date +%Y%m%d-%H%M%S)" && rm -f "$p" && deleted=$((deleted+1))
            done
        fi
        echo -e "${GREEN}已删除 $deleted 个私钥${NC}（都留了 .bak 备份）"
        ssh_key_log "DEL 私钥 $deleted 个"
    fi

    echo
    echo -e "${CYAN}================ 剩余 ================${NC}"
    echo "  公钥：$(grep -cvE '^[[:space:]]*(#|$)' "$f" 2>/dev/null) 把"
    echo "  私钥：$(ls /root/.ssh/id_* 2>/dev/null | grep -v '\.pub$' | grep -v '\.bak' | wc -l) 个"
    echo "  authorized_keys 改动即时生效，不用重启 sshd"
    read -p "按回车返回"
}

# 菜单1-20 一键替换 SSH 密钥：先问公钥，回车后接着问私钥，两个都有内容就是替换成功
replace_ssh_key() {
    if [ "$(id -u)" -ne 0 ]; then
        echo -e "${RED}必须使用 root / sudo 执行此功能${NC}"
        sleep 2
        return 1
    fi

    local pub="" sel url line pvt="" tmpf ok_pub=0 ok_pvt=0 ps ms default cf cur_n new_n

    echo -e "${CYAN}================ 替换 SSH 密钥 ================${NC}"
    echo "  说明：公钥管「谁能登进这台机器」，私钥管「这台机器拿什么身份连别人」。"
    echo "        两件事互相独立，只做其中一件也是正常用法，不算没做完。"
    echo -e "${YELLOW}[1/2] 公钥 -> /root/.ssh/authorized_keys${NC}"
    read_pubkey
    pub="$PUB_INPUT"
    if [ -n "$pub" ] && ! printf '%s\n' "$pub" | grep -qE '^(ssh-rsa|ssh-ed25519|ecdsa-sha2-nistp(256|384|521)|sk-ssh-ed25519|sk-ecdsa-sha2-nistp256)'; then
        echo -e "${RED}  公钥格式不对（应以 ssh-rsa / ssh-ed25519 / ecdsa-sha2-nistp256 开头），跳过公钥${NC}"
        pub=""
    fi

    echo
    echo -e "${YELLOW}[2/2] 私钥 -> /root/.ssh/id_*（用于这台机器去连别的机器）${NC}"
    echo "  1. 输入私钥链接（自动转 raw）"
    echo "  2. 直接粘贴私钥"
    echo "  q. 不配私钥（只换公钥也能登录；这台机器不往外连就不需要）"
    read -p "请选择 [1]: " sel
    tmpf=$(mktemp)
    case "$sel" in
    q|Q)
        echo "  已跳过私钥"
        rm -f "$tmpf"; tmpf=""
        ;;
    2)
        echo "  粘贴私钥内容（含 BEGIN 与 END 行），粘完单独一行输入 END 或直接空行结束："
        while IFS= read -r line; do
            case "$line" in
                ""|[Ee][Nn][Dd]|$'\e[F'|$'\eOF'|$'\e[4~') break ;;
            esac
            printf '%s\n' "$line" >> "$tmpf"
        done
        ;;
    *)
        read -p "请输入私钥链接: " url
        if [ -z "$url" ]; then
            echo "  没输入链接，跳过私钥"
            rm -f "$tmpf"; tmpf=""
        elif ! printf '%s' "$url" | grep -qE '^https?://'; then
            echo -e "${RED}  链接必须以 http:// 或 https:// 开头，跳过私钥${NC}"
            rm -f "$tmpf"; tmpf=""
        else
            case "$url" in
                *cnb.cool*/blob/*)
                    url=$(printf '%s' "$url" | sed 's#/-/blob/#/-/git/raw/#; s#/blob/#/-/git/raw/#')
                    ;;
                https://github.com/*/blob/*)
                    url=$(printf '%s' "$url" | sed -E 's#^https://github\.com/([^/]+)/([^/]+)/blob/(.+)$#https://raw.githubusercontent.com/\1/\2/\3#')
                    ;;
                https://gitee.com/*/blob/*)
                    url=$(printf '%s' "$url" | sed -E 's#^https://gitee\.com/([^/]+)/([^/]+)/blob/(.+)$#https://gitee.com/\1/\2/raw/\3#')
                    ;;
            esac
            echo "  实际下载地址：$url"
            if ! curl -fsSL --connect-timeout 8 --max-time 30 "$url" -o "$tmpf" 2>/dev/null || [ ! -s "$tmpf" ]; then
                echo -e "${RED}  下载失败，跳过私钥${NC}"
                rm -f "$tmpf"; tmpf=""
            fi
        fi
        ;;
    esac
    if [ -n "$tmpf" ]; then
        sed -i 's/\r$//' "$tmpf" 2>/dev/null
        if grep -q -- '-----BEGIN .*PRIVATE KEY-----' "$tmpf" 2>/dev/null; then
            pvt="$tmpf"
        else
            echo -e "${RED}  内容里没有私钥的 BEGIN 行，跳过私钥${NC}"
            rm -f "$tmpf"
        fi
    fi

    echo
    echo -e "${CYAN}================ 执行 ================${NC}"
    if [ -n "$pub" ]; then
        cur_n=$(grep -cvE '^[[:space:]]*(#|$)' /root/.ssh/authorized_keys 2>/dev/null)
        [ -n "$cur_n" ] || cur_n=0
        new_n=$(printf '%s\n' "$pub" | grep -cvE '^[[:space:]]*(#|$)' 2>/dev/null)
        [ -n "$new_n" ] || new_n=0
        if [ "$cur_n" -gt 0 ]; then
            echo -e "${YELLOW}当前 authorized_keys 有 $cur_n 把公钥，这次将整体替换为 $new_n 把，旧的 $cur_n 把会退到 .bak${NC}"
            read -p "确认覆盖？(yes/N): " cf
            case "$cf" in
                yes|YES|Yes|y|Y) ;;
                *) echo -e "${YELLOW}  已取消替换公钥，authorized_keys 保持原样${NC}"; pub="" ;;
            esac
        fi
        [ -n "$pub" ] && apply_ssh_pubkey "$pub" && ok_pub=1
    else
        echo "  公钥：本次未提供"
    fi
    if [ -n "$pvt" ]; then
        apply_ssh_privkey "$pvt" && ok_pvt=1
        rm -f "$pvt"
    else
        echo "  私钥：本次未提供"
    fi

    if [ "$ok_pub" = 1 ]; then ps="${GREEN}已替换${NC}"; else ps="${YELLOW}未替换${NC}"; fi
    if [ "$ok_pvt" = 1 ]; then ms="${GREEN}已保存${NC}"; else ms="${YELLOW}未保存${NC}"; fi
    echo
    echo -e "${CYAN}================ 结果 ================${NC}"
    echo -e "  公钥：$ps"
    echo -e "  私钥：$ms"
    if [ "$ok_pub" = 1 ] && [ "$ok_pvt" = 1 ]; then
        echo -e "${GREEN}公钥与私钥都已就位${NC}"
    elif [ "$ok_pub" = 1 ]; then
        echo -e "${GREEN}公钥已就位：现在可以用你手里的私钥直接登录这台机器${NC}"
        echo -e "${YELLOW}  私钥这次没配不影响登录；以后要从这台机器免密连别处，再跑一次补上${NC}"
    elif [ "$ok_pvt" = 1 ]; then
        echo -e "${GREEN}私钥已就位：这台机器可以免密连别处了${NC}"
        echo -e "${YELLOW}  公钥这次没换不影响；要让自己的私钥登进这台机器，再跑一次补上${NC}"
    else
        echo -e "${YELLOW}这次什么都没改${NC}"
    fi
    read -p "按回车返回"
}

# 菜单1-18 扫描同 /24 段开放 22/80/3389 的主机

# ---------- 扩展子菜单 ----------
extra_run() {
    while true; do
        clear
        echo -e "${CYAN}========== 工具扩展 ==========${NC}"
        echo "1. 系统信息汇总报告"
        echo "2. 一键安全加固"
        echo "3. 带宽测速"
        echo "4. 定时任务管理"
        echo "5. 系统清理"
        echo "6. 常用端口放行"
        echo "7. 一键替换SSH公/私密钥"
        echo "8. 一键添加SSH公钥（追加）"
        echo "9. 一键删除SSH公/私密钥"
        echo "10. 密码登录开关（应急用）"
        echo "11. 一键连接另一台服务器（免密）"
        echo "q. 返回主菜单"
        read -p "请选择: " e
        case $e in
        1) sys_report ;;
        2) harden ;;
        3) speedtest ;;
        4) crontab_menu ;;
        5) clean_system ;;
        6) open_ports ;;
        7) replace_ssh_key ;;
        8) add_ssh_pubkey ;;
        9) delete_ssh_key ;;
        10) toggle_password_login ;;
        11) connect_other_server ;;
        q) break ;;
        *) echo -e "${RED}无效指令${NC}"; sleep 1 ;;
        esac
    done
}
