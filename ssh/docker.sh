# 用途：Docker 管理菜单：安装 / 状态查看 / 容器管理
# -*- docker 模块：由 Linux.sh 拆分而来，被主脚本 source，勿单独执行 -*-

get_docker_stats() {
    if ! command -v docker &> /dev/null; then
        echo -e "${RED}Docker 未安装${NC}"
        return
    fi
    container_running=$(docker ps -q | wc -l)
    container_total=$(docker ps -a -q | wc -l)
    image_count=$(docker images -q | wc -l)
    network_count=$(docker network ls -q | wc -l)
    volume_count=$(docker volume ls -q | wc -l)
    echo -e "✅ 环境已安装"
    echo -e "📦 容器: ${container_total} 个 (运行中: ${container_running})"
    echo -e "🖼️  镜像: ${image_count} 个"
    echo -e "🌐 网络: ${network_count} 个"
    echo -e "📁 卷:   ${volume_count} 个"
}

install_docker() {
    # 中科大源安装Docker
    bash <(curl -sSL https://linuxmirrors.cn/docker.sh) --source mirrors.ustc.edu.cn/docker-ce --source-registry "hub.rat.dev,docker.1ms.run,docker.xuanyuan.me,docker.duoduo.page,gh.duoduo.page" --protocol http --use-intranet-source true --install-latest true --close-firewall true --ignore-backup-tips
    echo -e "\n${GREEN}Docker安装成功，自动检测IP配置镜像加速${NC}"

    # 内置自动获取IP、配置镜像逻辑
    local country
    country=$(curl -s -m 3 ipinfo.io/country 2>/dev/null)
    if [ "$country" = "CN" ]; then
        echo -e "${GREEN}检测到国内服务器，写入多组镜像加速源${NC}"
        cat > /etc/docker/daemon.json << EOF
{
  "registry-mirrors": [
	"https://docker.1ms.run",
	"https://docker.m.ixdev.cn",
	"https://hub.rat.dev",
	"https://dockerproxy.net",
	"https://docker-registry.nmqu.com",
	"https://docker.amingg.com",
	"https://docker.hlmirror.com",
	"https://hub1.nat.tf",
	"https://hub2.nat.tf",
	"https://hub3.nat.tf",
	"https://docker.m.daocloud.io",
	"https://docker.kejilion.pro",
	"https://docker.367231.xyz",
	"https://hub1.nat.tf",
	"https://dockerproxy.cool",
	"https://docker.apiba.cn",
	"https://proxy.vvvv.ee"
  ]
}
EOF
        systemctl daemon-reload
        systemctl restart docker
        echo -e "${GREEN}镜像源配置完成，Docker已重启生效${NC}"
    else
        echo "海外服务器或无法查询IP归属，跳过镜像配置"
    fi
}

docker_images() {
    while true; do
        clear
        echo "Docker镜像列表"
        echo ""
        echo "镜像名称                      镜像ID          磁盘占用      内容大小        额外信息"
        echo "-------------------------------------------------------------------------------------------------------------"
        docker images --format "{{.Repository}}|{{.ID}}|{{.Size}}|{{.Size}}|{{.Tag}}" | while IFS='|' read repo id size csize tag; do
            id_short=$(echo "$id" | cut -c1-12)
            printf "%-30s %-15s %-12s %-15s %s\n" "$repo" "$id_short" "$size" "$csize" "$tag"
        done

        echo ""
        echo "镜像操作"
        echo "------------------------------------------------"
        echo "1. 获取指定镜像                3. 删除指定镜像"
        echo "2. 更新指定镜像                4. 删除所有镜像"
        echo "------------------------------------------------"
        echo "q. 返回上一级菜单"
        echo "------------------------------------------------"
        read -p "请输入你的选择: " opt

        case $opt in
            1)
                read -p "请输入镜像名称 (直接回车返回): " img
                [ -z "$img" ] && { echo -e "\n已返回"; press_any_key_to_continue; continue; }
                docker pull "$img"
                press_any_key_to_continue
                ;;
            2)
                read -p "请输入镜像名称 (直接回车返回): " img
                [ -z "$img" ] && { echo -e "\n已返回"; press_any_key_to_continue; continue; }
                docker pull "$img"
                press_any_key_to_continue
                ;;
            3)
                read -p "请输入镜像ID/名称 (直接回车返回): " img
                [ -z "$img" ] && { echo -e "\n已返回"; press_any_key_to_continue; continue; }
                docker rmi -f "$img"
                press_any_key_to_continue
                ;;
            4)
                docker rmi -f $(docker images -q) 2>/dev/null
                echo "所有镜像已删除"
                press_any_key_to_continue
                ;;
            q) break ;;
            *) echo -e "\n输入错误！"; sleep 1 ;;
        esac
    done
}

