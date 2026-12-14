# 用途：面板安装菜单：1Panel / 宝塔 / acepanel / 小皮
# -*- panels 模块：由 Linux.sh 拆分而来，被主脚本 source，勿单独执行 -*-

menu_v1_install(){
while true;do
clear
echo "========================================="
echo "             v1 版本安装菜单             "
echo "========================================="
echo "1. v1 Ubuntu 安装"
echo "2. v1 Debian 安装"
echo "3. v1 RedHat / CentOS 安装"
echo "4. v1 openEuler / 其他系统安装"
echo "5. v1 升级脚本"
echo "q. 返回上一级"
echo "========================================="
read -p "请选择 v1 安装方式 [回车返回/q退出]：" v1
[ -z "$v1" ] && break; [ "$v1" = "q" ] && break
case $v1 in
1)
clear;echo "========== v1 Ubuntu 安装 =========="
echo "1) 正式版  2) 开心版  q) 返回"
read -p "选择：" v1ub
[ -z "$v1ub" ] || [ "$v1ub" = "q" ] && continue
if [ "$v1ub" = "1" ];then curl -sSL https://resource.fit2cloud.com/1panel/package/quick_start.sh -o quick_start.sh && sudo bash quick_start.sh;fi
if [ "$v1ub" = "2" ];then curl -sSL https://resource.1panel.sb/1panel/package/quick_start.sh -o quick_start.sh && sudo bash quick_start.sh;fi
read -p "回车返回...";
;;
2)
clear;echo "========== v1 Debian 安装 =========="
echo "1) 正式版  2) 开心版  q) 返回"
read -p "选择：" v1de
[ -z "$v1de" ] || [ "$v1de" = "q" ] && continue
if [ "$v1de" = "1" ];then curl -sSL https://resource.fit2cloud.com/1panel/package/quick_start.sh -o quick_start.sh && bash quick_start.sh;fi
if [ "$v1de" = "2" ];then curl -sSL https://resource.1panel.sb/1panel/package/quick_start.sh -o quick_start.sh && bash quick_start.sh;fi
read -p "回车返回...";
;;
3)
clear;echo "======== v1 CentOS/RedHat 安装 ========"
echo "1) 正式版  2) 开心版  q) 返回"
read -p "选择：" v1rh
[ -z "$v1rh" ] || [ "$v1rh" = "q" ] && continue
if [ "$v1rh" = "1" ];then curl -sSL https://resource.fit2cloud.com/1panel/package/quick_start.sh -o quick_start.sh && sh quick_start.sh;fi
if [ "$v1rh" = "2" ];then curl -sSL https://resource.1panel.sb/1panel/package/quick_start.sh -o quick_start.sh && sh quick_start.sh;fi
read -p "回车返回...";
;;
4)
clear;echo "====== v1 openEuler / 其他安装 ======"
echo "1) 正式版  2) 开心版  q) 返回"
read -p "选择：" v1ot
[ -z "$v1ot" ] || [ "$v1ot" = "q" ] && continue
if [ "$v1ot" = "1" ];then curl -sSL https://resource.fit2cloud.com/1panel/package/quick_start.sh -o quick_start.sh && sh quick_start.sh;fi
if [ "$v1ot" = "2" ];then curl -sSL https://resource.1panel.sb/1panel/package/quick_start.sh -o quick_start.sh && sh quick_start.sh;fi
read -p "回车返回...";
;;
5)
clear;echo "执行v1升级脚本"
curl https://resource.1panel.sb/1panel/package/update.sh | bash
read -p "回车返回...";
;;
*) echo "输入错误";sleep 1;;
esac
done
}

