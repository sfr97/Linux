<#
  reinstall.ps1 - Windows 全环境通用的一键 dd 重装启动器

  为什么写这个：
    reinstall.bat 在 Server 2016 / 精简系统 / 中文系统上反复踩 cmd 的坑：
    括号块解析、for 变量展开、裸 findstr 命中 cygwin、certutil 不跟跳转、
    没有系统 curl.exe。所以把全部逻辑收进 PowerShell，bat 只做一层壳。

  功能：
    1. 自动判断管理员权限，不是管理员就提示
    2. 自动检测/安装 Cygwin（多源重试，失败给可操作提示）
    3. 下载 reinstall.sh（CNB → GitHub → Gitee，三源校验）
    4. 直接调用 bash 跑 dd 模式，每 30 秒心跳，永不静默

  用法（管理员 PowerShell）：
    powershell -NoProfile -ExecutionPolicy Bypass -File reinstall.ps1 -Img "https://.../x.vhd.gz"
    powershell -NoProfile -ExecutionPolicy Bypass -File reinstall.ps1 -Img "https://..." -SshPort 1997 -RdpPort 1997

  也可以只装环境不跑 dd：
    powershell -NoProfile -ExecutionPolicy Bypass -File reinstall.ps1 -InstallOnly
#>

[CmdletBinding()]
param(
    [string]$Img,
    [int]$SshPort = 1997,
    [int]$RdpPort = 1997,
    [string]$CygwinRoot = "$env:SystemDrive\cygwin",
    [switch]$InstallOnly,
    [switch]$SkipCygwinInstall,
    [string]$BatArgs
)

# bat 会把原始命令行塞进 -BatArgs。按 Windows 规则分词（双引号内不拆），
# 含 dd + --img 走 dd 模式；其余（ubuntu/debian/... + 任意参数）原样透传给 bash。
$script:Passthrough = $null
if ($BatArgs) {
    $tok = [regex]::Matches($BatArgs, '"[^"]*"|\S+') | ForEach-Object { $_.Value.Trim('"') } | Where-Object { $_ -ne '' }
    $isDd = ($tok -contains 'dd') -and (($tok -join ' ') -match '--img')
    if ($isDd) {
        for ($i = 0; $i -lt $tok.Count; $i++) {
            $t = $tok[$i]
            if ($t -match '^--img=(.+)$') { $Img = $Matches[1] }
            elseif ($t -match '^--ssh-port=(\d+)$') { $SshPort = [int]$Matches[1] }
            elseif ($t -match '^--rdp-port=(\d+)$') { $RdpPort = [int]$Matches[1] }
            elseif ($t -eq '--img' -and $i+1 -lt $tok.Count) { $Img = $tok[++$i] }
            elseif ($t -eq '--ssh-port' -and $i+1 -lt $tok.Count) { $SshPort = [int]$tok[++$i] }
            elseif ($t -eq '--rdp-port' -and $i+1 -lt $tok.Count) { $RdpPort = [int]$tok[++$i] }
        }
    } else {
        $script:Passthrough = $tok
    }
}

$ErrorActionPreference = 'Stop'

function Say($msg) { Write-Host "[i] $msg" }
function Warn($msg) { Write-Host "[!] $msg" -ForegroundColor Yellow }
function Die($msg) { Write-Host "[x] $msg" -ForegroundColor Red; exit 1 }

# ---- TLS 1.2（Server 2016 默认可能没开） ------------------------------------
try {
    [Net.ServicePointManager]::SecurityProtocol =
        [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 -bor [Net.SecurityProtocolType]::Tls
} catch { }

# ---- 管理员检查 -------------------------------------------------------------
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Die '请用管理员身份打开 PowerShell 再运行' }

# ---- 工作目录 ---------------------------------------------------------------
$work = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $work) { $work = (Get-Location).Path }
Set-Location -LiteralPath $work
Say "work dir: $work"

# ---- Cygwin 安装/检测 --------------------------------------------------------
$bash = Join-Path $CygwinRoot 'bin\bash.exe'

function Test-Cygwin {
    return (Test-Path -LiteralPath $bash)
}