docker_container() {
    while true; do
        clear
        echo -e "${PURPLE}======= Docker 容器管理 =======${NC}"
        echo "Docker容器列表"
        echo "容器ID          容器名称              状态                          端口"
        echo "-------------------------------------------------------------------------------------------------------------------------"
        docker ps -a --format "{{.ID}}|{{.Names}}|{{.Status}}|{{.Ports}}" | while IFS='|' read cid name status ports; do
            cid_short=$(echo "$cid" | cut -c1-12)
            printf "%-16s %-20s %-30s %s\n" "$cid_short" "$name" "$status" "$ports"
        done
        
        echo ""
        echo "容器操作"
        echo "------------------------"
        echo "1. 创建新的容器"
        echo "------------------------"
        echo "2. 启动指定容器             6. 启动所有容器"
        echo "3. 停止指定容器             7. 停止所有容器"
        echo "4. 删除指定容器             8. 删除所有容器"
        echo "5. 重启指定容器             9. 重启所有容器"
        echo "------------------------"
        echo "11. 进入指定容器           12. 查看容器日志"
        echo "13. 查看容器网络           14. 查看容器占用"
        echo "------------------------"
        echo "15. 开启容器端口访问       16. 关闭容器端口访问"
        echo "------------------------"
        echo "q. 返回上级菜单"
        read -p "请选择操作: " cont_choice

        case $cont_choice in
            1)
                read -p "请输入镜像名称 (直接回车返回)：" cont_img
                if [ -z "$cont_img" ]; then
                    echo -e "\n已返回"
                    press_any_key_to_continue
                    continue
                fi
                
                read -p "请输入容器名称 (直接回车返回)：" cont_name
                if [ -z "$cont_name" ]; then
                    echo -e "\n已返回"
                    press_any_key_to_continue
                    continue
                fi
                
                docker run -d --name $cont_name $cont_img
                press_any_key_to_continue
                ;;
            2)
                read -p "请输入容器ID/名称 (直接回车返回)：" cid
                if [ -z "$cid" ]; then
                    echo -e "\n已返回"
                    press_any_key_to_continue
                    continue
                fi
                docker start $cid
                press_any_key_to_continue
                ;;
            3)
                read -p "请输入容器ID/名称 (直接回车返回)：" cid
                if [ -z "$cid" ]; then
                    echo -e "\n已返回"
                    press_any_key_to_continue
                    continue
                fi
                docker stop $cid
                press_any_key_to_continue
                ;;
            4)
                read -p "请输入容器ID/名称 (直接回车返回)：" cid
                if [ -z "$cid" ]; then
                    echo -e "\n已返回"
                    press_any_key_to_continue
                    continue
                fi
                docker rm -f $cid
                press_any_key_to_continue
                ;;
            5)
                read -p "请输入容器ID/名称 (直接回车返回)：" cid
                if [ -z "$cid" ]; then
                    echo -e "\n已返回"
                    press_any_key_to_continue
                    continue
                fi
                docker restart $cid
                press_any_key_to_continue
                ;;
            6)
                docker start $(docker ps -a -q)
                echo "所有容器已启动"
                press_any_key_to_continue
                ;;
            7)
                docker stop $(docker ps -a -q)
                echo "所有容器已停止"
                press_any_key_to_continue
                ;;
            8)
                docker rm -f $(docker ps -a -q)
                echo "所有容器已删除"
                press_any_key_to_continue
                ;;
            9)
                docker restart $(docker ps -a -q)
                echo "所有容器已重启"
                press_any_key_to_continue
                ;;
            11)
                read -p "请输入容器ID/名称 (直接回车返回)：" cid
                if [ -z "$cid" ]; then
                    echo -e "\n已返回"
                    press_any_key_to_continue
                    continue
                fi
                docker exec -it $cid /bin/bash
                press_any_key_to_continue
                ;;
            12)
                read -p "请输入容器ID/名称 (直接回车返回)：" cid
                if [ -z "$cid" ]; then
                    echo -e "\n已返回"
                    press_any_key_to_continue
                    continue
                fi
                docker logs $cid
                press_any_key_to_continue
                ;;
            13)
                clear
                echo "容器ID        容器名称        网络名称        容器IP"
                echo "------------------------------------------------------------"
                docker ps -a --format "{{.ID}} {{.Names}}" | while read cid name; do
                    cid_short=$(echo "$cid" | cut -c1-12)
                    net=$(docker inspect -f '{{range $key, $value := .NetworkSettings.Networks}}{{$key}}{{end}}' $cid 2>/dev/null)
                    ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' $cid 2>/dev/null)
                    printf "%-13s %-15s %-15s %-15s\n" "$cid_short" "$name" "$net" "$ip"
                done
                press_any_key_to_continue
                ;;
            14)
                clear
                echo "容器ID        名称            CPU%     内存使用/上限     内存%      网络IO         磁盘IO         PIDs"
                echo "----------------------------------------------------------------------------------------------------------------"
                docker stats --no-stream --format "{{.Container}}|{{.Name}}|{{.CPUPerc}}|{{.MemUsage}}|{{.MemPerc}}|{{.NetIO}}|{{.BlockIO}}|{{.PIDs}}" | while IFS='|' read cid name cpu mem mem_perc net block pid; do
                    cid_short=$(echo "$cid" | cut -c1-12)
                    printf "%-12s %-16s %-8s %-18s %-8s %-14s %-14s %s\n" "$cid_short" "$name" "$cpu" "$mem" "$mem_perc" "$net" "$block" "$pid"
                done
                press_any_key_to_continue
                ;;
            15)
                read -p "请输入容器ID/名称 (直接回车返回)：" cid
                if [ -z "$cid" ]; then
                    echo -e "\n已返回"
                    press_any_key_to_continue
                    continue
                fi
                iptables -I DOCKER-USER -i eth0 -o docker0 -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT
                iptables -I DOCKER-USER -i eth0 -o docker0 -d $(docker inspect --format '{{.NetworkSettings.IPAddress}}' $cid) -j ACCEPT
                echo "端口访问已开启"
                press_any_key_to_continue
                ;;
            16)
                read -p "请输入容器ID/名称 (直接回车返回)：" cid
                if [ -z "$cid" ]; then
                    echo -e "\n已返回"
                    press_any_key_to_continue
                    continue
                fi
                iptables -D DOCKER-USER -i eth0 -o docker0 -d $(docker inspect --format '{{.NetworkSettings.IPAddress}}' $cid) -j ACCEPT
                echo "端口访问已关闭"
                press_any_key_to_continue
                ;;
            q) break ;;
            *) echo -e "${RED}无效选项${NC}"; sleep 1 ;;
        esac
    done
}

