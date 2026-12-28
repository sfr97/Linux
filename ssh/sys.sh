# 用途：系统操作菜单：主机名 / 时区 / 内核 / 系统信息等
# -*- sys 模块：由 Linux.sh 拆分而来，被主脚本 source，勿单独执行 -*-

# ===== 可改配置 =====
# 第 20 项「输入公钥链接」的默认值：填了之后那一问直接回车就用它，留空则每次手输。
#   1) GitHub 用户名     SSH_PUBKEY_URL="sfr97"
#      → https://raw.githubusercontent.com/sfr97/Linux/main/ssh/authorized_keys
#   2) 用户名/仓库       SSH_PUBKEY_URL="sfr97/Linux"
#   3) raw 直链          SSH_PUBKEY_URL="https://raw.githubusercontent.com/用户名/仓库/main/ssh/authorized_keys"
#   4) blob 网页链接     GitHub / Gitee / CNB 均可，自动转 raw
SSH_PUBKEY_URL=""

system_menu() {
    clear
    echo "=== 小宋系统操作菜单 ==="
    echo "1. 一键重启服务器"
    echo "2. 一键修改密码"
    echo "3. 一键同步上海时间"
    echo "4. 一键修改SSH端口"
    echo "5. 一键修改DNS"
    echo "6. 一键开启/关闭SSH登录"
    echo "7. 一键更新系统最新版系统"
    echo "8. 一键更换中科大源"
    echo "9. 一键更换腾讯源"
    echo "10. 一键更换南京源"
    echo "11. 一键创建子用户或管理员"
    echo "12. 一键查看当前与连接的IP"
    echo "13. 一键修改服务器主机名"
    echo "14. 一键安装系统依赖"
    echo "15. 一键查看SSH登录成功的IP地址"
    echo "16. 新的ssh登陆页面"
    echo "17. 系统清理"
    echo "18. 查看ipv4在线主机数量"
    echo "19. 查看ipv6(64段)在线主机数量"
    echo "20. 一键替换SSH公/私密钥"
    echo "21. 一键添加SSH公钥（追加）"
    echo "22. 一键删除SSH公/私密钥"
    echo "23. 密码登录开关（应急用）"
    echo "24. 一键连接另一台服务器（免密）"
    echo "q. 返回上级菜单"
}

restart_server() { reboot; }

change_password() { passwd; }

sync_shanghai_time() {
    timedatectl set-timezone Asia/Shanghai
    echo "时间已同步"
    read -p "按回车返回"
}

change_ssh_port() {
    current_port=$(grep -E '^#?Port' /etc/ssh/sshd_config | grep -v '#' | awk '{print $2}' 2>/dev/null)
    [ -z "$current_port" ] && current_port="22"
    echo -e "当前SSH端口：${GREEN}$current_port${NC}"
    read -p "请输入新的SSH端口（回车不修改）: " port
    if [ -z "$port" ]; then echo -e "${YELLOW}已取消修改，返回菜单${NC}"; sleep 1; return; fi
    sed -i "s/^#Port 22/Port $port/" /etc/ssh/sshd_config
    sed -i "s/^Port .*/Port $port/" /etc/ssh/sshd_config
    # 用 Include 引入的 drop-in 也可能覆盖 Port，检查实际监听值
    if ! systemctl restart "$SSH_SERVICE" 2>/dev/null; then
        echo -e "${RED}重启 $SSH_SERVICE 失败，请检查 /etc/ssh/sshd_config 语法（sshd -t）${NC}"
        read -p "按回车返回"
        return
    fi
    echo -e "${GREEN}SSH端口已修改为：$port${NC}"
    read -p "按回车返回"
}

