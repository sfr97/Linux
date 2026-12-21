@echo off
mode con cp select=437 >nul
setlocal EnableDelayedExpansion

set confhome=https://raw.githubusercontent.com/bin456789/reinstall/main
set confhome_cn=https://cnb.cool/bin456789/reinstall/-/git/raw/main
rem set confhome_cn=https://www.ghproxy.cc/https://raw.githubusercontent.com/bin456789/reinstall/main

set pkgs=curl,cpio,p7zip,dos2unix,jq,xz,gzip,zstd,openssl,bind-utils,libiconv,binutils,rebase,dash
rem 只有这两个缺了才真正去装 cygwin。其余组件缺失一律只提示，绝不重装 ——
rem 老机器上 openssl/bind-utils 常年装不全，一触发就是全量重装并卡在 50% 左右
set cmds=bash
rem dd 阶段会用到这些，缺了只警告（不影响 netboot / alpine 等非 dd 模式）
set cmds_tool=cpio,p7zip,xz,gzip,zstd
set cmds_soft=dos2unix,jq,openssl,nslookup,iconv,ar

rem cygwin 安装器下载前缀（gitcode，国内比 www.cygwin.com 快）
set cygwin_setup_base=https://gitcode.com/fr97/xz/releases/download/DD
rem 绝不用裸 curl / 裸 curl.exe：PATH 里一旦有 C:\cygwin\bin，命中的就是 cygwin 的
rem curl.exe —— 它在刚装好的 cygwin 上会下完 100% 后卡死在退出阶段，cmd 永远等不到
rem 它返回，屏幕上就停在那个 241k 的进度条。只认 System32 的原生副本。
set "WINCURL=%SystemRoot%\System32\curl.exe"
if not exist "%WINCURL%" set "WINCURL="
rem 同理：findstr / powershell / certutil 也一律走绝对路径。裸名字要经过 PATH 查找，
rem 而这类机器的 PATH 里常排着 C:\cygwin\b 里的同名程序，一命中就卡在 DLL 初始化。
set "WINFSTR=%SystemRoot%\System32\findstr.exe"
set "WINPS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%WINPS%" set "WINPS="
rem cygwin 源候选（主机#路径），安装前逐个测速，谁快用谁，不分国内外
rem 均为实测具备完整 cygwin 目录的站点
rem 已剔除（实测 404/403/假文件/极慢）：iscas ctyun zju tencentyun cmecloud cstcloud hit njupt
rem   ocf.berkeley funet aarnet rackspace xtom
set "cygwin_mirror_list=mirror.nju.edu.cn#/cygwin mirrors.ustc.edu.cn#/cygwin mirrors.aliyun.com#/cygwin mirrors.tuna.tsinghua.edu.cn#/cygwin mirrors.huaweicloud.com#/cygwin mirrors.bfsu.edu.cn#/cygwin ftp.iij.ad.jp#/pub/cygwin mirrors.dotsrc.org#/cygwin www.mirrorservice.org#/sites/sourceware.org/pub/cygwin mirror.csclub.uwaterloo.ca#/cygwin mirrors.kernel.org#/sourceware/cygwin"
rem 腾讯两个源会把 http 302 到 https，老 TLS 栈的机器一律 12039 connection error，
rem 所以从测速候选里摘出来，只放在所有源之后当最后的兜底。
set "cygwin_mirror_list_last=mirrors.tencent.com#/cygwin mirrors.cloud.tencent.com#/cygwin"
rem Win7/8 已 EOL，只能用 cygwin-archive（实测只有南大和 kernel.org 有 32 位归档）
set "cygwin_mirror_list_eol=mirror.nju.edu.cn#/sourceware/cygwin-archive/20221123 mirrors.kernel.org#/sourceware/cygwin-archive/20221123"

rem 65001 代码页会乱码

rem 不要用 :: 注释
rem 否则可能会出现 系统找不到指定的驱动器

rem Windows 7 SP1 winhttp 默认不支持 tls 1.2
rem https://support.microsoft.com/en-us/topic/update-to-enable-tls-1-1-and-tls-1-2-as-default-secure-protocols-in-winhttp-in-windows-c4bd73d2-31d7-761e-0178-11268bb10392
rem 有些系统根证书没更新
rem 所以不要用https
rem 进入脚本目录
cd /d %~dp0

