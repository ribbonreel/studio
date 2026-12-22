# RibbonReel / AI Video Studio — Environment, Autostart & Container Health Doctor (Windows PowerShell 5.1 & 7)
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\doctor.ps1 [-Lang en|zh]          # Read-only diagnostics
#   powershell -ExecutionPolicy Bypass -File .\doctor.ps1 -Fix [-Lang en|zh]     # Auto-repair & start studio
param(
    [switch]$Fix,
    [string]$Lang = ''
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$ReqLang = if ($Lang) { $Lang } elseif ($env:STUDIO_LANG) { $env:STUDIO_LANG } elseif ($env:AIVIDEO_LANG) { $env:AIVIDEO_LANG } else { '' }
if (-not $ReqLang) {
    try { $ReqLang = [System.Globalization.CultureInfo]::CurrentUICulture.Name } catch { $ReqLang = 'en-US' }
}
$LangMode = if ($ReqLang -and $ReqLang.ToLower().StartsWith('zh')) { 'zh' } else { 'en' }
function Msg([string]$en, [string]$zh) { if ($LangMode -eq 'zh') { return $zh } return $en }

if (-not (Test-Path 'docker-compose.yml')) {
    foreach ($cand in $env:AIVIDEO_HOME, (Join-Path $HOME 'aivideo-studio')) {
        if ($cand -and (Test-Path (Join-Path $cand 'docker-compose.yml'))) {
            Set-Location $cand
            break
        }
    }
}

$Placeholder = 'replace-with-random-48-hex-token'
$ContainerName = 'aivideo-studio'
$Port = '8790'
$Utf8NoBom = New-Object System.Text.UTF8Encoding $false

Write-Host ("== " + (Msg 'RibbonReel Doctor (Windows)' 'AI Video Studio Doctor (Windows)') + " " + $(if ($Fix) { '[AUTO-FIX]' } else { '[CHECK]' }) + " ==")

# 1. Check .env and STUDIO_API_TOKEN
if (-not (Test-Path '.env')) {
    if ($Fix -and (Test-Path '.env.example')) {
        Copy-Item '.env.example' '.env'
        Write-Host (Msg '[FIX]  Initialized .env from .env.example' '[FIX]  已从 .env.example 初始化 .env')
    } else {
        Write-Host (Msg '[WARN] .env not found (run .\doctor.ps1 -Fix to initialize).' '[WARN] 未找到 .env（可运行 .\doctor.ps1 -Fix 自动初始化）。')
    }
}
if (Test-Path '.env') {
    $envText = Get-Content '.env' -Raw -Encoding UTF8
    if ($envText -match '(?m)^STUDIO_PORT=(\d+)') { $Port = $Matches[1] }
    $tok = ''
    if ($envText -match '(?m)^STUDIO_API_TOKEN=(\S*)') { $tok = $Matches[1] }
    if ((-not $tok) -or ($tok -eq $Placeholder)) {
        if ($Fix) {
            $bytes = New-Object byte[] 24
            $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
            $rng.GetBytes($bytes); $rng.Dispose()
            $tok = ([BitConverter]::ToString($bytes) -replace '-', '').ToLower()
            if ($envText -match '(?m)^STUDIO_API_TOKEN=') {
                $envText = [regex]::Replace($envText, '(?m)^STUDIO_API_TOKEN=.*$', "STUDIO_API_TOKEN=$tok")
            } else {
                $envText = ($envText.TrimEnd("`r", "`n")) + "`nSTUDIO_API_TOKEN=$tok`n"
            }
            [System.IO.File]::WriteAllText((Join-Path (Get-Location).Path '.env'), $envText, $Utf8NoBom)
            Write-Host (Msg '[FIX]  Generated new 48-hex STUDIO_API_TOKEN (refresh AI client MCP config)' '[FIX]  已生成新的 48 位随机 STUDIO_API_TOKEN（请同步刷新 AI 客户端 MCP 配置）')
        } else {
            Write-Host (Msg '[WARN] STUDIO_API_TOKEN in .env is empty or still placeholder.' '[WARN] .env 中的 STUDIO_API_TOKEN 为空或仍是占位符。')
        }
    } else {
        Write-Host (Msg '[OK]   .env and STUDIO_API_TOKEN are valid' '[OK]   .env 与 STUDIO_API_TOKEN 配置有效')
    }
}

# 2. Check Docker daemon
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    throw (Msg '[FAIL] docker command not found; please install Docker Desktop.' '[FAIL] 未检测到 docker 命令，请先安装 Docker Desktop。')
}
function Test-DockerOk { try { docker info *> $null; return ($LASTEXITCODE -eq 0) } catch { return $false } }
if (Test-DockerOk) {
    Write-Host (Msg '[OK]   Docker daemon is running' '[OK]   Docker 守护进程运行中')
} else {
    if (-not $Fix) {
        throw (Msg '[FAIL] Docker daemon is not running; start Docker Desktop or run .\doctor.ps1 -Fix.' '[FAIL] Docker 守护进程未运行，请打开 Docker Desktop 或运行 .\doctor.ps1 -Fix。')
    }
    Write-Host (Msg '[FIX]  Attempting to launch Docker Desktop...' '[FIX]  正在尝试拉起 Docker Desktop...')
    $exe = Join-Path $env:ProgramFiles 'Docker\Docker\Docker Desktop.exe'
    if (Test-Path -LiteralPath $exe) {
        Start-Process -FilePath 'explorer.exe' -ArgumentList "`"$exe`""
    }
    for ($i = 1; $i -le 30 -and -not (Test-DockerOk); $i++) {
        Write-Host (Msg "  Waiting for Docker ($i/30)..." "  等待 Docker 就绪 ($i/30)...")
        Start-Sleep -Seconds 3
    }
    if (-not (Test-DockerOk)) {
        throw (Msg '[FAIL] Docker did not become ready within 90s; start Docker Desktop manually.' '[FAIL] Docker 90 秒内未就绪，请手动打开 Docker Desktop 后重试。')
    }
    Write-Host (Msg '[FIX]  Docker daemon is ready' '[FIX]  Docker 守护进程已就绪')
}

# 3. Check container status & restart policy
$inspected = $false
$status = ''
try {
    $line = docker inspect -f '{{.State.Status}} {{.HostConfig.RestartPolicy.Name}} {{.State.OOMKilled}} {{.State.ExitCode}}' $ContainerName 2>$null
    if ($LASTEXITCODE -eq 0 -and $line) {
        $inspected = $true
        $parts = $line.Trim().Split(' ')
        $status = $parts[0]
        $restartPol = if ($parts.Length -gt 1) { $parts[1] } else { '' }
        $oom = if ($parts.Length -gt 2) { $parts[2] } else { '' }
        $exitCode = if ($parts.Length -gt 3) { $parts[3] } else { '' }
        Write-Host ("[INFO] " + (Msg 'Container' '容器') + " ${ContainerName}: status=$status restart=$restartPol oom=$oom exit=$exitCode")
        if ($oom -eq 'true') {
            Write-Host (Msg '[WARN] Last exit hit OOMKilled; increase Docker memory limit to >= 4GB.' '[WARN] 上次退出触发了 OOMKilled，建议在 Docker Desktop 将内存上限调至 >= 4GB。')
        }
        if ($restartPol -ne 'unless-stopped' -and $restartPol -ne 'always') {
            if ($Fix) {
                docker update --restart=unless-stopped $ContainerName *> $null
                Write-Host (Msg "[FIX]  Set restart policy on $ContainerName to unless-stopped" "[FIX]  已将容器 $ContainerName 重启策略修复为 unless-stopped")
            } else {
                Write-Host (Msg "[WARN] Container restart policy is '$restartPol' (expected unless-stopped); run .\doctor.ps1 -Fix." "[WARN] 容器重启策略为 '$restartPol'（应为 unless-stopped），可运行 .\doctor.ps1 -Fix 修复。")
            }
        } else {
            Write-Host (Msg "[OK]   Container restart policy OK ($restartPol)" "[OK]   容器自重启策略完好 ($restartPol)")
        }
    }
} catch { }
if (-not $inspected) {
    Write-Host (Msg "[WARN] Container $ContainerName not found." "[WARN] 未检测到容器 $ContainerName。")
}

function Test-StudioHealth {
    try {
        Invoke-RestMethod -UseBasicParsing -TimeoutSec 3 "http://127.0.0.1:$Port/health" | Out-Null
        return $true
    } catch { return $false }
}

if (($status -ne 'running') -or (-not (Test-StudioHealth))) {
    if ($Fix -and (Test-Path 'docker-compose.yml')) {
        Write-Host (Msg '[FIX]  Starting container via docker compose up -d --remove-orphans (preserving /data volume)...' '[FIX]  正在通过 docker compose up -d --remove-orphans 拉起服务（保留数据卷）...')
        docker compose up -d --remove-orphans
        for ($i = 0; $i -lt 30 -and -not (Test-StudioHealth); $i++) {
            Start-Sleep -Seconds 2
        }
    }
}

if (Test-StudioHealth) {
    Write-Host (Msg "[OK]   Container health check passed: http://127.0.0.1:$Port/health" "[OK]   容器健康检查通过: http://127.0.0.1:$Port/health")
} else {
    throw (Msg "[FAIL] Container did not respond at http://127.0.0.1:$Port/health; check docker compose logs --tail=50." "[FAIL] 容器未响应 http://127.0.0.1:$Port/health，请检查 docker compose logs --tail=50。")
}

try {
    $caps = Invoke-RestMethod -UseBasicParsing -TimeoutSec 4 "http://127.0.0.1:$Port/api/v1/studio/capabilities"
    Write-Host ("[OK]   Studio Capabilities: version=" + $caps.version + " tier=" + $caps.tier + " onboarding_pending=" + $caps.onboarding_pending)
} catch {
    Write-Host (Msg '[WARN] Could not read /api/v1/studio/capabilities.' '[WARN] 未能读取 /api/v1/studio/capabilities。')
}