set_dns() {
    # 校验root权限
    if [ "$(id -u)" -ne 0 ]; then
        echo -e "${RED}必须使用 root / sudo 执行此功能${NC}"
        sleep 2
        return 1
    fi

    # 获取出口网卡（仅用于信息显示，不用于接口操作）
    NIC=$(ip route get 8.8.8.8 2>/dev/null | awk '/dev/ {print $5;exit}')
    if [[ -z "$NIC" ]]; then
        echo -e "${RED}自动识别网卡失败，请手动检查网络连通性${NC}"
        sleep 2
        return 1
    fi

    while true; do
        clear
        echo -e "\n${CYAN}=========================${NC}"
        echo -e "${GREEN}当前系统生效DNS${NC}"
        echo -e "${CYAN}=========================${NC}"
        # 优先通过 systemd-resolved 获取
        if command -v resolvectl &>/dev/null; then
            resolvectl status | grep -E 'DNS Servers|Current DNS Server' | sed 's/^/  /'
        else
            grep ^nameserver /etc/resolv.conf 2>/dev/null || echo -e "${RED}未读取到DNS服务器${NC}"
        fi
        echo -e "\n"

        echo -e "${GREEN}==== DNS切换菜单 ====${NC}"
        echo "1) 国内优化DNS(阿里+腾讯)"
        echo "   223.5.5.5 , 119.29.29.29"
        echo
        echo "2) 腾讯云公共DNS"
        echo "   183.60.83.19 , 183.60.82.98"
        echo
        echo "3) 海外纯净DNS(Cloudflare+Google)"
        echo "   1.1.1.1 , 8.8.8.8"
        echo
        echo -e "${CYAN}q) 返回上级菜单${NC}"
        echo -n "请输入选择 [1/2/3/q]："
        read -r dns_choice

        if [[ "$dns_choice" == "q" ]]; then
            break
        fi

        # 定义DNS（数组和字符串）
        case "$dns_choice" in
            1)
                dns_arr=("223.5.5.5" "119.29.29.29")
                dns_str="223.5.5.5 119.29.29.29"
                dns_comma="223.5.5.5,119.29.29.29"
                echo -e "\n${GREEN}已选中：国内阿里+腾讯DNS${NC}"
                ;;
            2)
                dns_arr=("183.60.83.19" "183.60.82.98")
                dns_str="183.60.83.19 183.60.82.98"
                dns_comma="183.60.83.19,183.60.82.98"
                echo -e "\n${GREEN}已选中：腾讯云公共DNS${NC}"
                ;;
            3)
                dns_arr=("1.1.1.1" "8.8.8.8")
                dns_str="1.1.1.1 8.8.8.8"
                dns_comma="1.1.1.1,8.8.8.8"
                echo -e "\n${GREEN}已选中：Cloudflare+Google DNS${NC}"
                ;;
            *)
                echo -e "\n${RED}输入错误，请重新选择！${NC}"
                sleep 1
                continue
                ;;
        esac

        # ---------- 配置 DNS（安全模式，不操作网络接口） ----------
        success=0

        # 1) 优先使用 systemd-resolved（Debian/Ubuntu 默认，最安全）
        if command -v resolvectl &>/dev/null; then
            echo -e "${CYAN}使用 systemd-resolved 配置 DNS${NC}"
            # 为当前网卡设置 DNS（不会影响网络连接）
            resolvectl dns "$NIC" "${dns_arr[@]}" 2>/dev/null || resolvectl dns "${dns_arr[@]}" 2>/dev/null
            # 禁止 DHCP 覆盖 DNS（可选）
            resolvectl domain "$NIC" "~." 2>/dev/null
            # 持久化到 /etc/systemd/resolved.conf（重启后保留）
            sed -i 's/^#\?DNS=.*/DNS='"$dns_str"'/' /etc/systemd/resolved.conf
            sed -i 's/^#\?FallbackDNS=.*/FallbackDNS=1.1.1.1/' /etc/systemd/resolved.conf
            # 重启 resolved 服务（安全，只影响 DNS，不影响网络接口）
            systemctl restart systemd-resolved
            success=1
        fi

        # 2) NetworkManager（如果 resolved 不可用，且存在 nmcli）
        if [ $success -eq 0 ] && command -v nmcli &>/dev/null; then
            echo -e "${CYAN}使用 NetworkManager 配置 DNS（仅修改配置，不重启连接）${NC}"
            conn=$(nmcli -t -f DEVICE,TYPE,CONNECTION device status | grep -E "^$NIC:" | cut -d: -f3)
            if [ -z "$conn" ]; then
                conn=$(nmcli -t -f NAME,DEVICE connection show --active | head -n1 | cut -d: -f1)
            fi
            if [ -n "$conn" ]; then
                nmcli con mod "$conn" ipv4.dns "${dns_arr[*]}"
                nmcli con mod "$conn" ipv4.ignore-auto-dns yes
                # 重新加载配置，不执行 down/up，避免断网
                nmcli con reload "$conn"
                echo -e "${YELLOW}NetworkManager 配置已修改，需要手动重启网络连接或重启系统生效${NC}"
                success=1
            else
                echo -e "${YELLOW}未找到活动连接，跳过 NetworkManager 配置${NC}"
            fi
        fi

        # 3) 传统 ifupdown（仅修改 /etc/network/interfaces，不执行 ifdown/ifup）
        if [ $success -eq 0 ] && [ -f /etc/network/interfaces ] && grep -q "^iface $NIC" /etc/network/interfaces; then
            echo -e "${CYAN}使用 ifupdown，修改 /etc/network/interfaces（需手动重启网络）${NC}"
            cp /etc/network/interfaces /etc/network/interfaces.bak
            awk -v nic="$NIC" -v dns="$dns_str" '
                BEGIN { in_block=0; added=0; print; next }
                /^iface '"$NIC"' / { in_block=1; print; next }
                in_block && /^[[:space:]]*dns-nameservers/ {
                    print "    dns-nameservers " dns;
                    added=1;
                    next
                }
                in_block && /^[[:space:]]*[^[:space:]#]/ && !/^[[:space:]]*dns-nameservers/ && added==0 {
                    print "    dns-nameservers " dns;
                    added=1;
                }
                { print }
                END { if (in_block && added==0) print "    dns-nameservers " dns }
            ' /etc/network/interfaces.bak > /etc/network/interfaces
            echo -e "${YELLOW}配置已写入 /etc/network/interfaces，请手动执行 'systemctl restart networking' 或重启系统生效${NC}"
            success=1
        fi

        # 4) 兜底：直接修改 /etc/resolv.conf（不锁定）
        if [ $success -eq 0 ]; then
            echo -e "${YELLOW}未检测到常见 DNS 管理工具，直接写入 /etc/resolv.conf${NC}"
            chattr -i /etc/resolv.conf 2>/dev/null
            rm -f /etc/resolv.conf
            {
                echo "# Generated by set_dns() - $(date)"
                echo "nameserver ${dns_arr[0]}"
                echo "nameserver ${dns_arr[1]}"
            } > /etc/resolv.conf
            echo -e "${RED}警告：重启后可能被覆盖，建议安装 systemd-resolved 或使用其他工具持久化${NC}"
            success=1
        fi

        # 屏蔽 cloud-init（可选）
        if [ -d /etc/cloud ]; then
            mkdir -p /etc/cloud/cloud.cfg.d/
            echo -e "network:\n  config: disabled" > /etc/cloud/cloud.cfg.d/99-disable-network-reset.cfg
        fi

        # 显示结果
        if [ $success -eq 1 ]; then
            echo -e "\n${GREEN}✅ DNS 配置已完成${NC}"
            echo -e "${CYAN}当前生效 DNS：${NC}"
            if command -v resolvectl &>/dev/null; then
                resolvectl status | grep -E 'DNS Servers|Current DNS Server'
            else
                cat /etc/resolv.conf
            fi
            echo -e "\n${CYAN}提示：若网络正常，无需重启；若发现解析失效，可重启 systemd-resolved 或网络服务。${NC}"
        else
            echo -e "\n${RED}❌ 配置失败，请检查网络环境${NC}"
        fi
        sleep 4
    done
}

toggle_ssh() {
    if systemctl is-active --quiet "$SSH_SERVICE"; then
        systemctl stop "$SSH_SERVICE" && systemctl disable "$SSH_SERVICE"
        echo "SSH 已禁用"
    else
        systemctl enable "$SSH_SERVICE" && systemctl start "$SSH_SERVICE"
        echo "SSH 已启用"
    fi
    read -p "按回车返回"
}