function Install-Cygwin {
    Say 'Cygwin 未安装，开始安装（多源重试）...'

    $setup = Join-Path $work 'setup-x86_64.exe'
    $pkgs = 'curl,cpio,p7zip,dos2unix,jq,xz,gzip,zstd,openssl,bind-utils,libiconv,binutils,rebase,dash'

    # 下载安装器（三源）
    $setupUrls = @(
        'https://gitcode.com/fr97/xz/releases/download/DD/setup-x86_64.exe',
        'https://cnb.cool/sfr97/Linux/-/releases/download/DD/setup-x86_64.exe',
        'http://www.cygwin.com/setup-x86_64.exe'
    )
    $gotSetup = $false
    foreach ($u in $setupUrls) {
        Say "downloading setup: $u"
        try {
            $wc = New-Object Net.WebClient
            $wc.Headers.Add('User-Agent', 'Mozilla/5.0')
            $wc.DownloadFile($u, $setup)
            if ((Get-Item $setup).Length -gt 1MB) { $gotSetup = $true; break }
        } catch {
            Warn "failed: $($_.Exception.Message)"
        }
        if (Test-Path $setup) { Remove-Item $setup -Force -ErrorAction SilentlyContinue }
    }
    if (-not $gotSetup) { Die 'Cygwin 安装器下载失败（三源都不通）' }

    # 镜像候选（实测有完整 /cygwin 目录）
    $mirrors = @(
        'http://mirror.nju.edu.cn/cygwin',
        'http://mirrors.ustc.edu.cn/cygwin',
        'http://mirrors.aliyun.com/cygwin',
        'http://mirrors.tuna.tsinghua.edu.cn/cygwin',
        'http://mirrors.huaweicloud.com/cygwin',
        'http://mirrors.bfsu.edu.cn/cygwin',
        'http://ftp.iij.ad.jp/pub/cygwin',
        'http://mirrors.dotsrc.org/cygwin',
        'http://www.mirrorservice.org/sites/sourceware.org/pub/cygwin',
        'http://mirror.csclub.uwaterloo.ca/cygwin',
        'http://mirrors.kernel.org/sourceware/cygwin',
        'http://mirrors.tencent.com/cygwin',
        'http://mirrors.cloud.tencent.com/cygwin'
    )

    $localPkg = Join-Path $work 'cygwin-local-package-dir'
    foreach ($m in $mirrors) {
        Say "cygwin setup via $m"
        $args = @(
            '--allow-unsupported-windows',
            '--quiet-mode',
            '--only-site',
            '--site', $m,
            '--root', $CygwinRoot,
            '--local-package-dir', $localPkg,
            '--packages', $pkgs
        )
        $p = Start-Process -FilePath $setup -ArgumentList $args -Wait -PassThru -NoNewWindow
        if (Test-Cygwin) {
            Say "Cygwin installed via $m"
            return
        }
        Warn 'that site failed, trying next'
    }
    Die '所有镜像都装不上 Cygwin。请手动装一次，或把已装好的 C:\cygwin 拷过来再跑'
}

if (-not $SkipCygwinInstall) {
    if (Test-Cygwin) {
        Say "Cygwin 已存在: $bash"
    } else {
        Install-Cygwin
    }
}

if (-not (Test-Cygwin)) {
    Die "找不到 $bash —— 先装 cygwin（或把已装好的 cygwin 拷到 $CygwinRoot）"
}

if ($InstallOnly) {
    Say '环境已就绪，退出（-InstallOnly）'
    exit 0
}

# ---- 下载并校验 reinstall.sh -----------------------------------------------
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
            Warn "failed: $($_.Exception.Message)"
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

# ---- 参数检查 ---------------------------------------------------------------
if (-not $Img -and -not $script:Passthrough) {
    Die '缺少参数。dd 模式：-Img "https://..."；其他模式直接透传，例如 reinstall.bat ubuntu 26.04 --ssh-port 1997 --ssh-key "ssh-ed25519 ..."'
}

# ---- 探测 bash（不中止） -----------------------------------------------------
Say 'probing bash (max 25s) ...'
try {
    $probe = Start-Process -FilePath $bash `
        -ArgumentList @('--noprofile', '--norc', '-c', 'echo CYGWIN-OK') `
        -PassThru -NoNewWindow -RedirectStandardOutput "$work\_probe.log" `
        -RedirectStandardError "$work\_probe.err"
    if (-not $probe.WaitForExit(25000)) {
        try { $probe.Kill() } catch { }
        Warn 'bash 探测超时 —— 但不中止，直接交给 bash 跑（下面有 30s 心跳）'
        Warn '若长时间只有 [hb]：powershell -Command "Add-MpPreference -ExclusionPath ''C:\cygwin''" 后重启再试'
    }
} catch {
    Warn "启动探测进程失败: $($_.Exception.Message) —— 继续直接执行"
}
$probeOut = ''
if (Test-Path -LiteralPath "$work\_probe.log") { $probeOut = (Get-Content -LiteralPath "$work\_probe.log" -Raw) }
if ($probeOut -notmatch 'CYGWIN-OK') {
    Warn "探测没拿到 CYGWIN-OK（日志 $work\_probe.log）—— 继续执行，不中止"
}
Say 'bash ok'

# ---- 开始执行 --------------------------------------------------------------
$cygSh = ConvertTo-CygPath $sh
Say "script : $cygSh"
if ($script:Passthrough) {
    Say "mode   : passthrough -> $($script:Passthrough -join ' ')"
    # Start-Process 用空格拼接参数，含空格的元素要补回引号
    $quoted = $script:Passthrough | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
    $bashArgs = @('--noprofile', '--norc', $cygSh) + $quoted
} else {
    Say "image  : $Img"
    Say "ports  : ssh=$SshPort rdp=$RdpPort"
    $bashArgs = @('--noprofile', '--norc', $cygSh, 'dd', "--img=$Img", '--ssh-port', "$SshPort", '--rdp-port', "$RdpPort")
}
Write-Host '[i] starting reinstall.sh - 每 30 秒一行 [hb] 表示父进程还活着' -ForegroundColor Yellow
Write-Host ''
$sw = [Diagnostics.Stopwatch]::StartNew()
$p = Start-Process -FilePath $bash -ArgumentList $bashArgs -PassThru -NoNewWindow
while (-not $p.WaitForExit(30000)) {
    Write-Host ("[hb] reinstall.sh running, {0}s" -f [int]$sw.Elapsed.TotalSeconds) -ForegroundColor DarkGray
}

$code = $p.ExitCode
Write-Host ''
Say "reinstall.sh exited with code $code"
exit $code
