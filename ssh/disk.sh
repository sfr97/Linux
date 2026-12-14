# 用途：硬盘大全菜单：分区 / 格式化 / 挂载 / 文件传输
# -*- disk 模块：由 Linux.sh 拆分而来，被主脚本 source，勿单独执行 -*-

file_transfer_menu() {
    clear
    echo "=== 硬盘大全菜单 ==="
    echo "1. 一键上传文件到远程服务器"
    echo "2. 一键从远程服务器下载文件"
    echo "3. 一键查看所有硬盘分区信息(挂载前建议查看)"
    echo "4. 一键自定义挂载数据盘"
    echo "5. 一键自定义卸载数据盘"
    echo "6. 一键自定义格式化数据盘"
    echo "7. 一键修复硬盘分区超级坏块"
    echo "8. 一键设置开机启动脚本"
    echo "9. 一键查询关键词文件内容(可用于审查违规)"
    echo "10. 一键查看SSH历史输入命令"
    echo "11. 一键清空SSH历史输入命令"
    echo "q. 返回上级菜单"
}

upload_file() {
    read -p "远程IP: " remote_ip
    read -p "用户: " user
    read -p "远程路径: " path
    read -p "本地文件: " file
    scp $file $user@$remote_ip:$path
    echo "上传完成"
    read -p "按回车返回"
}

download_file() {
    read -p "远程IP: " remote_ip
    read -p "用户: " user
    read -p "远程文件: " file
    read -p "本地路径: " path
    scp $user@$remote_ip:$file $path
    echo "下载完成"
    read -p "按回车返回"
}

mount_data_disk() {
    # 检测唯一数据盘（排除系统盘 sda/vda）
    disk=$(lsblk -dn -o NAME | grep -E 'sd[b-z]|vd[b-z]' | head -n 1)
    if [ -z "$disk" ]; then
        echo -e "${YELLOW}未检测到数据盘，正在返回主菜单${NC}"
        sleep 1
        return
    fi
    dev="/dev/$disk"

    read -p "请输入挂载点目录[默认：/opt]: " mount_point
    mount_point=${mount_point:-"/opt"}
    echo "请选择fstab配置方式："
    echo "  1) 设备路径"
    echo "  2) UUID（默认）"
    read -p "请输入选项编号(默认2): " uuid_choice
    uuid_choice=${uuid_choice:-2}

    mkdir -p "$mount_point"
    umount -l "$dev" >/dev/null 2>&1
    mount "$dev" "$mount_point"

    if [ "$uuid_choice" = "1" ]; then
        echo "$dev $mount_point ext4 defaults 0 0" >> /etc/fstab
    else
        UUID=$(blkid -s UUID -o value "$dev" 2>/dev/null)
        if [ -n "$UUID" ]; then
            echo "UUID=$UUID $mount_point ext4 defaults 0 0" >> /etc/fstab
        else
            echo "$dev $mount_point ext4 defaults 0 0" >> /etc/fstab
        fi
    fi
    echo -e "\033[32m✅ 挂载完成！\033[0m"
    read -p "按回车返回"
}

umount_data_disk() {
    # 自动识别真实数据盘（排除系统盘 sda/vda）
    disk=$(lsblk -dn -o NAME | grep -E 'sd[b-z]|vd[b-z]' | head -n1)
    if [ -z "$disk" ] || [ ! -b "/dev/$disk" ]; then
        echo -e "${YELLOW}未检测到数据盘${NC}"
        sleep 1
        return
    fi
    dev="/dev/$disk"

    # 【自动识别挂载点】核心代码
    mount_point=$(mount | grep "$dev" | awk '{print $3}' | head -n1)

    # 判断是否挂载
    if [ -z "$mount_point" ] || ! mountpoint -q "$mount_point"; then
        echo -e "${YELLOW}❌ $dev 没有挂载，无需卸载${NC}"
        sleep 1
        return
    fi

    # 自动卸载（无需输入！）
    umount -l "$mount_point" >/dev/null 2>&1
    sed -i "\|$mount_point|d" /etc/fstab

    echo -e "\033[32m✅ 自动识别挂载点：$mount_point${NC}"
    echo -e "\033[32m✅ 卸载成功！${NC}"
    sleep 1
}

