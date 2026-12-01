<#
.SYNOPSIS
  Installs the toolbox's global skills (tier: global, today /setup-workflow and /refit-workflow)
  into ~/.claude/skills, through the distribution script skills/distribute/distribute.sh.
.DESCRIPTION
  A launcher only: it finds Git's sh and runs `distribute.sh --target global`. The skills come from
  origin/main, never the working tree, and each gets workflow-repo.txt (where this repo is).
  Re-run after a change to a global skill is merged. See skills/distribute/README.md.
.EXAMPLE
  powershell -File tools/Install-GlobalSkills.ps1 -DryRun
#>
param([string]$Target = (Join-Path $env:USERPROFILE '.claude\skills'), [switch]$DryRun)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
# Git's sh sits in <Git>\bin; git.exe may resolve to <Git>\cmd or <Git>\mingw64\bin, so walk up.
$dir = Split-Path -Parent (Get-Command git).Source
$sh = $null
while ($dir -and -not $sh) {
    if (Test-Path (Join-Path $dir 'bin\sh.exe')) { $sh = Join-Path $dir 'bin\sh.exe' }
    $dir = Split-Path -Parent $dir
}
if (-not $sh) { throw "Git's sh.exe not found above $((Get-Command git).Source)" }
$shArgs = @((Join-Path $repo 'skills\distribute\distribute.sh'), '--target', 'global', '--to', $Target, '--toolbox', $repo)
if ($DryRun) { $shArgs += '--dry-run' }
& $sh @shArgs
exit $LASTEXITCODE
