# 用途：bin456789 系统 DD 重装菜单（各发行版直装 / Windows）
# -*- dd 模块：由 Linux.sh 拆分而来，被主脚本 source，勿单独执行 -*-

# 测速选最快源：参数为多个 URL，输出最快 URL（字节/秒最大），全失败输出空
pick_fastest_url() {
    local best="" best_speed=0 sp url
    for url in "$@"; do
        [ -z "$url" ] && continue
        sp=$(curl -s -o /dev/null --connect-timeout 5 --max-time 8 --range 0-2097151 -w '%{speed_download}' "$url" 2>/dev/null)
        sp=${sp%.*}
        [ -z "$sp" ] && continue
        if [ "$sp" -gt "$best_speed" ] 2>/dev/null; then
            best_speed=$sp; best=$url
        fi
    done
    echo "$best"
}

# ===== 顶层云镜像直达流程：ubuntu_cloud_flow（自动测速选最快源）=====
ubuntu_cloud_flow() {
    local preset="$1"
    clear
    if [ ! -f "reinstall.sh" ]; then
        echo "❌ 错误：未找到 reinstall.sh，请先执行 1 下载脚本！"
        read -p "按回车返回..."
        return
    fi
    echo "================ Ubuntu 云镜像版本 ================"
    echo "1. Ubuntu 18.04"
    echo "2. Ubuntu 20.04"
    echo "3. Ubuntu 22.04"
    echo "4. Ubuntu 24.04"
    echo -e "\033[31m5. Ubuntu 26.04 (默认)\033[0m"
    echo "6. Ubuntu 26.10"
    echo "q. 返回上一级菜单"
    read -p "请选择版本 [回车默认5/q返回]：" ver
    [ "$ver" = "q" ] && return
    [ -z "$ver" ] && ver=5
    case $ver in
        1) u_ver=18.04 ;;
        2) u_ver=20.04 ;;
        3) u_ver=22.04 ;;
        4) u_ver=24.04 ;;
        5) u_ver=26.04 ;;
        6) u_ver=26.10 ;;
        *) echo -e "\033[31m❌ 输入错误\033[0m"; return ;;
    esac

    # 候选源：GitCode 国内 + 境外 CDN，测速自动选最快
    cands=()
    case $u_ver in
        18.04) cands=(
            "https://gitcode.com/fr97/xz/releases/download/Linux/bionic-server-cloudimg-amd64.img"
            "https://pan.cdn.ad/f/anmq0S1/bionic-server-cloudimg-amd64.img"
        ) ;;
        20.04) cands=(
            "https://gitcode.com/fr97/xz/releases/download/Linux/focal-server-cloudimg-amd64.img"
            "https://pan.cdn.ad/f/DbaV2C3/focal-server-cloudimg-amd64.img"
        ) ;;
        22.04) cands=(
            "https://gitcode.com/fr97/xz/releases/download/Linux/jammy-server-cloudimg-amd64.img"
            "https://pan.cdn.ad/f/2GDwmHV/jammy-server-cloudimg-amd64.img"
        ) ;;
        24.04) cands=(
            "https://gitcode.com/fr97/xz/releases/download/Linux/noble-server-cloudimg-amd64.img"
            "https://pan.cdn.ad/f/gBZV0sX/noble-server-cloudimg-amd64.img"
        ) ;;
        26.04) cands=(
            "https://gitcode.com/fr97/xz/releases/download/Linux/resolute-server-cloudimg-amd64.img"
            "https://pan.cdn.ad/f/jZ011cb/resolute-server-cloudimg-amd64.img"
        ) ;;
        *) echo "⚠️ 该版本无云镜像，返回"; return ;;
    esac

    echo ""
    echo "正在测速云镜像源（GitCode 国内 / 境外 CDN），自动选择最快..."
    img=$(pick_fastest_url "${cands[@]}")
    if [ -z "$img" ]; then
        echo -e "\033[31m❌ 无可用云镜像源，返回\033[0m"; return
    fi
    echo -e "\033[32m✅ 使用最快源：$img\033[0m"

    while true; do
        read -p "请输入SSH端口 [回车默认22]：" ssh_port
        [ -z "$ssh_port" ] && ssh_port=22
        if [[ "$ssh_port" =~ ^[0-9]+$ ]] && [ "$ssh_port" -ge 1 ] && [ "$ssh_port" -le 65535 ]; then
            break
        else
            echo -e "\033[31m❌ 只能填写数字 1-65535\033[0m"
        fi
    done

    echo ""
    echo "1. 密码登录  2. SSH 公钥登录 [回车默认1]"
    read -p "请选择 [回车默认1]：" auth_opt
    [ -z "$auth_opt" ] && auth_opt=1
    pwd_arg=""; ssh_key_arg=""
    if [ "$auth_opt" = "1" ]; then
        read -p "请输入ROOT密码 [回车随机生成]：" user_pwd
        if [ -z "$user_pwd" ]; then
            user_pwd=$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 16)
            echo -e "\033[32m✅ 已生成随机密码：$user_pwd\033[0m"
        fi
        pwd_arg="--password '$user_pwd'"
    else
        read -p "请输入SSH公钥：" ssh_key
        ssh_key_arg="--ssh-key \"$ssh_key\""
    fi

    cmd="bash reinstall.sh ubuntu $u_ver --ci --img \"$img\" --ssh-port $ssh_port $pwd_arg $ssh_key_arg"
    echo ""
    echo "========================================="
    echo "准备执行安装命令："
    echo "$cmd"
    echo "========================================="
    read -p "确定执行？(回车默认y/q退出)：" confirm
    [ -z "$confirm" ] && confirm="y"
    if [ "$confirm" = "y" ]; then
        eval "$cmd"
        echo ""
        echo "✅ 安装准备完成！版本：Ubuntu $u_ver  端口：$ssh_port"
        read -p "回车重启，0 回滚，q 返回：" opt_final
        [ "$opt_final" = "0" ] && bash reinstall.sh reset
        [ "$opt_final" != "q" ] && [ "$opt_final" != "0" ] && reboot
    fi
}

# ===== 顶层云镜像直达流程：debian_cloud_flow <gitcode|cdn> =====
debian_cloud_flow() {
    local preset="$1"
    clear
    if [ ! -f "reinstall.sh" ]; then
        echo "❌ 错误：未找到 reinstall.sh，请先执行 1 下载脚本！"
        read -p "按回车返回..."
        return
    fi
    echo "================ Debian 云镜像版本 ================"
    echo "1. Debian 11"
    echo "2. Debian 12"
    echo -e "\033[31m3. Debian 13 (默认)\033[0m"
    echo "q. 返回上一级菜单"
    read -p "请选择版本 [回车默认3/q返回]：" ver
    [ "$ver" = "q" ] && return
    [ -z "$ver" ] && ver=3
    case $ver in
        1) d_ver=11 ;;
        2) d_ver=12 ;;
        3) d_ver=13 ;;
        *) echo -e "\033[31m❌ 输入错误\033[0m"; return ;;
    esac

    # 候选源：GitCode 国内 + 境外 CDN，测速自动选最快
    cands=()
    case $d_ver in
        11) cands=(
            "https://gitcode.com/fr97/xz/releases/download/Linux/debian-11-nocloud-amd64.qcow2"
            "https://pan.cdn.ad/f/JjmkAsg/debian-11-nocloud-amd64.qcow2"
        ) ;;
        12) cands=(
            "https://gitcode.com/fr97/xz/releases/download/Linux/debian-12-nocloud-amd64.qcow2"
            "https://pan.cdn.ad/f/RAagBHo/debian-12-nocloud-amd64.qcow2"
        ) ;;
        13) cands=(
            "https://gitcode.com/fr97/xz/releases/download/Linux/debian-13-nocloud-amd64.qcow2"
            "https://pan.cdn.ad/f/Egy0osq/debian-13-nocloud-amd64.qcow2"
        ) ;;
        *) echo "⚠️ 该版本无云镜像，返回"; return ;;
    esac

    echo ""
    echo "正在测速云镜像源（GitCode 国内 / 境外 CDN），自动选择最快..."
    img=$(pick_fastest_url "${cands[@]}")
    if [ -z "$img" ]; then
        echo -e "\033[31m❌ 无可用云镜像源，返回\033[0m"; return
    fi
    echo -e "\033[32m✅ 使用最快源：$img\033[0m"

    while true; do
        read -p "请输入SSH端口 [回车默认22]：" ssh_port
        [ -z "$ssh_port" ] && ssh_port=22
        if [[ "$ssh_port" =~ ^[0-9]+$ ]] && [ "$ssh_port" -ge 1 ] && [ "$ssh_port" -le 65535 ]; then
            break
        else
            echo -e "\033[31m❌ 只能填写数字 1-65535\033[0m"
        fi
    done

    echo ""
    echo "1. 密码登录  2. SSH 公钥登录 [回车默认1]"
    read -p "请选择 [回车默认1]：" auth_opt
    [ -z "$auth_opt" ] && auth_opt=1
    pwd_arg=""; ssh_key_arg=""
    if [ "$auth_opt" = "1" ]; then
        read -p "请输入ROOT密码 [回车随机生成]：" user_pwd
        if [ -z "$user_pwd" ]; then
            user_pwd=$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 16)
            echo -e "\033[32m✅ 已生成随机密码：$user_pwd\033[0m"
        fi
        pwd_arg="--password '$user_pwd'"
    else
        read -p "请输入SSH公钥：" ssh_key
        ssh_key_arg="--ssh-key \"$ssh_key\""
    fi

    cmd="bash reinstall.sh debian $d_ver --ci --img \"$img\" --ssh-port $ssh_port $pwd_arg $ssh_key_arg"
    echo ""
    echo "========================================="
    echo "准备执行安装命令："
    echo "$cmd"
    echo "========================================="
    read -p "确定执行？(回车默认y/q退出)：" confirm
    [ -z "$confirm" ] && confirm="y"
    if [ "$confirm" = "y" ]; then
        eval "$cmd"
        echo ""
        echo "✅ 安装准备完成！版本：Debian $d_ver  端口：$ssh_port"
        read -p "回车重启，0 回滚，q 返回：" opt_final
        [ "$opt_final" = "0" ] && bash reinstall.sh reset
        [ "$opt_final" != "q" ] && [ "$opt_final" != "0" ] && reboot
    fi
}