rem 检查是否有管理员权限
fltmc >nul 2>&1
if errorlevel 1 (
    echo Please run as administrator^^!
    exit /b
)

rem 有时 %tmp% 带会话 id，且文件夹不存在
rem https://learn.microsoft.com/troubleshoot/windows-server/shell-experience/temp-folder-with-logon-session-id-deleted
rem if not exist %tmp% (
rem     md %tmp%
rem )

rem 下载 geoip
if not exist geoip (
    rem www.cloudflare.com/dash.cloudflare.com 国内访问的是美国服务器，而且部分地区被墙
    call :download http://www.qualcomm.cn/cdn-cgi/trace %~dp0geoip || goto :download_failed
)

rem 判断是否有 loc=
"%WINFSTR%" /c:"loc=" geoip >nul
if errorlevel 1 (
    echo Invalid geoip file
    del geoip
    exit /b 1
)

rem 检查是否国内
"%WINFSTR%" /c:"loc=CN" geoip >nul
if not errorlevel 1 (
    rem mirrors.tuna.tsinghua.edu.cn 会强制跳转 https
    set mirror=http://mirror.nju.edu.cn
    if defined confhome_cn (
        set confhome=!confhome_cn!
    ) else if defined github_proxy (
        echo !confhome! | "%WINFSTR%" /c:"://raw.githubusercontent.com/" >nul
        if not errorlevel 1 (
            set confhome=!confhome:http://=https://!
            set confhome=!confhome:https://raw.githubusercontent.com=%github_proxy%!
        )
    )
) else (
    rem 服务器在美国 equinix 机房，不是 cdn
    set mirror=http://mirrors.kernel.org
)

