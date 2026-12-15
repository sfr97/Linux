# -*- 云镜像链接配置模块：改镜像链接只改本文件，勿改 dd.sh -*-
# 测速源格式：版本) 源1|源2|源3|...（多个源用 | 分隔，国内/国外分组测速自动选最快）
# 自定义网盘格式：版本) 标签1|URL1|标签2|URL2|...（菜单4直接选，不参与测速，自己维护）
# 新增版本就在对应 case 里加一行；不要的版本删掉即可

# ========== 测速源：Ubuntu cloudimg（server-cloudimg-amd64.img） ==========
# 国内：清华TUNA / 南大NJU / 上交SJTU / 北外BFSU / 中科院ISCAS
# 国外：台湾NCHC / 台湾TWDS / 日本hashy0917 / 法国ircam / 俄罗斯yandex / Ubuntu官方
ubuntu_cloud_urls() {
    case "$1" in
        18.04) echo "https://mirrors.tuna.tsinghua.edu.cn/ubuntu-cloud-images/bionic/current/bionic-server-cloudimg-amd64.img|https://mirrors.nju.edu.cn/ubuntu-cloud-images/bionic/current/bionic-server-cloudimg-amd64.img|https://mirrors.sjtug.sjtu.edu.cn/ubuntu-cloud-images/bionic/current/bionic-server-cloudimg-amd64.img|https://mirrors.bfsu.edu.cn/ubuntu-cloud-images/bionic/current/bionic-server-cloudimg-amd64.img|https://mirrors.iscas.ac.cn/ubuntu-cloud-images/bionic/current/bionic-server-cloudimg-amd64.img|https://free.nchc.org.tw/ubuntu-cloud-images/bionic/current/bionic-server-cloudimg-amd64.img|https://mirror.twds.com.tw/ubuntu-cloud-images/bionic/current/bionic-server-cloudimg-amd64.img|https://mirror.hashy0917.net/ubuntu-cloud-images/bionic/current/bionic-server-cloudimg-amd64.img|https://mirrors.ircam.fr/ubuntu-cloud-images/bionic/current/bionic-server-cloudimg-amd64.img|https://mirror.yandex.ru/ubuntu-cloud-images/bionic/current/bionic-server-cloudimg-amd64.img|https://cloud-images.ubuntu.com/bionic/current/bionic-server-cloudimg-amd64.img" ;;
        20.04) echo "https://mirrors.tuna.tsinghua.edu.cn/ubuntu-cloud-images/focal/current/focal-server-cloudimg-amd64.img|https://mirrors.nju.edu.cn/ubuntu-cloud-images/focal/current/focal-server-cloudimg-amd64.img|https://mirrors.sjtug.sjtu.edu.cn/ubuntu-cloud-images/focal/current/focal-server-cloudimg-amd64.img|https://mirrors.bfsu.edu.cn/ubuntu-cloud-images/focal/current/focal-server-cloudimg-amd64.img|https://mirrors.iscas.ac.cn/ubuntu-cloud-images/focal/current/focal-server-cloudimg-amd64.img|https://mirror.twds.com.tw/ubuntu-cloud-images/focal/current/focal-server-cloudimg-amd64.img|https://mirror.hashy0917.net/ubuntu-cloud-images/focal/current/focal-server-cloudimg-amd64.img|https://mirrors.ircam.fr/ubuntu-cloud-images/focal/current/focal-server-cloudimg-amd64.img|https://mirror.yandex.ru/ubuntu-cloud-images/focal/current/focal-server-cloudimg-amd64.img|https://cloud-images.ubuntu.com/focal/current/focal-server-cloudimg-amd64.img" ;;
        22.04) echo "https://mirrors.tuna.tsinghua.edu.cn/ubuntu-cloud-images/jammy/current/jammy-server-cloudimg-amd64.img|https://mirrors.nju.edu.cn/ubuntu-cloud-images/jammy/current/jammy-server-cloudimg-amd64.img|https://mirrors.sjtug.sjtu.edu.cn/ubuntu-cloud-images/jammy/current/jammy-server-cloudimg-amd64.img|https://mirrors.bfsu.edu.cn/ubuntu-cloud-images/jammy/current/jammy-server-cloudimg-amd64.img|https://mirrors.iscas.ac.cn/ubuntu-cloud-images/jammy/current/jammy-server-cloudimg-amd64.img|https://free.nchc.org.tw/ubuntu-cloud-images/jammy/current/jammy-server-cloudimg-amd64.img|https://mirror.twds.com.tw/ubuntu-cloud-images/jammy/current/jammy-server-cloudimg-amd64.img|https://mirror.hashy0917.net/ubuntu-cloud-images/jammy/current/jammy-server-cloudimg-amd64.img|https://mirrors.ircam.fr/ubuntu-cloud-images/jammy/current/jammy-server-cloudimg-amd64.img|https://mirror.yandex.ru/ubuntu-cloud-images/jammy/current/jammy-server-cloudimg-amd64.img|https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-amd64.img" ;;
        24.04) echo "https://mirrors.tuna.tsinghua.edu.cn/ubuntu-cloud-images/noble/current/noble-server-cloudimg-amd64.img|https://mirrors.nju.edu.cn/ubuntu-cloud-images/noble/current/noble-server-cloudimg-amd64.img|https://mirrors.sjtug.sjtu.edu.cn/ubuntu-cloud-images/noble/current/noble-server-cloudimg-amd64.img|https://mirrors.bfsu.edu.cn/ubuntu-cloud-images/noble/current/noble-server-cloudimg-amd64.img|https://mirrors.iscas.ac.cn/ubuntu-cloud-images/noble/current/noble-server-cloudimg-amd64.img|https://free.nchc.org.tw/ubuntu-cloud-images/noble/current/noble-server-cloudimg-amd64.img|https://mirror.twds.com.tw/ubuntu-cloud-images/noble/current/noble-server-cloudimg-amd64.img|https://mirror.hashy0917.net/ubuntu-cloud-images/noble/current/noble-server-cloudimg-amd64.img|https://mirrors.ircam.fr/ubuntu-cloud-images/noble/current/noble-server-cloudimg-amd64.img|https://mirror.yandex.ru/ubuntu-cloud-images/noble/current/noble-server-cloudimg-amd64.img|https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img" ;;
        26.04) echo "https://mirrors.tuna.tsinghua.edu.cn/ubuntu-cloud-images/resolute/current/resolute-server-cloudimg-amd64.img|https://mirrors.nju.edu.cn/ubuntu-cloud-images/resolute/current/resolute-server-cloudimg-amd64.img|https://mirrors.sjtug.sjtu.edu.cn/ubuntu-cloud-images/resolute/current/resolute-server-cloudimg-amd64.img|https://mirrors.bfsu.edu.cn/ubuntu-cloud-images/resolute/current/resolute-server-cloudimg-amd64.img|https://mirrors.iscas.ac.cn/ubuntu-cloud-images/resolute/current/resolute-server-cloudimg-amd64.img|https://free.nchc.org.tw/ubuntu-cloud-images/resolute/current/resolute-server-cloudimg-amd64.img|https://mirror.twds.com.tw/ubuntu-cloud-images/resolute/current/resolute-server-cloudimg-amd64.img|https://mirror.hashy0917.net/ubuntu-cloud-images/resolute/current/resolute-server-cloudimg-amd64.img|https://mirrors.ircam.fr/ubuntu-cloud-images/resolute/current/resolute-server-cloudimg-amd64.img|https://mirror.yandex.ru/ubuntu-cloud-images/resolute/current/resolute-server-cloudimg-amd64.img|https://cloud-images.ubuntu.com/resolute/current/resolute-server-cloudimg-amd64.img" ;;
    esac
}