xitong_menu() {
    while true
    do
        clear
        echo "========================================="
        echo "          bin456789系统DD菜单            "
        echo "========================================="
        echo "1. 重装脚本(先安装这个)"
        echo "2. 安装 Ubuntu 系统"
        echo "3. 安装 Debian 系统"
        echo "4. 安装 CentOS 系统"
        echo "5. 安装 OpenCloudOS 系统"
        echo "6. 安装 Alibaba Cloud Linux 系统"
        echo "7. 安装 TencentOS Server 系统"
        echo "8. 安装 Alpine Linux 系统"
        echo "9. 安装 飞牛系统 FNOS"
        echo "10. 安装 Win 系统"
        echo "11. 自定义 DD Win 系统"
        echo "12. Ubuntu 云镜像（自动测速选最快源）"
        echo "13. Debian 云镜像（自动测速选最快源）"
        echo "q. 返回主菜单"
        echo "========================================="
        read -p "请选择操作 [回车返回/q退出]：" opt

        [ -z "$opt" ] && continue
        [ "$opt" = "q" ] && return

        case $opt in
            1)
                clear
                echo "正在下载 重装脚本..."
                curl -O https://cnb.cool/sfr97/Linux/-/git/raw/main/ssh/reinstall.sh
                echo "下载完成！"
                read -p "按回车继续..."
                ;;
            2)
                clear
                if [ ! -f "reinstall.sh" ]; then
                    echo "❌ 错误：未找到 reinstall.sh，请先执行 1 或 2 下载脚本！"
                    read -p "按回车返回..."
                    continue
                fi
                echo "================ Ubuntu 版本 ================"
                echo "1. Ubuntu 18.04"
                echo "2. Ubuntu 20.04"
                echo "3. Ubuntu 22.04"
                echo "4. Ubuntu 24.04"
                echo -e "\033[31m5. Ubuntu 26.04 (默认)\033[0m"
                echo "6. Ubuntu 26.10"
                echo "q. 返回上一级菜单"
                
                read -p "请选择版本 [回车默认]：" ver
                if [ "$ver" = "q" ]; then
                    continue
                fi
                while true; do
                    if [ -z "$ver" ]; then
                        ver=5
                        break
                    elif [[ "$ver" =~ ^[1-6]$ ]]; then
                        break
                    else
                        echo -e "\033[31m❌ 输入错误！请输入 1-6 或 q 返回\033[0m"
                        read -p "请选择版本 [回车默认/q返回]：" ver
                        if [ "$ver" = "q" ]; then
                            continue 2
                        fi
                    fi
                done
                case $ver in
                    1) u_ver=18.04 ;;
                    2) u_ver=20.04 ;;
                    3) u_ver=22.04 ;;
                    4) u_ver=24.04 ;;
                    5) u_ver=26.04 ;;
                    6) u_ver=26.10 ;;
                esac

                # 安装方式：传统安装 / GitCode 云镜像 DD / 自定义云镜像直链
                gitcode_img=""
                echo ""
                echo "================ 安装方式 ================"
                echo "1. 传统安装（默认，自动选国内源）"
                echo "2. 云镜像 DD（GitCode 直链 cloudimg）"
                echo "3. 自定义云镜像直链（粘贴 .img / .qcow2 链接）"
                echo "q. 返回上一级菜单"
                read -p "请选择 [回车默认1/q返回]：" inst_mode
                [ "$inst_mode" = "q" ] && continue
                if [ "$inst_mode" = "2" ]; then
                    echo ""
                    echo "---- 云镜像下载源 ----"
                    echo "1. GitCode（国内直链，默认）"
                    echo "2. 境外 CDN（海外/台湾机器更快）"
                    echo "q. 返回上一级菜单"
                    read -p "请选择 [回车默认1/q返回]：" img_src
                    [ "$img_src" = "q" ] && continue
                    if [ "$img_src" = "2" ]; then
                        case $u_ver in
                            18.04) gitcode_img="https://pan.cdn.ad/f/anmq0S1/bionic-server-cloudimg-amd64.img" ;;
                            20.04) gitcode_img="https://pan.cdn.ad/f/DbaV2C3/focal-server-cloudimg-amd64.img" ;;
                            22.04) gitcode_img="https://pan.cdn.ad/f/2GDwmHV/jammy-server-cloudimg-amd64.img" ;;
                            24.04) gitcode_img="https://pan.cdn.ad/f/gBZV0sX/noble-server-cloudimg-amd64.img" ;;
                            26.04) gitcode_img="https://pan.cdn.ad/f/jZ011cb/resolute-server-cloudimg-amd64.img" ;;
                            *) echo "⚠️ 该版本无境外CDN云镜像，回退传统安装"; gitcode_img="" ;;
                        esac
                    else
                        case $u_ver in
                            18.04) gitcode_img="https://gitcode.com/fr97/xz/releases/download/Linux/bionic-server-cloudimg-amd64.img" ;;
                            20.04) gitcode_img="https://gitcode.com/fr97/xz/releases/download/Linux/focal-server-cloudimg-amd64.img" ;;
                            22.04) gitcode_img="https://gitcode.com/fr97/xz/releases/download/Linux/jammy-server-cloudimg-amd64.img" ;;
                            24.04) gitcode_img="https://gitcode.com/fr97/xz/releases/download/Linux/noble-server-cloudimg-amd64.img" ;;
                            26.04) gitcode_img="https://gitcode.com/fr97/xz/releases/download/Linux/resolute-server-cloudimg-amd64.img" ;;
                            *) echo "⚠️ 该版本无 GitCode 云镜像，回退传统安装"; gitcode_img="" ;;
                        esac
                    fi
                elif [ "$inst_mode" = "3" ]; then
                    while true; do
                        read -p "请输入云镜像直链（http/https，q 返回）：" cust_img
                        [ "$cust_img" = "q" ] && continue 2
                        if [[ "$cust_img" =~ ^https?:// ]]; then
                            gitcode_img="$cust_img"
                            echo -e "\033[32m✅ 已使用自定义云镜像：$cust_img\033[0m"
                            break
                        else
                            echo -e "\033[31m❌ 链接必须以 http:// 或 https:// 开头，请重输\033[0m"
                        fi
                    done
                fi

                while true; do
                    read -p "请输入SSH端口 [回车默认22，建议填写 1024 - 65535]：" ssh_port
                    if [ -z "$ssh_port" ]; then
                        ssh_port=22
                        break
                    elif [[ "$ssh_port" =~ ^[0-9]+$ ]] && [ "$ssh_port" -ge 1 ] && [ "$ssh_port" -le 65535 ]; then
                        break
                    else
                        echo -e "\033[31m❌ 只能填写数字，建议填写 1024 - 65535\033[0m"
                    fi
                done

                # ========== 选择登录方式 ==========
                while true; do
                    echo ""
                    echo "================ 选择登录方式 ================"
                    echo "1. 密码登录"
                    echo "2. SSH 公钥登录"
                    echo -e "\033[31m回车默认: 密码登录\033[0m"
                    echo "============================================="
                    read -p "请选择 [回车默认1]：" auth_opt
                    
                    if [ -z "$auth_opt" ]; then
                        auth_opt=1
                        break
                    fi
                    
                    if [ "$auth_opt" = "1" ] || [ "$auth_opt" = "2" ]; then
                        break
                    else
                        echo -e "\033[31m❌ 输入错误！请输入 1 或 2\033[0m"
                        read -p "按回车重新选择..."
                        continue
                    fi
                done

                # ========== 方式1: 密码登录 ==========
                if [ "$auth_opt" = "1" ]; then
                    read -p "请输入ROOT密码 [回车随机生成]：" user_pwd
                    if [ -z "$user_pwd" ]; then
                        user_pwd=$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 16)
                        echo -e "\033[32m✅ 已生成随机密码：$user_pwd\033[0m"
                    else
                        echo -e "\033[32m✅ 已设置自定义密码\033[0m"
                    fi
                    pwd_arg="--password '$user_pwd'"
                    ssh_key_arg=""
                    echo ""
                    echo "登录方式：密码登录"
                    echo "密码：$user_pwd"
                fi

                # ========== 方式2: SSH 公钥登录（自动识别用户名） ==========
                if [ "$auth_opt" = "2" ]; then
                    while true; do
                        echo ""
                        echo "---------------- SSH 公钥设置 ----------------"
                        echo "支持以下格式："
                        echo "  1. 直接粘贴公钥字符串"
                        echo "     ssh-rsa AAAAB3NzaC1yc2EAAA..."
                        echo "     ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA..."
                        echo "     ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAA..."
                        echo "  2. 公钥文件直链"
                        echo "     http://example.com/id_rsa.pub"
                        echo "     https://example.com/id_rsa.pub"
                        echo "  3. 从代码托管平台获取"
                        echo "     github:your_username"
                        echo "     gitlab:your_username"
                        echo "  4. 直接输入 GitHub 用户名（自动识别）"
                        echo "     例如: github → 自动转换为 github:github"
                        echo "------------------------------------------------"
                        echo -e "\033[31m输入 q 或 0 返回上一级菜单\033[0m"
                        echo "------------------------------------------------"
                        read -p "请输入SSH公钥：" ssh_key
                        
                        if [ "$ssh_key" = "q" ] || [ "$ssh_key" = "0" ]; then
                            echo -e "\033[33m⏭️  已取消，返回上一级菜单\033[0m"
                            read -p "按回车继续..."
                            continue 3
                        fi
                        
                        if [ -z "$ssh_key" ]; then
                            echo -e "\033[31m❌ 公钥不能为空！请重新输入\033[0m"
                            read -p "按回车重新输入..."
                            continue
                        fi
                        
                        # ========== 自动识别 GitHub/GitLab 用户名 ==========
                        # 如果输入的是纯用户名（只包含字母、数字、连字符），自动加上 github:
                        if [[ "$ssh_key" =~ ^[a-zA-Z0-9-]+$ ]]; then
                            ssh_key="github:$ssh_key"
                            echo -e "\033[32m✅ 自动识别为 GitHub 用户名，已转换为：$ssh_key\033[0m"
                        fi
                        
                        if [[ "$ssh_key" =~ ^(ssh-rsa|ssh-ed25519|ecdsa-sha2-nistp|http://|https://|github:|gitlab:) ]]; then
                            break
                        else
                            echo -e "\033[31m❌ 无效的公钥格式！\033[0m"
                            echo "  有效格式示例："
                            echo "  - ssh-rsa AAAAB3NzaC1yc2EAAA..."
                            echo "  - ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA..."
                            echo "  - ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAA..."
                            echo "  - http://example.com/key.pub"
                            echo "  - https://example.com/key.pub"
                            echo "  - github:your_username"
                            echo "  - gitlab:your_username"
                            echo "  - 直接输入用户名 (自动识别为 github:用户名)"
                            echo -e "\033[31m输入 q 或 0 返回上一级菜单\033[0m"
                            read -p "按回车重新输入..."
                            continue
                        fi
                    done
                    
                    ssh_key_arg="--ssh-key \"$ssh_key\""
                    pwd_arg=""
                    echo -e "\033[32m✅ 已设置SSH公钥（登录时使用密钥，无需密码）\033[0m"
                    echo ""
                    echo "登录方式：SSH 公钥登录"
                fi

                # ========== 构建并执行命令 ==========
                if [ -n "$gitcode_img" ]; then
                    cmd="bash reinstall.sh ubuntu $u_ver --ci --img \"$gitcode_img\" --ssh-port $ssh_port"
                else
                    cmd="bash reinstall.sh ubuntu $u_ver --ssh-port $ssh_port"
                fi
                [ -n "$pwd_arg" ] && cmd="$cmd $pwd_arg"
                [ -n "$ssh_key_arg" ] && cmd="$cmd $ssh_key_arg"

                echo ""
                echo "========================================="
                echo "准备执行安装命令："
                echo "$cmd"
                echo "========================================="
                
                read -p "确定执行？(回车默认y/q退出)：" confirm
                [ -z "$confirm" ] && confirm="y"
                if [ "$confirm" = "y" ]; then
                    eval "$cmd"
                    
                    echo ""
                    echo "✅ 安装准备完成！"
                    echo "版本：Ubuntu $u_ver"
                    echo "端口：$ssh_port"
                    if [ "$auth_opt" = "1" ]; then
                        echo "密码：$user_pwd"
                        echo "登录方式：密码登录"
                    else
                        echo "公钥：已设置"
                        echo "登录方式：SSH 公钥登录"
                    fi
                    
                    read -p "回车重启，0 回滚，q 返回：" opt_final
                    if [ "$opt_final" = "q" ]; then
                        continue
                    elif [ "$opt_final" = "0" ]; then
                        bash reinstall.sh reset
                        read -p "回滚完成，按回车返回"
                    else
                        reboot
                    fi
                fi
                ;;

            3)
                clear
                if [ ! -f "reinstall.sh" ]; then
                    echo "❌ 错误：未找到 reinstall.sh，请先执行 1 或 2 下载脚本！"
                    read -p "按回车返回..."
                    continue
                fi
                echo "================ Debian 版本 ================"
                echo "1. Debian 9"
                echo "2. Debian 10"
                echo "3. Debian 11"
                echo "4. Debian 12"
                echo -e "\033[31m5. Debian 13 (默认)\033[0m"
                echo "q. 返回上一级菜单"
                
                read -p "请选择版本 [回车默认]：" ver
                if [ "$ver" = "q" ]; then
                    continue
                fi
                while true; do
                    if [ -z "$ver" ]; then
                        ver=5
                        break
                    elif [[ "$ver" =~ ^[1-5]$ ]]; then
                        break
                    else
                        echo -e "\033[31m❌ 输入错误！请输入 1-5 或 q 返回\033[0m"
                        read -p "请选择版本 [回车默认/q返回]：" ver
                        if [ "$ver" = "q" ]; then
                            continue 2
                        fi
                    fi
                done
                case $ver in
                    1) d_ver=9 ;;
                    2) d_ver=10 ;;
                    3) d_ver=11 ;;
                    4) d_ver=12 ;;
                    5) d_ver=13 ;;
                esac

                # 安装方式：传统安装 / GitCode 云镜像 DD / 自定义云镜像直链
                gitcode_img=""
                echo ""
                echo "================ 安装方式 ================"
                echo "1. 传统安装（默认，自动选国内源）"
                echo "2. 云镜像 DD（GitCode 直链 nocloud qcow2）"
                echo "3. 自定义云镜像直链（粘贴 .img / .qcow2 链接）"
                echo "q. 返回上一级菜单"
                read -p "请选择 [回车默认1/q返回]：" inst_mode
                [ "$inst_mode" = "q" ] && continue
                if [ "$inst_mode" = "2" ]; then
                    echo ""
                    echo "---- 云镜像下载源 ----"
                    echo "1. GitCode（国内直链，默认）"
                    echo "2. 境外 CDN（海外/台湾机器更快）"
                    echo "q. 返回上一级菜单"
                    read -p "请选择 [回车默认1/q返回]：" img_src
                    [ "$img_src" = "q" ] && continue
                    if [ "$img_src" = "2" ]; then
                        case $d_ver in
                            11) gitcode_img="https://pan.cdn.ad/f/JjmkAsg/debian-11-nocloud-amd64.qcow2" ;;
                            12) gitcode_img="https://pan.cdn.ad/f/RAagBHo/debian-12-nocloud-amd64.qcow2" ;;
                            13) gitcode_img="https://pan.cdn.ad/f/Egy0osq/debian-13-nocloud-amd64.qcow2" ;;
                            *) echo "⚠️ 该版本无境外CDN云镜像，回退传统安装"; gitcode_img="" ;;
                        esac
                    else
                        case $d_ver in
                            11) gitcode_img="https://gitcode.com/fr97/xz/releases/download/Linux/debian-11-nocloud-amd64.qcow2" ;;
                            12) gitcode_img="https://gitcode.com/fr97/xz/releases/download/Linux/debian-12-nocloud-amd64.qcow2" ;;
                            13) gitcode_img="https://gitcode.com/fr97/xz/releases/download/Linux/debian-13-nocloud-amd64.qcow2" ;;
                            *) echo "⚠️ 该版本无 GitCode 云镜像，回退传统安装"; gitcode_img="" ;;
                        esac
                    fi
                elif [ "$inst_mode" = "3" ]; then
                    while true; do
                        read -p "请输入云镜像直链（http/https，q 返回）：" cust_img
                        [ "$cust_img" = "q" ] && continue 2
                        if [[ "$cust_img" =~ ^https?:// ]]; then
                            gitcode_img="$cust_img"
                            echo -e "\033[32m✅ 已使用自定义云镜像：$cust_img\033[0m"
                            break
                        else
                            echo -e "\033[31m❌ 链接必须以 http:// 或 https:// 开头，请重输\033[0m"
                        fi
                    done
                fi

                while true; do
                    read -p "请输入SSH端口 [回车默认22，建议填写 1024 - 65535]：" ssh_port
                    if [ -z "$ssh_port" ]; then
                        ssh_port=22
                        break
                    elif [[ "$ssh_port" =~ ^[0-9]+$ ]] && [ "$ssh_port" -ge 1 ] && [ "$ssh_port" -le 65535 ]; then
                        break
                    else
                        echo -e "\033[31m❌ 只能填写数字，建议填写 1024 - 65535\033[0m"
                    fi
                done

                # ========== 选择登录方式 ==========
                while true; do
                    echo ""
                    echo "================ 选择登录方式 ================"
                    echo "1. 密码登录"
                    echo "2. SSH 公钥登录"
                    echo -e "\033[31m回车默认: 密码登录\033[0m"
                    echo "============================================="
                    read -p "请选择 [回车默认1]：" auth_opt
                    
                    if [ -z "$auth_opt" ]; then
                        auth_opt=1
                        break
                    fi
                    
                    if [ "$auth_opt" = "1" ] || [ "$auth_opt" = "2" ]; then
                        break
                    else
                        echo -e "\033[31m❌ 输入错误！请输入 1 或 2\033[0m"
                        read -p "按回车重新选择..."
                        continue
                    fi
                done

                # ========== 方式1: 密码登录 ==========
                if [ "$auth_opt" = "1" ]; then
                    read -p "请输入ROOT密码 [回车随机生成]：" user_pwd
                    if [ -z "$user_pwd" ]; then
                        user_pwd=$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 16)
                        echo -e "\033[32m✅ 已生成随机密码：$user_pwd\033[0m"
                    else
                        echo -e "\033[32m✅ 已设置自定义密码\033[0m"
                    fi
                    pwd_arg="--password '$user_pwd'"
                    ssh_key_arg=""
                    echo ""
                    echo "登录方式：密码登录"
                    echo "密码：$user_pwd"
                fi

                # ========== 方式2: SSH 公钥登录（自动识别用户名） ==========
                if [ "$auth_opt" = "2" ]; then
                    while true; do
                        echo ""
                        echo "---------------- SSH 公钥设置 ----------------"
                        echo "支持以下格式："
                        echo "  1. 直接粘贴公钥字符串"
                        echo "     ssh-rsa AAAAB3NzaC1yc2EAAA..."
                        echo "     ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA..."
                        echo "     ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAA..."
                        echo "  2. 公钥文件直链"
                        echo "     http://example.com/id_rsa.pub"
                        echo "     https://example.com/id_rsa.pub"
                        echo "  3. 从代码托管平台获取"
                        echo "     github:your_username"
                        echo "     gitlab:your_username"
                        echo "  4. 直接输入 GitHub 用户名（自动识别）"
                        echo "     例如: haha → 自动转换为 github:haha"
                        echo "------------------------------------------------"
                        echo -e "\033[31m输入 q 或 0 返回上一级菜单\033[0m"
                        echo "------------------------------------------------"
                        read -p "请输入SSH公钥：" ssh_key
                        
                        if [ "$ssh_key" = "q" ] || [ "$ssh_key" = "0" ]; then
                            echo -e "\033[33m⏭️  已取消，返回上一级菜单\033[0m"
                            read -p "按回车继续..."
                            continue 3
                        fi
                        
                        if [ -z "$ssh_key" ]; then
                            echo -e "\033[31m❌ 公钥不能为空！请重新输入\033[0m"
                            read -p "按回车重新输入..."
                            continue
                        fi
                        
                        # ========== 自动识别 GitHub/GitLab 用户名 ==========
                        # 如果输入的是纯用户名（只包含字母、数字、连字符），自动加上 github:
                        if [[ "$ssh_key" =~ ^[a-zA-Z0-9-]+$ ]]; then
                            ssh_key="github:$ssh_key"
                            echo -e "\033[32m✅ 自动识别为 GitHub 用户名，已转换为：$ssh_key\033[0m"
                        fi
                        
                        if [[ "$ssh_key" =~ ^(ssh-rsa|ssh-ed25519|ecdsa-sha2-nistp|http://|https://|github:|gitlab:) ]]; then
                            break
                        else
                            echo -e "\033[31m❌ 无效的公钥格式！\033[0m"
                            echo "  有效格式示例："
                            echo "  - ssh-rsa AAAAB3NzaC1yc2EAAA..."
                            echo "  - ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA..."
                            echo "  - ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAA..."
                            echo "  - http://example.com/key.pub"
                            echo "  - https://example.com/key.pub"
                            echo "  - github:your_username"
                            echo "  - gitlab:your_username"
                            echo "  - 直接输入用户名 (自动识别为 github:用户名)"
                            echo -e "\033[31m输入 q 或 0 返回上一级菜单\033[0m"
                            read -p "按回车重新输入..."
                            continue
                        fi
                    done
                    
                    ssh_key_arg="--ssh-key \"$ssh_key\""
                    pwd_arg=""
                    echo -e "\033[32m✅ 已设置SSH公钥（登录时使用密钥，无需密码）\033[0m"
                    echo ""
                    echo "登录方式：SSH 公钥登录"
                fi

                # ========== 构建并执行命令 ==========
                if [ -n "$gitcode_img" ]; then
                    cmd="bash reinstall.sh debian $d_ver --ci --img \"$gitcode_img\" --ssh-port $ssh_port"
                else
                    cmd="bash reinstall.sh debian $d_ver --ssh-port $ssh_port"
                fi
                [ -n "$pwd_arg" ] && cmd="$cmd $pwd_arg"
                [ -n "$ssh_key_arg" ] && cmd="$cmd $ssh_key_arg"

                echo ""
                echo "========================================="
                echo "准备执行安装命令："
                echo "$cmd"
                echo "========================================="
                
                read -p "确定执行？(回车默认y/q退出)：" confirm
                [ -z "$confirm" ] && confirm="y"
                if [ "$confirm" = "y" ]; then
                    eval "$cmd"
                    
                    echo ""
                    echo "✅ 安装准备完成！"
                    echo "版本：Debian $d_ver"
                    echo "端口：$ssh_port"
                    if [ "$auth_opt" = "1" ]; then
                        echo "密码：$user_pwd"
                        echo "登录方式：密码登录"
                    else
                        echo "公钥：已设置"
                        echo "登录方式：SSH 公钥登录"
                    fi
                    
                    read -p "回车重启，0 回滚，q 返回：" opt_final
                    if [ "$opt_final" = "q" ]; then
                        continue
                    elif [ "$opt_final" = "0" ]; then
                        bash reinstall.sh reset
                        read -p "回滚完成，按回车返回"
                    else
                        reboot
                    fi
                fi
                ;;

            4)
                clear
                if [ ! -f "reinstall.sh" ]; then
                    echo "❌ 错误：未找到 reinstall.sh，请先执行 1 或 2 下载脚本！"
                    read -p "按回车返回..."
                    continue
                fi
                echo "================ CentOS 版本 ================"
                echo "1. CentOS 9"
                echo -e "\033[31m2. CentOS 10 (默认)\033[0m"
                echo "q. 返回上一级菜单"
                
                read -p "请选择版本 [回车默认]：" ver
                if [ "$ver" = "q" ]; then
                    continue
                fi
                while true; do
                    if [ -z "$ver" ]; then
                        ver=2
                        break
                    elif [[ "$ver" =~ ^[1-2]$ ]]; then
                        break
                    else
                        echo -e "\033[31m❌ 输入错误！请输入 1-2 或 q 返回\033[0m"
                        read -p "请选择版本 [回车默认/q返回]：" ver
                        if [ "$ver" = "q" ]; then
                            continue 2
                        fi
                    fi
                done
                case $ver in
                    1) c_ver=9 ;;
                    2) c_ver=10 ;;
                esac

                while true; do
                    read -p "请输入SSH端口 [回车默认22，建议填写 1024 - 65535]：" ssh_port
                    if [ -z "$ssh_port" ]; then
                        ssh_port=22
                        break
                    elif [[ "$ssh_port" =~ ^[0-9]+$ ]] && [ "$ssh_port" -ge 1 ] && [ "$ssh_port" -le 65535 ]; then
                        break
                    else
                        echo -e "\033[31m❌ 只能填写数字，建议填写 1024 - 65535\033[0m"
                    fi
                done

                read -p "请输入ROOT密码 [回车随机生成]：" user_pwd
                if [ -z "$user_pwd" ]; then
                    user_pwd=$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 16)
                    echo -e "\033[32m✅ 已生成随机密码：$user_pwd\033[0m"
                fi

                echo -e "\n准备执行安装命令："
                echo "bash reinstall.sh centos $c_ver --ssh-port $ssh_port --password '$user_pwd'"
                read -p "确定执行？(回车默认y/q退出)：" confirm
                [ -z "$confirm" ] && confirm="y"
                if [ "$confirm" = "y" ]; then
                    bash reinstall.sh centos "$c_ver" --ssh-port "$ssh_port" --password "$user_pwd"
                    
                    echo ""
                    echo "✅ 安装准备完成！"
                    echo "版本：CentOS $c_ver"
                    echo "端口：$ssh_port"
                    echo "密码：$user_pwd"
                    
                    read -p "回车重启，0 回滚，q 返回：" opt_final
                    if [ "$opt_final" = "q" ]; then
                        continue
                    elif [ "$opt_final" = "0" ]; then
                        bash reinstall.sh reset
                        read -p "回滚完成，按回车返回"
                    else
                        reboot
                    fi
                fi
                ;;

            5)
                clear
                if [ ! -f "reinstall.sh" ]; then
                    echo "❌ 错误：未找到 reinstall.sh，请先执行 1 或 2 下载脚本！"
                    read -p "按回车返回..."
                    continue
                fi
                echo "================ OpenCloudOS 版本 ================"
                echo "1. OpenCloudOS 8.10"
                echo -e "\033[31m2. OpenCloudOS 9.6 (默认)\033[0m"
                echo "3. OpenCloudOS Stream 23"
                echo "q. 返回上一级菜单"

                read -p "请选择版本 [回车默认]：" ver
                if [ "$ver" = "q" ]; then
                    continue
                fi
                while true; do
                    if [ -z "$ver" ]; then
                        ver=2
                        break
                    elif [[ "$ver" =~ ^[1-3]$ ]]; then
                        break
                    else
                        echo -e "\033[31m❌ 输入错误！请输入 1-3 或 q 返回\033[0m"
                        read -p "请选择版本 [回车默认/q返回]：" ver
                        if [ "$ver" = "q" ]; then
                            continue 2
                        fi
                    fi
                done
                case $ver in
                    1) oc_url="https://mirrors.tencent.com/opencloudos/8.10/images/x86_64/OpenCloudOS-GenericCloud-8.10-20240729.0-20240730.1137-x86_64.qcow2" ;;
                    2) oc_url="https://mirrors.tencent.com/opencloudos/9/images/qcow2/x86_64/20261109.0/OpenCloudOS-GenericCloud-9.6-20261109.0.x86_64.qcow2" ;;
                    3) oc_url="https://mirrors.tencent.com/opencloudos-stream/releases/23/images/x86_64/OpenCloudOS-Stream-23-20251229-x86_64.qcow2" ;;
                esac

                read -p "请输入ROOT密码 [回车随机生成]：" user_pwd
                if [ -z "$user_pwd" ]; then
                    user_pwd=$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 16)
                    echo -e "\033[32m✅ 已生成随机密码：$user_pwd\033[0m"
                fi

                echo -e "\n准备执行安装命令："
                echo "bash reinstall.sh redhat --img \"$oc_url\""
                read -p "确定执行？(回车默认y/q退出)：" confirm
                [ -z "$confirm" ] && confirm="y"
                if [ "$confirm" = "y" ]; then
                    bash reinstall.sh redhat --img "$oc_url"
                    echo ""
                    echo "✅ OpenCloudOS 安装准备完成！"
                    read -p "回车重启，0 回滚，q 返回：" opt_final
                    if [ "$opt_final" = "0" ]; then
                        bash reinstall.sh reset
                        read -p "回滚完成，按回车返回"
                    elif [ "$opt_final" != "q" ]; then
                        reboot
                    fi
                fi
                ;;

            6)
                clear
                if [ ! -f "reinstall.sh" ]; then
                    echo "❌ 错误：未找到 reinstall.sh，请先执行 1 或 2 下载脚本！"
                    read -p "按回车返回..."
                    continue
                fi
                echo "================ Alibaba Cloud Linux 版本 ================"
                echo "1. Alibaba Cloud Linux 2 (1903)"
                echo "2. Alibaba Cloud Linux 3"
                echo -e "\033[31m3. Alibaba Cloud Linux 4 (默认)\033[0m"
                echo "q. 返回上一级菜单"
                
                read -p "请选择版本 [回车默认]：" ver
                if [ "$ver" = "q" ]; then
                    continue
                fi
                while true; do
                    if [ -z "$ver" ]; then
                        ver=3
                        break
                    elif [[ "$ver" =~ ^[1-3]$ ]]; then
                        break
                    else
                        echo -e "\033[31m❌ 输入错误！请输入 1-3 或 q 返回\033[0m"
                        read -p "请选择版本 [回车默认/q返回]：" ver
                        if [ "$ver" = "q" ]; then
                            continue 2
                        fi
                    fi
                done
                case $ver in
                    1) a_url="https://alinux2.oss-cn-hangzhou.aliyuncs.com/aliyun_2_1903_x64_20G_nocloud_alibase_20230103.qcow2" ;;
                    2) a_url="https://alinux3.oss-cn-hangzhou.aliyuncs.com/aliyun_3_x64_20G_nocloud_alibase_20260625.qcow2" ;;
                    3) a_url="https://alinux4.oss-cn-beijing.aliyuncs.com/images/aliyun_4_x64_20G_nocloud_alibase_20260430.qcow2" ;;
                esac

                echo -e "\n准备执行安装命令："
                echo "bash reinstall.sh redhat --img \"$a_url\""
                read -p "确定执行？(回车默认y/q退出)：" confirm
                [ -z "$confirm" ] && confirm="y"
                if [ "$confirm" = "y" ]; then
                    bash reinstall.sh redhat --img "$a_url"
                    echo ""
                    echo "✅ Alibaba Cloud Linux 安装准备完成！"
                    read -p "回车重启，0 回滚，q 返回：" opt_final
                    if [ "$opt_final" = "0" ]; then
                        bash reinstall.sh reset
                        read -p "回滚完成，按回车返回"
                    elif [ "$opt_final" != "q" ]; then
                        reboot
                    fi
                fi
                ;;

            7)
                clear
                if [ ! -f "reinstall.sh" ]; then
                    echo "❌ 错误：未找到 reinstall.sh，请先执行 1 或 2 下载脚本！"
                    read -p "按回车返回..."
                    continue
                fi
                echo "================ TencentOS Server 版本 ================"
                echo "1. TencentOS 2.4"
                echo "2. TencentOS 3.1"
                echo "3. TencentOS 3.3"
                echo "4. TencentOS 4.2"
                echo "5. TencentOS 4.4"
                echo -e "\033[31m6. TencentOS 4.6 (默认)\033[0m"
                echo "q. 返回上一级菜单"
                
                read -p "请选择版本 [回车默认]：" ver
                if [ "$ver" = "q" ]; then
                    continue
                fi
                while true; do
                    if [ -z "$ver" ]; then
                        ver=6
                        break
                    elif [[ "$ver" =~ ^[1-6]$ ]]; then
                        break
                    else
                        echo -e "\033[31m❌ 输入错误！请输入 1-6 或 q 返回\033[0m"
                        read -p "请选择版本 [回车默认/q返回]：" ver
                        if [ "$ver" = "q" ]; then
                            continue 2
                        fi
                    fi
                done
                case $ver in
                    1) t_url="https://mirrors.tencent.com/tlinux/2.4/images/x86_64/qcow2/TencentOS-Server-2.4-5.4.119-19.0009.3-20220425-x86_64.qcow2.bz2" ;;
                    2) t_url="https://mirrors.tencent.com/tlinux/3.1/images/x86_64/tlinux3.1-64bit-5.4.119-19.0009.1-20220217.qcow2.bz2" ;;
                    3) t_url="https://mirrors.tencent.com/tlinux/3.3/images/qcow2/x86_64/20260702.0/TencentOS-Server-GenericCloud-3.3-20260702.0.x86_64.qcow2" ;;
                    4) t_url="https://mirrors.tencent.com/tlinux/4.2/images/x86_64/TencentOS-Server-GenericCloud-4.2-20250120.2.x86_64.qcow2" ;;
                    5) t_url="https://mirrors.tencent.com/tlinux/4.4/images/qcow2/x86_64/TencentOS-Server-GenericCloud-4.4-20260126.0.x86_64.qcow2" ;;
                    6) t_url="https://mirrors.tencent.com/tlinux/4.6/images/qcow2/x86_64/20261109.0/TencentOS-Server-GenericCloud-4.6-20261109.0.x86_64.qcow2" ;;
                esac

                echo -e "\n准备执行安装命令："
                echo "bash reinstall.sh redhat --img \"$t_url\""
                read -p "确定执行？(回车默认y/q退出)：" confirm
                [ -z "$confirm" ] && confirm="y"
                if [ "$confirm" = "y" ]; then
                    bash reinstall.sh redhat --img "$t_url"
                    echo ""
                    echo "✅ TencentOS Server 安装准备完成！"
                    read -p "回车重启，0 回滚，q 返回：" opt_final
                    if [ "$opt_final" = "0" ]; then
                        bash reinstall.sh reset
                        read -p "回滚完成，按回车返回"
                    elif [ "$opt_final" != "q" ]; then
                        reboot
                    fi
                fi
                ;;

            8)
                clear
                if [ ! -f "reinstall.sh" ]; then
                    echo "❌ 错误：未找到 reinstall.sh，请先执行 1 或 2 下载脚本！"
                    read -p "按回车返回..."
                    continue
                fi
                echo "================ Alpine Linux 版本 ================"
                echo "1. Alpine 3.22"
                echo "2. Alpine 3.23"
                echo "3. Alpine 3.24"
                echo -e "\033[31m4. Alpine 3.25 (默认)\033[0m"
                echo "q. 返回上一级菜单"
                
                read -p "请选择版本 [回车默认]：" ver
                if [ "$ver" = "q" ]; then
                    continue
                fi
                while true; do
                    if [ -z "$ver" ]; then
                        ver=4
                        break
                    elif [[ "$ver" =~ ^[1-4]$ ]]; then
                        break
                    else
                        echo -e "\033[31m❌ 输入错误！请输入 1-4 或 q 返回\033[0m"
                        read -p "请选择版本 [回车默认/q返回]：" ver
                        if [ "$ver" = "q" ]; then
                            continue 2
                        fi
                    fi
                done
                case $ver in
                    1) a_ver=3.22 ;;
                    2) a_ver=3.23 ;;
                    3) a_ver=3.24 ;;
                    4) a_ver=3.25 ;;
                esac

                while true; do
                    read -p "请输入SSH端口 [回车默认22，建议填写 1024 - 65535]：" ssh_port
                    if [ -z "$ssh_port" ]; then
                        ssh_port=22
                        break
                    elif [[ "$ssh_port" =~ ^[0-9]+$ ]] && [ "$ssh_port" -ge 1 ] && [ "$ssh_port" -le 65535 ]; then
                        break
                    else
                        echo -e "\033[31m❌ 只能填写数字，建议填写 1024 - 65535\033[0m"
                    fi
                done

                read -p "请输入ROOT密码 [回车随机生成]：" user_pwd
                if [ -z "$user_pwd" ]; then
                    user_pwd=$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 16)
                    echo -e "\033[32m✅ 已生成随机密码：$user_pwd\033[0m"
                fi

                echo -e "\n准备执行安装命令："
                echo "bash reinstall.sh alpine $a_ver --ssh-port $ssh_port --password '$user_pwd'"
                read -p "确定执行？(回车默认y/q退出)：" confirm
                [ -z "$confirm" ] && confirm="y"
                if [ "$confirm" = "y" ]; then
                    bash reinstall.sh alpine "$a_ver" --ssh-port "$ssh_port" --password "$user_pwd"
                    
                    echo ""
                    echo "✅ 安装准备完成！"
                    echo "版本：Alpine $a_ver"
                    echo "端口：$ssh_port"
                    echo "密码：$user_pwd"
                    
                    read -p "回车重启，0 回滚，q 返回：" opt_final
                    if [ "$opt_final" = "q" ]; then
                        continue
                    elif [ "$opt_final" = "0" ]; then
                        bash reinstall.sh reset
                        read -p "回滚完成，按回车返回"
                    else
                        reboot
                    fi
                fi
                ;;

            9)
                clear
                if [ ! -f "reinstall.sh" ]; then
                    echo "❌ 错误：未找到 reinstall.sh，请先执行 1 或 2 下载脚本！"
                    read -p "按回车返回..."
                    continue
                fi
                bash reinstall.sh fnos
                echo ""
                echo "✅ 飞牛系统 FNOS 安装准备完成"
                read -p "按回车返回..."
                ;;

            10)
                clear
                if [ ! -f "reinstall.sh" ]; then
                    echo "❌ 错误：未找到 reinstall.sh，请先执行 1 或 2 下载脚本！"
                    read -p "按回车返回..."
                    continue
                fi
                while true
                do
                    clear
                    echo "================ 安装 Win 系统 ================"
                    echo "1. Win11"
                    echo "2. Win10"
                    echo "3. Win LTSC"
                    echo "4. Windows Server"
                    echo "q. 返回上一级菜单"
                    echo "============================================="
                    read -p "请选择 Windows 版本：" win_opt
                    [ -z "$win_opt" ] && continue
                    [ "$win_opt" = "q" ] && break

                    if [ "$win_opt" = "1" ]; then
                        win11_menu
                    elif [ "$win_opt" = "2" ]; then
                        win10_menu
                    elif [ "$win_opt" = "3" ]; then
                        ltsc_menu
                    elif [ "$win_opt" = "4" ]; then
                        winserver_menu
                    else
                        echo "❌ 输入错误"
                        sleep 1
                        continue
                    fi
                done
                ;;

            11)
                clear
                if [ ! -f "reinstall.sh" ]; then
                    echo "❌ 错误：未找到 reinstall.sh，请先执行 1 或 2 下载脚本！"
                    read -p "按回车返回..."
                    continue
                fi
                echo "================ 自定义 DD Win 系统 ================"
                read -p "请输入镜像直链(https)：" img_url
                if [ -z "$img_url" ]; then
                    echo "❌ 链接不能为空！"
                    read -p "回车返回"
                    continue
                fi

                while true; do
                    read -p "请输入 SSH 端口 [回车默认22，安装期间观察日志用]：" ssh_port
                    if [ -z "$ssh_port" ]; then
                        ssh_port=22
                        break
                    elif [[ "$ssh_port" =~ ^[0-9]+$ ]] && [ "$ssh_port" -ge 1 ] && [ "$ssh_port" -le 65535 ]; then
                        break
                    else
                        echo -e "\033[31m❌ 只能填写数字\033[0m"
                    fi
                done

                while true; do
                    read -p "请输入 RDP 端口 [回车默认3389，仅限Windows]：" rdp_port
                    if [ -z "$rdp_port" ]; then
                        rdp_port=3389
                        break
                    elif [[ "$rdp_port" =~ ^[0-9]+$ ]] && [ "$rdp_port" -ge 1 ] && [ "$rdp_port" -le 65535 ]; then
                        break
                    else
                        echo -e "\033[31m❌ 只能填写数字\033[0m"
                    fi
                done

                cmd="bash reinstall.sh dd --img \"$img_url\" --ssh-port $ssh_port --rdp-port $rdp_port"
                echo -e "\n拼接完成的命令："
                echo "$cmd"
                read -p "确定执行？(y默认回车/q退出)：" confirm
                [ -z "$confirm" ] && confirm="y"
                if [ "$confirm" = "y" ]; then
                    eval "$cmd"
                    echo -e "\n✅ 自定义 DD 已启动"
                    read -p "回车重启 / 0 回滚 / q 返回：" opt_final
                    if [ "$opt_final" = "0" ]; then
                        bash reinstall.sh reset
                        read -p "回滚完成"
                    elif [ "$opt_final" != "q" ]; then
                        reboot
                    fi
                fi
                ;;

            12)
                ubuntu_cloud_flow
                ;;
            13)
                debian_cloud_flow
                ;;

            *)
                echo -e "\033[31m❌ 输入错误，请重新选择\033[0m"
                sleep 1
                ;;
        esac
    done
}

