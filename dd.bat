@echo off
setlocal enabledelayedexpansion
rem ============================================================
rem  dd.bat - run reinstall.sh in dd mode, bypassing bat %* forwarding
rem  usage: dd.bat "IMAGE_URL" [SSH_PORT] [RDP_PORT]
rem ============================================================

if "%~1"=="" goto usage

set "IMG=%~1"
set "SP=%~2"
if "%SP%"=="" set "SP=1997"
set "RP=%~3"
if "%RP%"=="" set "RP=1997"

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
echo Example:
echo   dd.bat "https://gitcode.com/fr97/dd/releases/download/win/winsrv2016-x64-nat.vhd.gz" 1997 1997
pause
exit /b 1
