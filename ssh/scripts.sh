# 用途：菜单4：优秀脚本（广受好评）合集主循环


# 菜单4 优秀脚本主循环
scripts_run() {
    while true
    do
        clear
        echo "=== 其他选项菜单 ==="
        echo "1. TcpQuality质量检测脚本(ibsgss)"
        echo "2. 境内测试VPS(nodequality)"
        echo "3. 官方NodeQuality测试"
        echo "4. 融合怪测试(境内)"
        echo "5. 融合怪测试"
        echo "6. 科技Lion脚本"
        echo "7. BBR v3 终极优化脚本(Eric86777)bbr"
        echo "8. Geekbench测试"
        echo "9. 三网回程路由测试(zhanghanyun)"
        echo "10. 流媒体平台及游戏区域限制测试(1-stream)最常用"
        echo "11. 流媒体平台及游戏区域限制测试(lmc999)准确度高"
        echo "12. 3X-UI"
        echo "13. 3X-UI(境内)"
        echo "q. 返回上级菜单"
        echo "===================="
        read -p "请输入选项: " other_choice
        case $other_choice in
       1)
           bash <(curl -fsSL https://raw.githubusercontent.com/ibsgss/TcpQuality/main/runTcpQuality.sh);;
       2)
           bash <(wget -qO- https://cnb.cool/sfr97/Linux/-/git/raw/main/ssh/nodequality.sh);;
       3)
           bash <(curl -sL https://run.NodeQuality.com);;
       4)
           export noninteractive=true && export CN=true && curl -L https://cnb.cool/sfr97/Linux/-/git/raw/main/ssh/goecs.sh -o goecs.sh && chmod +x goecs.sh && ./goecs.sh install && goecs;;
       5)
           curl -L https://gitlab.com/spiritysdx/za/-/raw/main/ecs.sh -o ecs.sh && chmod +x ecs.sh && bash ecs.sh;;
       6)
           bash <(curl -sL kejilion.sh);;
       7)
           bash <(curl -q -fsSL "https://raw.githubusercontent.com/Eric86777/vps-tcp-tune/refs/heads/main/install-alias.sh?$(date +%s)")
           source ~/.bashrc
        ;;
       8)
           bash <(curl -fsSL https://cnb.cool/sfr97/Linux/-/git/raw/main/ssh/Geekbench.sh);;
       9)
           curl https://raw.githubusercontent.com/zhanghanyun/backtrace/main/install.sh -sSf | sh;;
       10)
             bash <(curl -L -s https://github.com/1-stream/RegionRestrictionCheck/raw/main/check.sh);;
       11)
             bash <(curl -L -s check.unlock.media);;
       12)
             bash <(curl -Ls https://raw.githubusercontent.com/mhsanaei/3x-ui/master/install.sh);;
       13)
             bash <(curl -Ls https://cnb.cool/sfr97/Linux/-/git/raw/main/3x-ui/install.sh);;
           q)
               break
               ;;
            esac
            read -p "按回车键继续..."
    done
}

