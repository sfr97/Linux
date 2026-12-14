# 用途：网络操作菜单：端口 / 防火墙 / BBR / 网络检测等
# -*- network 模块：由 Linux.sh 拆分而来，被主脚本 source，勿单独执行 -*-

network_menu() {
    clear
    echo "=== 网络操作菜单 ==="
    echo "1. 一键重启网卡"
    echo "2. 一键开启/关闭Ping"
    echo "3. 一键绑定附加IP"
    echo "4. 一键查看服务器地理位置"
    echo "5. 一键查看服务器IP原生地址"
    echo "6. 一键查看服务器配置信息"
    echo "7. 一键检测服务器是否屏蔽UDP"
    echo "8. 一键VPS的IP映射至独立服务器"
    echo "9. 一键关闭VPS的IP映射"
    echo "10. 一键开启四层端口转发"
    echo "11. 一键关闭四层端口转发"
    echo "12. 一键查看服务器在使用的端口"
    echo "13. 一键查看什么IP在跑带宽"
    echo "q. 返回上级菜单"
}

restart_network_card() {
    # Debian 12 常见三种网络栈：NetworkManager、networking、systemd-networkd
    local restarted=0
    for unit in NetworkManager networking systemd-networkd; do
        if systemctl is-active --quiet "$unit" 2>/dev/null; then
            if systemctl restart "$unit" 2>/dev/null; then
                restarted=1
                echo "已重启 $unit"
                break
            fi
        fi
    done
    [ "$restarted" -eq 0 ] && echo -e "${RED}未找到可重启的网络服务，请手动检查网络状态${NC}"
    read -p "按回车返回"
}

toggle_ping() {
    if [ $(sysctl -n net.ipv4.icmp_echo_ignore_all) = "1" ]; then
        sysctl -w net.ipv4.icmp_echo_ignore_all=0
        echo "Ping 已开启"
    else
        sysctl -w net.ipv4.icmp_echo_ignore_all=1
        echo "Ping 已关闭"
    fi
    read -p "按回车返回"
}

add_ip() {
    NIC=$(ip route show default | awk '/default/ {print $5}' | head -n1)
    read -p "IP: " ip
    read -p "掩码: " mask
    ip addr add $ip/$mask dev $NIC
    echo "添加成功"
    read -p "按回车返回"
}

show_server_location() { curl -s ipinfo.io; read -p "按回车返回"; }

show_server_location2() { curl -s iplark.com; read -p "按回车返回"; }

install_dig() {
    if ! command -v dig &> /dev/null; then
        echo "dig 命令未找到，正在安装..."
        if [ -x "$(command -v apt-get)" ]; then
            DEBIAN_FRONTEND=noninteractive apt-get update -y && DEBIAN_FRONTEND=noninteractive apt-get install -y bind9-dnsutils
        elif [ -x "$(command -v yum)" ]; then
            sudo yum install -y bind-utils
        fi
    fi
}

show_server_config() {
    lscpu | grep -E "CPU\(s\)|Model name"
    . /etc/os-release
    echo "系统: $PRETTY_NAME"
    echo "内存: $(free -h | awk '/Mem/{print $3"/"$2}')"
    echo "硬盘: $(df -h / | awk '/\//{print $3"/"$2}')"
    read -p "按回车返回"
}

check_dns_udp() {
    install_dig
    echo "正在测试8.8.8.8的UDP DNS解析..."
    if dig @8.8.8.8 -p 53 google.com > /dev/null; then
        echo "8.8.8.8的UDP DNS解析正常 UDP正常。"
    else
        echo "8.8.8.8的UDP DNS解析失败 UDP屏蔽。"
    fi
    read -p "按回车返回"
}

setup_port_forwarding() {
    ensure_iptables
    check_ip_forwarding
    read -p "请输入VPS的IP地址: " vps_ip
    read -p "请输入VPS上要转发的端口: " vps_port
    read -p "请输入独立服务器的IP地址: " server_ip
    read -p "请输入独立服务器上要映射到的端口: " server_port
    iptables -t nat -A PREROUTING -p tcp --dport $vps_port -j DNAT --to-destination $server_ip:$server_port
    iptables -t nat -A POSTROUTING -p tcp -d $server_ip --dport $server_port -j SNAT --to-source $vps_ip
    echo "端口转发设置成功"
    read -p "按回车返回"
}

close_port_forwarding() {
    ensure_iptables
    iptables -t nat -F
    echo "IP映射已关闭"
    read -p "按回车返回"
}

forwarding() {
    ensure_iptables
    check_ip_forwarding
    read -p "请输入转发端口：" source_port
    read -p "请输入目标IP：" dip
    read -p "请输入目标端口：" destination_port
    iptables -t nat -A PREROUTING -p tcp --dport $source_port -j DNAT --to-destination $dip:$destination_port
    iptables -t nat -A POSTROUTING -j MASQUERADE
    echo "转发已完成！"
    read -p "按回车返回"
}

disable_forwarding() {
    ensure_iptables
    iptables -t nat -F PREROUTING
    iptables -t nat -F POSTROUTING
    echo "四层转发已关闭！"
    read -p "按回车返回"
}

install_netstat() {
    if ! command -v netstat &>/dev/null; then
        if [ -f /etc/debian_version ]; then
            apt update && apt install -y net-tools
        elif [ -f /etc/centos-release ]; then
            yum install -y net-tools
        fi
    fi
}

check_and_install_iftop() {
    if ! command -v iftop &> /dev/null; then
        echo -e "${GREEN}正在检查 iftop 是否已安装...${NC}"
        if [ -f /etc/debian_version ]; then
            sudo apt-get update && sudo apt-get install -y iftop
        elif [ -f /etc/centos-release ]; then
            sudo yum install -y epel-release && sudo yum install -y iftop
        else
            echo -e "${RED}不支持的系统，无法安装 iftop。${NC}"
        fi
    fi
}

start_iftop() {
    echo "启动 iftop，按 CTRL+C 退出..."
    sudo iftop
}


# 菜单2 主循环
network_run() {
    while true; do
        network_menu
        read -p "请输入选项: " network_choice
        case $network_choice in
            1) restart_network_card ;; 2) toggle_ping ;; 3) add_ip ;; 4) show_server_location ;;
            5) show_server_location2 ;; 6) show_server_config ;; 7) check_dns_udp ;;
            8) setup_port_forwarding ;; 9) close_port_forwarding ;; 10) forwarding ;;
            11) disable_forwarding ;; 12) install_netstat; netstat -tuln; read -p "按回车返回" ;;
            13) check_and_install_iftop; start_iftop ;; q) break ;;
            *) echo -e "${RED}无效选项${NC}"; sleep 1 ;;
        esac
    done
}

