# RibbonReel / AI Video Studio — Idempotent Installer (Windows PowerShell 5.1 / 7)
#
#   Local folder:  powershell -ExecutionPolicy Bypass -File .\install.ps1 [-Lang en|zh] [-Lan]
#   Global (EN):   irm https://ribbonreel.com/install.ps1 | iex
#   China  (ZH):   irm https://aivideo.dorapush.com/install.ps1 | iex
#
# Steps: locate/download kit -> start Docker Desktop (detached) -> generate or reuse STUDIO_API_TOKEN ->
#        docker compose up -> wire MCP + SKILL.md for installed AI clients -> print Web Console URL.
param(
    [string]$Lang = '',
    [switch]$Lan,
    [switch]$NoOpen,
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$ExtraArgs
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

if ($ExtraArgs) {
    for ($idx = 0; $idx -lt $ExtraArgs.Count; $idx++) {
        $a = $ExtraArgs[$idx]
        if ($a -eq '--lang' -and ($idx + 1) -lt $ExtraArgs.Count) { $Lang = $ExtraArgs[$idx + 1]; $idx++ }
        elseif ($a -like '--lang=*') { $Lang = $a.Substring(7) }
        elseif ($a -eq '--lan') { $Lan = $true }
        elseif ($a -match '^(?i)--?no-?open$') { $NoOpen = $true }
    }
}

$ReqLang = if ($Lang) { $Lang } elseif ($env:STUDIO_LANG) { $env:STUDIO_LANG } elseif ($env:AIVIDEO_LANG) { $env:AIVIDEO_LANG } else { '' }
$ExplicitLang = [bool]$ReqLang
if (-not $ReqLang) {
    try { $ReqLang = [System.Globalization.CultureInfo]::CurrentUICulture.Name } catch { $ReqLang = 'en-US' }
}
$LangMode = if ($ReqLang -and $ReqLang.ToLower().StartsWith('zh')) { 'zh' } else { 'en' }

if ($LangMode -eq 'zh') {
    $KitUrl = if ($env:AIVIDEO_KIT_URL) { $env:AIVIDEO_KIT_URL } else { 'https://aivideo.dorapush.com/download/aivideo-studio-kit.zip' }
    $DefaultImage = 'docker.cnb.cool/aivideo-studio-cn/studio/aivideo-studio:latest'
    $DefaultTz = 'Asia/Shanghai'
} else {
    $KitUrl = if ($env:AIVIDEO_KIT_URL) { $env:AIVIDEO_KIT_URL } else { 'https://ribbonreel.com/download/aivideo-studio-kit.zip' }
    $DefaultImage = 'ghcr.io/ribbonreel/studio:latest'
    $DefaultTz = 'UTC'
}

$Target = if ($env:AIVIDEO_HOME) { $env:AIVIDEO_HOME } else { Join-Path $HOME 'aivideo-studio' }
$Placeholder = 'replace-with-random-48-hex-token'
$Utf8NoBom = New-Object System.Text.UTF8Encoding $false
if ($env:STUDIO_NO_OPEN -in @('1', 'true', 'TRUE', 'yes', 'YES')) { $NoOpen = $true }

function Msg([string]$en, [string]$zh) { if ($LangMode -eq 'zh') { return $zh } return $en }
function Log($m) { Write-Host "== $m" }
# Note: when executed via `irm | iex`, never call `exit` (it closes the user's terminal); always throw.
function Fail($m) { throw "[FAIL] $m" }
function Write-Utf8($path, $text) { [System.IO.File]::WriteAllText($path, $text, $Utf8NoBom) }

function Write-JsonAtomic($path, $text) {
    $parent = Split-Path -Path $path -Parent
    if ($parent) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
    $tmp = "$path.tmp.$PID.$([guid]::NewGuid().ToString('N'))"
    try {
        [System.IO.File]::WriteAllText($tmp, $text, $Utf8NoBom)
        Move-Item -LiteralPath $tmp -Destination $path -Force
    } catch {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        throw
    }
}

function Read-EnvValue([string]$text, [string]$key) {
    if (-not $text) { return '' }
    $m = [regex]::Match($text, "(?m)^$([regex]::Escape($key))=(.*)$")
    if (-not $m.Success) { return '' }
    $v = $m.Groups[1].Value.Trim("`r", "`n", ' ', "`t")
    if (($v.Length -ge 2) -and (($v.StartsWith('"') -and $v.EndsWith('"')) -or ($v.StartsWith("'") -and $v.EndsWith("'")))) {
        $v = $v.Substring(1, $v.Length - 2)
    }
    return $v
}

function Invoke-NativeQuiet([scriptblock]$Action) {
    $prevEap = $ErrorActionPreference
    try {
        # In Windows PowerShell 5.1, $ErrorActionPreference='Stop' with 2>$null/*>$null throws on native command stderr.
        $ErrorActionPreference = 'Continue'
        & $Action
        return $LASTEXITCODE
    } catch {
        return 1
    } finally {
        $ErrorActionPreference = $prevEap
    }
}

function Set-EnvVar([string]$text, [string]$key, [string]$val) {
    $pat = "(?m)^$([regex]::Escape($key))=[^\r\n]*"
    if ($text -match $pat) {
        return [regex]::Replace($text, $pat, { param($m) "${key}=${val}" })
    }
    return ($text.TrimEnd("`r", "`n")) + "`n${key}=${val}`n"
}

# ---------- 0. Locate or download kit ----------
if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot 'docker-compose.yml'))) {
    $Target = $PSScriptRoot
    Log (Msg "[0] Using local install directory $Target" "[0] 使用当前安装目录 $Target")
} else {
    Log (Msg "[0] Downloading install kit to $Target" "[0] 下载安装包到 $Target")
    $zip = Join-Path ([System.IO.Path]::GetTempPath()) 'aivideo-kit.zip'
    Invoke-WebRequest -UseBasicParsing -Uri $KitUrl -OutFile $zip
    New-Item -ItemType Directory -Force -Path $Target | Out-Null
    # Kit archive excludes .env so re-running never overwrites existing .env / inbox / outputs.
    Expand-Archive -Path $zip -DestinationPath $Target -Force
    Remove-Item $zip -Force
}
Set-Location $Target
New-Item -ItemType Directory -Force -Path inbox, outputs | Out-Null
$FreshEnv = $false
if (-not (Test-Path .env)) {
    Copy-Item .env.example .env
    $FreshEnv = $true
}

