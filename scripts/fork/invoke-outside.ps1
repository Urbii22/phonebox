<#
.SYNOPSIS
  Runs a PowerShell script of this repo outside the Claude desktop app's MSIX container and waits for it.

.DESCRIPTION
  Only needed by coding agents running inside a packaged app (Claude desktop): there, every write to %APPDATA% and
  %LOCALAPPDATA% is redirected to %LOCALAPPDATA%\Packages\Claude_*\LocalCache, so an agent installed from there is
  invisible to Windows (Start Menu, the user's own launches use a different config). Win32_Process.Create starts the
  process from the WMI service, outside the container. Its output goes to a log that is printed at the end.
  From your own PowerShell window, run the target script directly instead.

.EXAMPLE
  .\scripts\fork\invoke-outside.ps1 scripts\fork\dev-agent.ps1
#>
param(
    [Parameter(Mandatory)][string]$Script,
    [string]$Arguments = '',
    [int]$TimeoutSec = 900
)
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot)
$path = if ([IO.Path]::IsPathRooted($Script)) { $Script } else { Join-Path $root $Script }
$log = Join-Path ([IO.Path]::GetTempPath()) ('phonebox-outside-' + [guid]::NewGuid().ToString('N') + '.log')
$cmd = "cmd /c powershell -NoProfile -ExecutionPolicy Bypass -File `"$path`" $Arguments > `"$log`" 2>&1"
$r = Invoke-CimMethod Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd; CurrentDirectory = $root }
if ($r.ReturnValue -ne 0) { throw "Win32_Process.Create failed ($($r.ReturnValue))" }
$deadline = (Get-Date).AddSeconds($TimeoutSec)
while (Get-Process -Id $r.ProcessId -ErrorAction SilentlyContinue) {
    if ((Get-Date) -gt $deadline) { throw "Timed out after $TimeoutSec s; see $log" }
    Start-Sleep -Seconds 2
}
if (Test-Path -LiteralPath $log) { Get-Content -LiteralPath $log; Remove-Item -LiteralPath $log -ErrorAction SilentlyContinue }
