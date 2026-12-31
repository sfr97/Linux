# Linux 工具箱

一套自用的 Linux 服务器运维 / 装机 / 测评脚本集合，主菜单统一入口，功能按模块拆分在 `ssh/` 目录，方便维护。

## 一键运行

主源 gitee，cnb / GitHub 备用：

```bash
bash <(curl -fsSL https://gitee.com/fr97/linux/raw/main/Linux.sh)
```

```bash
bash <(curl -fsSL https://cnb.cool/sfr97/Linux/-/git/raw/main/Linux.sh)
```

```bash
bash <(curl -fsSL https://github.com/sfr97/Linux/raw/main/Linux.sh)
```

主入口 `Linux.sh` 优先加载本地 `ssh/` 模块，缺失时自动从多源拉取在线模块。

## 仓库地址

- cnb：https://cnb.cool/sfr97/Linux
- Gitee：https://gitee.com/fr97/linux
- GitHub：https://github.com/sfr97/Linux

## 目录结构

- `Linux.sh`：主菜单入口，负责分发到各功能模块
- `ssh/common.sh`：公共函数（颜色、日志、环境检测等）
- `ssh/sys.sh`：系统基础设置
- `ssh/network.sh`：网络相关（端口、防火墙、BBR 等）
- `ssh/disk.sh`：磁盘 / 分区 / 挂载
- `ssh/swap.sh`：Swap 管理
- `ssh/optimize.sh`：系统优化
- `ssh/docker.sh`：Docker 安装与管理
- `ssh/mirror.sh`：换源 / 镜像管理
- `ssh/panels.sh`：面板安装
- `ssh/jump.sh`：跳板机菜单（多机编号选择、连通状态探测、登录自动弹出）
- `ssh/scripts.sh`：常用辅助脚本集合
- `ssh/cloudimg.sh`：云镜像链接配置（改镜像地址只改本文件；测速源：国内大学 TUNA/NJU/SJTU/BFSU/ISCAS，国外 NCHC/TWDS/hashy0917/ircam/yandex/官方；另有自定义网盘源 GitCode/qzyun/CDN，菜单4直接选用不参与测速，自己维护）
- `ssh/dd.sh`：DD / 重装系统菜单（Ubuntu、Debian、CentOS Stream、Alpine、OpenCloudOS、Alibaba、TencentOS、Windows 等）
- `ssh/reinstall.sh`：重装系统后端脚本
- `ssh/Geekbench.sh`、`ssh/nodequality.sh`、`ssh/goecs.sh`：跑分 / 测评工具

## 云镜像 DD

安装 Ubuntu / Debian 系统（菜单 2 / 3）执行前会显示四选一：`1 国内测速`（只测国内源选最快）、`2 国外测速`（只测亚太/欧洲/官方等境外源选最快）、`3 传统 netinstall`（回车默认，走脚本内置 apt 源）、`4 自定义网盘源`（列出 GitCode/qzyun/CDN 直链编号，直接选用不测速，由自己维护）；选 1/2 时按范围测速并选用最快的 cloudimg / nocloud 镜像（`--ci --img`），支持自定义 SSH 端口、密码或 SSH 公钥登录。镜像地址集中在 `ssh/cloudimg.sh`，增删源只改该文件。

## 跳板机菜单（菜单 15）

把一台服务器当跳板，目标机只放行这台机器的 IP，其余来源全部拒绝，然后在菜单里按编号直接连过去。

目标机侧只需一条（在**被登录的机器**上执行，跳板机上什么都不用配）：

```bash
ufw allow from <跳板机IP> to any port 22 proto tcp
```

跳板机侧：主菜单进 `15`，按 `a` 添加目标机（填 IP、用户、端口、备注，添加时会立即探测一次连通性），按 `i` 把菜单装成独立的 `jump-menu` 并写入登录钩子，之后每次 SSH 登录自动弹出。

配置文件 `/etc/jump-menu/hosts.conf`，每行 `地址|用户|端口|备注|私钥`，私钥留空用默认密钥：

```text
2.2.2.2|root|22|生产 Web|
3.3.3.3|ubuntu|2222|测试机|/root/.ssh/id_test
```

独立的 `jump-menu` 命令：

```bash
jump-menu            # 进入菜单
jump-menu --list     # 列出所有目标机
jump-menu --once     # 只渲染一次（检查配置写得对不对）
jump-menu --demo     # 预览版式，状态为示意值
```

状态三色含义：绿 `在线 xxms` 端口可连；红 `超时` 白名单/安全组没放行或主机不可达；黄 `拒绝` 主机可达但 sshd 没监听、端口填错。

菜单里 `s` 进本机 shell、`r` 重新探测、`q` 断开；从目标机退出后回到菜单，不会断开跳板机。

## 镜像同步

main 分支推送后，由 cnb 流水线自动同步到 Gitee / GitCode / GitHub 镜像仓。

## Windows 上 bat 卡住的处理

部分老系统（Server 2008R2 + 远程桌面）上，bat 单独启动的 cygwin 小工具（`chmod` / `dos2unix`）会挂在 `cygwin1.dll` 初始化阶段：进程在、CPU 为 0、无任何输出，表现为 reinstall.sh 下载完（约 241 KB）之后就不动了。脚本本身没坏，手动跑一行即可继续：

```cmd
C:\cygwin\bin\bash.exe -lc "cd /cygdrive/c/Users/Administrator/Downloads && chmod +x reinstall.sh && exec bash ./reinstall.sh dd --img='<镜像直链>' --ssh-port=1997 --rdp-port=1997"
```

新版 `reinstall.bat` 已把 `chmod` 与去 CR 合并进一次 `bash -lc` 调用，不再单独启动 cygwin 小工具。