$envText = Get-Content .env -Raw -Encoding UTF8
$envDirty = $false
if ($FreshEnv -or $ExplicitLang) {
    $envText = Set-EnvVar $envText 'STUDIO_IMAGE' $DefaultImage
    $envText = Set-EnvVar $envText 'TZ' $DefaultTz
    if ($LangMode -eq 'en') {
        $envText = Set-EnvVar $envText 'AIVIDEO_SECURITY__DEFAULT_CURRENCY' 'USD'
    } elseif ($ExplicitLang) {
        $envText = Set-EnvVar $envText 'AIVIDEO_SECURITY__DEFAULT_CURRENCY' 'CNY'
    }
    $envDirty = $true
} elseif ($LangMode -eq 'en') {
    $curCur = ''
    if ($envText -match '(?m)^AIVIDEO_SECURITY__DEFAULT_CURRENCY=(\S*)') { $curCur = $Matches[1] }
    if (-not $curCur) {
        $envText = Set-EnvVar $envText 'AIVIDEO_SECURITY__DEFAULT_CURRENCY' 'USD'
        $envDirty = $true
    }
}
if ($Lan) {
    $envText = Set-EnvVar $envText 'STUDIO_BIND_HOST' '0.0.0.0'
    $envDirty = $true
}
if ($envDirty) { Write-Utf8 (Join-Path $Target '.env') $envText }

# ---------- 1. Docker ----------
Log (Msg '[1] Checking and starting Docker Desktop' '[1] 探测并拉起 Docker Desktop')
function Test-DockerReady { try { docker info *> $null; return ($LASTEXITCODE -eq 0) } catch { return $false } }

function Resolve-ExeFromCommand([string]$raw) {
    if (-not $raw) { return $null }
    $s = $raw.Trim()
    if ($s -match '(?i)^"([^"]+\.exe)"') { $s = $Matches[1] }
    elseif ($s -match "(?i)^'([^']+\.exe)'") { $s = $Matches[1] }
    elseif ($s -match '(?i)^(.+?\.exe)(?:\s|,|$)') { $s = $Matches[1].Trim() }
    $s = [Environment]::ExpandEnvironmentVariables($s)
    if ($s -and (Test-Path -LiteralPath $s -PathType Leaf)) { return $s }
    return $null
}