if /i "%REINSTALL_SKIP_CYGWIN%"=="1" goto :cygwin_ready
call :check_cygwin_installed || (
    rem win10 arm 支持运行 x86 软件
    rem win11 arm 支持运行 x86 和 x86_64 软件

    rem windows 11 24h2 没有 wmic
    rem wmic os get osarchitecture 显示中文，即使设置了 mode con cp select=437
    rem wmic ComputerSystem get SystemType 显示英文
    rem for /f "tokens=*" %%a in ('wmic ComputerSystem get SystemType ^| find /i "based"') do (
    rem     set "SystemType=%%a"
    rem )

    rem 有的系统精简了 powershell
    rem for /f "delims=" %%a in ('powershell -NoLogo -NoProfile -NonInteractive -Command "(Get-WmiObject win32_computersystem).SystemType"') do (
    rem     set "SystemType=%%a"
    rem )

    rem SystemArch
    for /f "tokens=3" %%a in ('reg query "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Environment" /v PROCESSOR_ARCHITECTURE') do (
        set SystemArch=%%a
    )

    rem 也可以用 PROCESSOR_ARCHITEW6432 和 PROCESSOR_ARCHITECTURE 判断
    rem ARM64 win11  PROCESSOR_ARCHITEW6432   PROCESSOR_ARCHITECTURE
    rem 原生cmd          未定义                      ARM64
    rem 32位cmd          ARM64                       x86

    rem if defined PROCESSOR_ARCHITEW6432 (
    rem     set "SystemArch=%PROCESSOR_ARCHITEW6432%"
    rem ) else (
    rem     set "SystemArch=%PROCESSOR_ARCHITECTURE%"
    rem )

    rem BuildNumber
    for /f "tokens=3" %%a in ('reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion" /v CurrentBuildNumber') do (
        set /a BuildNumber=%%a
    )

    set CygwinEOL=1

    echo !SystemArch! | "%WINFSTR%" /c:"ARM" >nul
    if not errorlevel 1 (
        if !BuildNumber! GEQ 22000 (
            set CygwinEOL=0
        )
    ) else (
        echo !SystemArch! | "%WINFSTR%" /c:"AMD64" >nul
        if not errorlevel 1 (
            if !BuildNumber! GEQ 9600 (
                set CygwinEOL=0
            )
        )
    )

    rem win7/8 cygwin 已 EOL，不能用最新 cygwin 源，而要用 Cygwin Time Machine 源
    rem 但 Cygwin Time Machine 没有国内源
    rem 为了保证国内下载速度, cygwin EOL 统一使用 cygwin-archive x86 源
    if !CygwinEOL! == 1 (
        set CygwinArch=x86
        set dir=/sourceware/cygwin-archive/20221123
    ) else (
        set CygwinArch=x86_64
        set dir=/sourceware/cygwin
    )

    rem daocloud 加速有 90 天缓存，且不支持 IPv6
    rem https://github.com/DaoCloud/public-binary-files-mirror
    rem 无法用查询字符串强制刷新缓存
    rem https://files.m.daocloud.io/www.cloudflare.com/cdn-cgi/trace?a=1
    rem https://files.m.daocloud.io/www.cloudflare.com/cdn-cgi/trace?b=2
    rem 也就无法用 https://www.cygwin.com/setup-x86_64.exe?xxx=20250101 强制每天刷新缓存

    rem 下载 Cygwin
    rem 国内 gitcode 优先、cnb 次之（仅 64 位），下载失败或文件异常则回退官方
    if not exist setup-!CygwinArch!.exe (
        if "!CygwinArch!"=="x86_64" (
            call :download https://gitcode.com/fr97/xz/releases/download/DD/setup-x86_64.exe %~dp0setup-!CygwinArch!.exe
            if exist setup-!CygwinArch!.exe for %%A in (setup-!CygwinArch!.exe) do if %%~zA LSS 1048576 del /q setup-!CygwinArch!.exe
        )
        if not exist setup-!CygwinArch!.exe (
            call :download https://cnb.cool/sfr97/Linux/-/releases/download/DD/setup-x86_64.exe %~dp0setup-!CygwinArch!.exe
            if exist setup-!CygwinArch!.exe for %%A in (setup-!CygwinArch!.exe) do if %%~zA LSS 1048576 del /q setup-!CygwinArch!.exe
        )
        if not exist setup-!CygwinArch!.exe (
            call :download http://www.cygwin.com/setup-!CygwinArch!.exe %~dp0setup-!CygwinArch!.exe || goto :download_failed
        )
    )

    rem 少于 1M 视为无效
    rem 有的 IP 被官网拉黑，无法下载 exe，下载得到 html
    for %%A in (setup-!CygwinArch!.exe) do if %%~zA LSS 1048576 (
        echo Invalid Cgywin installer
        del setup-!CygwinArch!.exe
        exit /b 1
    )

    rem 安装 Cygwin：先测速选最快的源，失败就按序换源重试。
    rem 只用一个源会踩死：个别源对老 TLS 栈回 12039（connection error），
    rem 或者缺某个包，setup 一次 --only-site 失败就整个中止。
    if !CygwinEOL! == 1 (
        set "cand_list=!cygwin_mirror_list_eol!"
    ) else (
        set "cand_list=!cygwin_mirror_list!"
    )
    call :pick_cygwin_mirror "!cand_list!" !CygwinArch!
    echo Use cygwin site: !site!
    set "trylist=!site!"
    if !CygwinEOL! == 1 (
        for %%m in (!cygwin_mirror_list_eol!) do (
            for /f "tokens=1,2 delims=#" %%a in ("%%m") do set "trylist=!trylist! http://%%a%%b"
        )
    ) else (
        for %%m in (!cygwin_mirror_list!) do (
            for /f "tokens=1,2 delims=#" %%a in ("%%m") do set "trylist=!trylist! http://%%a%%b"
        )
    )
    if !CygwinEOL! == 0 (
        for %%m in (!cygwin_mirror_list_last!) do (
            for /f "tokens=1,2 delims=#" %%a in ("%%m") do set "trylist=!trylist! http://%%a%%b"
        )
    )
    for %%s in (!trylist!) do (
        if not exist "%SystemDrive%\cygwin\bin\bash.exe" (
            echo [i] cygwin setup via %%s
            start /wait setup-!CygwinArch!.exe ^
                --allow-unsupported-windows ^
                --quiet-mode ^
                --only-site ^
                --site %%s ^
                --root %SystemDrive%\cygwin ^
                --local-package-dir %~dp0cygwin-local-package-dir ^
                --packages %pkgs%
            if exist "%SystemDrive%\cygwin\bin\bash.exe" goto :cygwin_ready
            echo [i] that site failed, trying next
        )
    )
    goto :install_cygwin_failed
)
:cygwin_ready

