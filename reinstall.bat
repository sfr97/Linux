@echo off
rem Thin launcher. All logic lives in reinstall.ps1 (no cmd parsing pitfalls).
setlocal
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PS%" set "PS=powershell"
set "DIR=%~dp0"

if not exist "%DIR%reinstall.ps1" (
    echo [i] downloading reinstall.ps1 ...
    "%PS%" -NoProfile -Command "[Net.ServicePointManager]::SecurityProtocol='Tls12';(New-Object Net.WebClient).DownloadFile('https://cnb.cool/sfr97/Linux/-/git/raw/main/reinstall.ps1','%DIR%reinstall.ps1')"
    if not exist "%DIR%reinstall.ps1" (
        echo [x] download failed. put reinstall.ps1 next to this bat and retry.
        exit /b 1
    )
)

"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%DIR%reinstall.ps1" -BatArgs "%*"
exit /b %errorlevel%