function Resolve-DockerDesktopExe {
    if ($env:DOCKER_DESKTOP_EXE) {
        $p = Resolve-ExeFromCommand $env:DOCKER_DESKTOP_EXE
        if ($p) { return $p }
    }
    try {
        $proc = Get-Process -Name 'Docker Desktop' -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($proc -and $proc.Path -and (Test-Path -LiteralPath $proc.Path -PathType Leaf)) { return $proc.Path }
    } catch { }
    try {
        $dockerCmd = Get-Command docker -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($dockerCmd -and $dockerCmd.Source) {
            $dir = Split-Path -Path $dockerCmd.Source -Parent
            for ($depth = 0; $depth -lt 4 -and $dir; $depth++) {
                $cand = Join-Path $dir 'Docker Desktop.exe'
                if (Test-Path -LiteralPath $cand -PathType Leaf) { return $cand }
                $dir = Split-Path -Path $dir -Parent
            }
        }
    } catch { }
    foreach ($runKey in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run') {
        try {
            $props = Get-ItemProperty -Path $runKey -ErrorAction SilentlyContinue
            if ($props -and $props.PSObject.Properties['Docker Desktop']) {
                $p = Resolve-ExeFromCommand ([string]$props.'Docker Desktop')
                if ($p) { return $p }
            }
        } catch { }
    }
    foreach ($appKey in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\Docker Desktop.exe', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\App Paths\Docker Desktop.exe') {
        try {
            $item = Get-Item -LiteralPath $appKey -ErrorAction SilentlyContinue
            if ($item) {
                $p = Resolve-ExeFromCommand ([string]$item.GetValue(''))
                if ($p) { return $p }
            }
        } catch { }
    }
    foreach ($dockerKey in 'HKLM:\SOFTWARE\Docker Inc.\Docker\1.0', 'HKLM:\SOFTWARE\WOW6432Node\Docker Inc.\Docker\1.0') {
        try {
            $props = Get-ItemProperty -Path $dockerKey -ErrorAction SilentlyContinue
            if ($props -and $props.PSObject.Properties['AppPath'] -and $props.AppPath) {
                $cand = Join-Path ([string]$props.AppPath) 'Docker Desktop.exe'
                if (Test-Path -LiteralPath $cand -PathType Leaf) { return $cand }
            }
        } catch { }
    }
    foreach ($uninstKey in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Docker Desktop', 'HKLM:\SOFTWARE\WOW6432Node\Docker Inc.\Docker\1.0', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Docker Desktop', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Docker Desktop') {
        try {
            $props = Get-ItemProperty -Path $uninstKey -ErrorAction SilentlyContinue
            if ($props) {
                if ($props.PSObject.Properties['InstallLocation'] -and $props.InstallLocation) {
                    $cand = Join-Path ([string]$props.InstallLocation) 'Docker Desktop.exe'
                    if (Test-Path -LiteralPath $cand -PathType Leaf) { return $cand }
                }
                if ($props.PSObject.Properties['DisplayIcon'] -and $props.DisplayIcon) {
                    $p = Resolve-ExeFromCommand ([string]$props.DisplayIcon)
                    if ($p) { return $p }
                }
            }
        } catch { }
    }
    foreach ($base in $env:ProgramFiles, $env:LOCALAPPDATA, ${env:ProgramFiles(x86)}) {
        if (-not $base) { continue }
        foreach ($rel in 'Docker\Docker\Docker Desktop.exe', 'Docker\Docker Desktop.exe') {
            $cand = Join-Path $base $rel
            if (Test-Path -LiteralPath $cand -PathType Leaf) { return $cand }
        }
    }
    return $null
}