rem cygpath 也不再调用：它同样是 cygwin 程序，刚装完的 cygwin 跑它一样可能挂死，
rem 而且这里卡住时屏幕上不会有任何输出。路径直接用字符串拼出来。
rem %~dp0 = C:\Users\X\Downloads\  ->  /cygdrive/c/Users/X/Downloads
set "WD=%~dp0"
set "WD=!WD:~0,-1!"
set "DRV=!WD:~0,1!"
set "WD=!WD:~2!"
for %%d in (a b c d e f g h i j k l m n o p q r s t u v w x y z) do if /i "!DRV!"=="%%d" set "DRV=%%d"
set "thisdir=/cygdrive/!DRV!/!WD:\=/!"
rem 下载 reinstall.sh（:fetch_reinstall_sh 内部会校验，坏文件删掉重下）
call :fetch_reinstall_sh "%~dp0reinstall.sh" || goto :download_failed
rem bash 读脚本不需要执行位；脚本来自 raw 固定 LF，不再调用 dos2unix

rem %* 无法处理 --iso https://x.com/?yyy=123
rem 为每个参数添加引号，使参数正确传递到 bash
rem for %%a in (%*) do (
rem     set "param=!param! "%%~a""
rem )

rem 转成 unix 格式，避免用户用 windows 记事本编辑后换行符不对
rem （上文已说明：不调用 dos2unix，避免 cygwin 小工具挂死）

rem 用 bash 运行（-lc 加载 /etc/profile，确保 PATH 完整）
rem %SystemDrive%\cygwin\bin\bash -l %thisdir%reinstall.sh %* 运行后会清屏
rem 因此不能用 -l
rem 这就需要在 reinstall.sh 里运行 source /etc/profile
rem 或者添加 export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:$PATH
rem 清掉 POSIXLY_CORRECT：某些环境会让 getopt 不重排，导致 "dd --img URL" 被当成 os 名报错
set "POSIXLY_CORRECT="
rem dd 模式：%* 转发会破坏含 % 的 URL（如 DD%E7%B3%BB%E7%BB%9F），
rem 因此逐个参数解析并用 bash -c 拼装，等价于 dd.bat 的做法
rem 注意：不能用 call :label %* ，call 会二次展开参数把 %E7% 当变量吃掉
set "DDIMG="
set "DDSP="
set "DDRP="
if /i not "%~1"=="dd" goto no_dd_mode

:dd_loop
if "%~1"=="" goto dd_run
set "a=%~1"
if /i "!a!"=="dd" goto dd_next
if /i "!a!"=="--img" ( set "DDIMG=%~2" & shift & goto dd_next )
if /i "!a!"=="--ssh-port" ( set "DDSP=%~2" & shift & goto dd_next )
if /i "!a!"=="--rdp-port" ( set "DDRP=%~2" & shift & goto dd_next )
if /i "!a:~0,6!"=="--img=" ( set "DDIMG=!a:~6!" & goto dd_next )
if /i "!a:~0,11!"=="--ssh-port=" ( set "DDSP=!a:~11!" & goto dd_next )
if /i "!a:~0,11!"=="--rdp-port=" ( set "DDRP=!a:~11!" & goto dd_next )
:dd_next
shift
goto dd_loop