# ========== 测速源：Debian nocloud（nocloud-amd64.qcow2） ==========
# 国外：法国ircam / 瑞典ACCUM / cloud.debian.org 官方（大学站不镜像 nocloud）
debian_cloud_urls() {
    case "$1" in
        11) echo "https://mirrors.ircam.fr/debian-cloud/bullseye/latest/debian-11-nocloud-amd64.qcow2|https://mirror.accum.se/images/cloud/bullseye/latest/debian-11-nocloud-amd64.qcow2|https://cloud.debian.org/images/cloud/bullseye/latest/debian-11-nocloud-amd64.qcow2" ;;
        12) echo "https://mirrors.ircam.fr/debian-cloud/bookworm/latest/debian-12-nocloud-amd64.qcow2|https://mirror.accum.se/images/cloud/bookworm/latest/debian-12-nocloud-amd64.qcow2|https://cloud.debian.org/images/cloud/bookworm/latest/debian-12-nocloud-amd64.qcow2" ;;
        13) echo "https://mirrors.ircam.fr/debian-cloud/trixie/latest/debian-13-nocloud-amd64.qcow2|https://mirror.accum.se/images/cloud/trixie/latest/debian-13-nocloud-amd64.qcow2|https://cloud.debian.org/images/cloud/trixie/latest/debian-13-nocloud-amd64.qcow2" ;;
    esac
}