menu_1pctl(){
    while true; do
        clear
        echo "========================================="
        echo "          1Panel 管理命令                "
        echo "========================================="
        echo "---------- 基础服务管理 ----------"
        echo "1. 查看服务状态 (status)"
        echo "2. 启动服务 (start)"
        echo "3. 停止服务 (stop)"
        echo "4. 重启服务 (restart)"
        echo "---------- 系统信息管理 ----------"
        echo "5. 查看用户信息 (user-info)"
        echo "6. 查看版本信息 (version)"
        echo "7. 修改面板用户 (update username)"
        echo "8. 修改面板密码 (update password)"
        echo "9. 修改面板端口 (update port)"
        echo "---------- 网络配置 ----------"
        echo "10. 切换监听 IPv4 (listen-ip ipv4)"
        echo "11. 切换监听 IPv6 (listen-ip ipv6)"
        echo "---------- 重置与恢复 ----------"
        echo "12. 取消域名绑定 (reset domain)"
        echo "13. 取消安全入口 (reset entrance)"
        echo "14. 取消 HTTPS 登录 (reset https)"
        echo "15. 取消授权IP限制 (reset ips)"
        echo "16. 取消两步验证 (reset mfa)"
        echo "17. 恢复服务及数据 (restore)"
        echo "18. 卸载 1Panel (uninstall)"
        echo "========================================="
        echo "b. 返回上级菜单"
        echo "q. 退出"
        echo "========================================="
        read -p "请输入选项：" menu
        [ -z "$menu" ] && continue
        case $menu in
            1) clear;1pctl status;read -p "按回车继续...";;
            2) clear;1pctl start;read -p "按回车继续...";;
            3) clear;1pctl stop;read -p "按回车继续...";;
            4) clear;1pctl restart;read -p "按回车继续...";;
            5) clear;1pctl user-info;read -p "按回车继续...";;
            6) clear;1pctl version;read -p "按回车继续...";;
            7) clear;read -p "请输入新用户名：" username;1pctl update username "$username";read -p "按回车继续...";;
            8) clear;1pctl update password;read -p "按回车继续...";;
            9) clear;read -p "请输入新端口号：" port;1pctl update port "$port";read -p "按回车继续...";;
            10) clear;1pctl listen-ip ipv4;read -p "按回车继续...";;
            11) clear;1pctl listen-ip ipv6;read -p "按回车继续...";;
            12) clear;1pctl reset domain;read -p "按回车继续...";;
            13) clear;1pctl reset entrance;read -p "按回车继续...";;
            14) clear;1pctl reset https;read -p "按回车继续...";;
            15) clear;1pctl reset ips;read -p "按回车继续...";;
            16) clear;1pctl reset mfa;read -p "按回车继续...";;
            17) clear;1pctl restore;read -p "按回车继续...";;
            18) clear;1pctl uninstall;read -p "按回车继续...";;
            b|B) return;;
            q|Q) exit 0;;
            *) echo "输入错误";sleep 1;;
        esac
    done
}

menu_migrator(){
while true;do
clear
echo "========================================="
echo "          1Panel迁移工具管理菜单         "
echo "========================================="
echo "1. 自动下载最新迁移工具(识别架构)"
echo "2. 主节点降级子节点"
echo "3. 子节点升级主节点 社区版"
echo "4. 迁移/升级回滚 rollback"
echo "5. 清理迁移备份文件 clean"
echo "6. 查看迁移工具版本 version"
echo "7. V1升V2 / V2转企业版 upgrade"
echo "8. 生成shell自动补全脚本 completion"
echo "q. 返回上一级"
echo "========================================="
read -p "输入选项：" mig_opt
[ -z "$mig_opt" ] && break;[ "$mig_opt" = "q" ] && break
case $mig_opt in
1)
clear
LATEST_VER=$(curl -s https://gitee.com/api/v5/repos/fit2cloud-feizhiyun/1panel-migrator/releases/latest | grep -o '"tag_name":"[^"]*"' | cut -d'"' -f4)
if [ -z "$LATEST_VER" ];then echo "获取版本失败";read -p "回车返回...";continue;fi
ARCH=$(uname -m)
if [ "$ARCH" = "x86_64" ];then BIN="1panel-migrator-linux-amd64"
elif [ "$ARCH" = "aarch64" ];then BIN="1panel-migrator-linux-arm64"
else echo "不支持架构 $ARCH";read -p "回车返回...";continue;fi
cd /tmp
# 自动获取当前系统的新版本
wget --show-progress https://gitee.com/fit2cloud-feizhiyun/1panel-migrator/releases/download/${LATEST_VER}/${BIN}
[ ! -f "$BIN" ] && echo "下载失败" && read -p "回车返回..." && continue
chmod +x $BIN
mv -f $BIN /usr/local/bin/1panel-migrator
echo "安装完成，执行 1panel-migrator -h 查看帮助"
read -p "回车返回...";
;;
2) clear;echo "执行命令：1panel-migrator demote";1panel-migrator demote;read -p "回车返回...";
;;
3) clear;echo "执行命令：1panel-migrator promote xpack";1panel-migrator promote xpack;read -p "回车返回...";
;;
4) clear;echo "执行命令：1panel-migrator rollback";1panel-migrator rollback;read -p "回车返回...";
;;
5) clear;echo "执行命令：1panel-migrator clean";1panel-migrator clean;read -p "回车返回...";
;;
6) clear;echo "执行命令：1panel-migrator version";1panel-migrator version;read -p "回车返回...";
;;
7) clear;echo "执行命令：1panel-migrator upgrade";1panel-migrator upgrade;read -p "回车返回...";
;;
8) clear;echo "执行命令：1panel-migrator completion";1panel-migrator completion;read -p "回车返回...";
;;
*) echo "输入错误";sleep 1;
;;
esac
done
}