docker_clean() {
    clear
    echo -e "${PURPLE}========= Docker 一键清理 =========${NC}"
    echo -e "${YELLOW}⚠️  将清理：停止的容器、悬空镜像、无用网络、无用数据卷${NC}"
    read -p "确定执行清理吗？(y/N): " confirm
    if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
        echo -e "${GREEN}正在清理...${NC}"
        docker system prune -a --volumes -f
        echo -e "${GREEN}✅ 清理完成！${NC}"
    else
        echo -e "${BLUE}已取消清理${NC}"
    fi
    sleep 2
}

enable_docker_ipv6() {
    clear
    echo -e "${PURPLE}========= 开启 Docker IPv6 =========${NC}"
    
    # 写入标准 IPv6 配置
    cat > /etc/docker/daemon.json << EOF
{
    "ipv6": true,
    "fixed-cidr-v6": "fd00::/80",
    "ip6tables": true
}
EOF

    # 重启 Docker
    systemctl daemon-reload
    systemctl restart docker

    echo -e "${GREEN}✅ Docker IPv6 已开启并重启完成${NC}"
    sleep 2
}

disable_docker_ipv6() {
    clear
    echo -e "${PURPLE}========= 关闭 Docker IPv6 =========${NC}"
    
    # 删除 IPv6 配置
    rm -f /etc/docker/daemon.json
    systemctl daemon-reload
    systemctl restart docker

    echo -e "${GREEN}✅ Docker IPv6 已关闭${NC}"
    sleep 2
}

