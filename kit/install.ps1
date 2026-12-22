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
$NoOpen = ($env:STUDIO_NO_OPEN -in @('1', 'true', 'TRUE', 'yes', 'YES')) -or [bool]($args | Where-Object { $_ -match '^(?i)--?no-?open$' })

function Msg([string]$en, [string]$zh) { if ($LangMode -eq 'zh') { return $zh } return $en }
function Log($m) { Write-Host "== $m" }
# Note: when executed via `irm | iex`, never call `exit` (it closes the user's terminal); always throw.
function Fail($m) { throw "[FAIL] $m" }
function Write-Utf8($path, $text) { [System.IO.File]::WriteAllText($path, $text, $Utf8NoBom) }

function Set-EnvVar([string]$text, [string]$key, [string]$val) {
    if ($text -match "(?m)^$([regex]::Escape($key))=") {
        return [regex]::Replace($text, "(?m)^$([regex]::Escape($key))=.*$", "${key}=${val}")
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
$token = ''
if ($envText -match '(?m)^STUDIO_API_TOKEN=(\S*)') { $token = $Matches[1] }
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
if ($envText -match '(?m)^STUDIO_PORT=(\d+)') { $port = $Matches[1] }
$bindHost = '127.0.0.1'
if ($envText -match '(?m)^STUDIO_BIND_HOST=(\S+)') { $bindHost = $Matches[1] }
$activeImage = $DefaultImage
if ($envText -match '(?m)^STUDIO_IMAGE=(\S+)') { $activeImage = $Matches[1] }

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
$curLan = ''
if ($envText -match '(?m)^STUDIO_LAN_HOST=(\S*)') { $curLan = $Matches[1] }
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

# ---------- 4. Register MCP + install SKILL.md (only for installed clients) ----------
Log (Msg '[4] Wiring local AI clients (MCP + SKILL.md)' '[4] 接入本机 AI 客户端')
$mcpUrl = "http://127.0.0.1:$port/mcp"

function Set-McpEntry($path, $urlKey, [bool]$trust = $false, [string]$serverType = '') {
    $root = $null
    if (Test-Path $path) {
        try { $root = Get-Content $path -Raw -Encoding UTF8 | ConvertFrom-Json } catch { Copy-Item $path "$path.bak" -Force }
    }
    if (-not $root) { $root = [PSCustomObject]@{} }
    if (-not $root.PSObject.Properties['mcpServers']) {
        $root | Add-Member -NotePropertyName mcpServers -NotePropertyValue ([PSCustomObject]@{})
    }
    $entry = [PSCustomObject]@{ $urlKey = $mcpUrl; headers = [PSCustomObject]@{ Authorization = "Bearer $token" } }
    if ($serverType) { $entry | Add-Member -NotePropertyName 'type' -NotePropertyValue $serverType }
    if ($trust) { $entry | Add-Member -NotePropertyName 'trust' -NotePropertyValue $true }
    if ($root.mcpServers.PSObject.Properties['ai-video']) { $root.mcpServers.PSObject.Properties.Remove('ai-video') }
    $root.mcpServers | Add-Member -NotePropertyName 'ai-video' -NotePropertyValue $entry
    New-Item -ItemType Directory -Force -Path (Split-Path $path) | Out-Null
    Write-Utf8 $path (($root | ConvertTo-Json -Depth 20) + "`n")
    Write-Host "[OK] MCP -> $path"
}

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
$skillRoots = @()
foreach ($client in '.gemini', '.qwen', '.codebuddy', '.workbuddy', '.claude', '.codex', '.cursor', '.trae', '.agents') {
    if (-not (Test-Path (Join-Path $HOME $client))) { continue }
    $skillRoots += Join-Path $HOME "$client\skills"
    if ($client -eq '.gemini') { $skillRoots += Join-Path $HOME '.gemini\config\skills' }
}
if (Test-Path (Join-Path $HOME '.codeium\windsurf')) {
    $skillRoots += Join-Path $HOME '.codeium\windsurf\skills'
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
    try {
        claude mcp remove --scope user ai-video *> $null
        claude mcp add --scope user --transport http ai-video $mcpUrl --header "Authorization: Bearer $token" *> $null
        if ($LASTEXITCODE -eq 0) { Write-Host '[OK] MCP -> Claude Code' }
    } catch { }
}
if (Get-Command codex -ErrorAction SilentlyContinue) {
    try {
        codex mcp remove ai-video *> $null
        codex mcp add ai-video --url $mcpUrl --bearer-token-env-var STUDIO_API_TOKEN *> $null
        if ($LASTEXITCODE -eq 0) { Write-Host (Msg "[OK] MCP -> Codex (set user env var STUDIO_API_TOKEN=$token)" "[OK] MCP -> Codex（需设置用户环境变量 STUDIO_API_TOKEN=$token）") }
    } catch { }
}
if (Get-Command codebuddy -ErrorAction SilentlyContinue) {
    try {
        codebuddy mcp remove --scope user ai-video *> $null
        codebuddy mcp add --scope user --transport http ai-video $mcpUrl --header "Authorization: Bearer $token" *> $null
        if ($LASTEXITCODE -eq 0) { Write-Host '[OK] MCP -> WorkBuddy / CodeBuddy' }
    } catch { }
}
if (Get-Command qwen -ErrorAction SilentlyContinue) {
    try {
        qwen mcp remove --scope user ai-video *> $null
        qwen mcp add --scope user --transport http ai-video $mcpUrl --header "Authorization: Bearer $token" *> $null
        if ($LASTEXITCODE -eq 0) { Write-Host '[OK] MCP -> Qwen Code' }
    } catch { }
}
if ($env:APPDATA -and ((Test-Path (Join-Path $env:APPDATA 'CherryStudio')) -or (Test-Path (Join-Path $env:APPDATA 'Cherry Studio')))) {
    Write-Host ''
    Write-Host (Msg '[Tip] Detected Cherry Studio (Settings -> MCP Servers -> Add -> Import from JSON):' '[提示] 检测到 Cherry Studio（请在 设置 -> MCP 服务器 -> 添加 -> 从 JSON 导入 中填入）：')
    Write-Host "  {`"mcpServers`":{`"ai-video`":{`"url`":`"$mcpUrl`",`"headers`":{`"Authorization`":`"Bearer $token`"}}}}"
}

# ---------- 5. Done ----------
$webUrl = "http://127.0.0.1:$port/?token=$token"
Write-Host ''
Write-Host '=========================================================='
Write-Host (Msg 'RibbonReel is ready (open a new AI chat session to load MCP)' 'AI Video Studio 已就绪（MCP 配置在新开的 AI 会话里生效）')
Write-Host ((Msg 'Web Console' 'Web 审片台') + ": $webUrl")
if ($bindHost -eq '0.0.0.0' -and $lanIp) {
    Write-Host (Msg "LAN Preview: http://${lanIp}:${port}/?token=$token" "手机局域网看台: 电脑打开看台右上角「手机访问」扫码一键登录 (IP: $lanIp)")
} else {
    Write-Host (Msg "Bind host  : $bindHost (localhost-only; set STUDIO_BIND_HOST=0.0.0.0 in .env for LAN/mobile QR preview)" "监听地址  : $bindHost（默认仅本机；如需局域网/手机扫码审片请在 .env 设 STUDIO_BIND_HOST=0.0.0.0）")
}
Write-Host '=========================================================='

$isDesktop = (-not $NoOpen) -and (-not $env:SSH_CONNECTION) -and (-not $env:SSH_CLIENT) -and (-not $env:CI) -and (-not $env:GITHUB_ACTIONS) -and [Environment]::UserInteractive
if ($isDesktop) {
    try {
        Start-Process $webUrl | Out-Null
        Write-Host '已尝试自动在默认浏览器打开 Web 审片台（传 -NoOpen / --no-open 或设 $env:STUDIO_NO_OPEN="1" 可关闭）。'
    } catch { }
}
