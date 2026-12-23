<#
.SYNOPSIS
  Copies the Workflow toolbox's project files (githooks, platform file, tools, seeded docs) into a project.
  Used by /setup-workflow.
.DESCRIPTION
  A launcher only: it finds Git's sh and runs `distribute.sh --target project`
  (skills/distribute/project.sh), which reads templates/files.txt at origin/main, never the working tree.
  Owned files (.githooks, platform.md, tools) are replaced; seeded files (AGENTS.md, docs/agents, ...) are
  copied only when missing. It stages the hooks executable and sets core.hooksPath (not with -DryRun).
  No skill is copied into the project. Output lines start with "copy:", "replace:", "remove:", "skip:" or "seeded:" (one per seeded file written),
  then one "workflow_version:" line (the origin/main commit it installed from).
  A project that has CLAUDE.md but no AGENTS.md is left alone: /refit-workflow moves CLAUDE.md to AGENTS.md.
  See skills/distribute/README.md.
.EXAMPLE
  powershell -File tools/Install-Workflow.ps1 -Project C:\src\my-app -Stakes everyday -Audience shared -Platform github
#>
param(
    [string]$Project = '.',
    [ValidateSet('spike', 'everyday', 'production')][string]$Stakes = 'everyday',
    [ValidateSet('personal', 'shared')][string]$Audience = 'personal',
    [ValidateSet('yes', 'no')][string]$WorkingRules = 'no',
    [ValidateSet('yes', 'no')][string]$Deploy = 'no',
    [ValidateSet('github', 'azure')][string]$Platform = 'github',
    [string]$WorkflowRepo = (Split-Path -Parent $PSScriptRoot),
    [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath $WorkflowRepo).Path
$dst = (Resolve-Path -LiteralPath $Project).Path
# Git's sh sits in <Git>\bin; git.exe may resolve to <Git>\cmd or <Git>\mingw64\bin, so walk up.
$dir = Split-Path -Parent (Get-Command git).Source
$sh = $null
while ($dir -and -not $sh) {
    if (Test-Path (Join-Path $dir 'bin\sh.exe')) { $sh = Join-Path $dir 'bin\sh.exe' }
    $dir = Split-Path -Parent $dir
}
if (-not $sh) { throw "Git's sh.exe not found above $((Get-Command git).Source)" }
$shArgs = @((Join-Path $repo 'skills\distribute\distribute.sh'), '--target', 'project', '--to', $dst, '--toolbox', $repo, '--stakes', $Stakes, '--audience', $Audience, '--working-rules', $WorkingRules, '--deploy', $Deploy, '--platform', $Platform)
if ($DryRun) { $shArgs += '--dry-run' }
& $sh @shArgs
exit $LASTEXITCODE