1Panel_install_menu(){
while true;do
clear
echo "========================================="
echo "          1Panel 官方安装菜单            "
echo "========================================="
echo "1. v2 官方安装"
echo "2. v2 开心版安装"
echo "3. v2 开心版升级"
echo "4. v1 多系统安装"
echo "5. 1Panel管理命令"
echo "6. 迁移工具管理"
echo "q. 退出菜单"
echo "========================================="
read -p "请输入选项：" menu
[ -z "$menu" ] && return;[ "$menu" = "q" ] && return
case $menu in
1) clear;bash -c "$(curl -sSL https://resource.fit2cloud.com/1panel/package/v2/quick_start.sh)";read -p "回车继续...";
;;
2) clear;bash -c "$(curl -sSL https://resource.1panel.jp/1panel/package/v2/quick_start.sh)";read -p "回车继续...";
;;
3) clear;curl https://resource.1panel.jp/1panel/package/v2/update.sh|bash | bash;read -p "回车继续...";
;;
4) menu_v1_install;
;;
5) menu_1pctl;
;;
6) menu_migrator;
;;
*) echo "输入错误";sleep 1;
;;
esac
done
}

bt_install_menu() {
    while true
    do
        clear
        echo "=== 宝塔官方安装菜单 ==="
        echo "1. 正式版：11.7.0"
        echo "2. 开心版：11.7.0"
        echo "------------------------------------------------"
        echo "【宝塔常用工具】"
        echo "3. 磁盘挂载"
        echo "4. 修改用户名"
        echo "5. 修改用户密码"
        echo "6. 修改使用端口"
        echo "7. 修改安全入口"
        echo "8. 查看登录信息"
        echo "9. 卸载宝塔面板"
        echo "10. 卸载宝塔面板(Ubuntu专用)"
        echo "q. 返回上一页"
        read -p "请输入选项: " other_choice
        case $other_choice in
            1)
                # 正式版子菜单（已删除云WAF）
                while true
                do
                    clear
                    echo "=== 宝塔安装菜单 ==="
                    echo "1. 正式版版：11.7.0"
                    echo "2. 正式版：11.6.0+ OpenClaw小龙虾Docker运行(安全稳定低占用)"
                    echo "3. 正式版：11.6.0+ OpenClaw小龙虾原生主机运行（高可玩高占用）"
                    echo "4. 稳定版：10.0.0"
                    echo "5. 正式版：9.6.0"
                    echo "6. 正式版：9.5.0"
                    echo "7. 稳定版：9.0.0"
                    echo "8. 堡塔云控"
                    echo "9. 宝塔云安全监控"
                    echo "10. 宝塔日志分析安装"
                    echo "11. 宝塔日志分析更新"
                    echo "q. 返回上一级"
                    read -p "请选择版本: " ver_choice
                    case $ver_choice in
                        1)
                            echo -e "\n正在安装 最新版：11.7.0..."
                            if [ -f /usr/bin/curl ];then curl -sSO https://download.bt.cn/install/install_latest.sh;else wget -O install_latest.sh https://download.bt.cn/install/install_latest.sh;fi;bash install_latest.sh la1027112
                            read -p "安装完成，按回车返回"
                            ;;
                        2)
                            echo -e "\n正在安装 最新版+小龙虾 Docker运行..."
                            if [ -f /usr/bin/curl ];then curl -sSO https://download.bt.cn/install/btClaw.sh;else wget -O btClaw.sh https://download.bt.cn/install/btClaw.sh;fi;bash btClaw.sh op260309
                            read -p "安装完成，按回车返回"
                            ;;
                        3)
                            echo -e "\n正在安装 最新版+小龙虾 原生主机运行..."
                            if [ -f /usr/bin/curl ];then curl -sSO https://download.bt.cn/install/btClaw.sh;else wget -O btClaw.sh https://download.bt.cn/install/btClaw.sh;fi;bash btClaw.sh op260318
                            read -p "安装完成，按回车返回"
                            ;;
                        4)
                            echo -e "\n正在安装 稳定版：10.0.0..."
                            url=https://download.bt.cn/install/installStable.sh;if [ -f /usr/bin/curl ];then curl -sSO $url;else wget -O installStable.sh $url;fi;bash installStable.sh ed8484bec
                            read -p "安装完成，按回车返回"
                            ;;
                        5)
                            echo -e "\n正在安装 正式版：9.6.0..."
                            if [ -f /usr/bin/curl ];then curl -sSO https://download.bt.cn/install/install_nearest.sh;else wget -O install_nearest.sh https://download.bt.cn/install/install_nearest.sh;fi;bash install_nearest.sh latest960
                            read -p "安装完成，按回车返回"
                            ;;
                        6)
                            echo -e "\n正在安装 正式版：9.5.0..."
                            if [ -f /usr/bin/curl ];then curl -sSO https://download.bt.cn/install/install_second_nearest.sh;else wget -O install_second_nearest.sh https://download.bt.cn/install/install_second_nearest.sh;fi;bash install_second_nearest.sh latest950
                            read -p "安装完成，按回车返回"
                            ;;
                        7)
                            echo -e "\n正在安装 稳定版：9.0.0..."
                            url=https://download.bt.cn/install/install_lts.sh;if [ -f /usr/bin/curl ];then curl -sSO $url;else wget -O install_lts.sh $url;fi;bash install_lts.sh ed8484bec
                            read -p "安装完成，按回车返回"
                            ;;
                        8)
                            echo -e "\n正在安装 堡塔云控..."
                            if [ -f /usr/bin/curl ];then curl -sSO https://download.bt.cn/install/install_cloudc.sh;else wget -O install_cloudc.sh https://download.bt.cn/install/install_cloudc.sh;fi;bash install_cloudc.sh cloud648c
                            read -p "安装完成，按回车返回"
                            ;;
                        9)
                            echo -e "\n正在安装 宝塔云安全监控..."
                            if [ -f /usr/bin/curl ];then curl -sSO https://download.bt.cn/install/install_btmonitor.sh;else wget -O install_btmonitor.sh https://download.bt.cn/install/install_btmonitor.sh;fi;bash install_btmonitor.sh
                            read -p "安装完成，按回车返回"
                            ;;
                        10)
                            echo -e "\n正在安装 宝塔日志分析安装..."
                            curl -sSO http://download.bt.cn/btlogs/btlogs.sh && bash btlogs.sh install
                            read -p "安装完成，按回车返回"
                            ;;
                        11)
                            echo -e "\n正在更新 宝塔日志分析更新..."
                            curl -sSO http://download.bt.cn/btlogs/btlogs.sh && bash btlogs.sh update
                            read -p "更新完成，按回车返回"
                            ;;
                        q) break ;;
                        *) echo "输入错误！"; sleep 1 ;;
                    esac
                done
                ;;

            2)
                # ==================== 开心版（第二层） ====================
                while true
                do
                    clear
                    echo "=== 宝塔开心版 ==="
                    echo "1. 最新版"
                    echo "2. 10.0.0 穩定版 開心版(2025年9月7日)"
                    echo "3. 9.6.0 正式版 開心版(2025年8月4日)"
                    echo "4. 9.5.0 正式版 開心版(2025年7月29日)"
                    echo "5. 9.0.0 穩定版 開心版(2025年7月31日)"
                    echo "6. 雲監控主控端"
                    echo "7. aaPanel 7.0.26(2025年10月26日)"
                    echo "q. 返回上一级"
                    read -p "请选择版本: " ver_choice
                    case $ver_choice in
                        1)
                            # 最新版 → 安装 / 升级
                            while true
                            do
                                clear
                                echo "=== 开心版 - 最新版 ==="
                                echo "1. 安裝腳本"
                                echo "2. 升级脚本"
                                echo "q. 返回上一级"
                                read -p "请选择: " sub_choice
                                case $sub_choice in
                                    1)
                                        echo -e "\n正在安装 开心版最新版..."
                                        if [ -f /usr/bin/curl ];then curl -sSO https://io.bt.sb/install/install_panel.sh;else wget -O install_panel.sh https://io.bt.sb/install/install_panel.sh;fi;bash install_panel.sh
                                        read -p "操作完成，按回车返回"
                                        ;;
                                    2)
                                        echo -e "\n正在升级 开心版最新版..."
                                        curl https://io.bt.sb/install/update_panel.sh|bash
                                        read -p "操作完成，按回车返回"
                                        ;;
                                    q) break ;;
                                    *) echo "输入错误！"; sleep 1 ;;
                                esac
                            done
                            ;;
                        2)
                            # 10.0.0 穩定版 → 安装 / 升级
                            while true
                            do
                                clear
                                echo "=== 10.0.0 穩定版 開心版 ==="
                                echo "1. 安裝腳本"
                                echo "2. 升级脚本"
                                echo "q. 返回上一级"
                                read -p "请选择: " sub_choice
                                case $sub_choice in
                                    1)
                                        echo -e "\n正在安装 10.0.0 稳定版..."
                                        url=https://io.bt.sb/install/installStable.sh;if [ -f /usr/bin/curl ];then curl -sSO $url;else wget -O installStable.sh $url;fi;bash installStable.sh && rm -rf installStable.sh
                                        read -p "操作完成，按回车返回"
                                        ;;
                                    2)
                                        echo -e "\n正在升级 10.0.0 稳定版..."
                                        curl -k https://io.bt.sb/install/update.sh|bash
                                        read -p "操作完成，按回车返回"
                                        ;;
                                    q) break ;;
                                    *) echo "输入错误！"; sleep 1 ;;
                                esac
                            done
                            ;;

                        3)
                            # 9.6.0 正式版 → 安装 / 升级
                            while true
                            do
                                clear
                                echo "=== 9.6.0 正式版 開心版 ==="
                                echo "1. 安裝腳本"
                                echo "2. 升级脚本"
                                echo "q. 返回上一级"
                                read -p "请选择: " sub_choice
                                case $sub_choice in
                                    1)
                                        echo -e "\n正在安装 9.6.0..."
                                        if [ -f /usr/bin/curl ];then curl -sSO http://io.bt.sb/install/install_panel.sh;else wget -O install_panel.sh http://io.bt.sb/install/install_panel.sh;fi;bash install_panel.sh
                                        read -p "操作完成，按回车返回"
                                        ;;
                                    2)
                                        echo -e "\n正在升级 9.6.0..."
                                        curl https://io.bt.sb/install/update_panel.sh|bash
                                        read -p "操作完成，按回车返回"
                                        ;;
                                    q) break ;;
                                    *) echo "输入错误！"; sleep 1 ;;
                                esac
                            done
                            ;;

                        4)
                            # 9.5.0 正式版 → 安装 / 升级
                            while true
                            do
                                clear
                                echo "=== 9.5.0 正式版 開心版 ==="
                                echo "1. 安裝腳本"
                                echo "2. 升级脚本"
                                echo "q. 返回上一级"
                                read -p "请选择: " sub_choice
                                case $sub_choice in
                                    1)
                                        echo -e "\n正在安装 9.5.0..."
                                        if [ -f /usr/bin/curl ];then curl -sSO https://io.bt.sb/install/install_nearest.sh;else wget -O install_nearest.sh https://io.bt.sb/install/install_nearest.sh;fi;bash install_nearest.sh && rm -rf install_nearest.sh
                                        read -p "操作完成，按回车返回"
                                        ;;
                                    2)
                                        echo -e "\n正在升级 9.5.0..."
                                        curl https://io.bt.sb/install/update_panel.sh|bash -s -- 9.5.0
                                        read -p "操作完成，按回车返回"
                                        ;;
                                    q) break ;;
                                    *) echo "输入错误！"; sleep 1 ;;
                                esac
                            done
                            ;;

                        5)
                            # 9.0.0 穩定版 → 安装 / 升级
                            while true
                            do
                                clear
                                echo "=== 9.0.0 穩定版 開心版 ==="
                                echo "1. 安裝腳本"
                                echo "2. 升级脚本"
                                echo "q. 返回上一级"
                                read -p "请选择: " sub_choice
                                case $sub_choice in
                                    1)
                                        echo -e "\n正在安装 9.0.0..."
                                        url=https://io.bt.sb/install/install_lts.sh;if [ -f /usr/bin/curl ];then curl -sSO $url;else wget -O install_lts.sh $url;fi;bash install_lts.sh && rm -rf install_lts.sh
                                        read -p "操作完成，按回车返回"
                                        ;;
                                    2)
                                        echo -e "\n正在升级 9.0.0..."
                                        url=https://io.bt.sb/install/install_lts.sh;if [ -f /usr/bin/curl ];then curl -sSO $url;else wget -O install_lts.sh $url;fi;bash install_lts.sh && rm -rf install_lts.sh
                                        read -p "操作完成，按回车返回"
                                        ;;
                                    q) break ;;
                                    *) echo "输入错误！"; sleep 1 ;;
                                esac
                            done
                            ;;

                        6)
                            # 雲監控主控端 → 安装 / 升级
                            while true
                            do
                                clear
                                echo "=== 雲監控主控端 ==="
                                echo "1. 安裝腳本"
                                echo "2. 升级脚本"
                                echo "q. 返回上一级"
                                read -p "请选择: " sub_choice
                                case $sub_choice in
                                    1)
                                        echo -e "\n正在安装 云监控主控端..."
                                        if [ -f /usr/bin/curl ];then curl -sSO http://io.bt.sb/install/install_btmonitor.sh;else wget -O install_btmonitor.sh http://io.bt.sb/install/install_btmonitor.sh;fi;bash install_btmonitor.sh
                                        read -p "操作完成，按回车返回"
                                        ;;
                                    2)
                                        echo -e "\n正在升级 云监控主控端..."
                                        curl http://io.bt.sb/install/update_btmonitor.sh|bash
                                        read -p "操作完成，按回车返回"
                                        ;;
                                    q) break ;;
                                    *) echo "输入错误！"; sleep 1 ;;
                                esac
                            done
                            ;;

                        7)
                            # aaPanel 7.0.26 → 安装 / 升级
                            while true
                            do
                                clear
                                echo "=== aaPanel 7.0.26 ==="
                                echo "1. 安裝腳本"
                                echo "2. 升级脚本"
                                echo "q. 返回上一级"
                                read -p "请选择: " sub_choice
                                case $sub_choice in
                                    1)
                                        echo -e "\n正在安装 aaPanel 7.0.26..."
                                        URL=https://io.bt.sb/script/install_7.0_en.sh && if [ -f /usr/bin/curl ];then curl -ksSO "$URL" ;else wget --no-check-certificate -O install_7.0_en.sh "$URL";fi;bash install_7.0_en.sh aapanel
                                        read -p "操作完成，按回车返回"
                                        ;;
                                    2)
                                        echo -e "\n正在升级 aaPanel 7.x..."
                                        curl https://io.bt.sb/install/update_7.x_en.sh|bash
                                        read -p "操作完成，按回车返回"
                                        ;;
                                    q) break ;;
                                    *) echo "输入错误！"; sleep 1 ;;
                                esac
                            done
                            ;;

                        q) break ;;
                        *) echo "输入错误！"; sleep 1 ;;
                    esac
                done
                ;;

            3)
                # 磁盘挂载
                while true
                do
                    clear
                    echo "=== 磁盘挂载工具 ==="
                    echo "1. CentOS 系统"
                    echo "2. Ubuntu 系统"
                    echo "3. Debian 系统"
                    echo "q. 返回上一级"
                    read -p "请选择系统: " sys_choice
                    case $sys_choice in
                        1)
                            echo -e "\n正在执行 CentOS 磁盘挂载脚本..."
                            yum install wget -y && wget -O auto_disk.sh http://download.bt.cn/tools/auto_disk.sh && bash auto_disk.sh
                            read -p "执行完成，按回车返回"
                            ;;
                        2)
                            echo -e "\n正在执行 Ubuntu 磁盘挂载脚本..."
                            wget -O auto_disk.sh http://download.bt.cn/tools/auto_disk.sh && sudo bash auto_disk.sh
                            read -p "执行完成，按回车返回"
                            ;;
                        3)
                            echo -e "\n正在执行 Debian 磁盘挂载脚本..."
                            wget -O auto_disk.sh http://download.bt.cn/tools/auto_disk.sh && bash auto_disk.sh
                            read -p "执行完成，按回车返回"
                            ;;
                        q) break ;;
                        *) echo "输入错误！"; sleep 1 ;;
                    esac
                done
                ;;

            4)
                # 修改用户名
                clear
                echo -e "=== 修改宝塔用户名 ==="
                bt 6
                read -p "已执行修改用户名命令，按回车返回"
                ;;

            5)
                # 修改密码
                clear
                echo -e "=== 修改宝塔密码 ==="
                bt 5
                read -p "已执行修改密码命令，按回车返回"
                ;;

            6)
                # 修改端口
                clear
                echo -e "=== 修改宝塔端口 ==="
                bt 8
                read -p "已执行修改端口命令，按回车返回"
                ;;

            7)
                # 修改安全入口
                clear
                echo -e "=== 修改宝塔安全入口 ==="
                bt 28
                read -p "已执行修改安全入口命令，按回车返回"
                ;;

            8)
                # 查看登录信息
                clear
                echo -e "=== 查看宝塔登录信息 ==="
                bt 14
                read -p "信息展示完毕，按回车返回"
                ;;

            9)
                # 卸载宝塔
                clear
                echo -e "=== 卸载宝塔面板 ==="
                /etc/init.d/bt stop && chkconfig --del bt && rm -f /etc/init.d/bt && rm -rf /www/server/panel
                read -p "卸载执行完成，按回车返回"
                ;;

            10)
                # Ubuntu专用卸载
                clear
                echo -e "=== Ubuntu专用卸载宝塔 ==="
                /etc/init.d/bt stop && update-rc.d -f bt remove && rm -f /etc/init.d/bt && rm -rf /www/server/panel
                read -p "卸载执行完成，按回车返回"
                ;;

            q)
                break
                ;;

            *)
                echo "输入错误！"
                sleep 1
                ;;
        esac
    done
}

