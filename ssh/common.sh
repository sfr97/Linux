# 用途：公共模块：颜色 / 环境变量 / 通用辅助函数（包管理、下载重试），被主脚本 source
# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

# 中文 locale：仅在系统确实生成了 zh_CN 时启用，否则退回 C.UTF-8
# 最小安装的 Debian/Ubuntu 通常没有 zh_CN.UTF-8，强设会导致满屏 setlocale 警告
if locale -a 2>/dev/null | grep -qi '^zh_CN'; then
    export LC_ALL=zh_CN.UTF-8
    export LANG=zh_CN.UTF-8
    export LANGUAGE=zh_CN.UTF-8
else
    export LC_ALL=C.UTF-8
    export LANG=C.UTF-8
    unset LANGUAGE
fi

# 最小安装的 Debian/Ubuntu 默认没有 sudo；root 直跑时让 sudo 变成透传，避免 12 处 sudo: command not found
if [ "$(id -u)" -eq 0 ] && ! command -v sudo >/dev/null 2>&1; then
    sudo() { "$@"; }
fi

# SSH 服务名：Debian/Ubuntu 是 ssh.service，RHEL 系是 sshd.service
SSH_SERVICE=ssh
if systemctl list-unit-files 2>/dev/null | grep -q '^sshd\.service'; then
    SSH_SERVICE=sshd
fi

# 版本信息（改名避免被后面 . /etc/os-release 的 VERSION 覆盖）
TOOL_VERSION="1.2"
AUTHOR="fr97（高山流水）"
TELEGRAM="https://www.fr97.cn"

# 获取服务器信息
server_ip=$(hostname -I)
uptime=$(uptime -p)
uptime_c=$(echo $uptime | sed 's/up/已运行/; s/hour/时/; s/minutes/分/; s/days/天/')
load=$(uptime | awk -F'load average:' '{ print $2 }')

# 统一安装软件包：自动识别 apt / yum / dnf / apk / zypper
pkg_install() {
    local pkgs="$*"
    if command -v apt-get >/dev/null 2>&1; then
        DEBIAN_FRONTEND=noninteractive apt-get update -y >/dev/null 2>&1
        DEBIAN_FRONTEND=noninteractive apt-get install -y $pkgs >/dev/null 2>&1
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y $pkgs >/dev/null 2>&1
    elif command -v yum >/dev/null 2>&1; then
        yum install -y $pkgs >/dev/null 2>&1
    elif command -v apk >/dev/null 2>&1; then
        apk add $pkgs >/dev/null 2>&1
    elif command -v zypper >/dev/null 2>&1; then
        zypper install -y $pkgs >/dev/null 2>&1
    else
        echo -e "${RED}未识别的包管理器，请手动安装: $pkgs${NC}"
        return 1
    fi
}

# 带重试的下载：curl --retry，失败返回非零
dl_retry() {
    # 用法: dl_retry <输出文件> <URL>
    local out="$1" url="$2"
    curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 10 --max-time 300 "$url" -o "$out"
}

# root 校验：非 root 且无 sudo 能力时返回 1
require_root() {
    if [ "$(id -u)" -ne 0 ] && ! command -v sudo >/dev/null 2>&1; then
        echo -e "${RED}此功能需要 root 权限，请用 root 或 sudo 运行${NC}"
        return 1
    fi
    return 0
}

get_greeting() {
    local hour=$(date +"%H")
    case $hour in
        1|2|3|4|5|6|7|8|9|10|11) echo "上午好！欢迎使用小宋linux工具箱" ;;
        12|13|14|15|16|17|18) echo "下午好！欢迎使用小宋linux工具箱" ;;
        *) echo "晚上好！欢迎使用小宋linux工具箱" ;;
    esac
}

press_any_key_to_continue() {
    read -p "按回车键继续..."
}

ensure_iptables() {
    if ! command -v iptables >/dev/null 2>&1; then
        echo "未找到 iptables，正在安装..."
        DEBIAN_FRONTEND=noninteractive apt-get update -y >/dev/null 2>&1
        DEBIAN_FRONTEND=noninteractive apt-get install -y iptables
    fi
}

check_ip_forwarding() {
    local enabled
    enabled=$(sysctl -n net.ipv4.ip_forward 2>/dev/null)
    [ "$enabled" = "1" ] && return 0
    if ! grep -Eq '^\s*net\.ipv4\.ip_forward\s*=\s*1' /etc/sysctl.conf 2>/dev/null; then
        echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf
    fi
    sysctl -w net.ipv4.ip_forward=1 >/dev/null
}