win11_menu() {
    while true
    do
        clear
        echo "================ Win11 版本选择 ================"
        echo "1. 26H1（2026年3月更新）"
        echo "2. 25H2（2026年3月更新）"
        echo "3. 24H2（2026年3月更新）"
        echo "4. 23H2（2025年10月更新）"
        echo "q. 返回上一级菜单"
        echo "============================================="
        read -p "请选择 Win11 版本：" w11_ver
        [ -z "$w11_ver" ] && continue
        [ "$w11_ver" = "q" ] && return

        # 版本选择循环
        while true; do
            if [[ "$w11_ver" =~ ^[1-4]$ ]]; then
                break
            else
                echo -e "\033[31m❌ 输入错误！请输入 1-4 或 q 返回\033[0m"
                read -p "请选择 Win11 版本 [q返回]：" w11_ver
                [ -z "$w11_ver" ] && continue
                [ "$w11_ver" = "q" ] && return
            fi
        done

        # 子版本选择（专业版/企业版等）
        clear
        echo "=========== Win11 版本选择 ==========="
        echo "1. 专业版"
        echo "2. 专业教育版"
        echo "3. 专业工作站版"
        echo "4. 家庭版"
        echo "5. 家庭单语言版"
        echo "6. 教育版"
        echo "7. 企业版"
        echo "q. 返回"
        read -p "请选择系统版本：" w11_type
        [ -z "$w11_type" ] && continue
        [ "$w11_type" = "q" ] && continue

        # 子版本合法性校验
        while true; do
            if [[ "$w11_type" =~ ^[1-7]$ ]]; then
                break
            else
                echo -e "\033[31m❌ 输入错误！请输入 1-7 或 q 返回\033[0m"
                read -p "请选择系统版本 [q返回]：" w11_type
                [ -z "$w11_type" ] && continue
                [ "$w11_type" = "q" ] && continue 2
            fi
        done

        # 根据版本号与类型，设置镜像名与磁力链接
        case $w11_ver in
            1) # 26H1
                case $w11_type in
                    1) img_name="Windows 11 Pro"; iso_link="magnet:?xt=urn:btih:a2082ea53b3d9e99cb278fc38ef1fad47e9691c4" ;;
                    2) img_name="Windows 11 Pro Education"; iso_link="magnet:?xt=urn:btih:a2082ea53b3d9e99cb278fc38ef1fad47e9691c4" ;;
                    3) img_name="Windows 11 Pro for Workstations"; iso_link="magnet:?xt=urn:btih:a2082ea53b3d9e99cb278fc38ef1fad47e9691c4" ;;
                    4) img_name="Windows 11 Home"; iso_link="magnet:?xt=urn:btih:a2082ea53b3d9e99cb278fc38ef1fad47e9691c4" ;;
                    5) img_name="Windows 11 Home Single Language"; iso_link="magnet:?xt=urn:btih:a2082ea53b3d9e99cb278fc38ef1fad47e9691c4" ;;
                    6) img_name="Windows 11 Education"; iso_link="magnet:?xt=urn:btih:a2082ea53b3d9e99cb278fc38ef1fad47e9691c4" ;;
                    7) img_name="Windows 11 Enterprise"; iso_link="magnet:?xt=urn:btih:ab42183f9828e58296377af50443faec5a4a3f9d" ;;
                esac
                ;;
            2) # 25H2
                case $w11_type in
                    1) img_name="Windows 11 Pro"; iso_link="magnet:?xt=urn:btih:ca92771f321a5e312c8e5bdd705fe0754d9f41bd" ;;
                    2) img_name="Windows 11 Pro Education"; iso_link="magnet:?xt=urn:btih:ca92771f321a5e312c8e5bdd705fe0754d9f41bd" ;;
                    3) img_name="Windows 11 Pro for Workstations"; iso_link="magnet:?xt=urn:btih:ca92771f321a5e312c8e5bdd705fe0754d9f41bd" ;;
                    4) img_name="Windows 11 Home"; iso_link="magnet:?xt=urn:btih:ca92771f321a5e312c8e5bdd705fe0754d9f41bd" ;;
                    5) img_name="Windows 11 Home Single Language"; iso_link="magnet:?xt=urn:btih:ca92771f321a5e312c8e5bdd705fe0754d9f41bd" ;;
                    6) img_name="Windows 11 Education"; iso_link="magnet:?xt=urn:btih:ca92771f321a5e312c8e5bdd705fe0754d9f41bd" ;;
                    7) img_name="Windows 11 Enterprise"; iso_link="magnet:?xt=urn:btih:17cd950640b1cb221b5b12a691187fdad7876a46" ;;
                esac
                ;;
            3) # 24H2
                case $w11_type in
                    1) img_name="Windows 11 Pro"; iso_link="magnet:?xt=urn:btih:e012314b7491e2b411a632f057837bbe26b52793" ;;
                    2) img_name="Windows 11 Pro Education"; iso_link="magnet:?xt=urn:btih:e012314b7491e2b411a632f057837bbe26b52793" ;;
                    3) img_name="Windows 11 Pro for Workstations"; iso_link="magnet:?xt=urn:btih:e012314b7491e2b411a632f057837bbe26b52793" ;;
                    4) img_name="Windows 11 Home"; iso_link="magnet:?xt=urn:btih:e012314b7491e2b411a632f057837bbe26b52793" ;;
                    5) img_name="Windows 11 Home Single Language"; iso_link="magnet:?xt=urn:btih:e012314b7491e2b411a632f057837bbe26b52793" ;;
                    6) img_name="Windows 11 Education"; iso_link="magnet:?xt=urn:btih:e012314b7491e2b411a632f057837bbe26b52793" ;;
                    7) img_name="Windows 11 Enterprise"; iso_link="magnet:?xt=urn:btih:5bbb56fe09984149de872ba95e49cfcf40c82611" ;;
                esac
                ;;
            4) # 23H2
                case $w11_type in
                    1) img_name="Windows 11 Pro"; iso_link="magnet:?xt=urn:btih:448ab82f9050b1a7a66ab5425c005eb58dbe3e39" ;;
                    2) img_name="Windows 11 Pro Education"; iso_link="magnet:?xt=urn:btih:448ab82f9050b1a7a66ab5425c005eb58dbe3e39" ;;
                    3) img_name="Windows 11 Pro for Workstations"; iso_link="magnet:?xt=urn:btih:448ab82f9050b1a7a66ab5425c005eb58dbe3e39" ;;
                    4) img_name="Windows 11 Home"; iso_link="magnet:?xt=urn:btih:448ab82f9050b1a7a66ab5425c005eb58dbe3e39" ;;
                    5) img_name="Windows 11 Home Single Language"; iso_link="magnet:?xt=urn:btih:448ab82f9050b1a7a66ab5425c005eb58dbe3e39" ;;
                    6) img_name="Windows 11 Education"; iso_link="magnet:?xt=urn:btih:448ab82f9050b1a7a66ab5425c005eb58dbe3e39" ;;
                    7) img_name="Windows 11 Enterprise"; iso_link="magnet:?xt=urn:btih:a851073c49368a93987618418f719d809020ec81" ;;
                esac
                ;;
        esac

        # 输入管理员密码（随机生成）
        read -p "请输入管理员密码 [回车随机生成]：" user_pwd
        if [ -z "$user_pwd" ]; then
            user_pwd=$(tr -dc 'A-Za-z0-9!@#$%^&*' </dev/urandom | head -c 16)
            echo -e "\033[32m✅ 已生成随机密码：$user_pwd\033[0m"
        fi

        # 输入RDP端口（默认3389）
        while true; do
            read -p "请输入 RDP 端口 [默认3389，系统远程端口]：" rdp_port
            if [ -z "$rdp_port" ]; then
                rdp_port=3389
                break
            elif [[ "$rdp_port" =~ ^[0-9]+$ ]] && [ "$rdp_port" -ge 1 ] && [ "$rdp_port" -le 65535 ]; then
                break
            else
                echo -e "\033[31m❌ 只能填写数字 1-65535\033[0m"
            fi
        done

        # 输入SSH端口（默认22，仅安装日志）
        while true; do
            read -p "请输入 SSH 端口 [默认22，仅安装期间观察日志用]：" ssh_port
            if [ -z "$ssh_port" ]; then
                ssh_port=22
                break
            elif [[ "$ssh_port" =~ ^[0-9]+$ ]] && [ "$ssh_port" -ge 1 ] && [ "$ssh_port" -le 65535 ]; then
                break
            else
                echo -e "\033[31m❌ 只能填写数字 1-65535\033[0m"
            fi
        done

        # 拼接最终命令
        cmd="bash reinstall.sh windows --image-name \"$img_name\" --iso \"$iso_link\" --password \"$user_pwd\" --rdp-port $rdp_port --ssh-port $ssh_port"

        echo -e "\n======== 最终拼接命令 ========"
        echo "$cmd"
        echo "=============================="
        read -p "确定执行？(y默认回车/q退出)：" confirm
        [ -z "$confirm" ] && confirm="y"
        if [ "$confirm" = "y" ]; then
            eval "$cmd"
            echo -e "\n✅ Win11 安装准备完成！"
            echo "版本：$img_name"
            echo "远程端口：$rdp_port"
            echo "日志端口：$ssh_port"
            echo "密码：$user_pwd"
            read -p "回车重启 / 0 回滚 / q 返回：" opt_final
            if [ "$opt_final" = "0" ]; then
                bash reinstall.sh reset
                read -p "回滚完成，回车继续"
            elif [ "$opt_final" != "q" ]; then
                reboot
            fi
        fi
    done
}