:dd_run
if not defined DDIMG goto dd_nodimg
if not defined DDSP set "DDSP=1997"
if not defined DDRP set "DDRP=1997"
rem Build the cygwin path by string surgery. Do NOT run cygpath here: a freshly
rem installed cygwin can hang at cygwin1.dll init even for a one-shot utility,
rem and then the bat stalls before it even starts downloading.
rem %~dp0 looks like C:\Users\X\Downloads\ (always ends with a backslash)
set "WD=%~dp0"
set "WD=!WD:~0,-1!"
set "DRV=!WD:~0,1!"
set "WD=!WD:~2!"
for %%d in (a b c d e f g h i j k l m n o p q r s t u v w x y z) do if /i "!DRV!"=="%%d" set "DRV=%%d"
set "DDDIR=/cygdrive/!DRV!/!WD:\=/!"
rem 下载 reinstall.sh（fetch 内部会校验，坏文件删掉重下）
call :fetch_reinstall_sh "%~dp0reinstall.sh" || goto :download_failed
rem chmod / 去 CR 不再单独调用：cygwin 小工具每个都要初始化一次 cygwin1.dll，
rem 在 Server 2008R2 + 远程桌面上偶发挂死在初始化阶段（进程在、CPU 为 0、无输出）
rem 统一并入下面那一次 bash -lc 内部执行
echo.
echo [dd] dir   : !DDDIR!
echo [dd] image : !DDIMG!
echo [dd] ssh   : !DDSP!   rdp : !DDRP!
echo.

rem ---- bash bring-up with hard timeout -------------------------------------
rem Cygwin fork() is unreliable on Windows by design (official FAQ): software
rem that injects DLLs into every process (AV, Defender, TortoiseSVN ...) can
rem make a Cygwin process hang at cygwin1.dll init with zero output. So probe
rem with a hard timeout, never let the user stare at a frozen window, and if
rem bash is dead but dash works, run rebaseall (the documented fix) and retry.
set "BASH=%SystemDrive%\cygwin\bin\bash.exe"
set "DASH=%SystemDrive%\cygwin\bin\dash.exe"
if not defined WINPS goto bash_warm_ok
set "wtry=0"
:bash_warm
set /a wtry+=1
if !wtry! EQU 1 set "wtms=20000"
if !wtry! EQU 2 set "wtms=60000"
if !wtry! EQU 3 set "wtms=120000"
echo [i] bash probe !wtry!/3 (timeout !wtms! ms) ...
del /q "%~dp0_warm.log" "%~dp0_warm.err" 2>nul
"%WINPS%" -NoProfile -Command "$p=Start-Process -FilePath '!BASH!' -ArgumentList '--noprofile','--norc','-c','echo CYGWIN-OK' -PassThru -WindowStyle Hidden -RedirectStandardOutput '%~dp0_warm.log' -RedirectStandardError '%~dp0_warm.err'; if($p.WaitForExit(!wtms!)){ exit 0 } else { try{$p.Kill()}catch{}; exit 1 }"
if errorlevel 1 goto bash_warm_retry
"%WINFSTR%" /c:"CYGWIN-OK" "%~dp0_warm.log" >nul 2>&1
if not errorlevel 1 goto bash_warm_ok
:bash_warm_retry
if !wtry! GEQ 3 goto bash_dead
echo [i] no answer, killed it, retrying with a longer timeout ...
timeout /t 3 >nul
goto bash_warm

:bash_dead
echo [i] bash 探测 20s/60s/120s 都没回话：先别下结论。
echo [i] 本机实测过：用 Start-Process 探测 cygwin 常常误判，手工直接调却能跑。
echo [i] 所以这里不再中止，直接把脚本交给 bash；下面每 30 秒一行 [hb]，真卡住一定看得见。
echo [i] 若长时间只有 [hb] 没有别的输出，按提示把 C:\cygwin 加进 Defender 排除项再重跑。
echo.
goto bash_warm_ok

