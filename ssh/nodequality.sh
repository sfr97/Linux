#!/bin/bash
# 用途：节点质量 / Geekbench 跑分汇总脚本

# ========== 地址配置 ==========
MY_GEEKBENCH_URL="https://gitcode.com/fr97/xz/releases/download/nodequality/Geekbench-5.5.0-Linux.tar.gz"
MY_BENCHOS_AMD_URL="https://gitcode.com/fr97/xz/releases/download/nodequality/BenchOs.tar.gz"
MY_BENCHOS_ARM_URL="https://gitcode.com/fr97/xz/releases/download/nodequality/BenchOs-arm.tar.gz"
MY_NEXTTRACE_URL="https://gitcode.com/fr97/xz/releases/download/nodequality/nexttrace_linux_amd64"

# Gitee raw 文件地址
MY_GITEE_HEADER="https://cnb.cool/sfr97/Linux/-/git/raw/main/ssh/header.sh"
MY_GITEE_SWAP="https://cnb.cool/sfr97/Linux/-/git/raw/main/ssh/swap.sh"
# ==============================

# 1. 预下载 Geekbench 到宿主机
echo "→ 预下载 Geekbench..."
wget -qL -O Geekbench-5.5.0-Linux.tar.gz "$MY_GEEKBENCH_URL"
if [ ! -f Geekbench-5.5.0-Linux/geekbench5 ]; then
    tar -xzf Geekbench-5.5.0-Linux.tar.gz
fi
cp Geekbench-5.5.0-Linux/geekbench5 /usr/local/bin/
chmod +x /usr/local/bin/geekbench5
echo "✓ Geekbench 已下载到宿主机"

# 2. 下载主脚本
echo "→ 下载主脚本..."
curl -sL https://cdn.jsdelivr.net/gh/LloydAsp/NodeQuality@main/NodeQuality.sh -o NodeQuality.sh

# 3. 自动识别架构，替换 BenchOs 地址
ARCH=$(uname -m)
if echo "$ARCH" | grep -Eq 'arm|aarch64'; then
    sed -i "s|https://github.com/LloydAsp/NodeQuality/releases/download/v0.0.2/BenchOs-arm.tar.gz|$MY_BENCHOS_ARM_URL|g" NodeQuality.sh
    echo "✓ 已替换 BenchOs（arm版）"
else
    sed -i "s|https://github.com/LloydAsp/NodeQuality/releases/download/v0.0.2/BenchOs.tar.gz|$MY_BENCHOS_AMD_URL|g" NodeQuality.sh
    echo "✓ 已替换 BenchOs（amd64版）"
fi

# 4. 替换 nexttrace 地址
sed -i "s|https://github.com/nxtrace/NTrace-core/releases/download/v1.3.7/nexttrace_linux_amd64|$MY_NEXTTRACE_URL|g" NodeQuality.sh
echo "✓ 已替换 nexttrace"

# 5. 替换 Gitee 的 raw 文件（header.sh 和 swap.sh）
sed -i "s|https://raw.githubusercontent.com/LloydAsp/NodeQuality/refs/heads/main/part/header.sh|$MY_GITEE_HEADER|g" NodeQuality.sh
sed -i "s|https://raw.githubusercontent.com/LloydAsp/NodeQuality/refs/heads/main/part/swap.sh|$MY_GITEE_SWAP|g" NodeQuality.sh
echo "✓ 已替换 raw 文件地址"

# 6. 在解压 BenchOs 后插入复制 geekbench5 到 chroot 的命令（用awk，更稳定）
echo "→ 添加 geekbench5 自动复制到 chroot..."
awk '
    /tar -xzf BenchOs.tar.gz/ {
        print
        print "    # 复制预下载的 geekbench5 到 chroot 环境"
        print "    mkdir -p \$work_dir/BenchOs/usr/local/bin"
        print "    cp /usr/local/bin/geekbench5 \$work_dir/BenchOs/usr/local/bin/"
        print "    chmod +x \$work_dir/BenchOs/usr/local/bin/geekbench5"
        next
    }
    { print }
' NodeQuality.sh > NodeQuality.tmp && mv NodeQuality.tmp NodeQuality.sh
echo "✓ 已添加 geekbench5 自动复制"


# 7. 启动测试
echo "→ 启动测试..."
bash NodeQuality.sh