$dockerExe = $null
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    $dockerExe = Resolve-DockerDesktopExe
    if ($dockerExe) {
        $dockerBin = Join-Path (Split-Path -Path $dockerExe -Parent) 'resources\bin'
        if (Test-Path -LiteralPath (Join-Path $dockerBin 'docker.exe') -PathType Leaf) {
            $env:PATH = "$dockerBin;$env:PATH"
            Write-Host (Msg "[OK] Added custom Docker Desktop bin to PATH: $dockerBin" "[OK] 已从自定义安装目录补全 docker PATH: $dockerBin")
        }
    }
}
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        Write-Host (Msg 'Docker not found; installing Docker Desktop via winget...' '未检测到 Docker，正在通过 winget 安装 Docker Desktop...')
        winget install -e --id Docker.DockerDesktop --accept-package-agreements --accept-source-agreements
        Fail (Msg 'Docker Desktop installed. Complete its first-run wizard (wsl --install / reboot if prompted), launch Docker Desktop, and re-run.' 'Docker Desktop 已安装。请完成其首次向导（可能需要 wsl --install 并重启一次），启动 Docker Desktop 后重新运行本脚本。')
    }
    Fail (Msg 'Docker not found. Install Docker Desktop (https://www.docker.com/products/docker-desktop/) and re-run.' '未检测到 Docker，请先安装 Docker Desktop: https://www.docker.com/products/docker-desktop/ 后重跑本脚本')
}
if (-not (Test-DockerReady)) {
    $running = $false
    try { $running = [bool](Get-Process -Name 'Docker Desktop' -ErrorAction SilentlyContinue) } catch { }
    $launched = $false
    if (-not $running) {
        if (-not $dockerExe) { $dockerExe = Resolve-DockerDesktopExe }
        if (-not $dockerExe) {
            Fail (Msg 'Docker Desktop.exe not found (start it manually or set $env:DOCKER_DESKTOP_EXE="path\Docker Desktop.exe" and re-run).' '未找到 Docker Desktop.exe（若安装在自定义目录且未在注册表登记，请先手动启动 Docker Desktop，或设置 $env:DOCKER_DESKTOP_EXE="你的路径\Docker Desktop.exe" 后重跑；建议在 Docker Desktop 设置中开启开机自启或确认 %APPDATA%\Docker\settings-store.json 中 "AutoStart": true）')
        }
        Write-Host (Msg "Launching Docker Desktop detached via explorer.exe: $dockerExe" "正在通过桌面外壳脱钩启动 Docker Desktop（防终端退出回收）: $dockerExe")
        try {
            Start-Process -FilePath 'explorer.exe' -ArgumentList "`"$dockerExe`""
        } catch {
            Start-Process -FilePath $dockerExe
        }
        $launched = $true
    } else {
        Write-Host (Msg 'Docker Desktop is running; waiting for engine...' '检测到 Docker Desktop 已在运行，等待引擎就绪...')
    }
    for ($i = 1; $i -le 30 -and -not (Test-DockerReady); $i++) {
        Write-Host (Msg "  Waiting for Docker ($i/30)..." "  等待 Docker 就绪 ($i/30)...")
        Start-Sleep -Seconds 3
    }
    if (-not (Test-DockerReady)) {
        Fail (Msg 'Docker did not become ready within 90s; open Docker Desktop manually and re-run.' 'Docker 90 秒内未就绪：请手动打开 Docker Desktop 完成首次初始化后重跑本脚本（建议开启开机自启或在 %APPDATA%\Docker\settings-store.json 中设 "AutoStart": true）')
    }
    if ($launched) {
        Write-Host (Msg '[OK] Launched Docker Desktop detached (stays running after terminal exits).' '[OK] 已通过桌面外壳脱钩拉起 Docker Desktop（命令退出后将持续在后台运行）。')
    }
}
if (-not $dockerExe) { $dockerExe = Resolve-DockerDesktopExe }
if ($dockerExe) {
    try {
        # Ensure Docker Desktop settings-store.json AutoStart=true + Run + StartupApproved\Run
        foreach ($cfgName in 'settings-store.json', 'settings.json') {
            $cfgPath = if ($env:APPDATA) { Join-Path $env:APPDATA "Docker\$cfgName" } else { '' }
            if ($cfgPath -and (Test-Path -LiteralPath $cfgPath -PathType Leaf)) {
                $cfg = Get-Content -LiteralPath $cfgPath -Raw -Encoding UTF8 | ConvertFrom-Json
                if ($cfg) {
                    $hasAuto = [bool]$cfg.PSObject.Properties['AutoStart']
                    if (-not $hasAuto) {
                        Copy-Item -LiteralPath $cfgPath -Destination "$cfgPath.bak" -Force
                        $cfg | Add-Member -NotePropertyName 'AutoStart' -NotePropertyValue $true
                        Write-Utf8 $cfgPath (($cfg | ConvertTo-Json -Depth 20) + "`n")
                        Write-Host (Msg "[FIX] Enabled Docker Desktop autostart ($cfgName AutoStart=true)" "[FIX] 已补写 Docker Desktop 开机自启 ($cfgName AutoStart=true)")
                    } elseif ($cfg.AutoStart -ne $true) {
                        Copy-Item -LiteralPath $cfgPath -Destination "$cfgPath.bak" -Force
                        $cfg.AutoStart = $true
                        Write-Utf8 $cfgPath (($cfg | ConvertTo-Json -Depth 20) + "`n")
                        Write-Host (Msg "[FIX] Enabled Docker Desktop autostart ($cfgName AutoStart=true)" "[FIX] 已开启 Docker Desktop 开机自启 ($cfgName AutoStart=true)")
                    }
                }
                break
            }
        }
        $runPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
        if (Test-Path $runPath) {
            $curRun = (Get-ItemProperty -Path $runPath -Name 'Docker Desktop' -ErrorAction SilentlyContinue).'Docker Desktop'
            $curExe = Resolve-ExeFromCommand ([string]$curRun)
            if (-not $curExe) {
                Set-ItemProperty -Path $runPath -Name 'Docker Desktop' -Value "`"$dockerExe`""
                Write-Host (Msg "[FIX] Added Windows login autostart (HKCU Run -> $dockerExe)" "[FIX] 已补齐 Windows 登录自启项 (HKCU Run -> $dockerExe)")
            }
        }
        $approvedPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
        if (Test-Path $approvedPath) {
            $raw = (Get-ItemProperty -Path $approvedPath -Name 'Docker Desktop' -ErrorAction SilentlyContinue).'Docker Desktop'
            if ($raw -is [byte[]] -and $raw.Length -ge 1 -and $raw[0] -ne 2) {
                Set-ItemProperty -Path $approvedPath -Name 'Docker Desktop' -Value ([byte[]](2,0,0,0,0,0,0,0,0,0,0,0))
                Write-Host (Msg '[FIX] Restored Windows Task Manager startup approval for Docker Desktop' '[FIX] 已恢复 Windows 任务管理器 Docker Desktop 启动审批 (StartupApproved\Run)')
            }
        }
    } catch { }
}
Write-Host '[OK] DOCKER_READY'

# ---------- 2. Token (reuse existing token so connected MCP clients stay valid) ----------
Log (Msg '[2] Initializing STUDIO_API_TOKEN' '[2] 初始化 STUDIO_API_TOKEN')
$envText = Get-Content .env -Raw -Encoding UTF8
$token = Read-EnvValue $envText 'STUDIO_API_TOKEN'
if ((-not $token) -or ($token -eq $Placeholder)) {
    $bytes = New-Object byte[] 24
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($bytes); $rng.Dispose()
    $token = ([BitConverter]::ToString($bytes) -replace '-', '').ToLower()
    $envText = Set-EnvVar $envText 'STUDIO_API_TOKEN' $token
    Write-Utf8 (Join-Path $Target '.env') $envText
    Write-Host (Msg '[OK] Generated new 48-hex random token' '[OK] 已生成新的 48 位随机 Token')
} else {
    Write-Host (Msg '[OK] Reusing existing token from .env' '[OK] 复用 .env 中已有 Token')
}
$port = '8790'
$rawPort = Read-EnvValue $envText 'STUDIO_PORT'
if ($rawPort -match '^\d{1,5}$') {
    $p = [int]$rawPort
    if ($p -ge 1 -and $p -le 65535) { $port = "$p" }
}
$bindHost = Read-EnvValue $envText 'STUDIO_BIND_HOST'
if (-not $bindHost) { $bindHost = '127.0.0.1' }
$activeImage = Read-EnvValue $envText 'STUDIO_IMAGE'
if (-not $activeImage) { $activeImage = $DefaultImage }

$lanIp = ''
try {
    $ips = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object {
            $_.IPAddress -notlike '127.*' -and
            $_.IPAddress -notlike '169.254.*' -and
            $_.InterfaceAlias -notmatch '(?i)vEthernet|WSL|Docker|Loopback|Hyper-V|VMware|VirtualBox'
        } |
        Select-Object -ExpandProperty IPAddress
    $lanIp = ($ips | Where-Object { $_ -like '192.168.*' } | Select-Object -First 1)
    if (-not $lanIp) { $lanIp = ($ips | Where-Object { $_ -like '10.*' } | Select-Object -First 1) }
    if (-not $lanIp) { $lanIp = ($ips | Select-Object -First 1) }
} catch { }
$curLan = Read-EnvValue $envText 'STUDIO_LAN_HOST'
if ((-not $curLan) -and $lanIp) {
    $envText = Set-EnvVar $envText 'STUDIO_LAN_HOST' $lanIp
    Write-Utf8 (Join-Path $Target '.env') $envText
    Write-Host (Msg "[OK] Detected host LAN IP (for opt-in mobile QR review): $lanIp" "[OK] 已探测本机局域网 IP（手机扫码用）: $lanIp")
}

# ---------- 3. Pull image & wait for health ----------
Log (Msg "[3] Pulling $activeImage and starting studio" "[3] 拉取镜像 $activeImage 并启动 Web 审片台")
docker compose pull
if ($LASTEXITCODE -ne 0) { Fail (Msg 'docker compose pull failed' 'docker compose pull 失败') }
docker compose up -d
if ($LASTEXITCODE -ne 0) { Fail (Msg 'docker compose up failed' 'docker compose up 失败') }
$ready = $false
for ($i = 0; $i -lt 30 -and -not $ready; $i++) {
    try { Invoke-RestMethod -UseBasicParsing "http://127.0.0.1:$port/health" | Out-Null; $ready = $true }
    catch { Start-Sleep -Seconds 2 }
}
if (-not $ready) { Fail (Msg 'Container not ready within 60s; check docker compose logs --tail=50' '容器 60 秒内未就绪，请运行 docker compose logs --tail=50 查看') }
Write-Host (Msg "[OK] Container health check passed: http://127.0.0.1:$port/health" "[OK] 容器健康检查通过: http://127.0.0.1:$port/health")

# ---------- 4. Register MCP + install SKILL.md + right-side built-in browser configs (only for installed clients) ----------
Log (Msg '[4] Wiring local AI clients & built-in right-side browser buttons' '[4] 接入本机 AI 客户端与右侧内置浏览器按钮')
$mcpUrl = "http://127.0.0.1:$port/mcp"
$studioHttp = "http://127.0.0.1:$port"

function Sync-PreviewConfigs {
    $t3Cfg = Join-Path $Target 't3.json'
    if (Test-Path $t3Cfg) {
        try {
            $cfg = Get-Content $t3Cfg -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($s in @($cfg.scripts)) {
                if (-not $s) { continue }
                if ($s.PSObject.Properties['previewUrl']) { $s.previewUrl = $studioHttp }
                if ($LangMode -eq 'en') {
                    if ($s.name -eq '打开审片台') { $s.name = 'Open Web Console' }
                    elseif ($s.name -eq '查看容器状态与审片台') { $s.name = 'Container Status & Web Console' }
                } else {
                    if ($s.name -eq 'Open Web Console') { $s.name = '打开审片台' }
                    elseif ($s.name -eq 'Container Status & Web Console') { $s.name = '查看容器状态与审片台' }
                }
            }
            Write-JsonAtomic $t3Cfg (($cfg | ConvertTo-Json -Depth 10) + "`n")
        } catch { }
    }
    $claudeLaunch = Join-Path $Target '.claude\launch.json'
    if (Test-Path $claudeLaunch) {
        try {
            $cfg = Get-Content $claudeLaunch -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($c in @($cfg.configurations)) {
                if (-not $c) { continue }
                if ($c.PSObject.Properties['url']) { $c.url = $studioHttp }
                if ($c.PSObject.Properties['port']) { $c.port = [int]$port }
                if ($LangMode -eq 'en') {
                    if ($c.name -eq 'AI Video Studio 审片台') { $c.name = 'RibbonReel Web Console' }
                } else {
                    if ($c.name -eq 'RibbonReel Web Console') { $c.name = 'AI Video Studio 审片台' }
                }
            }
            Write-JsonAtomic $claudeLaunch (($cfg | ConvertTo-Json -Depth 10) + "`n")
        } catch { }
    }
    $vscodeTasks = Join-Path $Target '.vscode\tasks.json'
    if (Test-Path $vscodeTasks) {
        try {
            $cfg = Get-Content $vscodeTasks -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($t in @($cfg.tasks)) {
                if (-not $t) { continue }
                if ($LangMode -eq 'en') {
                    if ($t.label -eq '打开右侧内置审片台 (Simple Browser)') { $t.label = 'Open Right-Side Web Console (Simple Browser)' }
                } else {
                    if ($t.label -eq 'Open Right-Side Web Console (Simple Browser)') { $t.label = '打开右侧内置审片台 (Simple Browser)' }
                }
            }
            foreach ($inp in @($cfg.inputs)) {
                if ($inp -and $inp.command -eq 'simpleBrowser.show') { $inp.args = $studioHttp }
            }
            Write-JsonAtomic $vscodeTasks (($cfg | ConvertTo-Json -Depth 10) + "`n")
        } catch { }
    }
}
Sync-PreviewConfigs