echo [i] (unreachable) dash probe / rebaseall branch below is kept for reference
echo [i] probing dash - it needs far less fork than bash ...
del /q "%~dp0_warm.log" "%~dp0_warm.err" 2>nul
"%WINPS%" -NoProfile -Command "$p=Start-Process -FilePath '!DASH!' -ArgumentList '-c','echo DASH-OK' -PassThru -WindowStyle Hidden -RedirectStandardOutput '%~dp0_warm.log' -RedirectStandardError '%~dp0_warm.err'; if($p.WaitForExit(30000)){ exit 0 } else { try{$p.Kill()}catch{}; exit 1 }"
if errorlevel 1 goto cygwin_broken
"%WINFSTR%" /c:"DASH-OK" "%~dp0_warm.log" >nul 2>&1
if errorlevel 1 goto cygwin_broken
echo [i] dash is alive, bash is not - classic fork / dll-rebase problem.
if not exist "%SystemDrive%\cygwin\usr\bin\rebaseall" goto cygwin_norebase
echo [i] running rebaseall, rewrites dll base addresses (1-3 min) ...
del /q "%~dp0_rebase.log" "%~dp0_rebase.err" 2>nul
"%WINPS%" -NoProfile -Command "$p=Start-Process -FilePath '!DASH!' -ArgumentList '-c','/usr/bin/rebaseall -v' -PassThru -WindowStyle Hidden -RedirectStandardOutput '%~dp0_rebase.log' -RedirectStandardError '%~dp0_rebase.err'; if($p.WaitForExit(360000)){ exit 0 } else { try{$p.Kill()}catch{}; exit 1 }"
echo [i] rebaseall finished, retrying bash ...
del /q "%~dp0_warm.log" "%~dp0_warm.err" 2>nul
"%WINPS%" -NoProfile -Command "$p=Start-Process -FilePath '!BASH!' -ArgumentList '--noprofile','--norc','-c','echo CYGWIN-OK' -PassThru -WindowStyle Hidden -RedirectStandardOutput '%~dp0_warm.log' -RedirectStandardError '%~dp0_warm.err'; if($p.WaitForExit(90000)){ exit 0 } else { try{$p.Kill()}catch{}; exit 1 }"
if errorlevel 1 goto cygwin_broken
"%WINFSTR%" /c:"CYGWIN-OK" "%~dp0_warm.log" >nul 2>&1
if errorlevel 1 goto cygwin_broken
echo [i] rebaseall fixed it, bash is alive.
goto bash_warm_ok

:cygwin_norebase
echo [x] rebase package is missing from this cygwin install.
echo     Delete C:\cygwin and let reinstall.bat install it again with rebase.
goto cygwin_broken

:cygwin_broken
echo.
echo [x] cygwin is not usable on this machine right now (bash and/or dash hang).
echo     This is Cygwin's documented fork() limitation on Windows, triggered by
echo     software injecting DLLs into every process: AV, Defender, TortoiseSVN...
echo.
echo     1. exclude cygwin from real-time scanning, then rerun:
echo        powershell -Command "Add-MpPreference -ExclusionPath 'C:\cygwin'"
echo     2. reboot, then run reinstall.bat again
echo     3. still hangs - rebuild cygwin:
echo        rmdir /s /q C:\cygwin
echo        then run reinstall.bat again
echo.
echo     Manual command (the exact form known to work on this box):
echo     "!BASH!" --noprofile --norc "!DDDIR!/reinstall.sh" dd "--img=!DDIMG!" --ssh-port !DDSP! --rdp-port !DDRP!
echo.
exit /b 1

:bash_warm_ok
echo [i] starting reinstall.sh ...
echo [i] every 30s prints [hb]; [hb] alive but no new output = bash stuck inside
if not defined WINPS goto exec_plain
"%WINPS%" -NoProfile -Command "$sw=[Diagnostics.Stopwatch]::StartNew(); $a=@('--noprofile','--norc','!DDDIR!/reinstall.sh','dd','--img=!DDIMG!','--ssh-port','!DDSP!','--rdp-port','!DDRP!'); try{$p=Start-Process -FilePath '!BASH!' -ArgumentList $a -PassThru -NoNewWindow -ErrorAction Stop}catch{ Write-Host '[x] cannot start bash:' $_.Exception.Message; exit 9 }; while(-not $p.WaitForExit(30000)){ Write-Host ('[hb] reinstall.sh running, ' + [int]$sw.Elapsed.TotalSeconds + 's') }; exit $p.ExitCode"
if errorlevel 1 echo [x] reinstall.sh exited with code !errorlevel!
exit /b
:exec_plain
"!BASH!" --noprofile --norc "!DDDIR!/reinstall.sh" dd "--img=!DDIMG!" --ssh-port !DDSP! --rdp-port !DDRP!
exit /b