acepanel_menu() {
    export LC_ALL=C
    while true
    do
        clear
        echo "========================================="
        echo "         acepanel 官方安装菜单            "
        echo "========================================="
        echo "1.  acepanel(耗子面板) 一键安装"
        echo "2.  服务管理"
        echo "3.  用户管理"
        echo "4.  安全设置"
        echo "5.  维护命令"
        echo "q.  返回主菜单"
        echo "========================================="
        read -p "请输入选项 [回车返回/q退出]：" menu

        [ -z "$menu" ] && return
        [ "$menu" = "q" ] && return

        # 选项1：一键安装
        if [ "$menu" = "1" ]; then
            clear
            echo "正在安装 acepanel 耗子面板..."
            bash <(curl -sSLm 10 https://dl.acepanel.net/helper.sh)
            read -p "按回车继续..."
        fi

        # 选项2：服务管理
        if [ "$menu" = "2" ]; then
            clear
            echo "========================================="
            echo "              服务管理                    "
            echo "========================================="
            echo "1. 启动 acepanel 服务"
            echo "2. 停止 acepanel 服务"
            echo "3. 重启 acepanel 服务"
            echo "4. 查看服务状态"
            echo "5. 设置开机自启"
            echo "6. 取消开机自启"
            echo "q. 返回上一级"
            echo "========================================="
            read -p "请输入服务管理选项：" srv_menu
            case $srv_menu in
                1) acepanel service start ;;
                2) acepanel service stop ;;
                3) acepanel service restart ;;
                4) acepanel service status ;;
                5) acepanel service enable ;;
                6) acepanel service disable ;;
                q) ;;
                *) echo "输入错误！" ;;
            esac
            read -p "按回车继续..."
        fi

        # 选项3：用户管理
        if [ "$menu" = "3" ]; then
            clear
            echo "========================================="
            echo "              用户管理                    "
            echo "========================================="
            echo "1. 创建管理员用户"
            echo "2. 修改用户密码（示例：admin 123456）"
            echo "3. 删除用户"
            echo "4. 查看所有用户"
            echo "q. 返回上一级"
            echo "========================================="
            read -p "请输入用户管理选项：" user_menu
            case $user_menu in
                1)
                    read -p "输入用户名：" username
                    read -p "输入密码：" password
                    acepanel user create "$username" "$password"
                    ;;
                2)
                    read -p "输入要修改的用户名：" username
                    read -p "输入新密码：" password
                    acepanel user password "$username" "$password"
                    ;;
                3)
                    read -p "输入要删除的用户名：" username
                    acepanel user delete "$username"
                    ;;
                4)
                    acepanel user list
                    ;;
                q) ;;
                *) echo "输入错误！" ;;
            esac
            read -p "按回车继续..."
        fi

        # 选项4：安全设置
        if [ "$menu" = "4" ]; then
            clear
            echo "========================================="
            echo "              安全设置                    "
            echo "========================================="
            echo "1. 重置面板端口（默认:31337）"
            echo "2. 重置面板访问密钥"
            echo "3. 禁止外网访问面板"
            echo "4. 允许外网访问面板"
            echo "q. 返回上一级"
            echo "========================================="
            read -p "请输入安全设置选项：" sec_menu
            case $sec_menu in
                1)
                    read -p "输入新端口号：" port
                    acepanel config port "$port"
                    ;;
                2)
                    acepanel config token
                    echo "已重置访问密钥！"
                    ;;
                3)
                    acepanel config local only
                    echo "已禁止外网访问！"
                    ;;
                4)
                    acepanel config local off
                    echo "已允许外网访问！"
                    ;;
                q) ;;
                *) echo "输入错误！" ;;
            esac
            read -p "按回车继续..."
        fi

        # 选项5：维护命令
        if [ "$menu" = "5" ]; then
            clear
            echo "========================================="
            echo "              维护命令                    "
            echo "========================================="
            echo "1. 检查面板更新"
            echo "2. 升级面板到最新版"
            echo "3. 修复面板权限"
            echo "4. 查看面板日志"
            echo "5. 完全卸载面板（谨慎！）"
            echo "q. 返回上一级"
            echo "========================================="
            read -p "请输入维护选项：" fix_menu
            case $fix_menu in
                1) acepanel update check ;;
                2) acepanel update upgrade ;;
                3) acepanel fix permissions ;;
                4) acepanel log show ;;
                5)
                    read -p "确定要完全卸载吗？(y/n)：" confirm
                    [ "$confirm" = "y" ] && acepanel uninstall
                    ;;
                q) ;;
                *) echo "输入错误！" ;;
            esac
            read -p "按回车继续..."
        fi
    done
}

