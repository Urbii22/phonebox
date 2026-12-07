<#
.SYNOPSIS
  Brings upstream (ersinkoc/phonebox) changes into a review branch, never straight into main.

.DESCRIPTION
  1. Fetches upstream (push to upstream is disabled in this clone).
  2. Lists the new upstream commits and the files they touch that this fork also changed.
  3. Creates branch sync/upstream-<date> from main and merges upstream/main into it (no fast-forward).
  Then: build and test on that branch (dev-all.ps1), and merge it into main yourself when it works.
  Stops if the working tree has uncommitted changes. Nothing is pushed.
#>
param([string]$UpstreamBranch = 'main', [switch]$DryRun)
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot)
Push-Location $root
try {
    git fetch upstream --tags 2>$null
    $new = @(git log --oneline "main..upstream/$UpstreamBranch")
    if (-not $new) { Write-Host 'Already up to date with upstream.'; return }
    Write-Host "==> $($new.Count) new upstream commits:"; $new | Select-Object -First 40 | ForEach-Object { "    $_" }
    $base = git merge-base main "upstream/$UpstreamBranch"
    $ours = @(git diff --name-only $base main)
    $theirs = @(git diff --name-only $base "upstream/$UpstreamBranch")
    $both = $ours | Where-Object { $theirs -contains $_ }
    if ($both) { Write-Host '==> Files changed on both sides (check them):'; $both | ForEach-Object { "    $_" } }
    $v = ([xml](git show "upstream/${UpstreamBranch}:agent/PhoneBox.Agent/PhoneBox.Agent.csproj")).Project.PropertyGroup.Version | Where-Object { $_ } | Select-Object -First 1
    Write-Host "==> Upstream version: $v"
    if ($DryRun) { return }
    if (git status --porcelain) { throw 'Commit or stash your changes first.' }
    $branch = 'sync/upstream-' + (Get-Date -Format 'yyyyMMdd-HHmm')
    git switch -c $branch main
    git merge --no-ff "upstream/$UpstreamBranch" -m "Merge upstream/$UpstreamBranch ($v)"
    if ($LASTEXITCODE) { Write-Warning "Conflicts: resolve them, then 'git commit'. Branch: $branch"; return }
    Write-Host "Merged into $branch. Next: .\scripts\fork\dev-all.ps1, then 'git switch main; git merge $branch'."
} finally { Pop-Location }