win10_menu() {
    while true
    do
        clear
        echo "================ Win10 版本选择 ================"
        echo "1. 专业版"
        echo "2. 专业教育版"
        echo "3. 专业工作站版"
        echo "4. 家庭版"
        echo "5. 家庭单语言版"
        echo "6. 教育版"
        echo "7. 企业版"
        echo "q. 返回上一级菜单"
        echo "============================================="
        read -p "请选择 Win10 版本：" w10_ver
        [ -z "$w10_ver" ] && continue
        [ "$w10_ver" = "q" ] && return

        # 版本校验
        while true; do
            if [[ "$w10_ver" =~ ^[1-7]$ ]]; then
                break
            else
                echo -e "\033[31m❌ 输入错误！请输入 1-7 或 q 返回\033[0m"
                read -p "请选择 Win10 版本 [q返回]：" w10_ver
                [ -z "$w10_ver" ] && continue
                [ "$w10_ver" = "q" ] && return
            fi
        done

        # 版本 + 镜像名 + 磁力链接
        case $w10_ver in
            1)
                img_name="Windows 10 Pro"
                iso_link="magnet:?xt=urn:btih:3a8a09a5aae8aca84d3990ce62a2c664e2ef5892"
                ;;
            2)
                img_name="Windows 10 Pro Education"
                iso_link="magnet:?xt=urn:btih:3a8a09a5aae8aca84d3990ce62a2c664e2ef5892"
                ;;
            3)
                img_name="Windows 10 Pro for Workstations"
                iso_link="magnet:?xt=urn:btih:3a8a09a5aae8aca84d3990ce62a2c664e2ef5892"
                ;;
            4)
                img_name="Windows 10 Home"
                iso_link="magnet:?xt=urn:btih:3a8a09a5aae8aca84d3990ce62a2c664e2ef5892"
                ;;
            5)
                img_name="Windows 10 Home Single Language"
                iso_link="magnet:?xt=urn:btih:3a8a09a5aae8aca84d3990ce62a2c664e2ef5892"
                ;;
            6)
                img_name="Windows 10 Education"
                iso_link="magnet:?xt=urn:btih:3a8a09a5aae8aca84d3990ce62a2c664e2ef5892"
                ;;
            7)
                img_name="Windows 10 Enterprise"
                iso_link="magnet:?xt=urn:btih:792c213da858c15828f98d965c3aeb7ef63daf95"
                ;;
        esac

        # 密码：回车自动生成，否则用输入的
        read -p "请输入管理员密码 [回车随机生成]：" user_pwd
        if [ -z "$user_pwd" ]; then
            user_pwd=$(tr -dc 'A-Za-z0-9!@#$%^&*' </dev/urandom | head -c 16)
            echo -e "\033[32m✅ 已生成随机密码：$user_pwd\033[0m"
        fi

        # RDP 端口（默认3389，系统远程端口）
        read -p "请输入 RDP 端口 [默认3389，系统远程端口]：" rdp_port
        [ -z "$rdp_port" ] && rdp_port="3389"

        # SSH 端口（默认22，仅安装日志）
        read -p "请输入 SSH 端口 [默认22，仅安装期间观察日志用]：" ssh_port
        [ -z "$ssh_port" ] && ssh_port="22"

        # 拼接命令
        cmd="bash reinstall.sh windows --image-name \"$img_name\" --iso \"$iso_link\" --password \"$user_pwd\" --rdp-port $rdp_port --ssh-port $ssh_port"

        echo -e "\n======== 最终拼接命令 ========"
        echo "$cmd"
        echo "=============================="
        read -p "确定执行？(y默认回车/q退出)：" confirm
        [ -z "$confirm" ] && confirm="y"

        if [ "$confirm" = "y" ]; then
            eval "$cmd"
            echo -e "\n✅ Win10 安装准备完成！"
            echo "版本：$img_name"
            echo "远程端口：$rdp_port"
            echo "日志端口：$ssh_port"
            echo "密码：$user_pwd"
            read -p "回车重启 / 0 回滚 / q 返回：" opt_final

            if [ "$opt_final" = "0" ]; then
                bash reinstall.sh reset
                read -p "回滚完成，回车继续"
            elif [ "$opt_final" != "q" ]; then
                reboot
            fi
        fi
    done
}

