# RibbonReel / AI Video Studio — Built-in Right-Side Browser & Web Console Launcher (Windows PowerShell 5.1 & 7)
param(
    [string]$Lang = '',
    [switch]$OrcaOnly,
    [switch]$PrintOnly,
    [string]$SubPath = '/'
)
$ErrorActionPreference = 'Stop'

$ReqLang = if ($Lang) { $Lang } elseif ($env:STUDIO_LANG) { $env:STUDIO_LANG } elseif ($env:AIVIDEO_LANG) { $env:AIVIDEO_LANG } else { '' }
if (-not $ReqLang) {
    try { $ReqLang = [System.Globalization.CultureInfo]::CurrentUICulture.Name } catch { $ReqLang = 'en-US' }
}
$LangMode = if ($ReqLang -and $ReqLang.ToLower().StartsWith('zh')) { 'zh' } else { 'en' }
function Msg([string]$en, [string]$zh) { if ($LangMode -eq 'zh') { return $zh } return $en }

if (-not $SubPath.StartsWith('/') -or $SubPath.StartsWith('//') -or ($SubPath -match '\s')) {
    throw (Msg "[FAIL] Invalid path argument: $SubPath" "[FAIL] 非法路径参数: $SubPath")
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

$envFile = Join-Path $PSScriptRoot '.env'
$port = '8790'
$token = ''
if (Test-Path -LiteralPath $envFile) {
    $raw = Get-Content -LiteralPath $envFile -Raw -Encoding UTF8
    $rawPort = Read-EnvValue $raw 'STUDIO_PORT'
    if ($rawPort -match '^\d{1,5}$') {
        $p = [int]$rawPort
        if ($p -ge 1 -and $p -le 65535) { $port = "$p" }
    }
    $tok = Read-EnvValue $raw 'STUDIO_API_TOKEN'
    if ($tok -and ($tok -ne 'replace-with-random-48-hex-token')) {
        $token = $tok
    }
}

$publicUrl = "http://127.0.0.1:$port$SubPath"
$targetUrl = $publicUrl
if ($token) {
    $encToken = [System.Uri]::EscapeDataString($token)
    $hashIdx = $SubPath.IndexOf('#')
    $basePath = if ($hashIdx -ge 0) { $SubPath.Substring(0, $hashIdx) } else { $SubPath }
    $fragPart = if ($hashIdx -ge 0) { $SubPath.Substring($hashIdx) } else { '' }
    $sep = if ($basePath.Contains('?')) { '&' } else { '?' }
    $targetUrl = "http://127.0.0.1:$port$basePath${sep}token=$encToken$fragPart"
}

if ($PrintOnly) {
    Write-Output $publicUrl
    exit 0
}

$orcaCmd = $null
if ($env:ORCA_CLI_COMMAND) {
    $orcaCmd = $env:ORCA_CLI_COMMAND
} elseif ($env:ORCA_DEV_REPO_ROOT -and (Get-Command 'orca-dev' -ErrorAction SilentlyContinue)) {
    $orcaCmd = 'orca-dev'
} elseif (Get-Command 'orca' -ErrorAction SilentlyContinue) {
    $orcaCmd = 'orca'
}

if ($orcaCmd) {
    $orcaReady = [bool]($env:ORCA_CLI_COMMAND -or $env:ORCA_TERMINAL_HANDLE -or $env:ORCA_WORKTREE_ID -or $env:ORCA_WORKSPACE_ID -or $env:ORCA_TAB_ID -or $env:ORCA_SESSION_ID)
    if (-not $orcaReady) {
        $prevEap = $ErrorActionPreference
        try {
            # PowerShell 5.1 下 $ErrorActionPreference='Stop' 配合 2>$null 遇到原生命令写 stderr 会抛 NativeCommandError，此处临时切 Continue。
            $ErrorActionPreference = 'Continue'
            $st = (& $orcaCmd status --json 2>$null) | Out-String
            if ($st -match '"running"\s*:\s*true') { $orcaReady = $true }
        } catch {
        } finally {
            $ErrorActionPreference = $prevEap
        }
    }
    if ($orcaReady) {
        $prevEap = $ErrorActionPreference
        try {
            $ErrorActionPreference = 'Continue'
            & $orcaCmd tab create --url $targetUrl --split right --focus --json >$null 2>$null
            if ($LASTEXITCODE -eq 0) {
                $ErrorActionPreference = $prevEap
                Write-Host (Msg "[OK] Opened Web Console in Orca right-side built-in browser: $publicUrl" "[OK] 已在 Orca 右侧内置浏览器打开审片台: $publicUrl")
                exit 0
            }
        } catch {
        } finally {
            $ErrorActionPreference = $prevEap
        }
    }
}

if ($OrcaOnly) { exit 0 }

try {
    Start-Process $targetUrl | Out-Null
    Write-Host (Msg "[OK] Opened Web Console: $publicUrl" "[OK] 已打开审片台: $publicUrl")
} catch {
    Write-Host (Msg "[OK] Web Console URL: $publicUrl" "[OK] 审片台地址: $publicUrl")
}
