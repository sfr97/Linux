# 用途：工具扩展模块：系统信息报告 / 安全加固 / 带宽测速 / 定时任务 / 系统清理 / 端口放行，被主脚本 source
# -*- extra 模块：由 Linux.sh 拆分而来，被主脚本 source，勿单独执行 -*-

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
        echo "q. 返回主菜单"
        read -p "请选择: " e
        case $e in
        1) sys_report ;;
        2) harden ;;
        3) speedtest ;;
        4) crontab_menu ;;
        5) clean_system ;;
        6) open_ports ;;
        q) break ;;
        *) echo -e "${RED}无效指令${NC}"; sleep 1 ;;
        esac
    done
}