ltsc_menu() {
    while true
    do
        clear
        echo "================ Win LTSC 版本选择 ================"
        echo "1. Windows 10 Enterprise LTSC 2021"
        echo "2. Windows 11 Enterprise LTSC 2024"
        echo "q. 返回上一级菜单"
        echo "=================================================="
        read -p "请选择 LTSC 版本：" ltsc_ver
        [ -z "$ltsc_ver" ] && continue
        [ "$ltsc_ver" = "q" ] && return

        # 版本校验
        while true; do
            if [[ "$ltsc_ver" =~ ^[1-2]$ ]]; then
                break
            else
                echo -e "\033[31m❌ 输入错误！请输入 1-2 或 q 返回\033[0m"
                read -p "请选择 LTSC 版本 [q返回]：" ltsc_ver
                [ -z "$ltsc_ver" ] && continue
                [ "$ltsc_ver" = "q" ] && return
            fi
        done

        # 版本 + 镜像名 + 磁力链接
        case $ltsc_ver in
            1)
                img_name="Windows 10 Enterprise LTSC 2021"
                iso_link="magnet:?xt=urn:btih:3a8a09a5aae8aca84d3990ce62a2c664e2ef5892"
                ;;
            2)
                img_name="Windows 11 Enterprise LTSC 2024"
                iso_link="magnet:?xt=urn:btih:b84e74c1dbcc88a02c5b24a6f84383f353a2e1dd"
                ;;
        esac

        # 密码：回车自动生成，否则手动输入
        read -p "请输入管理员密码 [回车随机生成]：" user_pwd
        if [ -z "$user_pwd" ]; then
            user_pwd=$(tr -dc 'A-Za-z0-9!@#$%^&*' </dev/urandom | head -c 16)
            echo -e "\033[32m✅ 已生成随机密码：$user_pwd\033[0m"
        fi

        # RDP 端口（默认3389，系统远程端口）
        read -p "请输入 RDP 端口 [默认3389，系统远程端口]：" rdp_port
        [ -z "$rdp_port" ] && rdp_port="3389"

        # SSH 端口（默认22，仅安装期间观察日志用）
        read -p "请输入 SSH 端口 [默认22，仅安装期间观察日志用]：" ssh_port
        [ -z "$ssh_port" ] && ssh_port="22"

        # 拼接命令
        cmd="bash reinstall.sh windows --image-name \"$img_name\" --iso \"$iso_link\" --password \"$user_pwd\" --rdp-port $rdp_port --ssh-port $ssh_port"

        echo -e "\n======== 最终拼接命令 ========"
        echo "$cmd"
        echo "=============================="
        read -p "确定执行？(y默认回车/q退出)：" confirm
        [ -z "$confirm" ] && confirm="y"

        if [ "$confirm" = "y" ]; then
            eval "$cmd"
            echo -e "\n✅ LTSC 安装准备完成！"
            echo "版本：$img_name"
            echo "远程端口：$rdp_port"
            echo "日志端口：$ssh_port"
            echo "密码：$user_pwd"
            read -p "回车重启 / 0 回滚 / q 返回：" opt_final

            if [ "$opt_final" = "0" ]; then
                bash reinstall.sh reset
                read -p "回滚完成，回车继续"
            elif [ "$opt_final" != "q" ]; then
                reboot
            fi
        fi
    done
}

