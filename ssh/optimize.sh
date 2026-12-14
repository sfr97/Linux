# 用途：服务器压榨菜单：嵌套虚拟化 / 性能调优 / 内核参数
# -*- optimize 模块：由 Linux.sh 拆分而来，被主脚本 source，勿单独执行 -*-

enable_nested_virtualization() {
    # 按 CPU 厂商选 kvm_intel / kvm_amd；Debian 上模块可能未加载，不能依赖 modprobe -r 成功
    local module=kvm_intel
    grep -qw amd /proc/cpuinfo && module=kvm_amd
    if ! grep -qw "$module" /proc/modules; then
        modprobe "$module" 2>/dev/null || { echo -e "${RED}无法加载 $module，请确认 CPU 虚拟化已开启${NC}"; read -p "按回车返回"; return; }
    else
        modprobe -r "$module" 2>/dev/null
    fi
    if modprobe "$module" nested=1 2>/dev/null && grep -q '^Y' "/sys/module/$module/parameters/nested" 2>/dev/null; then
        echo "嵌套虚拟化已开启（$module）"
    else
        echo -e "${RED}嵌套虚拟化开启失败（$module），请检查内核参数${NC}"
    fi
    read -p "按回车返回"
}

set_swap() {
    read -p "SWAP大小(G): " size
    fallocate -l ${size}G /swapfile
    chmod 600 /swapfile
    mkswap /swapfile
    swapon /swapfile
    echo "/swapfile swap swap defaults 0 0" >> /etc/fstab
    echo "SWAP 设置成功"
    read -p "按回车返回"
}

disable_swap() {
    sed -i '/swap/d' /etc/fstab
    swapoff -a
    echo "SWAP 已关闭"
    read -p "按回车返回"
}

toggle_ksm() {
    # Debian 没有 ksm/ksmtuned systemd 单元，KSM 由内核直接提供，写 run 文件即可
    local ksm_run=/sys/kernel/mm/ksm/run
    if [ ! -f "$ksm_run" ]; then
        echo -e "${RED}当前内核不支持 KSM（$ksm_run 不存在）${NC}"
        read -p "按回车返回"
        return
    fi
    if [ "$(cat "$ksm_run")" -eq 0 ]; then
        echo 1 > "$ksm_run"
        echo "KSM 已开启"
    else
        echo 0 > "$ksm_run"
        echo "KSM 已关闭"
    fi
    read -p "按回车返回"
}

disable_selinux() {
    # Debian/Ubuntu 默认用 AppArmor，没有 sestatus/setenforce，不能假设命令存在
    if ! command -v sestatus >/dev/null 2>&1; then
        echo "当前系统未安装 SELinux（sestatus 不存在），无需关闭"
        read -p "按回车返回"
        return
    fi
    sestatus=$(sestatus | awk '{print $3}')
    if [[ $sestatus == "enabled" ]]; then
        setenforce 0
        sed -i 's/SELINUX=enforcing/SELINUX=disabled/' /etc/selinux/config
        echo "SELinux 已禁用"
    else
        echo "SELinux 已禁用"
    fi
    read -p "按回车返回"
}


# 菜单5 服务器压榨主循环
optimize_run() {
    while true; do
        clear
        echo "=== 服务器优化 ==="
        echo "1. 开启嵌套虚拟化"
        echo "2. 设置SWAP"
        echo "3. 关闭SWAP"
        echo "4. 开启/关闭KSM"
        echo "5. 关闭SELinux"
        echo "q. 返回"
        read -p "选择: " oc
        case $oc in
            1) enable_nested_virtualization ;; 2) set_swap ;; 3) disable_swap ;;
            4) toggle_ksm ;; 5) disable_selinux ;; q) break ;;
            *) echo -e "${RED}无效选项${NC}"; sleep 1 ;;
        esac
    done
}

