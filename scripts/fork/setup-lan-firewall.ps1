<#
.SYNOPSIS
  One-time, elevated: lets the tablet reach the agent's Wi-Fi port on the home network only.

.DESCRIPTION
  - Marks the given Wi-Fi connection profile as Private (it is the home network).
  - Removes the automatic "Query User" rules Windows created for PhoneBoxAgent.exe and for the .NET test host
    (testhost.exe of this repo), which allowed or blocked every port on Public networks too.
  - Adds: allow inbound TCP 8766 to PhoneBoxAgent.exe, Private profile, local subnet only;
          block inbound to PhoneBoxAgent.exe on Public and Domain profiles.
  Nothing is opened to the Internet: the router does no port forwarding and Public networks stay blocked.
  Re-elevates itself (UAC prompt) when not run as administrator.
#>
param(
    [string]$InterfaceAlias = 'Wi-Fi',
    [int]$LanPort = 8766,
    [string]$Exe = (Join-Path $env:LOCALAPPDATA 'PhoneBox\app\PhoneBoxAgent.exe')
)
$ErrorActionPreference = 'Stop'
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    $log = Join-Path $env:TEMP 'phonebox-firewall.log'
    $p = Start-Process powershell -Verb RunAs -Wait -PassThru -ArgumentList @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command',
        "& '$PSCommandPath' -InterfaceAlias '$InterfaceAlias' -LanPort $LanPort -Exe '$Exe' *> '$log'")
    if (Test-Path $log) { Get-Content $log }
    if ($p.ExitCode) { throw "Elevated step failed ($($p.ExitCode))" }
    return
}

Write-Host "==> Network '$InterfaceAlias' -> Private"
Set-NetConnectionProfile -InterfaceAlias $InterfaceAlias -NetworkCategory Private

Write-Host '==> Removing automatic Query User rules for PhoneBoxAgent / testhost'
Get-NetFirewallApplicationFilter | Where-Object {
    $_.Program -like '*\phoneboxagent.exe' -or $_.Program -like '*phonebox.agent.tests*testhost.exe'
} | Get-NetFirewallRule | Where-Object { $_.Name -like '*Query User*' } | ForEach-Object {
    Write-Host "    - $($_.DisplayName) [$($_.Action)] $($_.Profile)"; $_ | Remove-NetFirewallRule
}

Get-NetFirewallRule -Group 'PhoneBox fork' -ErrorAction SilentlyContinue | Remove-NetFirewallRule
Write-Host "==> Allow TCP $LanPort (Private, local subnet) for $Exe"
New-NetFirewallRule -Group 'PhoneBox fork' -DisplayName "PhoneBox Wi-Fi (TCP $LanPort, private LAN)" -Direction Inbound `
    -Action Allow -Program $Exe -Protocol TCP -LocalPort $LanPort -Profile Private -RemoteAddress LocalSubnet | Out-Null
Write-Host '==> Block PhoneBoxAgent on Public/Domain networks'
New-NetFirewallRule -Group 'PhoneBox fork' -DisplayName 'PhoneBox agent (block public)' -Direction Inbound `
    -Action Block -Program $Exe -Profile Public, Domain | Out-Null
Get-NetFirewallRule -Group 'PhoneBox fork' | Select-Object DisplayName, Action, Profile | Format-Table -AutoSize
Get-NetConnectionProfile -InterfaceAlias $InterfaceAlias | Select-Object Name, NetworkCategory
