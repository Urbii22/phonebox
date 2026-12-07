<#
.SYNOPSIS
  Rebuilds only the Android APK, signed with the fork's persistent key, and checks the signature.

.DESCRIPTION
  Uses scripts\build.ps1 -NoAgent (output: dist\PhoneBox-<version>.apk). The key comes from
  %USERPROFILE%\.gradle\gradle.properties (see scripts\fork\new-signing-key.ps1); without it the build stops,
  because a debug-signed APK could not update the installed app.
  -Install pushes it to a device seen by adb (USB, or Wi-Fi after "adb pair"/"adb connect"); the app's data is kept.
  Bump versionCode in android/app/build.gradle.kts when you want Android to see the build as a newer one.
#>
param([switch]$Install, [string]$Serial, [switch]$Lint)
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot)
$props = Join-Path $env:USERPROFILE '.gradle\gradle.properties'
if (-not ((Test-Path $props) -and (Select-String -LiteralPath $props -Pattern '^PHONEBOX_STORE_FILE=' -Quiet))) {
    throw "No signing key configured in $props; run scripts\fork\new-signing-key.ps1 once (or restore your backup)."
}
$sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
$localProps = Join-Path $root 'android\local.properties'
if (-not (Test-Path $localProps)) { Set-Content $localProps ('sdk.dir=' + $sdk.Replace('\', '/')) -Encoding ascii }

if ($Lint) {
    Push-Location (Join-Path $root 'android')
    try { .\gradlew.bat lintDebug --console=plain -q; if ($LASTEXITCODE) { throw 'lintDebug failed' } } finally { Pop-Location }
}
& (Join-Path $root 'scripts\build.ps1') -NoAgent
$version = ([xml](Get-Content (Join-Path $root 'agent\PhoneBox.Agent\PhoneBox.Agent.csproj'))).Project.PropertyGroup.Version | Where-Object { $_ } | Select-Object -First 1
$apk = Join-Path $root "dist\PhoneBox-$version.apk"

$bt = Get-ChildItem (Join-Path $sdk 'build-tools') -Directory | Sort-Object { [version]($_.Name -replace '[^0-9.]', '') } -Descending | Select-Object -First 1
$old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
$cert = cmd /c "`"$($bt.FullName)\apksigner.bat`" verify --print-certs `"$apk`" 2>&1"
$ErrorActionPreference = $old
if ($LASTEXITCODE -or -not ($cert -match 'CN=PhoneBox fork')) { throw "Signature check failed:`n$($cert -join "`n")" }
$cert | Select-String 'certificate DN|SHA-256 digest' | Select-Object -First 2 | ForEach-Object { Write-Host "    $_" }
Write-Host "APK: $apk"

if ($Install) {
    . (Join-Path $root 'scripts\install-apk.ps1')
    $adb = Join-Path $sdk 'platform-tools\adb.exe'
    if (-not $Serial) {
        $devices = @(& $adb devices | Select-Object -Skip 1 | Where-Object { $_ -match "`tdevice$" } | ForEach-Object { ($_ -split "`t")[0] })
        if ($devices.Count -ne 1) { throw "Connect exactly one device or pass -Serial (found: $($devices -join ', '))" }
        $Serial = $devices[0]
    }
    Install-PhoneBoxApk -Adb $adb -ApkPath $apk -Serial $Serial
}