winserver_menu() {
    while true
    do
        clear
        echo "================ Windows Server 版本选择 ================"
        echo "1. Windows Server 2025 数据中心版"
        echo "2. Windows Server 2022 数据中心版"
        echo "3. Windows Server 2019 数据中心版"
        echo "4. Windows Server 2016 数据中心版"
        echo "5. Windows Server 2012 R2 数据中心版"
        echo "q. 返回上一级菜单"
        echo "========================================================="
        read -p "请选择 Server 版本：" srv_ver
        [ -z "$srv_ver" ] && continue
        [ "$srv_ver" = "q" ] && return

        # 版本校验
        while true; do
            if [[ "$srv_ver" =~ ^[1-5]$ ]]; then
                break
            else
                echo -e "\033[31m❌ 输入错误！请输入 1-5 或 q 返回\033[0m"
                read -p "请选择 Server 版本 [q返回]：" srv_ver
                [ -z "$srv_ver" ] && continue
                [ "$srv_ver" = "q" ] && return
            fi
        done

        # 版本 + 镜像名 + ISO 链接 严格按你提供的内容
        case $srv_ver in
            1)
                img_name="Windows Server 2025 SERVERDATACENTER"
                iso_link="https://go.microsoft.com/fwlink/?linkid=2345732"
                ;;
            2)
                img_name="Windows Server 2022 SERVERDATACENTER"
                iso_link="https://go.microsoft.com/fwlink/p/?LinkID=2195280"
                ;;
            3)
                img_name="Windows Server 2019 SERVERDATACENTER"
                iso_link="https://go.microsoft.com/fwlink/p/?LinkID=2195167"
                ;;
            4)
                img_name="Windows Server 2016 SERVERDATACENTER"
                iso_link="https://go.microsoft.com/fwlink/p/?LinkID=2195174"
                ;;
            5)
                img_name="Windows Server 2012 R2 SERVERDATACENTER"
                iso_link="https://go.microsoft.com/fwlink/p/?LinkID=2195443"
                ;;
        esac

        # 密码：回车自动生成，否则手动输入
        read -p "请输入管理员密码 [回车随机生成]：" user_pwd
        if [ -z "$user_pwd" ]; then
            user_pwd=$(tr -dc 'A-Za-z0-9!@#$%^&*' </dev/urandom | head -c 16)
            echo -e "\033[32m✅ 已生成随机密码：$user_pwd\033[0m"
        fi

        # RDP 端口（默认3389，系统远程端口）
        read -p "请输入 RDP 端口 [默认3389，系统远程端口]：" rdp_port
        [ -z "$rdp_port" ] && rdp_port="3389"

        # SSH 端口（默认22，仅安装期间观察日志用）
        read -p "请输入 SSH 端口 [默认22，仅安装期间观察日志用]：" ssh_port
        [ -z "$ssh_port" ] && ssh_port="22"

        # 拼接命令
        cmd="bash reinstall.sh windows --image-name \"$img_name\" --iso \"$iso_link\" --password \"$user_pwd\" --rdp-port $rdp_port --ssh-port $ssh_port"

        echo -e "\n======== 最终拼接命令 ========"
        echo "$cmd"
        echo "=============================="
        read -p "确定执行？(y默认回车/q退出)：" confirm
        [ -z "$confirm" ] && confirm="y"

        if [ "$confirm" = "y" ]; then
            eval "$cmd"
            echo -e "\n✅ Windows Server 安装准备完成！"
            echo "版本：$img_name"
            echo "远程端口：$rdp_port"
            echo "日志端口：$ssh_port"
            echo "密码：$user_pwd"
            read -p "回车重启 / 0 回滚 / q 返回：" opt_final

            if [ "$opt_final" = "0" ]; then
                bash reinstall.sh reset
                read -p "回滚完成，回车继续"
            elif [ "$opt_final" != "q" ]; then
                reboot
            fi
        fi
    done
}
