<#
.SYNOPSIS
  Copies the Workflow toolbox (skills, templates, platform file and tools) into a project. Used by /setup-workflow.
.DESCRIPTION
  Seeds .githooks/ from templates/.githooks/ and sets core.hooksPath (not with -DryRun).
  Never overwrites: a file that already exists is skipped and listed, so the caller can see an existing workflow.
  Output lines start with "copied:", "skipped:" or "would copy:" (with -DryRun), then one "workflow_version:" line.
  The instruction file is AGENTS.md, with a CLAUDE.md that only imports it (decision 0006). A project that
  already has CLAUDE.md but no AGENTS.md is left alone: /refit-workflow moves CLAUDE.md to AGENTS.md.
.EXAMPLE
  powershell -File tools/Install-Workflow.ps1 -Project C:\src\my-app -Preset lite -Platform github -Skills core,pr-explainer
#>
param(
    [string]$Project = '.',
    [ValidateSet('full', 'fast-lane', 'lite')][string]$Preset = 'full',
    [ValidateSet('github', 'azure')][string]$Platform = 'github',
    # 'core' = start-session, save-session, end-session, open-pr. Add optional skill names after it.
    [string[]]$Skills = @('core'),
    [string]$WorkflowRepo = (Split-Path -Parent $PSScriptRoot),
    [switch]$DryRun
)
$ErrorActionPreference = 'Stop'

$src = (Resolve-Path -LiteralPath $WorkflowRepo).Path
$dst = (Resolve-Path -LiteralPath $Project).Path
if ($src -eq $dst) { Write-Output 'note: priming the Workflow repo itself (skills/ is copied into .claude/skills/).' }

# PowerShell -File passes "core,pr-explainer" as one string; split it.
$Skills = @($Skills | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$skillNames = New-Object System.Collections.Generic.List[string]
foreach ($s in $Skills) {
    if ($s -eq 'core') { 'start-session', 'save-session', 'end-session', 'open-pr' | ForEach-Object { $skillNames.Add($_) } }
    else { $skillNames.Add($s) }
}

# Pairs of (source relative to the Workflow repo, destination relative to the project).
$items = New-Object System.Collections.Generic.List[object]
function Add-Item([string]$from, [string]$to) { $items.Add(@($from, $to)) }

foreach ($name in ($skillNames | Select-Object -Unique)) {
    $dir = Join-Path $src "skills\$name"
    if (-not (Test-Path -LiteralPath $dir)) { throw "Unknown skill '$name' (no folder skills\$name)." }
    Get-ChildItem -LiteralPath $dir -Recurse -File | ForEach-Object {
        $rel = $_.FullName.Substring($dir.Length + 1)
        Add-Item "skills\$name\$rel" ".claude\skills\$name\$rel"
    }
}

$hasClaude = Test-Path -LiteralPath (Join-Path $dst 'CLAUDE.md')
$hasAgents = Test-Path -LiteralPath (Join-Path $dst 'AGENTS.md')
if ($hasClaude -and -not $hasAgents) {
    Write-Output 'skipped: AGENTS.md (CLAUDE.md exists; /refit-workflow moves it to AGENTS.md)'
} else {
    Add-Item 'templates\AGENTS.md' 'AGENTS.md'
    Add-Item 'templates\CLAUDE.md' 'CLAUDE.md'
}
Get-ChildItem -LiteralPath (Join-Path $src 'templates\docs\agents') -File | ForEach-Object {
    Add-Item "templates\docs\agents\$($_.Name)" "docs\agents\$($_.Name)"
}
Add-Item "platforms\$Platform.md" 'docs\agents\platform.md'
Add-Item 'templates\docs\LOG.md' 'docs\LOG.md'
Add-Item 'templates\.gitattributes' '.gitattributes'
Get-ChildItem -LiteralPath (Join-Path $src 'templates\.githooks') -File | ForEach-Object {
    Add-Item "templates\.githooks\$($_.Name)" ".githooks\$($_.Name)"
}
if ($Preset -ne 'lite') {
    Add-Item 'templates\docs\STATUS.md' 'docs\STATUS.md'
    Add-Item 'templates\docs\HANDOFF.md' 'docs\HANDOFF.md'
    Add-Item 'templates\docs\PLAN.md' 'docs\PLAN.md'
    Add-Item 'templates\docs\phases\P-NN.md' 'docs\phases\P-01.md'
    Add-Item 'templates\docs\adr\0000-template.md' 'docs\adr\0000-template.md'
}
if ($Platform -eq 'azure') { Add-Item 'tools\New-AzurePr.ps1' 'tools\New-AzurePr.ps1' }
if ($skillNames -contains 'pr-explainer') { Add-Item 'tools\Export-StandaloneHtml.ps1' 'tools\Export-StandaloneHtml.ps1' }

foreach ($pair in $items) {
    $from = Join-Path $src $pair[0]
    $to = Join-Path $dst $pair[1]
    if (Test-Path -LiteralPath $to) { Write-Output "skipped: $($pair[1]) (exists)"; continue }
    if ($DryRun) { Write-Output "would copy: $($pair[1])"; continue }
    $parent = Split-Path -Parent $to
    if (-not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
    Copy-Item -LiteralPath $from -Destination $to
    Write-Output "copied: $($pair[1])"
}

# Turn the seeded hooks on (core.hooksPath doesn't travel with a clone). Not in a dry run.
if (-not $DryRun -and (Test-Path -LiteralPath (Join-Path $dst '.githooks\pre-commit'))) {
    if (Test-Path -LiteralPath (Join-Path $dst '.git')) {
        git -C $dst config core.hooksPath .githooks
        Write-Output 'set: core.hooksPath = .githooks'
    } else {
        Write-Output 'note: not a git repo, so core.hooksPath is not set (git config core.hooksPath .githooks)'
    }
}

$version = (git -C $src rev-parse --short HEAD 2>$null)
if (-not $version) { $version = 'unknown' }
Write-Output "workflow_version: $version"
