#!/bin/bash
# 用途：Geekbench 跑分脚本

# 颜色定义（可选）
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m'

# 显示菜单
echo "===================================="
echo "          Geekbench 测试套件        "
echo "===================================="
echo "1) Geekbench 4"
echo "2) Geekbench 5"
echo "3) Geekbench 6"
echo "0) 退出"
echo "===================================="
read -p "请输入选项 [0-3]: " choice

case $choice in
    1|4)
        version="4.4.4"
        url="https://gitcode.com/fr97/xz/releases/download/Geekbench/Geekbench-4.4.4-Linux.tar.gz"
        dir="Geekbench-4.4.4-Linux"
        exe="./geekbench4"
        ;;
    2|5)
        version="5.5.1"
        url="https://gitcode.com/fr97/xz/releases/download/Geekbench/Geekbench-5.5.1-Linux.tar.gz"
        dir="Geekbench-5.5.1-Linux"
        exe="./geekbench5"
        ;;
    3|6)
        version="6.3.0"
        url="https://gitcode.com/fr97/xz/releases/download/Geekbench/Geekbench-6.3.0-Linux.tar.gz"
        dir="Geekbench-6.3.0-Linux"
        exe="./geekbench6"
        ;;
    0)
        echo "退出。"
        exit 0
        ;;
    *)
        echo -e "${RED}无效选项，请重新运行脚本。${NC}"
        exit 1
        ;;
esac

echo -e "${GREEN}开始下载 Geekbench ${version} ...${NC}"

if command -v wget &> /dev/null; then
    wget -q --show-progress "$url" -O "geekbench-${version}.tar.gz"
elif command -v curl &> /dev/null; then
    curl -L -o "geekbench-${version}.tar.gz" "$url"
else
    echo -e "${RED}错误：未找到 wget 或 curl，请安装其中之一。${NC}"
    exit 1
fi

if [ ! -f "geekbench-${version}.tar.gz" ]; then
    echo -e "${RED}下载失败，请检查网络或 URL。${NC}"
    exit 1
fi

echo -e "${GREEN}解压中 ...${NC}"
tar -xzf "geekbench-${version}.tar.gz"

if [ $? -ne 0 ]; then
    echo -e "${RED}解压失败，文件可能损坏。${NC}"
    exit 1
fi

if [ -d "$dir" ]; then
    echo -e "${GREEN}进入目录 ${dir} 并运行 ${exe} ...${NC}"
    cd "$dir" || { echo -e "${RED}无法进入目录${NC}"; exit 1; }
    chmod +x "$(basename "$exe")"
    ./$(basename "$exe")
else
    echo -e "${RED}解压后未找到目录 ${dir}${NC}"
    exit 1
fi

echo -e "${GREEN}测试完成。${NC}"
