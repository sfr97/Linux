# 用途：菜单7：Linux 一键换源


# 菜单7 Linux一键换源主循环
mirror_run() {
    while true; do
        clear
        echo "=== 软件源列表 ==="
        echo "1. Linux中科大源（速度上推荐）"
        echo "2. 腾讯云（腾讯云服务使用）"
        echo "3. 阿里云（地域兼推荐）"
        echo "4. 南京大学（软件源推荐）"
        echo "5. 中科院（速度上推荐）"
        echo "6. 火山引擎（软件源推荐）"
        echo "7. Linux中国大陆源"
        echo "8. Linux中国大陆教育网"
        echo "9. Linux境外以及海外地区"
        echo "q. 返回上级菜单"
        echo "===================="
        read -p "请输入选项: " other_choice
        case $other_choice in
            1)
                bash <(curl -sSL https://linuxmirrors.cn/main.sh) --source mirrors.ustc.edu.cn
                read -p "执行完成，按回车继续..."
                ;;
            2)
                bash <(curl -sSL https://linuxmirrors.cn/main.sh) --source mirrors.tencentyun.com
                read -p "执行完成，按回车继续..."
                ;;
            3)
                bash <(curl -sSL https://linuxmirrors.cn/main.sh) --source developer.aliyun.com/mirror
                read -p "执行完成，按回车继续..."
                ;;
            4)
                bash <(curl -sSL https://linuxmirrors.cn/main.sh) --source mirrors.nju.edu.cn
                read -p "执行完成，按回车继续..."
                ;;
            5)
                bash <(curl -sSL https://linuxmirrors.cn/main.sh) --source mirror.iscas.ac.cn
                read -p "执行完成，按回车继续..."
                ;;
            6)
                bash <(curl -sSL https://linuxmirrors.cn/main.sh) --source developer.volcengine.com/mirror
                read -p "执行完成，按回车继续..."
                ;;
            7)
                bash <(curl -sSL https://linuxmirrors.cn/main.sh)
                read -p "执行完成，按回车继续..."
                ;;
            8)
                bash <(curl -sSL https://linuxmirrors.cn/main.sh) --edu
                read -p "执行完成，按回车继续..."
                ;;
            9)
                bash <(curl -sSL https://linuxmirrors.cn/main.sh) --abroad
                read -p "执行完成，按回车继续..."
                ;;
            q)
                echo -e "${GREEN}返回上级菜单${NC}"
                sleep 1
                clear
                break
                ;;
            *)
                echo -e "${RED}无效选项${NC}"
                sleep 1
                ;;
        esac
    done
}

