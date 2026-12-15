#!/bin/bash
# 小宋Linux工具箱 主入口
# 各功能模块位于 ssh/ 目录，由本脚本统一 source

# 模块多源：gitee 主源（更新及时），cnb / gitcode 备用，依次回退
RAW_BASES=(
    "https://gitee.com/fr97/linux/raw/main/ssh"
    "https://cnb.cool/sfr97/Linux/-/git/raw/main/ssh"
    "https://gitcode.com/fr97/Linux/raw/main/ssh"
)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MOD_DIR="${SCRIPT_DIR}/ssh"
_MOD_TMP=""

# 加载模块：本地 ssh/ 目录优先；单管道 curl|bash 时本地没有，依次从多源 raw 拉到临时目录再 source
load_module() {
    local name="$1" base
    if [ -f "${MOD_DIR}/${name}.sh" ]; then
        source "${MOD_DIR}/${name}.sh"
        return 0
    fi
    [ -z "$_MOD_TMP" ] && _MOD_TMP="$(mktemp -d)"
    for base in "${RAW_BASES[@]}"; do
        if curl -fsSL --retry 2 --retry-delay 2 --connect-timeout 8 --max-time 120 \
            "${base}/${name}.sh" -o "${_MOD_TMP}/${name}.sh" 2>/dev/null; then
            source "${_MOD_TMP}/${name}.sh"
            return 0
        fi
    done
    echo "模块下载失败: ${name}（cnb / gitee / gitcode 均不可达）"
    return 1
}

# 公共模块 + 功能模块
load_module common
for m in sys network disk scripts optimize docker mirror panels dd extra; do
    load_module "$m"
done
[ -n "$_MOD_TMP" ] && trap 'rm -rf "$_MOD_TMP"' EXIT

# root 软提示：信息类功能普通用户可用，修改类功能内部会再校验
if [ "$(id -u)" -ne 0 ]; then
    echo -e "${YELLOW}提示：当前非 root，修改类功能（换源/装面板/加固等）可能失败，建议用 root 或 sudo 运行${NC}"
    sleep 2
fi

# 启动横幅
clear
echo -e "${CYAN}==============================================${NC}"
echo -e "${YELLOW}Version:  ${NC}${TOOL_VERSION}"
echo -e "${YELLOW}Author:   ${NC}${AUTHOR}"
echo -e "${YELLOW}Telegram: ${NC}${TELEGRAM}"
echo -e "${CYAN}==============================================${NC}"
echo -e "${GREEN}系统状态:${NC}"
echo -e " - 运行时间: ${uptime_c}"
echo -e " - 系统负载: ${load}"
echo -e " - 当前时间: $(date '+%Y-%m-%d %H:%M:%S')"
echo -e "${CYAN}==============================================${NC}"

show_menu() {
    clear
    local greeting
    greeting=$(get_greeting)
    echo "小宋Linux工具箱菜单"
    echo "官网：https://www.fr97.cn"
    echo "此脚本完全免费使用，纯净无后门"
    echo "服务器IP地址: $server_ip"
    echo "服务器运行时间: ${uptime_c}"
    echo "$greeting"
    echo "1. 系统操作菜单"
    echo "2. 网络操作菜单"
    echo "3. 硬盘大全菜单"
    echo "4. 优秀脚本(广受好评)"
    echo "5. 服务器压榨菜单"
    echo "6. Docker 管理菜单"
    echo "7. Linux系统一键换源"
    echo "8. 1Panel面板安装"
    echo "9. 宝塔面板安装"
    echo "10. acepanel面板安装"
    echo "11. XP(小皮)面板安装"
    echo "12. bin456789系统DD"
    echo "13. 应用商店(1p-apps)"
    echo "14. 工具扩展(报告/加固/测速/定时任务/清理/端口)"
    echo "q. 退出"
}

# 应用商店：浅克隆 appstore 仓到临时目录，提供安装 / 卸载 / 预览
appstore_clone() {
    if ! command -v git >/dev/null 2>&1; then
        echo "未检测到 git，正在安装..."
        apt-get install -y git >/dev/null 2>&1 || yum install -y git >/dev/null 2>&1 || dnf install -y git >/dev/null 2>&1
    fi
    rm -rf /tmp/1p-apps
    if ! git clone --depth 1 https://cnb.cool/sfr97/appstore.git /tmp/1p-apps; then
        echo -e "${RED}❌ 克隆 appstore 失败，请检查网络${NC}"
        return 1
    fi
}

appstore_run() {
    while true; do
        clear
        echo "=== 应用商店 (1p-apps) ==="
        echo "1. 安装应用"
        echo "2. 卸载应用"
        echo "3. 预览卸载（只看会删什么，不实际删除）"
        echo "q. 返回主菜单"
        read -p "请选择: " a_choice
        case $a_choice in
        1)
            if [ ! -d /opt/1panel/resource/apps/local ]; then
                echo -e "${RED}⚠️ 未检测到 1Panel（缺少目录 /opt/1panel/resource/apps/local）。${NC}"
                echo "本应用商店是往 1Panel 本地应用目录装应用的，请先在主菜单第 8 项安装 1Panel，再回来安装。"
            else
                appstore_clone && sudo bash /tmp/1p-apps/install.sh
            fi
            ;;
        2)
            appstore_clone && sudo bash /tmp/1p-apps/uninstall.sh
            ;;
        3)
            appstore_clone && sudo bash /tmp/1p-apps/uninstall.sh --dry-run
            ;;
        q|quit)
            break
            ;;
        *)
            echo -e "${RED}无效指令${NC}"
            sleep 1
            ;;
        esac
        [ "$a_choice" != "q" ] && read -p "按回车继续..." _
    done
}

# ==============================
# 主循环
# ==============================
while true
do
    show_menu
    read -p "请输入选项: " choice
    case $choice in
    1) system_run ;;
    2) network_run ;;
    3) disk_run ;;
    4) scripts_run ;;
    5) optimize_run ;;
    6) docker_menu ;;
    7) mirror_run ;;
    8) 1Panel_install_menu ;;
    9) bt_install_menu ;;
    10) acepanel_menu ;;
    11) xppanel_menu ;;
    12) xitong_menu ;;
    13) appstore_run ;;
    14) extra_run ;;
    q|quit)
        echo -e "${GREEN}已退出${NC}"
        exit 0
        ;;
    *)
        echo -e "${RED}无效指令${NC}"
        sleep 1
        ;;
    esac
done