docker_backup_restore() {
    while true; do
        clear
        echo "------------------------------"
        echo "    Docker备份/迁移/还原工具"
        echo "------------------------------"
        echo -e "${CYAN}当前备份列表：${NC}"
        if ls -d /tmp/docker_backup_* 1>/dev/null 2>&1; then
            ls -1d /tmp/docker_backup_*
        else
            echo "无备份"
        fi
        echo "------------------------------"
        echo "1. 备份docker项目"
        echo "2. 迁移docker项目"
        echo "3. 还原docker项目"
        echo "4. 删除docker项目的备份文件"
        echo "------------------------------"
        echo "q. 返回上一级选单"
        echo "------------------------------"
        read -p "请选择: " opt

        case $opt in
            1)
                clear
                echo "------------------------------"
                echo "    Docker备份/迁移/还原工具"
                echo "------------------------------"
                echo -e "${CYAN}正在备份 Docker 容器...${NC}"
                docker ps --format "{{.Names}}"
                read -p "请输入要备份的容器名（多个空格分隔，回车备份全部运行中容器）: " containers

                # 空输入 = 备份全部
                if [ -z "$containers" ]; then
                    containers=$(docker ps --format "{{.Names}}")
                else
                    # 校验输入的容器是否存在
                    for container in $containers; do
                        if ! docker ps --format "{{.Names}}" | grep -q "^$container$"; then
                            echo -e "${RED}错误：容器 [$container] 不存在或未运行！${NC}"
                            read -p "按任意键返回..."
                            continue 2  # 跳出到外层循环，回到菜单
                        fi
                    done
                fi

                timestamp=$(date +%Y%m%d_%H%M%S)

                if [ -z "$containers" ]; then
                    backup_dir="/tmp/docker_backup_all_${timestamp}"
                    echo -e "${GREEN}已选择：备份全部容器${NC}"
                else
                    backup_dir="/tmp/docker_backup_${containers}_${timestamp}"
                fi

                mkdir -p "$backup_dir"
                echo -e "${GREEN}备份容器: $containers${NC}"

                for container in $containers; do
                    echo -e "${GREEN}检测到 $container 是 docker-compose 容器${NC}"
                    compose_path=$(docker inspect "$container" | grep -oP '(?<=Compose Project: ).*' | head -1)
                    if [ -z "$compose_path" ]; then
                        compose_path="/opt/1panel/apps/halo/$container"
                    fi
                    echo -e "${GREEN}Compose 项目 [$container] 已打包: $compose_path${NC}"
                    # 再次校验路径是否存在
                    if [ ! -d "$compose_path" ]; then
                        echo -e "${YELLOW}警告：容器 [$container] 的 Compose 路径 [$compose_path] 不存在，跳过打包${NC}"
                    else
                        cp -r "$compose_path" "$backup_dir/"
                    fi
                done

                echo -e "${GREEN}备份 /home/docker 下的文件...${NC}"
                tar -zcf "$backup_dir/home_docker_files.tar.gz" /home/docker 2>/dev/null
                echo -e "${GREEN}/home/docker 下的文件已打包到: $backup_dir/home_docker_files.tar.gz${NC}"

                cat > "$backup_dir/docker_restore.sh" << EOF
#!/bin/bash
cd "\$(dirname "\$0")" || exit 1
echo "正在还原 Docker 备份..."

if [ -f "home_docker_files.tar.gz" ]; then
    tar -zxf home_docker_files.tar.gz -C /