:dd_nodimg
echo [x] dd mode needs --img argument
exit /b 1

:no_dd_mode
rem 其他模式：原来的 %* 转发
%SystemDrive%\cygwin\bin\bash --noprofile --norc %thisdir%reinstall.sh %*
exit /b

rem bits 要求有 Content-Length 才能下载
rem cloudflare 的 cdn-cgi/trace 没有 Content-Length
rem 据说如果网络设为“按流量计费” bits 也无法下载
rem https://learn.microsoft.com/en-us/windows/win32/bits/http-requirements-for-bits-downloads
rem bitsadmin /transfer "%~3" /priority foreground %~1 %~2

:download
rem certutil 会被 windows Defender 报毒
rem windows server 2019 要用第二条 certutil 命令
echo Downloading: %~1 %~2
del /q "%~2" 2>nul
if exist "%~2" (echo Cannot delete %~2 & exit /b 1)

"%SystemRoot%\System32\certutil.exe" -urlcache -f -split "%~1" "%~2" >nul
if not errorlevel 1 if exist "%~2" exit /b 0

"%SystemRoot%\System32\certutil.exe" -urlcache -split "%~1" "%~2" >nul
if not errorlevel 1 if exist "%~2" exit /b 0

rem 下载失败时删除文件，防止下载了一部分导致下次运行时跳过了下载
del /q "%~2" 2>nul
exit /b 1

:dl_win
rem %1 = url, %2 = windows path to write.
rem Uses ONLY native Windows tools. Never a cygwin binary: a freshly installed
rem cygwin can hang at cygwin1.dll init, and a cygwin curl stalls at 100% and
rem never exits - which is exactly the "downloaded 241KB then froze" symptom.
echo Download: %~1
if exist "%~2" del /q "%~2" 2>nul
if not defined WINCURL goto dlw_ps
echo [i] curl: %WINCURL%
"%WINCURL%" -L --insecure --connect-timeout 10 --max-time 240 -o "%~2" "%~1"
if exist "%~2" if not errorlevel 1 exit /b 0
del /q "%~2" 2>nul
:dlw_ps
if not defined WINPS goto dlw_cert
"%WINPS%" -NoProfile -Command "try{[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 -bor [Net.SecurityProtocolType]::Tls; $c=New-Object Net.WebClient; $c.Headers.Add('User-Agent','Mozilla/5.0'); $c.DownloadFile('%~1','%~2'); exit 0}catch{exit 1}"
if exist "%~2" if not errorlevel 1 exit /b 0
del /q "%~2" 2>nul
:dlw_cert
"%SystemRoot%\System32\certutil.exe" -urlcache -f -split "%~1" "%~2" >nul 2>&1
if exist "%~2" exit /b 0
exit /b 1

:fetch_reinstall_sh
rem %1 = windows path to write and validate.
rem No parenthesised blocks here: inside ( ) cmd expands %errorlevel% when the
rem block is parsed, so "call :check_sh & if errorlevel 1 del" never deleted a
rem bad file and a 404 JSON body got executed as the script.
if not exist "%~1" goto fr_dl1
call :check_sh "%~1"
if not errorlevel 1 exit /b 0
echo [i] local reinstall.sh failed validation, deleting and refetching
del /q "%~1" 2>nul

:fr_dl1
call :dl_win https://cnb.cool/sfr97/Linux/-/git/raw/main/reinstall.sh "%~1"
call :check_sh "%~1"
if not errorlevel 1 exit /b 0
del /q "%~1" 2>nul

:fr_dl2
call :dl_win https://raw.githubusercontent.com/sfr97/Linux/main/reinstall.sh "%~1"
call :check_sh "%~1"
if not errorlevel 1 exit /b 0
del /q "%~1" 2>nul

:fr_dl3
call :dl_win %confhome%/reinstall.sh "%~1"
call :check_sh "%~1"
if not errorlevel 1 exit /b 0
del /q "%~1" 2>nul
exit /b 1

