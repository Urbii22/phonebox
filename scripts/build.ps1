<#
.SYNOPSIS
  Builds release artifacts into dist\:
    PhoneBox-<version>.apk               Android panel (release-signed if a key is configured)
    PhoneBoxAgent-<version>-<rid>.zip    agent for win-x64, linux-x64, linux-arm64, osx-arm64, osx-x64 (self-contained: no .NET runtime needed)
.EXAMPLE
  .\scripts\build.ps1                       # everything
  .\scripts\build.ps1 -Rid win-x64          # APK + the Windows agent only
  .\scripts\build.ps1 -NoApk -Rid win-x64   # Windows agent only
#>
param(
    [string[]]$Rid,   # agent targets to build (default: all five); none with -NoAgent
    [switch]$NoApk,
    [switch]$NoAgent
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Force $dist | Out-Null

$version = ([xml](Get-Content (Join-Path $root 'agent\PhoneBox.Agent\PhoneBox.Agent.csproj'))).Project.PropertyGroup.Version | Where-Object { $_ } | Select-Object -First 1

if (-not $NoApk) {
    Write-Host "==> Android APK ($version)"
    Push-Location (Join-Path $root 'android')
    try { .\gradlew.bat assembleRelease --console=plain -q } finally { Pop-Location }
    if ($LASTEXITCODE) { throw 'Android release build failed' }
    Copy-Item (Join-Path $root 'android\app\build\outputs\apk\release\app-release.apk') (Join-Path $dist "PhoneBox-$version.apk") -Force
}

# Self-contained single-file builds for every supported system (no .NET runtime needed), as in release.yml.
# Zip files lose the Unix executable bit; install.sh and the agent's updater set it again.
$targets = [ordered]@{
    'win-x64' = 'net10.0-windows10.0.19041.0'
    'linux-x64' = 'net10.0'; 'linux-arm64' = 'net10.0'
    'osx-arm64' = 'net10.0'; 'osx-x64' = 'net10.0'
}
$selected = if ($NoAgent) { @() } elseif ($Rid) { $Rid } else { @($targets.Keys) }
foreach ($r in $selected) { if (-not $targets.Contains($r)) { throw "Unknown target '$r'; use one of: $($targets.Keys -join ', ')" } }
foreach ($rid in $selected) {
    Write-Host "==> Agent $rid ($version)"
    $out = Join-Path ([IO.Path]::GetTempPath()) ("phonebox-agent-$version-$rid-" + [guid]::NewGuid().ToString('N'))
    try {
        dotnet publish (Join-Path $root 'agent\PhoneBox.Agent') -c Release -f $targets[$rid] -r $rid --self-contained true -p:PublishSingleFile=true -o $out --nologo -v q --disable-build-servers
        if ($LASTEXITCODE) { throw "publish failed for $rid" }
        $zip = Join-Path $dist "PhoneBoxAgent-$version-$rid.zip"
        Compress-Archive -Path "$out\*" -DestinationPath $zip -Force
    } finally {
        Remove-Item -LiteralPath $out -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Get-ChildItem $dist | Select-Object Name, @{ n = 'MB'; e = { [math]::Round($_.Length / 1MB, 1) } }
