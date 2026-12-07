<#
.SYNOPSIS
  Rebuilds and reinstalls only the Windows agent, keeping settings and pairings.

.DESCRIPTION
  Wraps scripts\install.ps1 (no autostart) and scripts\fork\configure-agent.ps1:
  settings in %APPDATA%\PhoneBox\config.json (pairings, LAN certificate, layout) are never replaced; the fork's
  update/LAN settings are re-applied each time. The agent runs on -Port (18765 by default, because 8765 is taken
  on this computer by another tool); the Wi-Fi port stays 8766.
#>
param([int]$Port = 18765, [switch]$Test)
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot)
$cfg = Join-Path $env:APPDATA 'PhoneBox\config.json'

if ($Test) {
    dotnet test (Join-Path $root 'agent\PhoneBox.Agent.Tests') --nologo
    if ($LASTEXITCODE) { throw 'Agent tests failed; nothing was installed' }
}

$hadConfig = Test-Path -LiteralPath $cfg
if ($hadConfig) { & (Join-Path $PSScriptRoot 'configure-agent.ps1') }   # also stops the agent

& (Join-Path $root 'scripts\install.ps1') -Port $Port

if (-not $hadConfig) {
    # first install: the agent has just written its default settings; apply ours and start it again
    Start-Sleep 3
    & (Join-Path $PSScriptRoot 'configure-agent.ps1')
    $exe = Join-Path $env:LOCALAPPDATA 'PhoneBox\app\PhoneBoxAgent.exe'
    Start-Process $exe -ArgumentList "--port $Port" -WorkingDirectory (Split-Path $exe)
    Start-Sleep 3
}
try { $info = Invoke-RestMethod "http://127.0.0.1:$Port/api/info" -TimeoutSec 5; Write-Host "Agent OK: version $($info.version) on http://127.0.0.1:$Port" }
catch { Write-Warning "The agent did not answer on port $Port; see $env:LOCALAPPDATA\PhoneBox\agent.log" }