fi

for project_dir in */; do
    if [ -f "\$project_dir/docker-compose.yml" ]; then
        echo "启动项目: \$project_dir"
        cd "\$project_dir" || continue
        docker-compose up -d
        cd - > /dev/null || exit
    fi
done

systemctl restart docker
echo "还原完成！"
EOF
                chmod +x "$backup_dir/docker_restore.sh"

                echo -e "${GREEN}备份完成: $backup_dir${NC}"
                echo -e "${GREEN}可用还原脚本: $backup_dir/docker_restore.sh${NC}"
                echo -e "${GREEN}操作完成${NC}"
                read -p "按任意键继续..."
                ;;

            2)
                clear
                echo "------------------------------"
                echo "    Docker备份/迁移/还原工具"
                echo "------------------------------"
                echo -e "${CYAN}当前备份列表：${NC}"
                if ls -d /tmp/docker_backup_* 1>/dev/null 2>&1; then
                    ls -1d /tmp/docker_backup_*
                else
                    echo "无备份"
                fi
                echo ""
                read -p "请输入要迁移的备份目录: " backup_dir
                if [ ! -d "$backup_dir" ]; then
                    echo -e "${RED}备份目录不存在${NC}"
                else
                    read -p "目标服务器IP: " target_ip
                    read -p "目标服务器SSH端口 [默认22]: " target_port
                    target_port=${target_port:-22}
                    read -p "目标服务器SSH用户名 [默认root]: " target_user
                    target_user=${target_user:-root}

                    echo -e "${YELLOW}传输备份中...${NC}"
                    scp -P "$target_port" -r "$backup_dir" "$target_user@$target_ip:/tmp/"
                    echo -e "${GREEN}操作完成${NC}"
                fi
                read -p "按任意键继续..."
                ;;

            3)
                clear
                echo "------------------------------"
                echo "    Docker备份/迁移/还原工具"
                echo "------------------------------"
                echo -e "${CYAN}当前备份列表：${NC}"
                if ls -d /tmp/docker_backup_* 1>/dev/null 2>&1; then
                    ls -1d /tmp/docker_backup_*
                else
                    echo "无备份"
                fi
                echo ""
                read -p "请输入要还原的备份目录: " backup_dir

                if [ ! -d "$backup_dir" ]; then
                    echo -e "${RED}备份目录不存在${NC}"
                    read -p "按任意键继续..."
                    continue
                fi

                echo -e "${GREEN}开始检查容器状态...${NC}"

                for inspect_file in "$backup_dir"/*_inspect.json; do
                    [ -f "$inspect_file" ] || continue
                    container=$(basename "$inspect_file" | sed 's/_inspect.json//')

                    echo -e "\n[*] 检查容器：$container"

                    if docker ps --format "{{.Names}}" | grep -q "^$container$"; then
                        echo -e "${YELLOW}⚠️  容器 [$container] 正在运行，还原会失败${NC}"
                        read -p "是否强制停止并还原？[y=确认, 回车=取消]：" confirm
                        confirm=${confirm:-n}

                        if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
                            echo -e "${YELLOW}正在停止容器：$container${NC}"
                            docker stop "$container"
                        else
                            echo -e "${BLUE}已取消还原容器 [$container]${NC}"
                        fi
                    else
                        echo -e "${GREEN}容器 [$container] 已停止，可以直接还原${NC}"
                    fi
                done

                echo -e "\n${CYAN}正在还原数据文件...${NC}"
                if [ -f "$backup_dir/home_docker_files.tar.gz" ]; then
                    tar -zxf "$backup_dir/home_docker_files.tar.gz" -C /
                    echo -e "${GREEN}✅ /home/docker 数据还原成功${NC}"
                fi

                if ls "$backup_dir"/*/docker-compose.yml 1>/dev/null 2>&1; then
                    for compose_dir in "$backup_dir"/*/; do
                        [ -d "$compose_dir" ] || continue
                        project=$(basename "$compose_dir")
                        target="/opt/1panel/apps/halo/$project"
                        mkdir -p "$target"
                        cp -rf "$compose_dir"/* "$target"/
                        echo -e "${GREEN}✅ 项目 [$project] 已还原${NC}"
                    done
                fi

                echo -e "\n${GREEN}操作完成${NC}"
                read -p "按任意键继续..."
                ;;

            4)
                clear
                echo "------------------------------"
                echo "    删除备份文件"
                echo "------------------------------"
                echo -e "${CYAN}当前备份列表：${NC}"
                ls -1d /tmp/docker_backup_* 2>/dev/null || echo "无备份"
                echo "------------------------------"
                echo "1. 删除指定目录的备份"
                echo "2. 删除所有备份"
                echo "------------------------------"
                read -p "请选择删除方式 [1/2]: " del_opt

                if [ "$del_opt" = "1" ]; then
                    echo ""
                    read -p "请输入要删除的备份目录: " backup_dir
                    if [ ! -d "$backup_dir" ]; then
                        echo -e "${RED}目录不存在${NC}"
                    else
                        read -p "⚠️  确定删除？[y=确认, 回车取消]: " confirm
                        confirm=${confirm:-n}
                        if [[ "$confirm" == "y" ]]; then
                            rm -rf "$backup_dir"
                            echo -e "${GREEN}✅ 删除成功${NC}"
                        else
                            echo -e "${BLUE}已取消${NC}"
                        fi
                    fi
                elif [ "$del_opt" = "2" ]; then
                    echo ""
                    echo -e "${YELLOW}⚠️  确定要删除所有备份？此操作不可恢复！${NC}"
                    read -p "请输入 y 确认删除: " confirm
                    if [[ "$confirm" == "y" ]]; then
                        rm -rf /tmp/docker_backup_*
                        echo -e "${GREEN}✅ 所有备份已删除${NC}"
                    else
                        echo -e "${BLUE}已取消${NC}"
                    fi
                else
                    echo -e "${RED}无效选项${NC}"
                fi

                echo -e "\n${GREEN}操作完成${NC}"
                read -p "按任意键继续..."
                ;;

            q)
                break
                ;;

            *)
                echo -e "${RED}无效选项${NC}"
                sleep 1
                ;;
        esac
    done
}

uninstall_docker() {
    clear
    echo -e "${PURPLE}========= 卸载 Docker 环境 =========${NC}"
    echo -e "${YELLOW}⚠️  警告：会删除 容器/镜像/数据/配置！${NC}"
    read -p "确定卸载？(y/N): " confirm

    if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
        systemctl stop docker
        systemctl stop containerd
        
        # 卸载
        apt purge -y docker-ce docker-ce-cli containerd.io
        apt autoremove -y
        
        # 删除数据
        rm -rf /var/lib/docker
        rm -rf /var/lib/containerd
        rm -rf /etc/docker

        echo -e "${GREEN}✅ Docker 已完全卸载${NC}"
    else
        echo -e "${BLUE}已取消卸载${NC}"
    fi
    sleep 2
}

docker_menu() {
    while true; do
        clear
        echo -e "${PURPLE}========= Docker 管理 =========${NC}"
        get_docker_stats
        echo "------------------------"
        echo "1) 安装 Docker"
        echo "2) 更换镜像加速器"
        echo "3) Docker 镜像管理"
        echo "4) Docker 容器管理"
        echo "5) 一键清理无用容器/镜像/网络/数据卷"
        echo "6) 开启 Docker-IPv6 访问"
        echo "7) 关闭 Docker-IPv6 访问"
        echo "8) Docker 备份/迁移/还原工具"
        echo "9) 卸载 Docker 环境"
        echo "q) 返回主菜单"
        read -p "请选择: " docker_choice
        case $docker_choice in
            1) install_docker ;;
            2) bash <(curl -sSL https://linuxmirrors.cn/docker.sh) --only-registry ;;
            3) docker_images ;;
            4) docker_container ;;
            5) docker_clean ;;
            6) enable_docker_ipv6 ;;
            7) disable_docker_ipv6 ;;
            8) docker_backup_restore ;;
            9) uninstall_docker ;;
            q) break ;;
            *) echo -e "${RED}无效选项${NC}"; sleep 1 ;;
        esac
    done
}