xppanel_menu() {
    export LC_ALL=C
    while true
    do
        clear
        echo "========================================="
        echo "         小皮面板 官方安装菜单            "
        echo "========================================="
        echo "1. 小皮 X OpenClaw 一键安装"
        echo "2. 通用脚本 一键安装"
        echo "3. Ubuntu 系统一键安装"
        echo "4. Debian 系统一键安装"
        echo "5. CentOS 系统一键安装"
        echo "6. OpenEuler 系统一键安装"
        echo "q. 返回主菜单"
        echo "========================================="
        read -p "请输入选项 [回车返回/q退出]：" menu

        [ -z "$menu" ] && return
        [ "$menu" = "q" ] && return

        case $menu in
            1)
                echo "正在安装 小皮 X OpenClaw..."
                sudo curl -O https://dl.xp.cn/dl/xp/install.sh && sudo bash install.sh -y --fast-deploy --docker-soft-install=openclaw:v1.0.0
            ;;
            2)
                echo "正在使用通用脚本安装..."
                if [ -f /usr/bin/curl ];then
                    curl -O https://dl.xp.cn/dl/xp/install.sh
                else
                    wget -O install.sh https://dl.xp.cn/dl/xp/install.sh
                fi
                bash install.sh
            ;;
            3)
                echo "正在为 Ubuntu 安装..."
                sudo wget -O install.sh https://dl.xp.cn/dl/xp/install.sh && sudo bash install.sh
            ;;
            4)
                echo "正在为 Debian 安装..."
                sudo wget -O install.sh https://dl.xp.cn/dl/xp/install.sh && sudo bash install.sh
            ;;
            5)
                echo "正在为 CentOS 安装..."
                sudo curl -O https://dl.xp.cn/dl/xp/install.sh && sudo bash install.sh
            ;;
            6)
                echo "正在为 OpenEuler 安装..."
                sudo curl -O https://dl.xp.cn/dl/xp/install.sh && sudo bash install.sh
            ;;
        esac
        echo -e "\n安装完成！按任意键返回菜单"
        read -n 1
    done
}
