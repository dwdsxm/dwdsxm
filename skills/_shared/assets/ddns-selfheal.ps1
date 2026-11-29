# ddns-selfheal.ps1 - keep DuckDNS pointed at the current public IP.
# Design goals:
#   * only talk to DuckDNS when the IP actually changed (or once per 24h as a safety refresh)
#   * log everything to C:\ProgramData\<app>\ddns.log
# Register as a scheduled task:
#   schtasks /create /tn "ddns-selfheal" /tr "powershell.exe -NoProfile -File <path>\ddns-selfheal.ps1" /sc daily /st 06:00 /ru SYSTEM /rl HIGHEST /f
param(
    [string]$ConfigPath = "$PSScriptRoot\ddns.conf",
    [string]$LogDir = "C:\ProgramData\ddns-selfheal"
)

$ErrorActionPreference = 'SilentlyContinue'
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$log = Join-Path $LogDir 'ddns.log'
function Log($m) { "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $m" | Out-File -Append -Encoding utf8 $log }

function Get-Text($resp) {
    $c = $resp.Content
    if ($c -is [byte[]]) { return [System.Text.Encoding]::ASCII.GetString($c).Trim() }
    return ([string]$c).Trim()
}

try {
    $egress = Get-Text (Invoke-WebRequest -Uri 'https://api.ipify.org' -TimeoutSec 8 -UseBasicParsing)
} catch { Log "egress lookup failed: $($_.Exception.Message)"; exit 1 }

$ipFile = Join-Path $LogDir 'last-ip.txt'
$stampFile = Join-Path $LogDir 'last-update.txt'
$old = if (Test-Path $ipFile) { (Get-Content $ipFile -Raw).Trim() } else { '' }
if ($old -ne $egress) {
    Log "public IP changed: '$old' -> '$egress'"
    Set-Content -Path $ipFile -Value $egress -Encoding ascii
}

if (-not (Test-Path $ConfigPath)) { Log "no config at $ConfigPath"; exit 1 }
$conf = @{}
Get-Content $ConfigPath | ForEach-Object {
    if ($_ -match '^\s*([A-Za-z]+)\s*=\s*(.*)$') { $conf[$matches[1].ToLower()] = $matches[2].Trim() }
}
if (-not $conf['token'] -or -not $conf['domain']) { Log 'config incomplete (domain/token)'; exit 1 }

$changed = ($old -ne $egress)
$lastUpdate = if (Test-Path $stampFile) { (Get-Item $stampFile).LastWriteTime } else { [datetime]::MinValue }
$stale = ((Get-Date) - $lastUpdate).TotalHours -ge 24

if ($changed -or $stale) {
    $url = "https://www.duckdns.org/update?domains=$($conf['domain'])&token=$($conf['token'])&ip=$egress"
    $resp = Get-Text (Invoke-WebRequest -Uri $url -TimeoutSec 12 -UseBasicParsing)
    if ($resp -eq 'OK') {
        Set-Content -Path $stampFile -Value $egress -Encoding ascii
        Log "DDNS ok: $($conf['domain']).duckdns.org -> $egress (changed=$changed stale=$stale)"
    } else { Log "DDNS FAILED: response=$resp" }
} else {
    Log "DDNS skipped: address unchanged ($egress)"
}