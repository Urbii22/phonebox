<#
.SYNOPSIS
  Creates this fork's persistent Android release signing key, outside the repository (run once).

.DESCRIPTION
  - Keystore:  %USERPROFILE%\.phonebox-signing\phonebox-release.jks (PKCS12, RSA 4096, 100 years)
  - Secrets:   PHONEBOX_STORE_* / PHONEBOX_KEY_* appended to %USERPROFILE%\.gradle\gradle.properties,
               which android/app/build.gradle.kts already reads.
  The password is random and never printed. Back up the whole .phonebox-signing folder and the four
  gradle.properties lines: losing the key means the tablet must uninstall the app (and its settings) to update.
  Refuses to run if a keystore already exists.
#>
$ErrorActionPreference = 'Stop'
$dir = Join-Path $env:USERPROFILE '.phonebox-signing'
$jks = Join-Path $dir 'phonebox-release.jks'
$props = Join-Path $env:USERPROFILE '.gradle\gradle.properties'
if (Test-Path -LiteralPath $jks) { throw "A keystore already exists at $jks; not overwriting it." }
if ((Test-Path -LiteralPath $props) -and (Select-String -LiteralPath $props -Pattern '^PHONEBOX_STORE_FILE=' -Quiet)) {
    throw "$props already defines PHONEBOX_STORE_FILE; not overwriting it."
}

$keytool = if ($env:JAVA_HOME) { Join-Path $env:JAVA_HOME 'bin\keytool.exe' } else { (Get-Command keytool).Source }
New-Item -ItemType Directory -Force $dir | Out-Null
New-Item -ItemType Directory -Force (Split-Path $props) | Out-Null

$bytes = New-Object byte[] 24
[Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
$pass = [Convert]::ToBase64String($bytes).Replace('+', 'A').Replace('/', 'B').Replace('=', '')
$alias = 'phonebox'

$env:PB_KS_PASS = $pass
# Windows PowerShell 5.1 turns keytool's stderr progress lines into errors under 'Stop'
$ErrorActionPreference = 'Continue'
try {
    & $keytool -genkeypair -v -keystore $jks -storetype PKCS12 -alias $alias -keyalg RSA -keysize 4096 -validity 36500 `
        -storepass:env PB_KS_PASS -keypass:env PB_KS_PASS -dname 'CN=PhoneBox fork, O=Personal' 2>&1 | Out-Null
    $code = $LASTEXITCODE
} finally { Remove-Item Env:PB_KS_PASS -ErrorAction SilentlyContinue; $ErrorActionPreference = 'Stop' }
if ($code -or -not (Test-Path -LiteralPath $jks)) { throw "keytool failed ($code)" }

$jksProp = $jks.Replace('\', '/')
Add-Content -LiteralPath $props -Encoding ascii -Value @(
    '', '# PhoneBox fork release signing (created by scripts/fork/new-signing-key.ps1)',
    "PHONEBOX_STORE_FILE=$jksProp", "PHONEBOX_STORE_PASSWORD=$pass",
    "PHONEBOX_KEY_ALIAS=$alias", "PHONEBOX_KEY_PASSWORD=$pass")

# keep the folder readable only by the current user
icacls $dir /inheritance:r /grant:r "$($env:USERNAME):(OI)(CI)F" | Out-Null
Write-Host "Keystore: $jks"
Write-Host "Signing settings added to $props"
$ErrorActionPreference = 'Continue'
& $keytool -list -v -keystore $jks -storepass $pass -alias $alias 2>$null | Select-String 'SHA256:'
