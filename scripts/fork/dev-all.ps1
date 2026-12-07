<#
.SYNOPSIS
  Tests, then rebuilds both parts: reinstalls the Windows agent and builds the signed APK.

.EXAMPLE
  .\scripts\fork\dev-all.ps1              # agent tests + agent install + APK
  .\scripts\fork\dev-all.ps1 -SkipTests
  .\scripts\fork\dev-all.ps1 -InstallApk  # also push the APK to the one device adb sees
#>
param([switch]$SkipTests, [switch]$InstallApk)
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot)
if (-not $SkipTests) {
    python (Join-Path $root 'tools\check-release.py')
    if ($LASTEXITCODE) { throw 'check-release.py failed' }
}
& (Join-Path $PSScriptRoot 'dev-agent.ps1') -Test:(-not $SkipTests)
& (Join-Path $PSScriptRoot 'dev-apk.ps1') -Install:$InstallApk
