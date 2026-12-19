@echo off
setlocal enabledelayedexpansion
rem ============================================================
rem  dd.bat - run reinstall.sh in dd mode, bypassing bat %%* forwarding
rem  两种写法都支持（参数顺序任意）：
rem    dd.bat "IMAGE_URL" [SSH_PORT] [RDP_PORT]
rem    dd.bat dd --img "IMAGE_URL" --ssh-port 1997 --rdp-port 1997
rem    dd.bat dd --img="IMAGE_URL" --ssh-port=1997 --rdp-port=1997
rem ============================================================

if "%~1"=="" goto usage

set "IMG="
set "SP="
set "RP="

:parse
if "%~1"=="" goto parsed
set "a=%~1"
rem 跳过 dd
if /i "!a!"=="dd" goto next
rem 长选项 + 空格传值
if /i "!a!"=="--img"      ( set "IMG=%~2" & shift & goto next )
if /i "!a!"=="--ssh-port" ( set "SP=%~2"  & shift & goto next )
if /i "!a!"=="--rdp-port" ( set "RP=%~2"  & shift & goto next )
rem 长选项 + 等号传值
if /i "!a:~0,6!"=="--img="      ( set "IMG=!a:~6!"  & goto next )
if /i "!a:~0,11!"=="--ssh-port=" ( set "SP=!a:~11!" & goto next )
if /i "!a:~0,11!"=="--rdp-port=" ( set "RP=!a:~11!" & goto next )
rem 其他选项忽略（dd 模式用不到）
if "!a:~0,2!"=="--" goto next
rem 纯位置参数：URL / 端口
if not defined IMG ( set "IMG=!a!" ) else if not defined SP ( set "SP=!a!" ) else if not defined RP ( set "RP=!a!" )
:next
shift
goto parse

:parsed
if not defined IMG goto usage
if not defined SP set "SP=1997"
if not defined RP set "RP=1997"

set "BASH=%SystemDrive%\cygwin\bin\bash.exe"
set "CYGPATH=%SystemDrive%\cygwin\bin\cygpath.exe"

if not exist "%BASH%" (
    echo [i] Cygwin not found - running reinstall.bat once to install it, please wait...
    call "%~dp0reinstall.bat" -h
)
if not exist "%BASH%" goto nochygin
if not exist "%~dp0reinstall.sh" goto nosh

cd /d "%~dp0"
for /f "delims=" %%i in ('"%CYGPATH%" -u .') do set "UDIR=%%i"

echo.
echo [dd] dir   : !UDIR!
echo [dd] image : !IMG!
echo [dd] ssh   : !SP!   rdp : !RP!
echo.

"%BASH%" -c "export PATH=/usr/bin:/bin:$PATH; cd '!UDIR!' && exec bash ./reinstall.sh dd --img='!IMG!' --ssh-port=!SP! --rdp-port=!RP!"

echo.
pause
exit /b 0

:nochygin
echo [x] Cygwin not found: %BASH%
echo     Run reinstall.bat once to install Cygwin, then retry.
pause
exit /b 1

:nosh
echo [x] reinstall.sh not found beside this script.
echo     Run reinstall.bat once to download it, then retry.
pause
exit /b 1

:usage
echo Usage: dd.bat "IMAGE_URL" [SSH_PORT] [RDP_PORT]
echo    or: dd.bat dd --img "IMAGE_URL" --ssh-port 1997 --rdp-port 1997
echo Example:
echo   dd.bat "https://gitcode.com/fr97/dd/releases/download/win/winsrv2016-x64-nat.vhd.gz" 1997 1997
pause
exit /b 1
