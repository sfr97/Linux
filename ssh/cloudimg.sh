# -*- 云镜像链接配置模块：改镜像链接只改本文件，勿改 dd.sh -*-
# 格式：版本) 源1|源2|源3|...（多个源用 | 分隔，测速自动选最快；空源留空即可）
# 新增版本就在对应 case 里加一行；不要的版本删掉即可
# 源顺序：GitCode国内 | qzyun国内 | 清华TUNA | 南大NJU | 境外CDN | 官方境外（测速自动选最快，顺序不影响结果）

# Ubuntu cloudimg（server-cloudimg-amd64.img）
# 国内：GitCode / qzyun / 清华 / 南大；境外：CDN / cloud-images.ubuntu.com 官方
ubuntu_cloud_urls() {
    case "$1" in
        18.04) echo "https://gitcode.com/fr97/xz/releases/download/Linux/bionic-server-cloudimg-amd64.img|https://pan.qzyun.net/f/6KBpcD/bionic-server-cloudimg-amd64.img|https://mirrors.tuna.tsinghua.edu.cn/ubuntu-cloud-images/bionic/current/bionic-server-cloudimg-amd64.img|https://mirrors.nju.edu.cn/ubuntu-cloud-images/bionic/current/bionic-server-cloudimg-amd64.img|https://pan.cdn.ad/f/anmq0S1/bionic-server-cloudimg-amd64.img|https://cloud-images.ubuntu.com/bionic/current/bionic-server-cloudimg-amd64.img" ;;
        20.04) echo "https://gitcode.com/fr97/xz/releases/download/Linux/focal-server-cloudimg-amd64.img|https://pan.qzyun.net/f/2ER3uj/focal-server-cloudimg-amd64.img|https://mirrors.tuna.tsinghua.edu.cn/ubuntu-cloud-images/focal/current/focal-server-cloudimg-amd64.img|https://mirrors.nju.edu.cn/ubuntu-cloud-images/focal/current/focal-server-cloudimg-amd64.img|https://pan.cdn.ad/f/DbaV2C3/focal-server-cloudimg-amd64.img|https://cloud-images.ubuntu.com/focal/current/focal-server-cloudimg-amd64.img" ;;
        22.04) echo "https://gitcode.com/fr97/xz/releases/download/Linux/jammy-server-cloudimg-amd64.img|https://pan.qzyun.net/f/JwW4cY/jammy-server-cloudimg-amd64.img|https://mirrors.tuna.tsinghua.edu.cn/ubuntu-cloud-images/jammy/current/jammy-server-cloudimg-amd64.img|https://mirrors.nju.edu.cn/ubuntu-cloud-images/jammy/current/jammy-server-cloudimg-amd64.img|https://pan.cdn.ad/f/2GDwmHV/jammy-server-cloudimg-amd64.img|https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-amd64.img" ;;
        24.04) echo "https://gitcode.com/fr97/xz/releases/download/Linux/noble-server-cloudimg-amd64.img|https://pan.qzyun.net/f/X0zQsO/noble-server-cloudimg-amd64.img|https://mirrors.tuna.tsinghua.edu.cn/ubuntu-cloud-images/noble/current/noble-server-cloudimg-amd64.img|https://mirrors.nju.edu.cn/ubuntu-cloud-images/noble/current/noble-server-cloudimg-amd64.img|https://pan.cdn.ad/f/gBZV0sX/noble-server-cloudimg-amd64.img|https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img" ;;
        26.04) echo "https://gitcode.com/fr97/xz/releases/download/Linux/resolute-server-cloudimg-amd64.img|https://pan.qzyun.net/f/wa5nSR/resolute-server-cloudimg-amd64.img|https://mirrors.tuna.tsinghua.edu.cn/ubuntu-cloud-images/resolute/current/resolute-server-cloudimg-amd64.img|https://mirrors.nju.edu.cn/ubuntu-cloud-images/resolute/current/resolute-server-cloudimg-amd64.img|https://pan.cdn.ad/f/jZ011cb/resolute-server-cloudimg-amd64.img|https://cloud-images.ubuntu.com/resolute/current/resolute-server-cloudimg-amd64.img" ;;
    esac
}

# Debian nocloud（nocloud-amd64.qcow2）
# 国内：GitCode / qzyun；境外：CDN / cloud.debian.org 官方（大学不镜像 nocloud）
debian_cloud_urls() {
    case "$1" in
        11) echo "https://gitcode.com/fr97/xz/releases/download/Linux/debian-11-nocloud-amd64.qcow2|https://pan.qzyun.net/f/1pOJi1/debian-11-nocloud-amd64.qcow2|https://pan.cdn.ad/f/JjmkAsg/debian-11-nocloud-amd64.qcow2|https://cloud.debian.org/images/cloud/bullseye/latest/debian-11-nocloud-amd64.qcow2" ;;
        12) echo "https://gitcode.com/fr97/xz/releases/download/Linux/debian-12-nocloud-amd64.qcow2|https://pan.qzyun.net/f/PmxAI3/debian-12-nocloud-amd64.qcow2|https://pan.cdn.ad/f/RAagBHo/debian-12-nocloud-amd64.qcow2|https://cloud.debian.org/images/cloud/bookworm/latest/debian-12-nocloud-amd64.qcow2" ;;
        13) echo "https://gitcode.com/fr97/xz/releases/download/Linux/debian-13-nocloud-amd64.qcow2|https://pan.qzyun.net/f/rzaAi5/debian-13-nocloud-amd64.qcow2|https://pan.cdn.ad/f/Egy0osq/debian-13-nocloud-amd64.qcow2|https://cloud.debian.org/images/cloud/trixie/latest/debian-13-nocloud-amd64.qcow2" ;;
    esac
}