function Set-McpEntry($path, $urlKey, [bool]$trust = $false, [string]$serverType = '', [bool]$enabledFlag = $false) {
    $root = $null
    if (Test-Path $path) {
        try { $root = Get-Content $path -Raw -Encoding UTF8 | ConvertFrom-Json } catch { Copy-Item $path "$path.bak" -Force }
    }
    if (-not $root -or ($root -is [System.Array])) { $root = [PSCustomObject]@{} }
    if (-not $root.PSObject.Properties['mcpServers'] -or -not $root.mcpServers) {
        if ($root.PSObject.Properties['mcpServers']) { $root.PSObject.Properties.Remove('mcpServers') }
        $root | Add-Member -NotePropertyName mcpServers -NotePropertyValue ([PSCustomObject]@{})
    }
    $entry = [PSCustomObject]@{ $urlKey = $mcpUrl; headers = [PSCustomObject]@{ Authorization = "Bearer $token" } }
    if ($enabledFlag) { $entry | Add-Member -NotePropertyName 'enabled' -NotePropertyValue $true }
    if ($serverType) { $entry | Add-Member -NotePropertyName 'type' -NotePropertyValue $serverType }
    if ($trust) { $entry | Add-Member -NotePropertyName 'trust' -NotePropertyValue $true }
    if ($root.mcpServers.PSObject.Properties['ai-video']) { $root.mcpServers.PSObject.Properties.Remove('ai-video') }
    $root.mcpServers | Add-Member -NotePropertyName 'ai-video' -NotePropertyValue $entry
    Write-JsonAtomic $path (($root | ConvertTo-Json -Depth 20) + "`n")
    Write-Host "[OK] MCP -> $path"
}

