<#
.SYNOPSIS
  Applies this fork's agent settings to %APPDATA%\PhoneBox\config.json, keeping everything else (pairings included).

.DESCRIPTION
  - updates.auto = false and updates.repo = the fork, so upstream releases never replace our build.
  - lan.enabled  = true (Wi-Fi pairing on port 8766; the firewall rule is limited to Private networks).
  The agent must be stopped (it rewrites config.json on exit); this script stops it and does not restart it.
  A timestamped backup is written next to config.json first.
#>
param([string]$Repo = 'Urbii22/phonebox', [switch]$NoLan)
$ErrorActionPreference = 'Stop'
$cfg = Join-Path $env:APPDATA 'PhoneBox\config.json'
if (-not (Test-Path -LiteralPath $cfg)) { throw "No settings yet at ${cfg}: start the agent once first." }

Get-Process PhoneBoxAgent -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Milliseconds 800
Copy-Item -LiteralPath $cfg -Destination ("$cfg.bak-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))

$py = @'
import json, sys
path, repo, lan = sys.argv[1], sys.argv[2], sys.argv[3] == "1"
with open(path, encoding="utf-8-sig") as f:
    d = json.load(f)
u = d.setdefault("updates", {})
u["auto"] = False
u["repo"] = repo
if lan:
    d.setdefault("lan", {})["enabled"] = True
with open(path, "w", encoding="utf-8") as f:
    json.dump(d, f, indent=2, ensure_ascii=False)
print("updates:", u, "| lan.enabled:", d.get("lan", {}).get("enabled"))
'@
# a script file, not -c: Windows PowerShell 5.1 drops the double quotes inside native arguments
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('phonebox-cfg-' + [guid]::NewGuid().ToString('N') + '.py')
[IO.File]::WriteAllText($tmp, $py)
try { python -I $tmp $cfg $Repo $(if ($NoLan) { '0' } else { '1' }); $code = $LASTEXITCODE }
finally { Remove-Item -LiteralPath $tmp -ErrorAction SilentlyContinue }
if ($code) { throw 'Could not update config.json' }