# ========== 自定义网盘源：菜单4直接选，不参与测速，自己维护 ==========
# 格式：标签|URL|标签|URL|...
custom_ubuntu_urls() {
    case "$1" in
        18.04) echo "GitCode|https://gitcode.com/fr97/xz/releases/download/Linux/bionic-server-cloudimg-amd64.img|qzyun|https://pan.qzyun.net/f/6KBpcD/bionic-server-cloudimg-amd64.img|CDN|https://pan.cdn.ad/f/anmq0S1/bionic-server-cloudimg-amd64.img" ;;
        20.04) echo "GitCode|https://gitcode.com/fr97/xz/releases/download/Linux/focal-server-cloudimg-amd64.img|qzyun|https://pan.qzyun.net/f/2ER3uj/focal-server-cloudimg-amd64.img|CDN|https://pan.cdn.ad/f/DbaV2C3/focal-server-cloudimg-amd64.img" ;;
        22.04) echo "GitCode|https://gitcode.com/fr97/xz/releases/download/Linux/jammy-server-cloudimg-amd64.img|qzyun|https://pan.qzyun.net/f/JwW4cY/jammy-server-cloudimg-amd64.img|CDN|https://pan.cdn.ad/f/2GDwmHV/jammy-server-cloudimg-amd64.img" ;;
        24.04) echo "GitCode|https://gitcode.com/fr97/xz/releases/download/Linux/noble-server-cloudimg-amd64.img|qzyun|https://pan.qzyun.net/f/X0zQsO/noble-server-cloudimg-amd64.img|CDN|https://pan.cdn.ad/f/gBZV0sX/noble-server-cloudimg-amd64.img" ;;
        26.04) echo "GitCode|https://gitcode.com/fr97/xz/releases/download/Linux/resolute-server-cloudimg-amd64.img|qzyun|https://pan.qzyun.net/f/wa5nSR/resolute-server-cloudimg-amd64.img|CDN|https://pan.cdn.ad/f/jZ011cb/resolute-server-cloudimg-amd64.img" ;;
    esac
}

custom_debian_urls() {
    case "$1" in
        11) echo "GitCode|https://gitcode.com/fr97/xz/releases/download/Linux/debian-11-nocloud-amd64.qcow2|qzyun|https://pan.qzyun.net/f/1pOJi1/debian-11-nocloud-amd64.qcow2|CDN|https://pan.cdn.ad/f/JjmkAsg/debian-11-nocloud-amd64.qcow2" ;;
        12) echo "GitCode|https://gitcode.com/fr97/xz/releases/download/Linux/debian-12-nocloud-amd64.qcow2|qzyun|https://pan.qzyun.net/f/PmxAI3/debian-12-nocloud-amd64.qcow2|CDN|https://pan.cdn.ad/f/RAagBHo/debian-12-nocloud-amd64.qcow2" ;;
        13) echo "GitCode|https://gitcode.com/fr97/xz/releases/download/Linux/debian-13-nocloud-amd64.qcow2|qzyun|https://pan.qzyun.net/f/rzaAi5/debian-13-nocloud-amd64.qcow2|CDN|https://pan.cdn.ad/f/Egy0osq/debian-13-nocloud-amd64.qcow2" ;;
    esac
}
