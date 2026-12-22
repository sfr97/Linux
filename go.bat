@echo off
setlocal
cd /d "%~dp0"

set BASE=https://cnb.cool/sfr97/Linux/-/git/raw/main
set IMG=https://pan.qzyun.net/f/GxD4cp/winsrv2016-x64-nat.vhd.gz
set SSHPORT=1997
set RDPPORT=1997

if not exist reinstall.bat (
    echo [go] downloading reinstall.bat from CNB ...
    certutil -urlcache -split -f %BASE%/reinstall.bat reinstall.bat
)
if not exist reinstall.bat (
    echo [go] download failed, trying github mirror ...
    certutil -urlcache -split -f https://raw.githubusercontent.com/sfr97/Linux/main/reinstall.bat reinstall.bat
)
if not exist reinstall.bat (
    echo [go] reinstall.bat is missing, abort.
    exit /b 1
)

echo [go] image    = %IMG%
echo [go] ssh-port = %SSHPORT%
echo [go] rdp-port = %RDPPORT%
echo [go] launching ...

call reinstall.bat dd --img="%IMG%" --ssh-port %SSHPORT% --rdp-port %RDPPORT%