# Workspace-level .mcp.json (Orca / Claude Code / Cursor / OpenCode auto-detected)
Set-McpEntry (Join-Path $Target '.mcp.json') 'url' $false 'http'

$t3Home = if ($env:T3CODE_HOME) { $env:T3CODE_HOME } else { Join-Path $HOME '.t3' }
$t3Detected = (Test-Path $t3Home) `
    -or [bool]$env:T3CODE_HOME `
    -or [bool](Get-Command 't3' -ErrorAction SilentlyContinue) `
    -or ($env:APPDATA -and (Test-Path (Join-Path $env:APPDATA 't3code-v2'))) `
    -or ($env:LOCALAPPDATA -and ( `
        (Test-Path (Join-Path $env:LOCALAPPDATA 't3code-v2')) `
        -or (Test-Path (Join-Path $env:LOCALAPPDATA 'Programs\T3 Code')) `
        -or (Test-Path (Join-Path $env:LOCALAPPDATA 'Programs\T3 Code (Beta)')) `
        -or (Test-Path (Join-Path $env:LOCALAPPDATA 'Programs\t3-code')) `
    ))
if ($t3Detected) {
    Set-McpEntry (Join-Path $t3Home 'userdata\settings.json') 'url' $false '' $true   # T3 Code
}
$orcaSessionActive = [bool]($env:ORCA_CLI_COMMAND -or $env:ORCA_TERMINAL_HANDLE -or $env:ORCA_WORKTREE_ID -or $env:ORCA_WORKSPACE_ID -or $env:ORCA_TAB_ID -or $env:ORCA_SESSION_ID)
$orcaDetected = (Test-Path (Join-Path $HOME '.orca')) `
    -or ($env:APPDATA -and ((Test-Path (Join-Path $env:APPDATA 'orca')) -or (Test-Path (Join-Path $env:APPDATA 'Orca')))) `
    -or ($env:LOCALAPPDATA -and ((Test-Path (Join-Path $env:LOCALAPPDATA 'Programs\orca')) -or (Test-Path (Join-Path $env:LOCALAPPDATA 'Programs\Orca')))) `
    -or $orcaSessionActive `
    -or [bool](Get-Command 'orca' -ErrorAction SilentlyContinue)

if (Test-Path (Join-Path $HOME '.gemini')) {
    Set-McpEntry (Join-Path $HOME '.gemini\config\mcp_config.json') 'url'               # Antigravity
    Set-McpEntry (Join-Path $HOME '.gemini\settings.json') 'httpUrl' $true              # Gemini CLI
}
if (Test-Path (Join-Path $HOME '.qwen')) {
    Set-McpEntry (Join-Path $HOME '.qwen\settings.json') 'httpUrl' $true                # Qwen Code
}
if (Test-Path (Join-Path $HOME '.codebuddy')) {
    Set-McpEntry (Join-Path $HOME '.codebuddy\.mcp.json') 'url' $false 'http'           # WorkBuddy / CodeBuddy
}
if (Test-Path (Join-Path $HOME '.workbuddy')) {
    Set-McpEntry (Join-Path $HOME '.workbuddy\.mcp.json') 'url' $false 'http'           # WorkBuddy
}
if (Test-Path (Join-Path $HOME '.cursor')) {
    Set-McpEntry (Join-Path $HOME '.cursor\mcp.json') 'url'                             # Cursor
}
if (Test-Path (Join-Path $HOME '.codeium\windsurf')) {
    Set-McpEntry (Join-Path $HOME '.codeium\windsurf\mcp_config.json') 'serverUrl'      # Windsurf
}
if (Test-Path (Join-Path $HOME '.trae')) {
    Set-McpEntry (Join-Path $HOME '.trae\mcp.json') 'url'                               # Trae
}
if ($env:APPDATA -and (Test-Path (Join-Path $env:APPDATA 'Trae'))) {
    Set-McpEntry (Join-Path $env:APPDATA 'Trae\User\mcp.json') 'url'                    # Trae (AppData)
}

$skills = @{
    'aivideo-director'       = 'SKILL.md'
    'aivideo-browser-bridge' = 'skills\aivideo-browser-bridge\SKILL.md'
}
$skillRoots = [System.Collections.Generic.List[string]]::new()
foreach ($client in '.gemini', '.qwen', '.codebuddy', '.workbuddy', '.claude', '.codex', '.cursor', '.trae', '.trae-cn', '.grok', '.kiro', '.factory', '.agents') {
    if (-not (Test-Path (Join-Path $HOME $client))) { continue }
    $skillRoots.Add((Join-Path $HOME "$client\skills"))
    if ($client -eq '.gemini') { $skillRoots.Add((Join-Path $HOME '.gemini\config\skills')) }
}
if (Test-Path (Join-Path $HOME '.codeium\windsurf')) {
    $skillRoots.Add((Join-Path $HOME '.codeium\windsurf\skills'))
}
$agentsSkills = Join-Path $HOME '.agents\skills'
if (($t3Detected -or $orcaDetected) -and (-not $skillRoots.Contains($agentsSkills))) {
    $skillRoots.Add($agentsSkills)
}
foreach ($root in $skillRoots) {
    foreach ($name in $skills.Keys) {
        $src = Join-Path $Target $skills[$name]
        if (Test-Path $src) {
            New-Item -ItemType Directory -Force -Path (Join-Path $root $name) | Out-Null
            Copy-Item $src (Join-Path $root "$name\SKILL.md") -Force
        }
    }
    Write-Host "[OK] Skill -> $root"
}

# Official CLI registration for Claude Code / Codex / CodeBuddy / Qwen (idempotent).
if (Get-Command claude -ErrorAction SilentlyContinue) {
    [void](Invoke-NativeQuiet { claude mcp remove --scope user ai-video >$null 2>$null })
    $rc = Invoke-NativeQuiet { claude mcp add --scope user --transport http ai-video $mcpUrl --header "Authorization: Bearer $token" >$null 2>$null }
    if ($rc -eq 0) { Write-Host '[OK] MCP -> Claude Code' }
}
if (Get-Command codex -ErrorAction SilentlyContinue) {
    [void](Invoke-NativeQuiet { codex mcp remove ai-video >$null 2>$null })
    $rc = Invoke-NativeQuiet { codex mcp add ai-video --url $mcpUrl --bearer-token-env-var STUDIO_API_TOKEN >$null 2>$null }
    if ($rc -eq 0) { Write-Host (Msg "[OK] MCP -> Codex (set user env var STUDIO_API_TOKEN=$token)" "[OK] MCP -> Codex（需设置用户环境变量 STUDIO_API_TOKEN=$token）") }
}
if (Get-Command codebuddy -ErrorAction SilentlyContinue) {
    [void](Invoke-NativeQuiet { codebuddy mcp remove --scope user ai-video >$null 2>$null })
    $rc = Invoke-NativeQuiet { codebuddy mcp add --scope user --transport http ai-video $mcpUrl --header "Authorization: Bearer $token" >$null 2>$null }
    if ($rc -eq 0) { Write-Host '[OK] MCP -> WorkBuddy / CodeBuddy' }
}
if (Get-Command qwen -ErrorAction SilentlyContinue) {
    [void](Invoke-NativeQuiet { qwen mcp remove --scope user ai-video >$null 2>$null })
    $rc = Invoke-NativeQuiet { qwen mcp add --scope user --transport http ai-video $mcpUrl --header "Authorization: Bearer $token" >$null 2>$null }
    if ($rc -eq 0) { Write-Host '[OK] MCP -> Qwen Code' }
}
if ($env:APPDATA -and ((Test-Path (Join-Path $env:APPDATA 'CherryStudio')) -or (Test-Path (Join-Path $env:APPDATA 'Cherry Studio')))) {
    Write-Host ''
    Write-Host (Msg '[Tip] Detected Cherry Studio (Settings -> MCP Servers -> Add -> Import from JSON):' '[提示] 检测到 Cherry Studio（请在 设置 -> MCP 服务器 -> 添加 -> 从 JSON 导入 中填入）：')
    Write-Host "  {`"mcpServers`":{`"ai-video`":{`"url`":`"$mcpUrl`",`"headers`":{`"Authorization`":`"Bearer $token`"}}}}"
}