update_system() {
    if [ -f /etc/redhat-release ]; then
        yum update -y
    elif [ -f /etc/lsb-release ] || [ -f /etc/debian_version ]; then
        # 非交互，避免 sshd_config/grub 等配置更新弹窗导致脚本看似卡死
        DEBIAN_FRONTEND=noninteractive apt update && DEBIAN_FRONTEND=noninteractive apt upgrade -y
    fi
    read -p "按回车返回"
}

switch_apt_mirror() {
    local mirror=$1
    local f changed=0

    # 旧格式：sources.list 和 sources.list.d/*.list
    for f in /etc/apt/sources.list /etc/apt/sources.list.d/*.list; do
        [ -f "$f" ] || continue
        if grep -Eq 'deb.debian.org|security.debian.org|archive.ubuntu.com|security.ubuntu.com|ports.ubuntu.com' "$f"; then
            sed -i \
                -e "s|deb.debian.org|${mirror}|g" \
                -e "s|security.debian.org|${mirror}|g" \
                -e "s|archive.ubuntu.com|${mirror}|g" \
                -e "s|security.ubuntu.com|${mirror}|g" \
                -e "s|ports.ubuntu.com|${mirror}|g" \
                "$f"
            changed=1
        fi
    done

    # 新格式 deb822：debian.sources / ubuntu.sources 等，域名出现在 URIs: 字段
    for f in /etc/apt/sources.list.d/*.sources; do
        [ -f "$f" ] || continue
        if grep -Eq 'deb.debian.org|security.debian.org|archive.ubuntu.com|security.ubuntu.com|ports.ubuntu.com' "$f"; then
            sed -i \
                -e "s|deb.debian.org|${mirror}|g" \
                -e "s|security.debian.org|${mirror}|g" \
                -e "s|archive.ubuntu.com|${mirror}|g" \
                -e "s|security.ubuntu.com|${mirror}|g" \
                -e "s|ports.ubuntu.com|${mirror}|g" \
                "$f"
            changed=1
        fi
    done

    if [ "$changed" -eq 0 ]; then
        echo -e "${RED}未在 apt 源配置中找到可替换的官方域名，请手动检查 /etc/apt/sources.list.d/${NC}"
        read -p "按回车返回"
        return 1
    fi

    apt update
    return 0
}

change_to_ustc() {
    if [ -f /etc/redhat-release ]; then
        cp /etc/yum.repos.d/CentOS-Base.repo /etc/yum.repos.d/CentOS-Base.repo.bak
        curl -s -o /etc/yum.repos.d/CentOS-Base.repo https://mirrors.ustc.edu.cn/repo/Centos-7.repo
        yum clean all && yum makecache
    elif [ -f /etc/debian_version ] || grep -qi 'ubuntu' /etc/os-release 2>/dev/null; then
        switch_apt_mirror mirrors.ustc.edu.cn && echo "已切换为中科大源并完成 apt update"
    fi
    read -p "按回车返回"
}

change_to_tencent() {
    if [ -f /etc/redhat-release ]; then
        cp /etc/yum.repos.d/CentOS-Base.repo /etc/yum.repos.d/CentOS-Base.repo.bak
        curl -s -o /etc/yum.repos.d/CentOS-Base.repo https://mirrors.cloud.tencent.com/repo/Centos-7.repo
        yum clean all && yum makecache
    elif [ -f /etc/debian_version ] || grep -qi 'ubuntu' /etc/os-release 2>/dev/null; then
        switch_apt_mirror mirrors.cloud.tencent.com && echo "已切换为腾讯云源并完成 apt update"
    fi
    read -p "按回车返回"
}

change_to_nju() {
    if [ -f /etc/redhat-release ]; then
        cp /etc/yum.repos.d/CentOS-Base.repo /etc/yum.repos.d/CentOS-Base.repo.bak
        curl -s -o /etc/yum.repos.d/CentOS-Base.repo https://mirrors.nju.edu.cn/repo/Centos-7.repo
        yum clean all && yum makecache
    elif [ -f /etc/debian_version ] || grep -qi 'ubuntu' /etc/os-release 2>/dev/null; then
        switch_apt_mirror mirrors.nju.edu.cn && echo "已切换为南京大学源并完成 apt update"
    fi
    read -p "按回车返回"
}

create_user() {
    read -p "请输入用户名: " username
    useradd -m $username
    passwd $username
    read -p "设为管理员? (y/n): " su
    # Debian/Ubuntu 没有 wheel 组，只有 sudo；不能用 && 串接，否则 wheel 失败会跳过 sudo
    if [ "$su" = "y" ]; then
        if getent group sudo >/dev/null 2>&1; then
            usermod -aG sudo "$username"
        elif getent group wheel >/dev/null 2>&1; then
            usermod -aG wheel "$username"
        else
            echo -e "${RED}未找到 sudo/wheel 组，未能授予管理员权限${NC}"
        fi
    fi
    read -p "按回车返回"
}

show_connected_ips_count() {
    install_netstat
    netstat -tn | awk '{print $5}' | grep -v 'Address' | cut -d: -f1 | sort | uniq -c | sort -nr
    read -p "按回车返回"
}

change_hostname() {
    read -p "请输入新的主机名：" new_hostname
    [ -n "$new_hostname" ] && sudo hostnamectl set-hostname "$new_hostname" && echo "主机名已修改"
    read -p "按回车返回"
}

install_full_deps() {
    clear
    echo -e "${GREEN}=== 安装系统必备依赖 ===${NC}"
    echo -e "${YELLOW}系统：Debian / Ubuntu / CentOS 自动适配${NC}"
    echo "============================================="

    if [ -f /etc/redhat-release ]; then
        yum install -y \
        curl wget git unzip zip tar bzip2 xz zstd \
        util-linux coreutils grep sed gawk make cmake gcc gcc-c++ \
        perl python3 python3-pip net-tools iproute2 bridge-utils \
        bind-utils bc jq openssl ca-certificates nmap socat \
        sudo fping

    elif [ -f /etc/lsb-release ] || [ -f /etc/debian_version ]; then
        apt update -y
        echo ""
        echo -e "${CYAN}正在安装依赖包...${NC}"
        echo ""
        apt install -y \
        curl wget git unzip zip tar bzip2 xz-utils zstd \
        util-linux coreutils grep sed gawk make cmake g++ \
        perl python3 python3-pip net-tools iproute2 bridge-utils \
        bind9-dnsutils bc jq openssl ca-certificates nmap socat \
        sudo fping

        echo ""
        echo -e "${YELLOW}提示：系统检查到有可更新的软件包${NC}"
        echo -e "${YELLOW}如需更新，请执行菜单中的【系统更新】功能${NC}"
    else
        echo -e "${RED}不支持当前系统${NC}"
    fi

    echo ""
    echo -e "${GREEN}✅ 依赖安装完成！${NC}"
    read -p "按回车键返回..."
}

show_login_ips() {
    echo "=== 登录成功IP ==="
    
    # 新版 Debian/Ubuntu 使用 journalctl 读取SSH登录日志（通用方案）
    if command -v journalctl &> /dev/null; then
        # 提取 SSH 成功登录的 IP（无视大小写、兼容所有系统）
        journalctl -u ssh.service --no-pager | grep -i 'accepted' | grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' | sort -u
    else
        echo "不支持当前系统日志"
    fi
    
    read -p "按回车返回"
}

linux_clean() {
    echo -e "${CYAN}正在系统清理...${NC}"
    
    # 初始化计数器
    local total_files=0
    local total_size=0
    local has_clean=0
    
    # 检查是否为root
    if [[ $EUID -ne 0 ]]; then
        echo -e "${YELLOW}警告：建议以root权限运行以获得完整清理效果${NC}"
    fi
    
    # ==========================================
    # DNF (Fedora, RHEL 8+)
    # ==========================================
    if command -v dnf &>/dev/null; then
        echo "重建RPM数据库..."
        rpm --rebuilddb 2>/dev/null || true
        
        echo "删除未使用的依赖..."
        dnf autoremove -y 2>/dev/null || true
        
        echo "清理缓存..."
        dnf clean all 2>/dev/null || true
        
        echo "更新缓存..."
        dnf makecache 2>/dev/null || true
        
        # 清理journal日志（静默模式）
        if command -v journalctl &>/dev/null; then
            local before_size=$(du -sb /var/log/journal 2>/dev/null | cut -f1 2>/dev/null)
            journalctl --rotate 2>/dev/null || true
            journalctl --vacuum-time=7d 2>/dev/null || true
            journalctl --vacuum-size=500M 2>/dev/null || true
            local after_size=$(du -sb /var/log/journal 2>/dev/null | cut -f1 2>/dev/null)
            if [[ -n "$before_size" && -n "$after_size" ]]; then
                local freed=$((before_size - after_size))
                if [[ $freed -gt 0 ]]; then
                    total_size=$((total_size + freed))
                    has_clean=1
                    echo -e "${GREEN}  ✓ journal日志释放: $(numfmt --to=iec $freed 2>/dev/null || echo "${freed}B")${NC}"
                fi
            fi
        fi
        
        # 清理旧日志文件
        if [ -d "/var/log" ]; then
            local before_files=$(find /var/log -name "*.log" -o -name "*.log.*" -o -name "*.gz" 2>/dev/null | wc -l)
            local before_size=$(du -sb /var/log 2>/dev/null | cut -f1)
            
            find /var/log -name "*.log" -type f -mtime +30 -delete 2>/dev/null
            find /var/log -name "*.log.*" -type f -mtime +30 -delete 2>/dev/null
            find /var/log -name "*.gz" -type f -mtime +30 -delete 2>/dev/null
            
            local after_files=$(find /var/log -name "*.log" -o -name "*.log.*" -o -name "*.gz" 2>/dev/null | wc -l)
            local after_size=$(du -sb /var/log 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 删除旧日志文件: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 清理临时文件
        if [ -d "/tmp" ]; then
            local before_files=$(find /tmp -type f 2>/dev/null | wc -l)
            local before_size=$(du -sb /tmp 2>/dev/null | cut -f1)
            
            find /tmp -type f -atime +1 -delete 2>/dev/null
            
            local after_files=$(find /tmp -type f 2>/dev/null | wc -l)
            local after_size=$(du -sb /tmp 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 清理临时文件: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 显示汇总
        echo -e "${GREEN}========================================${NC}"
        if [[ $has_clean -eq 1 ]]; then
            echo -e "${GREEN}清理完成！${NC}"
            echo -e "${GREEN}总计删除文件: $total_files 个${NC}"
            echo -e "${GREEN}总计释放空间: $(numfmt --to=iec $total_size 2>/dev/null || echo "${total_size}B")${NC}"
        else
            echo -e "${YELLOW}没有需要清理的文件，系统已经很干净了！${NC}"
        fi
        echo -e "${GREEN}========================================${NC}"
        echo
        read -p "按任意键继续..." -n 1 -s
        echo
        return 0
    fi
    
    # ==========================================
    # YUM (CentOS 7, RHEL 7)
    # ==========================================
    if command -v yum &>/dev/null; then
        echo "重建RPM数据库..."
        rpm --rebuilddb 2>/dev/null || true
        
        echo "删除未使用的依赖..."
        yum autoremove -y 2>/dev/null || true
        
        echo "清理缓存..."
        yum clean all 2>/dev/null || true
        
        echo "更新缓存..."
        yum makecache 2>/dev/null || true
        
        # 清理journal日志（静默模式）
        if command -v journalctl &>/dev/null; then
            local before_size=$(du -sb /var/log/journal 2>/dev/null | cut -f1 2>/dev/null)
            journalctl --rotate 2>/dev/null || true
            journalctl --vacuum-time=7d 2>/dev/null || true
            journalctl --vacuum-size=500M 2>/dev/null || true
            local after_size=$(du -sb /var/log/journal 2>/dev/null | cut -f1 2>/dev/null)
            if [[ -n "$before_size" && -n "$after_size" ]]; then
                local freed=$((before_size - after_size))
                if [[ $freed -gt 0 ]]; then
                    total_size=$((total_size + freed))
                    has_clean=1
                    echo -e "${GREEN}  ✓ journal日志释放: $(numfmt --to=iec $freed 2>/dev/null || echo "${freed}B")${NC}"
                fi
            fi
        fi
        
        # 清理旧日志文件
        if [ -d "/var/log" ]; then
            local before_files=$(find /var/log -name "*.log" -o -name "*.log.*" -o -name "*.gz" 2>/dev/null | wc -l)
            local before_size=$(du -sb /var/log 2>/dev/null | cut -f1)
            
            find /var/log -name "*.log" -type f -mtime +30 -delete 2>/dev/null
            find /var/log -name "*.log.*" -type f -mtime +30 -delete 2>/dev/null
            find /var/log -name "*.gz" -type f -mtime +30 -delete 2>/dev/null
            
            local after_files=$(find /var/log -name "*.log" -o -name "*.log.*" -o -name "*.gz" 2>/dev/null | wc -l)
            local after_size=$(du -sb /var/log 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 删除旧日志文件: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 清理临时文件
        if [ -d "/tmp" ]; then
            local before_files=$(find /tmp -type f 2>/dev/null | wc -l)
            local before_size=$(du -sb /tmp 2>/dev/null | cut -f1)
            
            find /tmp -type f -atime +1 -delete 2>/dev/null
            
            local after_files=$(find /tmp -type f 2>/dev/null | wc -l)
            local after_size=$(du -sb /tmp 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 清理临时文件: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 显示汇总
        echo -e "${GREEN}========================================${NC}"
        if [[ $has_clean -eq 1 ]]; then
            echo -e "${GREEN}清理完成！${NC}"
            echo -e "${GREEN}总计删除文件: $total_files 个${NC}"
            echo -e "${GREEN}总计释放空间: $(numfmt --to=iec $total_size 2>/dev/null || echo "${total_size}B")${NC}"
        else
            echo -e "${YELLOW}没有需要清理的文件，系统已经很干净了！${NC}"
        fi
        echo -e "${GREEN}========================================${NC}"
        echo
        read -p "按任意键继续..." -n 1 -s
        echo
        return 0
    fi
    
    # ==========================================
    # APT (Debian, Ubuntu)
    # ==========================================
    if command -v apt &>/dev/null; then
        # 修复dpkg
        if command -v dpkg &>/dev/null; then
            dpkg --configure -a 2>/dev/null || true
        fi
        apt --fix-broken install -y 2>/dev/null || true
        
        echo "删除未使用的依赖..."
        # 静默执行 autoremove，并捕获输出用于统计
        apt autoremove --purge -y 2>&1 | grep -E "Removing|Freed space" || true
        
        echo "清理缓存..."
        apt clean -y 2>/dev/null || true
        apt autoclean -y 2>/dev/null || true
        
        # 清理journal日志（静默模式）
        if command -v journalctl &>/dev/null; then
            local before_size=$(du -sb /var/log/journal 2>/dev/null | cut -f1 2>/dev/null)
            journalctl --rotate 2>/dev/null || true
            journalctl --vacuum-time=7d 2>/dev/null || true
            journalctl --vacuum-size=500M 2>/dev/null || true
            local after_size=$(du -sb /var/log/journal 2>/dev/null | cut -f1 2>/dev/null)
            if [[ -n "$before_size" && -n "$after_size" ]]; then
                local freed=$((before_size - after_size))
                if [[ $freed -gt 0 ]]; then
                    total_size=$((total_size + freed))
                    has_clean=1
                    echo -e "${GREEN}  ✓ journal日志释放: $(numfmt --to=iec $freed 2>/dev/null || echo "${freed}B")${NC}"
                fi
            fi
        fi
        
        # 清理旧日志文件
        if [ -d "/var/log" ]; then
            local before_files=$(find /var/log -name "*.log" -o -name "*.log.*" -o -name "*.gz" 2>/dev/null | wc -l)
            local before_size=$(du -sb /var/log 2>/dev/null | cut -f1)
            
            find /var/log -name "*.log" -type f -mtime +30 -delete 2>/dev/null
            find /var/log -name "*.log.*" -type f -mtime +30 -delete 2>/dev/null
            find /var/log -name "*.gz" -type f -mtime +30 -delete 2>/dev/null
            
            local after_files=$(find /var/log -name "*.log" -o -name "*.log.*" -o -name "*.gz" 2>/dev/null | wc -l)
            local after_size=$(du -sb /var/log 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 删除旧日志文件: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 清理临时文件
        if [ -d "/tmp" ]; then
            local before_files=$(find /tmp -type f 2>/dev/null | wc -l)
            local before_size=$(du -sb /tmp 2>/dev/null | cut -f1)
            
            find /tmp -type f -atime +1 -delete 2>/dev/null
            
            local after_files=$(find /tmp -type f 2>/dev/null | wc -l)
            local after_size=$(du -sb /tmp 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 清理临时文件: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 显示汇总
        echo -e "${GREEN}========================================${NC}"
        if [[ $has_clean -eq 1 ]]; then
            echo -e "${GREEN}清理完成！${NC}"
            echo -e "${GREEN}总计删除文件: $total_files 个${NC}"
            echo -e "${GREEN}总计释放空间: $(numfmt --to=iec $total_size 2>/dev/null || echo "${total_size}B")${NC}"
        else
            echo -e "${YELLOW}没有需要清理的文件，系统已经很干净了！${NC}"
        fi
        echo -e "${GREEN}========================================${NC}"
        echo
        read -p "按任意键继续..." -n 1 -s
        echo
        return 0
    fi
    
    # ==========================================
    # PACMAN (Arch Linux)
    # ==========================================
    if command -v pacman &>/dev/null; then
        # 清理孤立包
        local orphans=$(pacman -Qdtq 2>/dev/null)
        if [[ -n "$orphans" ]]; then
            local orphan_count=$(echo "$orphans" | wc -l)
            echo "删除 $orphan_count 个孤立包..."
            echo "$orphans" | xargs pacman -Rns --noconfirm 2>/dev/null || true
            total_files=$((total_files + orphan_count))
            has_clean=1
        else
            echo "没有孤立包需要删除"
        fi
        
        echo "清理缓存..."
        pacman -Scc --noconfirm 2>/dev/null || true
        
        # 清理journal日志（静默模式）
        if command -v journalctl &>/dev/null; then
            local before_size=$(du -sb /var/log/journal 2>/dev/null | cut -f1 2>/dev/null)
            journalctl --rotate 2>/dev/null || true
            journalctl --vacuum-time=7d 2>/dev/null || true
            journalctl --vacuum-size=500M 2>/dev/null || true
            local after_size=$(du -sb /var/log/journal 2>/dev/null | cut -f1 2>/dev/null)
            if [[ -n "$before_size" && -n "$after_size" ]]; then
                local freed=$((before_size - after_size))
                if [[ $freed -gt 0 ]]; then
                    total_size=$((total_size + freed))
                    has_clean=1
                    echo -e "${GREEN}  ✓ journal日志释放: $(numfmt --to=iec $freed 2>/dev/null || echo "${freed}B")${NC}"
                fi
            fi
        fi
        
        # 清理旧日志文件
        if [ -d "/var/log" ]; then
            local before_files=$(find /var/log -name "*.log" -o -name "*.log.*" 2>/dev/null | wc -l)
            local before_size=$(du -sb /var/log 2>/dev/null | cut -f1)
            
            find /var/log -name "*.log" -type f -mtime +30 -delete 2>/dev/null
            find /var/log -name "*.log.*" -type f -mtime +30 -delete 2>/dev/null
            
            local after_files=$(find /var/log -name "*.log" -o -name "*.log.*" 2>/dev/null | wc -l)
            local after_size=$(du -sb /var/log 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 删除旧日志文件: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 清理临时文件
        if [ -d "/tmp" ]; then
            local before_files=$(find /tmp -type f 2>/dev/null | wc -l)
            local before_size=$(du -sb /tmp 2>/dev/null | cut -f1)
            
            find /tmp -type f -atime +1 -delete 2>/dev/null
            
            local after_files=$(find /tmp -type f 2>/dev/null | wc -l)
            local after_size=$(du -sb /tmp 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 清理临时文件: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 显示汇总
        echo -e "${GREEN}========================================${NC}"
        if [[ $has_clean -eq 1 ]]; then
            echo -e "${GREEN}清理完成！${NC}"
            echo -e "${GREEN}总计删除文件: $total_files 个${NC}"
            echo -e "${GREEN}总计释放空间: $(numfmt --to=iec $total_size 2>/dev/null || echo "${total_size}B")${NC}"
        else
            echo -e "${YELLOW}没有需要清理的文件，系统已经很干净了！${NC}"
        fi
        echo -e "${GREEN}========================================${NC}"
        echo
        read -p "按任意键继续..." -n 1 -s
        echo
        return 0
    fi
    
    # ==========================================
    # ZYPPER (openSUSE)
    # ==========================================
    if command -v zypper &>/dev/null; then
        echo "清理缓存..."
        zypper clean --all 2>/dev/null || true
        
        echo "刷新仓库..."
        zypper refresh 2>/dev/null || true
        
        # 清理journal日志（静默模式）
        if command -v journalctl &>/dev/null; then
            local before_size=$(du -sb /var/log/journal 2>/dev/null | cut -f1 2>/dev/null)
            journalctl --rotate 2>/dev/null || true
            journalctl --vacuum-time=7d 2>/dev/null || true
            journalctl --vacuum-size=500M 2>/dev/null || true
            local after_size=$(du -sb /var/log/journal 2>/dev/null | cut -f1 2>/dev/null)
            if [[ -n "$before_size" && -n "$after_size" ]]; then
                local freed=$((before_size - after_size))
                if [[ $freed -gt 0 ]]; then
                    total_size=$((total_size + freed))
                    has_clean=1
                    echo -e "${GREEN}  ✓ journal日志释放: $(numfmt --to=iec $freed 2>/dev/null || echo "${freed}B")${NC}"
                fi
            fi
        fi
        
        # 清理旧日志文件
        if [ -d "/var/log" ]; then
            local before_files=$(find /var/log -name "*.log" -o -name "*.log.*" 2>/dev/null | wc -l)
            local before_size=$(du -sb /var/log 2>/dev/null | cut -f1)
            
            find /var/log -name "*.log" -type f -mtime +30 -delete 2>/dev/null
            find /var/log -name "*.log.*" -type f -mtime +30 -delete 2>/dev/null
            
            local after_files=$(find /var/log -name "*.log" -o -name "*.log.*" 2>/dev/null | wc -l)
            local after_size=$(du -sb /var/log 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 删除旧日志文件: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 清理临时文件
        if [ -d "/tmp" ]; then
            local before_files=$(find /tmp -type f 2>/dev/null | wc -l)
            local before_size=$(du -sb /tmp 2>/dev/null | cut -f1)
            
            find /tmp -type f -atime +1 -delete 2>/dev/null
            
            local after_files=$(find /tmp -type f 2>/dev/null | wc -l)
            local after_size=$(du -sb /tmp 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 清理临时文件: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 显示汇总
        echo -e "${GREEN}========================================${NC}"
        if [[ $has_clean -eq 1 ]]; then
            echo -e "${GREEN}清理完成！${NC}"
            echo -e "${GREEN}总计删除文件: $total_files 个${NC}"
            echo -e "${GREEN}总计释放空间: $(numfmt --to=iec $total_size 2>/dev/null || echo "${total_size}B")${NC}"
        else
            echo -e "${YELLOW}没有需要清理的文件，系统已经很干净了！${NC}"
        fi
        echo -e "${GREEN}========================================${NC}"
        echo
        read -p "按任意键继续..." -n 1 -s
        echo
        return 0
    fi
    
    # ==========================================
    # APK (Alpine Linux)
    # ==========================================
    if command -v apk &>/dev/null; then
        echo "清理包管理器缓存..."
        apk cache clean 2>/dev/null || true
        
        echo "清理APK缓存..."
        if [ -d "/var/cache/apk" ]; then
            local before_files=$(find /var/cache/apk -type f 2>/dev/null | wc -l)
            local before_size=$(du -sb /var/cache/apk 2>/dev/null | cut -f1)
            
            rm -rf /var/cache/apk/* 2>/dev/null
            
            local after_files=$(find /var/cache/apk -type f 2>/dev/null | wc -l)
            local after_size=$(du -sb /var/cache/apk 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 清理APK缓存: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 清理旧日志文件
        if [ -d "/var/log" ]; then
            local before_files=$(find /var/log -name "*.log" -o -name "*.log.*" 2>/dev/null | wc -l)
            local before_size=$(du -sb /var/log 2>/dev/null | cut -f1)
            
            find /var/log -name "*.log" -type f -mtime +30 -delete 2>/dev/null
            find /var/log -name "*.log.*" -type f -mtime +30 -delete 2>/dev/null
            
            local after_files=$(find /var/log -name "*.log" -o -name "*.log.*" 2>/dev/null | wc -l)
            local after_size=$(du -sb /var/log 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 删除旧日志文件: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 清理临时文件
        if [ -d "/tmp" ]; then
            local before_files=$(find /tmp -type f 2>/dev/null | wc -l)
            local before_size=$(du -sb /tmp 2>/dev/null | cut -f1)
            
            find /tmp -type f -atime +1 -delete 2>/dev/null
            
            local after_files=$(find /tmp -type f 2>/dev/null | wc -l)
            local after_size=$(du -sb /tmp 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 清理临时文件: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 显示汇总
        echo -e "${GREEN}========================================${NC}"
        if [[ $has_clean -eq 1 ]]; then
            echo -e "${GREEN}清理完成！${NC}"
            echo -e "${GREEN}总计删除文件: $total_files 个${NC}"
            echo -e "${GREEN}总计释放空间: $(numfmt --to=iec $total_size 2>/dev/null || echo "${total_size}B")${NC}"
        else
            echo -e "${YELLOW}没有需要清理的文件，系统已经很干净了！${NC}"
        fi
        echo -e "${GREEN}========================================${NC}"
        echo
        read -p "按任意键继续..." -n 1 -s
        echo
        return 0
    fi
    
    # ==========================================
    # OPKG (嵌入式系统)
    # ==========================================
    if command -v opkg &>/dev/null; then
        # 清理旧日志文件
        if [ -d "/var/log" ]; then
            local before_files=$(find /var/log -name "*.log" -o -name "*.log.*" 2>/dev/null | wc -l)
            local before_size=$(du -sb /var/log 2>/dev/null | cut -f1)
            
            find /var/log -name "*.log" -type f -mtime +30 -delete 2>/dev/null
            find /var/log -name "*.log.*" -type f -mtime +30 -delete 2>/dev/null
            
            local after_files=$(find /var/log -name "*.log" -o -name "*.log.*" 2>/dev/null | wc -l)
            local after_size=$(du -sb /var/log 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 删除旧日志文件: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 清理临时文件
        if [ -d "/tmp" ]; then
            local before_files=$(find /tmp -type f 2>/dev/null | wc -l)
            local before_size=$(du -sb /tmp 2>/dev/null | cut -f1)
            
            find /tmp -type f -atime +1 -delete 2>/dev/null
            
            local after_files=$(find /tmp -type f 2>/dev/null | wc -l)
            local after_size=$(du -sb /tmp 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 清理临时文件: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 显示汇总
        echo -e "${GREEN}========================================${NC}"
        if [[ $has_clean -eq 1 ]]; then
            echo -e "${GREEN}清理完成！${NC}"
            echo -e "${GREEN}总计删除文件: $total_files 个${NC}"
            echo -e "${GREEN}总计释放空间: $(numfmt --to=iec $total_size 2>/dev/null || echo "${total_size}B")${NC}"
        else
            echo -e "${YELLOW}没有需要清理的文件，系统已经很干净了！${NC}"
        fi
        echo -e "${GREEN}========================================${NC}"
        echo
        read -p "按任意键继续..." -n 1 -s
        echo
        return 0
    fi
    
    # ==========================================
    # PKG (FreeBSD)
    # ==========================================
    if command -v pkg &>/dev/null; then
        echo "清理未使用的依赖..."
        pkg autoremove -y 2>/dev/null || true
        
        echo "清理包管理器缓存..."
        pkg clean -y 2>/dev/null || true
        
        # 清理旧日志文件
        if [ -d "/var/log" ]; then
            local before_files=$(find /var/log -name "*.log" -o -name "*.log.*" 2>/dev/null | wc -l)
            local before_size=$(du -sb /var/log 2>/dev/null | cut -f1)
            
            find /var/log -name "*.log" -type f -mtime +30 -delete 2>/dev/null
            find /var/log -name "*.log.*" -type f -mtime +30 -delete 2>/dev/null
            
            local after_files=$(find /var/log -name "*.log" -o -name "*.log.*" 2>/dev/null | wc -l)
            local after_size=$(du -sb /var/log 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 删除旧日志文件: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 清理临时文件
        if [ -d "/tmp" ]; then
            local before_files=$(find /tmp -type f 2>/dev/null | wc -l)
            local before_size=$(du -sb /tmp 2>/dev/null | cut -f1)
            
            find /tmp -type f -atime +1 -delete 2>/dev/null
            
            local after_files=$(find /tmp -type f 2>/dev/null | wc -l)
            local after_size=$(du -sb /tmp 2>/dev/null | cut -f1)
            
            local deleted_files=$((before_files - after_files))
            local freed_size=$((before_size - after_size))
            
            if [[ $deleted_files -gt 0 ]]; then
                total_files=$((total_files + deleted_files))
                total_size=$((total_size + freed_size))
                has_clean=1
                echo -e "${GREEN}  ✓ 清理临时文件: $deleted_files 个 (释放 $(numfmt --to=iec $freed_size 2>/dev/null || echo "${freed_size}B"))${NC}"
            fi
        fi
        
        # 显示汇总
        echo -e "${GREEN}========================================${NC}"
        if [[ $has_clean -eq 1 ]]; then
            echo -e "${GREEN}清理完成！${NC}"
            echo -e "${GREEN}总计删除文件: $total_files 个${NC}"
            echo -e "${GREEN}总计释放空间: $(numfmt --to=iec $total_size 2>/dev/null || echo "${total_size}B")${NC}"
        else
            echo -e "${YELLOW}没有需要清理的文件，系统已经很干净了！${NC}"
        fi
        echo -e "${GREEN}========================================${NC}"
        echo
        read -p "按任意键继续..." -n 1 -s
        echo
        return 0
    fi
    
    # ==========================================
    # 未知包管理器
    # ==========================================
    echo -e "${RED}错误：未知的包管理器！${NC}"
    echo "支持的包管理器：dnf, yum, apt, apk, pacman, zypper, opkg, pkg"
    echo
    read -p "按任意键继续..." -n 1 -s
    echo
    return 1
}


# 菜单1 主循环
system_run() {
    while true; do
        system_menu
        read -p "请输入选项: " system_choice
        case $system_choice in
        1) restart_server ;;
        2) change_password ;;
        3) sync_shanghai_time ;;
        4) change_ssh_port ;;
        5) set_dns ;;
        6) toggle_ssh ;;
        7) update_system ;;
        8) change_to_ustc ;;
        9) change_to_tencent ;;
        10) change_to_nju ;;
        11) create_user ;;
        12) show_connected_ips_count ;;
        13) change_hostname ;;
        14) install_full_deps ;;
        15) show_login_ips ;;
        16) wget -qO- https://cnb.cool/sfr97/Linux/-/git/raw/main/ssh/install_motd.sh | sed 's/\r$//' | bash; read -p '执行完毕，按回车返回菜单...' ;;
        17) linux_clean ;;
        18) scan_ipv4 ;;
        19) scan_ipv6 ;;
        20) replace_ssh_key ;;
        21) add_ssh_pubkey ;;
        22) delete_ssh_key ;;
        23) toggle_password_login ;;
        24) connect_other_server ;;
        q) break ;;
        *) echo -e "${RED}无效选项${NC}"; sleep 1 ;;
        esac
    done
}

# 菜单1-24 连接另一台服务器：密码装公钥 / 已有私钥 / 默认密钥，进去后 exit 回本机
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
scan_ipv4() {
    pub_ip=$(curl -s -4 icanhazip.com 2>/dev/null)
    a=$(echo $pub_ip|cut -d. -f1)
    b=$(echo $pub_ip|cut -d. -f2)
    c=$(echo $pub_ip|cut -d. -f3)
    tmpall=$(mktemp)
    > $tmpall

    echo "公网IPv4: $pub_ip"
    echo "扫描/24单网段: $a.$b.$c.1 ~ $a.$b.$c.254"
    echo "----------------------------------"

    for i in {1..254};do
      (
        ip="$a.$b.$c.$i"
        tag=""
        timeout 1 bash -c "</dev/tcp/$ip/22" >/dev/null 2>&1 && tag+="22 "
        timeout 1 bash -c "</dev/tcp/$ip/80" >/dev/null 2>&1 && tag+="80 "
        timeout 1 bash -c "</dev/tcp/$ip/3389" >/dev/null 2>&1 && tag+="3389 "
        tag=${tag% }
        [ -n "$tag" ] && echo "$ip|$tag" >>$tmpall
      )&
    done
    wait

    sort -t. -k1,1n -k2,2n -k3,3n -k4,4n $tmpall | while IFS='|' read ip port;do
      case $port in
        *22*80*3389*) echo -e "\033[32m22+80+3389开放:\033[0m$ip" ;;
        *22*80*)      echo -e "\033[32m22+80开放:\033[0m$ip" ;;
        *22*3389*)    echo -e "\033[32m22+3389开放:\033[0m$ip" ;;
        *80*3389*)    echo -e "\033[34m80+3389开放:\033[0m$ip" ;;
        22)           echo -e "\033[32m22开放:\033[0m$ip" ;;
        80)           echo -e "\033[34m80开放:\033[0m$ip" ;;
        3389)         echo -e "\033[31m3389开放:\033[0m$ip" ;;
      esac
    done

    num22=$(grep '|.*22' $tmpall|wc -l)
    num80=$(grep '|.*80' $tmpall|wc -l)
    num3389=$(grep '|.*3389' $tmpall|wc -l)
    all=$(wc -l <$tmpall)

    echo "----------------------------------"
    echo "📊 扫描汇总"
    echo "SSH22开放：$num22 台"
    echo "WEB80开放：$num80 台"
    echo "远程3389开放：$num3389 台"
    echo "合计存活主机：$all 台"
    rm -f $tmpall
    read -p "按回车返回菜单..."
}

# 菜单1-19 扫描 IPv6 /64 段在线主机
scan_ipv6() {
    pub_ip6=$(curl -s -6 icanhazip.com 2>/dev/null)
    if [[ -z "$pub_ip6" ]];then
        echo -e "${RED}❌ 未获取到IPv6地址${NC}"
        read -p "按回车返回菜单..."
        return
    fi
    prefix=$(ip -6 addr show 2>/dev/null | grep "$pub_ip6" | awk '{print $2}' | cut -d/ -f2 | head -n1)
    if [[ ! $prefix =~ ^[0-9]+$ ]];then
        prefix=128
    fi
    net6=$(echo "$pub_ip6" | awk -F: '{OFS=":";print $1,$2,$3,$4}')
    online=0
    offline=0
    echo "公网IPv6: $pub_ip6"
    if [ "$prefix" -eq 128 ];then
        echo "前缀: /128（仅单个IP，仅扫描本机）"
        echo "----------------------------------"
        if ping -6 -c1 -W1 "$pub_ip6" >/dev/null 2>&1;then
            echo -e "${GREEN}✅ 本机在线: $pub_ip6${NC}"
            online=1
        else
            echo -e "${RED}❌ 本机离线: $pub_ip6${NC}"
            offline=1
        fi
    else
        echo "扫描网段: $net6::1 ~ $net6::ff"
        echo "----------------------------------"
        for i in {1..255};do
            ip="$net6::$(printf "%04x" $i)"
            if ping -6 -c1 -W1 "$ip" >/dev/null 2>&1;then
                echo -e "${GREEN}✅ 在线: $ip${NC}"
                ((online++))
            else
                echo -e "${BLUE}❌ 不在线: $ip${NC}"
                ((offline++))
            fi
        done
    fi
    echo "----------------------------------"
    echo -e "${YELLOW}📊 扫描完成：在线 $online 台 | 不在线 $offline 台${NC}"
    read -p "按回车返回菜单..."
}

