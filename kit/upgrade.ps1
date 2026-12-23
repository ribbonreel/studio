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

$Utf8NoBom = New-Object System.Text.UTF8Encoding $false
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

Write-Host (Msg '3/4 Waiting for /health...' '3/4 等待健康检查...')
$envText = Get-Content '.env' -Raw -Encoding UTF8
$port = '8790'
$rawPort = Read-EnvValue $envText 'STUDIO_PORT'
if ($rawPort -match '^\d{1,5}$') {
    $p = [int]$rawPort
    if ($p -ge 1 -and $p -le 65535) { $port = "$p" }
}
$token = Read-EnvValue $envText 'STUDIO_API_TOKEN'
if ($token -eq 'replace-with-random-48-hex-token') { $token = '' }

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

function Read-ContainerFile([string]$containerPath) {
    $prevEap = $ErrorActionPreference
    $prevOutEnc = [Console]::OutputEncoding
    try {
        $ErrorActionPreference = 'Continue'
        [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
        $raw = docker compose exec -T aivideo-studio cat $containerPath 2>$null
        if ($LASTEXITCODE -ne 0 -or $null -eq $raw) { return $null }
        $joined = ($raw -join "`n").TrimStart([char]0xFEFF).TrimEnd("`r", "`n")
        if (-not $joined) { return $null }
        return ($joined + "`n")
    } catch {
        return $null
    } finally {
        [Console]::OutputEncoding = $prevOutEnc
        $ErrorActionPreference = $prevEap
    }
}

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
$orcaDetected = (Test-Path (Join-Path $HOME '.orca')) `
    -or ($env:APPDATA -and ((Test-Path (Join-Path $env:APPDATA 'orca')) -or (Test-Path (Join-Path $env:APPDATA 'Orca')))) `
    -or ($env:LOCALAPPDATA -and ((Test-Path (Join-Path $env:LOCALAPPDATA 'Programs\orca')) -or (Test-Path (Join-Path $env:LOCALAPPDATA 'Programs\Orca')))) `
    -or [bool]($env:ORCA_CLI_COMMAND -or $env:ORCA_TERMINAL_HANDLE -or $env:ORCA_WORKTREE_ID -or $env:ORCA_WORKSPACE_ID -or $env:ORCA_TAB_ID -or $env:ORCA_SESSION_ID) `
    -or [bool](Get-Command 'orca' -ErrorAction SilentlyContinue)

function Sync-SkillFile([string]$containerPath, [string]$localDest, [string]$skillName) {
    $content = Read-ContainerFile $containerPath
    if (-not $content) { return }
    $utf8 = New-Object System.Text.UTF8Encoding ($localDest.EndsWith('.ps1'))
    $destFull = Join-Path (Get-Location).Path $localDest
    New-Item -ItemType Directory -Force -Path (Split-Path $destFull -Parent) | Out-Null
    [System.IO.File]::WriteAllText($destFull, $content, $utf8)
    Write-Host (Msg "  [OK] Updated $localDest" "  [OK] 已更新安装目录 $localDest")

    if ($skillName) {
        $skillDirs = [System.Collections.Generic.List[string]]::new()
        foreach ($client in '.gemini', '.qwen', '.claude', '.codex', '.codebuddy', '.workbuddy', '.cursor', '.trae', '.trae-cn', '.grok', '.kiro', '.factory', '.agents') {
            if (Test-Path -LiteralPath (Join-Path $HOME $client) -PathType Container) {
                $skillDirs.Add((Join-Path $HOME "$client\skills\$skillName"))
                if ($client -eq '.gemini') { $skillDirs.Add((Join-Path $HOME ".gemini\config\skills\$skillName")) }
            }
        }
        if (Test-Path -LiteralPath (Join-Path $HOME '.codeium\windsurf') -PathType Container) {
            $skillDirs.Add((Join-Path $HOME ".codeium\windsurf\skills\$skillName"))
        }
        $agentsSkillDir = Join-Path $HOME ".agents\skills\$skillName"
        if (($t3Detected -or $orcaDetected) -and (-not $skillDirs.Contains($agentsSkillDir))) {
            $skillDirs.Add($agentsSkillDir)
        }
        foreach ($d in $skillDirs) {
            New-Item -ItemType Directory -Force -Path $d | Out-Null
            [System.IO.File]::WriteAllText((Join-Path $d 'SKILL.md'), $content, $Utf8NoBom)
            Write-Host (Msg "  [OK] Synced AI client skill -> $d\SKILL.md" "  [OK] 已同步 AI 客户端提示词 -> $d\SKILL.md")
        }
    }
}

function Merge-ObjectListByKey($existing, $template, [string]$key, [hashtable]$aliases = @{}) {
    $out = [System.Collections.Generic.List[object]]::new()
    $indexByCanon = @{}
    foreach ($item in @($existing)) {
        if (-not $item) { continue }
        $k = if ($item.PSObject.Properties[$key]) { [string]$item.$key } else { '' }
        if ($k) {
            $canon = if ($aliases.ContainsKey($k)) { [string]$aliases[$k] } else { $k }
            $indexByCanon[$canon] = $out.Count
        }
        $out.Add($item)
    }
    foreach ($tItem in @($template)) {
        if (-not $tItem) { continue }
        $k = if ($tItem.PSObject.Properties[$key]) { [string]$tItem.$key } else { '' }
        $canon = if ($k -and $aliases.ContainsKey($k)) { [string]$aliases[$k] } else { $k }
        if ($canon -and $indexByCanon.ContainsKey($canon)) {
            $out[$indexByCanon[$canon]] = $tItem
        } else {
            $out.Add($tItem)
        }
    }
    return $out.ToArray()
}

Write-Host (Msg '4/4 Syncing matching SKILL.md, right-side browser configs, and doctor scripts...' '4/4 同步与新镜像同版的 AI 客户端提示词 (SKILL.md)、右侧浏览器按钮配置与自检脚本...')
Sync-SkillFile '/app/kit/SKILL.md' 'SKILL.md' 'aivideo-director'
Sync-SkillFile '/app/kit/skills/aivideo-browser-bridge/SKILL.md' 'skills\aivideo-browser-bridge\SKILL.md' 'aivideo-browser-bridge'
Sync-SkillFile '/app/kit/INSTALL_FOR_AI.md' 'INSTALL_FOR_AI.md' ''
Sync-SkillFile '/app/kit/doctor.ps1' 'doctor.ps1' ''
Sync-SkillFile '/app/kit/open-browser.ps1' 'open-browser.ps1' ''

$studioHttp = "http://127.0.0.1:$port"
$mcpUrl = "http://127.0.0.1:$port/mcp"
$cwdPath = (Get-Location).Path

$t3Aliases = @{
    '打开审片台' = 'open_console'
    'Open Web Console' = 'open_console'
    '查看容器状态与审片台' = 'status_console'
    'Container Status & Web Console' = 'status_console'
}
$t3Raw = Read-ContainerFile '/app/kit/t3.json'
if ($t3Raw) {
    try {
        $tpl = $t3Raw | ConvertFrom-Json
        foreach ($s in @($tpl.scripts)) {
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
        $dest = Join-Path $cwdPath 't3.json'
        $cur = $null
        if (Test-Path -LiteralPath $dest) { try { $cur = Get-Content -LiteralPath $dest -Raw -Encoding UTF8 | ConvertFrom-Json } catch { $cur = $null } }
        if ($cur) {
            foreach ($p in $tpl.PSObject.Properties) {
                if ($p.Name -ne 'scripts' -and (-not $cur.PSObject.Properties[$p.Name])) {
                    $cur | Add-Member -NotePropertyName $p.Name -NotePropertyValue $p.Value
                }
            }
            $merged = [object[]](Merge-ObjectListByKey $cur.scripts $tpl.scripts 'name' $t3Aliases)
            if ($cur.PSObject.Properties['scripts']) { $cur.scripts = $merged } else { $cur | Add-Member -NotePropertyName 'scripts' -NotePropertyValue $merged }
            Write-JsonAtomic $dest (($cur | ConvertTo-Json -Depth 10) + "`n")
        } else {
            Write-JsonAtomic $dest (($tpl | ConvertTo-Json -Depth 10) + "`n")
        }
        Write-Host (Msg '  [OK] Merged t3.json' '  [OK] 已合并更新安装目录 t3.json')
    } catch { }
}

$launchAliases = @{
    'AI Video Studio 审片台' = 'studio_console'
    'RibbonReel Web Console' = 'studio_console'
}
$launchRaw = Read-ContainerFile '/app/kit/.claude/launch.json'
if ($launchRaw) {
    try {
        $tpl = $launchRaw | ConvertFrom-Json
        foreach ($item in @($tpl.configurations)) {
            if (-not $item) { continue }
            if ($item.PSObject.Properties['url']) { $item.url = $studioHttp }
            if ($item.PSObject.Properties['port']) { $item.port = [int]$port }
            if ($LangMode -eq 'en') {
                if ($item.name -eq 'AI Video Studio 审片台') { $item.name = 'RibbonReel Web Console' }
            } else {
                if ($item.name -eq 'RibbonReel Web Console') { $item.name = 'AI Video Studio 审片台' }
            }
        }
        $dest = Join-Path $cwdPath '.claude\launch.json'
        $cur = $null
        if (Test-Path -LiteralPath $dest) { try { $cur = Get-Content -LiteralPath $dest -Raw -Encoding UTF8 | ConvertFrom-Json } catch { $cur = $null } }
        if ($cur) {
            if (-not $cur.PSObject.Properties['version']) { $cur | Add-Member -NotePropertyName 'version' -NotePropertyValue '0.0.1' }
            $merged = [object[]](Merge-ObjectListByKey $cur.configurations $tpl.configurations 'name' $launchAliases)
            if ($cur.PSObject.Properties['configurations']) { $cur.configurations = $merged } else { $cur | Add-Member -NotePropertyName 'configurations' -NotePropertyValue $merged }
            Write-JsonAtomic $dest (($cur | ConvertTo-Json -Depth 10) + "`n")
        } else {
            Write-JsonAtomic $dest (($tpl | ConvertTo-Json -Depth 10) + "`n")
        }
        Write-Host (Msg '  [OK] Merged .claude\launch.json' '  [OK] 已合并更新安装目录 .claude\launch.json')
    } catch { }
}

$taskAliases = @{
    '打开右侧内置审片台 (Simple Browser)' = 'studio_simple_browser'
    'Open Right-Side Web Console (Simple Browser)' = 'studio_simple_browser'
}
$tasksRaw = Read-ContainerFile '/app/kit/.vscode/tasks.json'
if ($tasksRaw) {
    try {
        $tpl = $tasksRaw | ConvertFrom-Json
        foreach ($t in @($tpl.tasks)) {
            if (-not $t) { continue }
            if ($LangMode -eq 'en') {
                if ($t.label -eq '打开右侧内置审片台 (Simple Browser)') { $t.label = 'Open Right-Side Web Console (Simple Browser)' }
            } else {
                if ($t.label -eq 'Open Right-Side Web Console (Simple Browser)') { $t.label = '打开右侧内置审片台 (Simple Browser)' }
            }
        }
        foreach ($inp in @($tpl.inputs)) { if ($inp -and $inp.command -eq 'simpleBrowser.show') { $inp.args = $studioHttp } }
        $dest = Join-Path $cwdPath '.vscode\tasks.json'
        $cur = $null
        if (Test-Path -LiteralPath $dest) { try { $cur = Get-Content -LiteralPath $dest -Raw -Encoding UTF8 | ConvertFrom-Json } catch { $cur = $null } }
        if ($cur) {
            if (-not $cur.PSObject.Properties['version']) { $cur | Add-Member -NotePropertyName 'version' -NotePropertyValue '2.0.0' }
            $mergedTasks = [object[]](Merge-ObjectListByKey $cur.tasks $tpl.tasks 'label' $taskAliases)
            $mergedInputs = [object[]](Merge-ObjectListByKey $cur.inputs $tpl.inputs 'id')
            if ($cur.PSObject.Properties['tasks']) { $cur.tasks = $mergedTasks } else { $cur | Add-Member -NotePropertyName 'tasks' -NotePropertyValue $mergedTasks }
            if ($cur.PSObject.Properties['inputs']) { $cur.inputs = $mergedInputs } else { $cur | Add-Member -NotePropertyName 'inputs' -NotePropertyValue $mergedInputs }
            Write-JsonAtomic $dest (($cur | ConvertTo-Json -Depth 10) + "`n")
        } else {
            Write-JsonAtomic $dest (($tpl | ConvertTo-Json -Depth 10) + "`n")
        }
        Write-Host (Msg '  [OK] Merged .vscode\tasks.json' '  [OK] 已合并更新安装目录 .vscode\tasks.json')
    } catch { }
}

if ($token) {
    function Set-UpgradeMcpEntry($path, [string]$urlKey = 'url', [string]$serverType = '', [bool]$enabledFlag = $false) {
        $root = $null
        if (Test-Path -LiteralPath $path) {
            try { $root = Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json } catch { Copy-Item -LiteralPath $path -Destination "$path.bak" -Force }
        }
        if (-not $root -or ($root -is [System.Array])) { $root = [PSCustomObject]@{} }
        if (-not $root.PSObject.Properties['mcpServers'] -or -not $root.mcpServers) {
            if ($root.PSObject.Properties['mcpServers']) { $root.PSObject.Properties.Remove('mcpServers') }
            $root | Add-Member -NotePropertyName mcpServers -NotePropertyValue ([PSCustomObject]@{})
        }
        $entry = [PSCustomObject]@{ $urlKey = $mcpUrl; headers = [PSCustomObject]@{ Authorization = "Bearer $token" } }
        if ($enabledFlag) { $entry | Add-Member -NotePropertyName 'enabled' -NotePropertyValue $true }
        if ($serverType) { $entry | Add-Member -NotePropertyName 'type' -NotePropertyValue $serverType }
        if ($root.mcpServers.PSObject.Properties['ai-video']) { $root.mcpServers.PSObject.Properties.Remove('ai-video') }
        $root.mcpServers | Add-Member -NotePropertyName 'ai-video' -NotePropertyValue $entry
        Write-JsonAtomic $path (($root | ConvertTo-Json -Depth 20) + "`n")
    }
    Set-UpgradeMcpEntry (Join-Path $cwdPath '.mcp.json') 'url' 'http' $false
    if ($t3Detected) {
        Set-UpgradeMcpEntry (Join-Path $t3Home 'userdata\settings.json') 'url' '' $true
    }
    if (Test-Path -LiteralPath (Join-Path $HOME '.codeium\windsurf') -PathType Container) {
        Set-UpgradeMcpEntry (Join-Path $HOME '.codeium\windsurf\mcp_config.json') 'serverUrl' '' $false
    }
}

Write-Host (Msg "[OK] Upgrade complete; studio is ready at http://127.0.0.1:$port" "[OK] 升级完成，服务已就绪: http://127.0.0.1:$port")
Write-Host (Msg 'Tip: MCP handshake automatically updates core rules without re-entering API keys.' '提示：MCP 握手也会自动向 AI 客户端下发最新核心规则，无需重配 API Key。')