format_data_disk() {
    # 1. 自动识别真实数据盘（排除系统盘 sda/vda，仅匹配 sd[b-z] 或 vd[b-z]）
    disk=$(lsblk -dn -o NAME | grep -E 'sd[b-z]|vd[b-z]' | head -n1)

    # 2. 检查是否识别到有效数据盘
    if [ -z "$disk" ] || [ ! -b "/dev/$disk" ]; then
        echo -e "${YELLOW}⚠️ 未检测到有效数据盘，正在返回主菜单${NC}"
        sleep 1
        return
    fi
    dev="/dev/$disk"

    # 3. 双重安全警告（防止误操作）
    echo -e "\033[31m=====================================================\033[0m"
    echo -e "\033[31m⚠️  危险操作：即将格式化硬盘 $dev \033[0m"
    echo -e "\033[31m⚠️  此盘所有数据将永久丢失，不可恢复！\033[0m"
    echo -e "\033[31m=====================================================\033[0m"

    # 4. 用户确认（默认n，防止手滑回车误操作）
    read -p "确定要格式化 $dev 吗？(y/n 默认n): " confirm
    confirm=${confirm:-n}
    if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
        echo -e "${YELLOW}✅ 已取消格式化${NC}"
        sleep 1
        return
    fi

    # 5. 强制卸载（解决"已挂载无法格式化"的报错）
    umount -l "$dev" >/dev/null 2>&1

    # 6. 执行格式化（ext4格式，-F强制覆盖）
    mkfs.ext4 -F "$dev"

    # 7. 完成提示
    echo -e "\033[32m✅ 格式化完成！\033[0m"
    read -p "按回车返回"
}

repair_badblocks() {
    read -p "请输入要修复坏块的硬盘分区（例如：/dev/sdb1）：" partition
    echo "开始修复硬盘分区坏块..."
    fs_type=$(lsblk -no FSTYPE "$partition" 2>/dev/null)
    case "$fs_type" in
        xfs)
            if ! command -v xfs_repair >/dev/null 2>&1; then
                echo "未找到 xfs_repair，正在安装 xfsprogs..."
                DEBIAN_FRONTEND=noninteractive apt-get install -y xfsprogs
            fi
            command -v xfs_repair >/dev/null 2>&1 && xfs_repair "$partition" || echo -e "${RED}xfs_repair 不可用，未执行修复${NC}"
            ;;
        ext2|ext3|ext4)
            e2fsck -y "$partition"
            ;;
        "")
            echo -e "${RED}无法识别分区 $partition 的文件系统，未执行修复${NC}"
            ;;
        *)
            echo -e "${RED}文件系统 $fs_type 无对应修复工具，未执行修复${NC}"
            ;;
    esac
    echo "修复流程结束"
    read -p "按回车返回"
}

custom_script() {
    read -p "请输入自定义脚本的内容: " script_content
    echo "$script_content" > ~/my.sh
    chmod +x ~/my.sh
    echo "已保存 ~/my.sh"
    read -p "按回车返回"
}

review_files_custom() {
    read -p "请输入要搜索的目录路径：" directory_path
    if [ -d "$directory_path" ]; then
        read -p "请输入关键词：" keyword
        grep -rl "$keyword" "$directory_path"
    else
        echo "输入的路径不是有效的目录"
    fi
    read -p "按回车返回"
}

view_history() {
    echo "查看历史记录..."
    [ -f ~/.bash_history ] && cat ~/.bash_history || echo "没有找到历史记录文件。"
    read -p "按回车返回"
}

clear_history() {
    sed -i '1d' ~/.bash_history
    > ~/.bash_history
    history -c
    echo "历史记录已清空。"
    read -p "按回车返回"
}


# 菜单3 主循环
disk_run() {
    while true; do
        file_transfer_menu
        read -p "请输入选项: " file_transfer_choice
        case $file_transfer_choice in
            1) upload_file ;; 2) download_file ;;
            3) clear; echo -e "${GREEN}=== 硬盘分区信息 ===${NC}"; fdisk -l; echo -e "\n${GREEN}=== 硬盘使用情况 ===${NC}"; df -h; read -p "按回车返回" ;;
            4) mount_data_disk ;; 5) umount_data_disk ;; 6) format_data_disk ;; 7) repair_badblocks ;;
            8) custom_script ;; 9) review_files_custom ;; 10) view_history ;; 11) clear_history ;;
            q) break ;; *) echo -e "${RED}无效选项${NC}"; sleep 1 ;;
        esac
    done
}