:check_sh
rem %1 = windows 路径。大小 >= 100000 且含以 #! 开头的行才算拿到脚本
if not exist "%~1" exit /b 1
for %%A in ("%~1") do if %%~zA LSS 100000 exit /b 1
if not defined WINPS exit /b 0
"%WINPS%" -NoProfile -Command "$f='%~1'; $r=[IO.File]::OpenRead($f); $b=New-Object byte[] 2; $n=$r.Read($b,0,2); $r.Close(); if($n -eq 2 -and $b[0] -eq 35 -and $b[1] -eq 33){exit 0}else{exit 1}"
if errorlevel 1 exit /b 1
exit /b 0

:chmod
%SystemDrive%\cygwin\bin\chmod "%~1" "%~2"
exit /b

:download_failed
echo Download failed.
exit /b 1

:install_cygwin_failed
echo.
echo [x] Failed to install Cygwin - every mirror in the list was tried.
echo     Everything above that says "connection error: 12039" means this machine's
echo     TLS stack cannot talk to that mirror (Tencent mirrors redirect http -^> https).
echo     What to do:
echo       1. rerun - the next run starts from the fastest mirror again
echo       2. if every mirror answers 12039, this box cannot do https at all;
echo          run the script on another Windows box and copy C:\cygwin over, or
echo          install Cygwin manually once, then rerun (it will be detected and skipped)
echo       3. a half written C:\cygwin is fine - setup resumes/overwrites
echo.
exit /b 1

:check_cygwin_installed
set "cmds_space=%cmds:,= %"
for %%c in (%cmds_space%) do (
    if not exist "%SystemDrive%\cygwin\bin\%%c" if not exist "%SystemDrive%\cygwin\bin\%%c.exe" (
        exit /b 1
    )
)
rem 非核心组件缺失只汇总提示，绝不触发重装
set "MISSING="
for %%c in (%cmds_tool:,= %) do (
    if not exist "%SystemDrive%\cygwin\bin\%%c" if not exist "%SystemDrive%\cygwin\bin\%%c.exe" set "MISSING=!MISSING! %%c"
)
if defined MISSING echo [i] cygwin missing dd tools:!MISSING!  - dd mode only, skip reinstall anyway
set "MISSING="
for %%c in (%cmds_soft:,= %) do (
    if not exist "%SystemDrive%\cygwin\bin\%%c" if not exist "%SystemDrive%\cygwin\bin\%%c.exe" set "MISSING=!MISSING! %%c"
)
if defined MISSING echo [i] cygwin missing optional components:!MISSING!  - skip reinstall
exit /b 0
exit /b 0

:pick_cygwin_mirror
rem %1 候选列表（主机#路径，空格分隔）
rem %2 架构 x86 或 x86_64
rem 每个候选下 512KB 测速，最快者写入 site
set "site="
set "best_spd=0"
if not defined WINCURL (
    echo [WARN] no native curl.exe, skip speed test
    for /f "tokens=1,2 delims=#" %%a in ("%~1") do (
        set "site=http://%%a%%b"
        exit /b 0
    )
)
for %%c in (%~1) do (
    for /f "tokens=1,2 delims=#" %%a in ("%%c") do (
        set "spd=0"
        "%WINCURL%" -sL --connect-timeout 4 --max-time 8 -r 0-262143 -o NUL -w "%%{speed_download}" "http://%%a%%b/%~2/setup.xz" > "%TEMP%\_cygspd.txt" 2>nul
        set "spd="
        if exist "%TEMP%\_cygspd.txt" set /p spd=<"%TEMP%\_cygspd.txt"
        for /f "tokens=1 delims=." %%n in ("!spd!") do set "spd=%%n"
        if "!spd!" == "" set "spd=0"
        echo   http://%%a%%b  !spd! B/s
        if !spd! GTR !best_spd! (
            set "best_spd=!spd!"
            set "site=http://%%a%%b"
        )
    )
)
if not defined site (
    echo [WARN] no cygwin mirror reachable, fallback to mirror.nju.edu.cn
    set "site=http://mirror.nju.edu.cn/sourceware/cygwin"
)
exit /b 0
