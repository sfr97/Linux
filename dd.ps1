<#
  dd.ps1 - Windows 上一键跑 reinstall.sh（dd 模式）

  为什么要有这个文件：reinstall.bat 是 cmd 批处理，Server 2016 / 精简系统上
  curl / findstr / 括号块 / PATH 各种坑叠在一起，报错信息还互相掩盖。
  这里只用 PowerShell + 系统自带的 .NET，动作只有三件：
    1. 用 .NET 下 reinstall.sh 并校验首行是 #!
    2. 把 Windows 路径换算成 /cygdrive/c/...
    3. 直接调用 C:\cygwin\bin\bash.exe 跑脚本，父进程每 30 秒打印一次心跳

  用法：
    powershell -NoProfile -ExecutionPolicy Bypass -File dd.ps1 -Img "https://.../x.vhd.gz"
    powershell -NoProfile -ExecutionPolicy Bypass -File dd.ps1 -Img "https://..." -SshPort 1997 -RdpPort 1997
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Img,
    [int]$SshPort = 1997,
    [int]$RdpPort = 1997,
    [string]$CygwinRoot = "$env:SystemDrive\cygwin",
    [int]$ProbeTimeoutSec = 25
)

$ErrorActionPreference = 'Stop'

function Say($msg) { Write-Host "[i] $msg" }
function Die($msg) { Write-Host "[x] $msg" -ForegroundColor Red; exit 1 }

# 尝试启用 TLS 1.2（Server 2016 默认可能没开）
try {
    [Net.ServicePointManager]::SecurityProtocol =
        [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 -bor [Net.SecurityProtocolType]::Tls
} catch { }

$bash = Join-Path $CygwinRoot 'bin\bash.exe'
if (-not (Test-Path -LiteralPath $bash)) {
    Die "找不到 $bash —— 先装 cygwin（或把已装好的 cygwin 拷到 $CygwinRoot）"
}
Say "bash: $bash"

# ---- 以管理员身份运行检查 -------------------------------------------------
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Die '请用管理员身份打开 PowerShell 再运行' }

# ---- 工作目录就用脚本所在目录 ----------------------------------------------
$work = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $work) { $work = (Get-Location).Path }
Set-Location -LiteralPath $work
Say "work dir: $work"

# ---- 下载并校验 reinstall.sh ----------------------------------------------
$sh = Join-Path $work 'reinstall.sh'

function Test-Sh([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) { return $false }
    $fi = Get-Item -LiteralPath $path
    if ($fi.Length -lt 100000) { return $false }
    $fs = [IO.File]::OpenRead($path)
    try {
        $buf = New-Object byte[] 2
        $n = $fs.Read($buf, 0, 2)
    } finally { $fs.Close() }
    return ($n -eq 2 -and $buf[0] -eq 35 -and $buf[1] -eq 33)   # '#!'
}

if (Test-Sh $sh) {
    Say "reuse local reinstall.sh ($((Get-Item -LiteralPath $sh).Length) bytes)"
} else {
    if (Test-Path -LiteralPath $sh) { Remove-Item -LiteralPath $sh -Force -ErrorAction SilentlyContinue }
    $urls = @(
        'https://cnb.cool/sfr97/Linux/-/git/raw/main/reinstall.sh',
        'https://raw.githubusercontent.com/sfr97/Linux/main/reinstall.sh',
        'https://gitee.com/fr97/linux/raw/main/reinstall.sh'
    )
    $ok = $false
    foreach ($u in $urls) {
        Say "downloading $u"
        try {
            $wc = New-Object Net.WebClient
            $wc.Headers.Add('User-Agent', 'Mozilla/5.0')
            $wc.DownloadFile($u, $sh)
        } catch {
            Write-Host "    failed: $($_.Exception.Message)"
        }
        if (Test-Sh $sh) { $ok = $true; break }
        if (Test-Path -LiteralPath $sh) { Remove-Item -LiteralPath $sh -Force -ErrorAction SilentlyContinue }
    }
    if (-not $ok) { Die 'reinstall.sh 三个源都没下下来（或都不是正常脚本）' }
    Say "downloaded reinstall.sh ($((Get-Item -LiteralPath $sh).Length) bytes)"
}

# ---- Windows 路径 -> /cygdrive/c/... ---------------------------------------
function ConvertTo-CygPath([string]$p) {
    $full = [IO.Path]::GetFullPath($p)
    $drive = $full.Substring(0, 1).ToLower()
    $rest = $full.Substring(2).Replace('\', '/')
    return "/cygdrive/$drive$rest"
}

# ---- 探测 bash 能不能跑 ----------------------------------------------------
Say "probing bash (max ${ProbeTimeoutSec}s) ..."
try {
    $probe = Start-Process -FilePath $bash `
        -ArgumentList @('--noprofile', '--norc', '-c', 'echo CYGWIN-OK') `
        -PassThru -NoNewWindow -RedirectStandardOutput "$work\_probe.log" `
        -RedirectStandardError "$work\_probe.err"
    if (-not $probe.WaitForExit($ProbeTimeoutSec * 1000)) {
        try { $probe.Kill() } catch { }
        Write-Host "[!] bash 探测超时 —— 但不中止，直接交给 bash 跑（下面有 30s 心跳）" -ForegroundColor Yellow
        Write-Host "[!] 若长时间只有 [hb]：powershell -Command `"Add-MpPreference -ExclusionPath 'C:\cygwin'`" 后重启再试" -ForegroundColor Yellow
    }
} catch {
    Write-Host "[!] 启动探测进程失败: $($_.Exception.Message) —— 继续直接执行" -ForegroundColor Yellow
}
$probeOut = ''
if (Test-Path -LiteralPath "$work\_probe.log") { $probeOut = (Get-Content -LiteralPath "$work\_probe.log" -Raw) }
if ($probeOut -notmatch 'CYGWIN-OK') {
    Write-Host "[!] 探测没拿到 CYGWIN-OK（日志 $work\_probe.log）—— 继续执行，不中止" -ForegroundColor Yellow
}
Say 'bash ok'

# ---- 开始执行 --------------------------------------------------------------
$cygSh = ConvertTo-CygPath $sh
Say "script : $cygSh"
Say "image  : $Img"
Say "ports  : ssh=$SshPort rdp=$RdpPort"
Write-Host '[i] starting reinstall.sh - 每 30 秒一行 [hb] 表示父进程还活着' -ForegroundColor Yellow
Write-Host ''

$bashArgs = @('--noprofile', '--norc', $cygSh, 'dd', "--img=$Img", '--ssh-port', "$SshPort", '--rdp-port', "$RdpPort")
$sw = [Diagnostics.Stopwatch]::StartNew()
$p = Start-Process -FilePath $bash -ArgumentList $bashArgs -PassThru -NoNewWindow
while (-not $p.WaitForExit(30000)) {
    Write-Host ("[hb] reinstall.sh running, {0}s" -f [int]$sw.Elapsed.TotalSeconds) -ForegroundColor DarkGray
}

$code = $p.ExitCode
Write-Host ''
Say "reinstall.sh exited with code $code"
exit $code
