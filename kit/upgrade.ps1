# RibbonReel / AI Video Studio — Safe Upgrade Script (Windows PowerShell 5.1 & 7)
# Preserves Named Volume (aivideo_studio_data), .env, inbox/outputs, and syncs
# matching SKILL.md prompts from the newly pulled image into installed AI clients.
param(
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

Write-Host ("== " + (Msg 'RibbonReel Safe Upgrade (Windows)' 'AI Video Studio Safe Upgrade (Windows)') + " ==")
if (-not (Test-Path 'docker-compose.yml')) {
    throw (Msg '[FAIL] Run this script inside your install directory containing docker-compose.yml.' '[FAIL] 请在包含 docker-compose.yml 的安装目录下运行本脚本。')
}
if (-not (Test-Path '.env')) {
    throw (Msg '[FAIL] .env not found; copy .env.example to .env and set STUDIO_API_TOKEN first.' '[FAIL] 未找到 .env，请先复制 .env.example 为 .env 并填入访问口令。')
}

Write-Host (Msg '1/4 Pulling latest image...' '1/4 拉取最新商业版镜像...')
docker compose pull
if ($LASTEXITCODE -ne 0) { throw (Msg '[FAIL] docker compose pull failed' '[FAIL] docker compose pull 失败') }

Write-Host (Msg '2/4 Recreating container smoothly (preserving /data volume projects, assets & encrypted keys)...' '2/4 平滑重建容器（保留 Named Volume /data 内所有项目、素材与加密密钥）...')
docker compose up -d --remove-orphans
if ($LASTEXITCODE -ne 0) { throw (Msg '[FAIL] docker compose up failed' '[FAIL] docker compose up 失败') }

Write-Host (Msg '3/4 Waiting for /health...' '3/4 等待健康检查...')
$envText = Get-Content '.env' -Raw -Encoding UTF8
$port = '8790'
if ($envText -match '(?m)^STUDIO_PORT=(\d+)') { $port = $Matches[1] }

$ready = $false
for ($i = 0; $i -lt 30 -and -not $ready; $i++) {
    try {
        Invoke-RestMethod -UseBasicParsing "http://127.0.0.1:$port/health" | Out-Null
        $ready = $true
    } catch {
        Start-Sleep -Seconds 2
    }
}
if (-not $ready) {
    throw (Msg '[WARN] Service did not respond within 60s; check docker compose logs --tail=50.' '[WARN] 服务尚未在 60 秒内就绪，请运行 docker compose logs --tail=50 查看日志。')
}

function Sync-SkillFile([string]$containerPath, [string]$localDest, [string]$skillName) {
    $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("aivideo-sync-" + [guid]::NewGuid().ToString('N') + '.tmp')
    try {
        $raw = docker compose exec -T aivideo-studio cat $containerPath 2>$null
        if ($LASTEXITCODE -ne 0 -or -not $raw) { return }
        $content = ($raw -join "`n") + "`n"
        $utf8 = New-Object System.Text.UTF8Encoding ($localDest.EndsWith('.ps1'))
        $destFull = Join-Path (Get-Location).Path $localDest
        New-Item -ItemType Directory -Force -Path (Split-Path $destFull -Parent) | Out-Null
        [System.IO.File]::WriteAllText($destFull, $content, $utf8)
        Write-Host (Msg "  [OK] Updated $localDest" "  [OK] 已更新安装目录 $localDest")

        if ($skillName) {
            $dirs = @()
            foreach ($client in '.gemini', '.qwen', '.claude', '.codex', '.codebuddy', '.workbuddy', '.cursor', '.trae', '.agents') {
                $dirs += Join-Path $HOME "$client\skills\$skillName"
                if ($client -eq '.gemini') { $dirs += Join-Path $HOME ".gemini\config\skills\$skillName" }
            }
            $dirs += Join-Path $HOME ".codeium\windsurf\skills\$skillName"
            foreach ($d in $dirs) {
                if (Test-Path -LiteralPath $d -PathType Container) {
                    [System.IO.File]::WriteAllText((Join-Path $d 'SKILL.md'), $content, (New-Object System.Text.UTF8Encoding $false))
                    Write-Host (Msg "  [OK] Synced AI client skill -> $d\SKILL.md" "  [OK] 已同步 AI 客户端提示词 -> $d\SKILL.md")
                }
            }
        }
    } finally {
        if (Test-Path $tmp) { Remove-Item $tmp -Force -ErrorAction SilentlyContinue }
    }
}

Write-Host (Msg '4/4 Syncing matching SKILL.md and doctor scripts from the updated image...' '4/4 同步与新镜像同版的 AI 客户端提示词 (SKILL.md) 与自检脚本...')
Sync-SkillFile '/app/kit/SKILL.md' 'SKILL.md' 'aivideo-director'
Sync-SkillFile '/app/kit/skills/aivideo-browser-bridge/SKILL.md' 'skills\aivideo-browser-bridge\SKILL.md' 'aivideo-browser-bridge'
Sync-SkillFile '/app/kit/INSTALL_FOR_AI.md' 'INSTALL_FOR_AI.md' ''
Sync-SkillFile '/app/kit/doctor.ps1' 'doctor.ps1' ''

Write-Host (Msg "[OK] Upgrade complete; studio is ready at http://127.0.0.1:$port" "[OK] 升级完成，服务已就绪: http://127.0.0.1:$port")
Write-Host (Msg 'Tip: MCP handshake automatically updates core rules without re-entering API keys.' '提示：MCP 握手也会自动向 AI 客户端下发最新核心规则，无需重配 API Key。')