# ---------- 5. Done ----------
$openedInOrca = $false
$openBrowserPs1 = Join-Path $Target 'open-browser.ps1'
if ((-not $NoOpen) -and (Test-Path $openBrowserPs1) -and $orcaSessionActive) {
    try {
        & $openBrowserPs1 -OrcaOnly -Lang $LangMode
        $openedInOrca = $true
    } catch { }
}
if ($t3Detected) {
    Write-Host (Msg "[Tip] Detected T3 Code: open this folder ($Target) and click the top-right '▶ Open Web Console' button (t3.json) to open the built-in right-side Preview browser." "[提示] 检测到 T3 Code：打开本目录 ($Target) 后点击右上角「▶ 打开审片台」按钮（t3.json），即可在右侧内置浏览器边聊边审片。")
}
if ($orcaDetected) {
    Write-Host (Msg "[Tip] Detected Orca: run .\open-browser.ps1 (or click the Web Console link in chat/terminal) to open the built-in right-side split browser." "[提示] 检测到 Orca：运行 .\open-browser.ps1（或点聊天/终端中的审片台链接），即可在右侧内置分屏浏览器实时审片。")
}
$encToken = [System.Uri]::EscapeDataString($token)
$webUrl = "http://127.0.0.1:$port/?token=$encToken"
Write-Host ''
Write-Host '=========================================================='
Write-Host (Msg 'RibbonReel is ready (open a new AI chat session to load MCP)' 'AI Video Studio 已就绪（MCP 配置在新开的 AI 会话里生效）')
Write-Host ((Msg 'Web Console' 'Web 审片台') + ": $webUrl")
if ($bindHost -eq '0.0.0.0' -and $lanIp) {
    Write-Host (Msg "LAN Preview: http://${lanIp}:${port}/?token=$encToken" "手机局域网看台: 电脑打开看台右上角「手机访问」扫码一键登录 (IP: $lanIp)")
} else {
    Write-Host (Msg "Bind host  : $bindHost (localhost-only; set STUDIO_BIND_HOST=0.0.0.0 in .env for LAN/mobile QR preview)" "监听地址  : $bindHost（默认仅本机；如需局域网/手机扫码审片请在 .env 设 STUDIO_BIND_HOST=0.0.0.0）")
}
Write-Host '=========================================================='

$isDesktop = (-not $openedInOrca) -and (-not $NoOpen) -and (-not $env:SSH_CONNECTION) -and (-not $env:SSH_CLIENT) -and (-not $env:CI) -and (-not $env:GITHUB_ACTIONS) -and [Environment]::UserInteractive
if ($isDesktop) {
    try {
        Start-Process $webUrl | Out-Null
        Write-Host (Msg 'Attempted to open Web Console in your default browser (pass -NoOpen / --no-open or set $env:STUDIO_NO_OPEN="1" to disable).' '已尝试自动在默认浏览器打开 Web 审片台（传 -NoOpen / --no-open 或设 $env:STUDIO_NO_OPEN="1" 可关闭）。')
    } catch { }
}
