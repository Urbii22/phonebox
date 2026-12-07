<#
.SYNOPSIS
  Previews the panel and settings UI in the browser without building anything (tools\demo-server.py).

.DESCRIPTION
  Serves the sources straight from the checkout with made-up data: reload the page to see an edit to
  android\app\src\main\assets\www or the settings page. Size the window to 780 x 360 to match a phone.
  Listens on 127.0.0.1 only. Ctrl+C stops it.
#>
param([switch]$NoBrowser)
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot)
if (-not $NoBrowser) {
    Start-Job { Start-Sleep 2; Start-Process 'http://127.0.0.1:8790/panel/' } | Out-Null
}
Write-Host 'Panel:    http://127.0.0.1:8790/panel/'
Write-Host 'Settings: http://127.0.0.1:8790/settings/'
python (Join-Path $root 'tools\demo-server.py')
