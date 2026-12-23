<#
.SYNOPSIS
  Registers, shows or removes the Home job's scheduled task for one home (Windows, PowerShell 5.1).

.DESCRIPTION
  The task runs the home's thin caller, `scripts/home-job --scheduled`, under Git's bash, as the signed-in user
  (interactive logon: no password is stored), at sign-in and at every unlock, each after a delay that gives the
  network time to come up. job.sh skips once today's run was good, so a failed run is retried at the next unlock.
  One instance at a time; a run is stopped after 30 minutes. Register the task on one PC only: two PCs would
  overwrite the same status page. Needs no elevation.

.PARAMETER HomePath
  The home repo (it holds scripts/home-job).

.PARAMETER Remove
  Unregister the task instead.

.PARAMETER Show
  Print the task, its triggers and its last result, and change nothing.

.PARAMETER Bash
  Git's bash.exe. Default: bin\bash.exe beside the folder of git.exe on PATH.

.PARAMETER DelayMinutes
  Minutes each trigger waits before the run (default 3).

.PARAMETER DryRun
  Print what would be registered and change nothing.

.EXAMPLE
  powershell -File Register-HomeJob.ps1 -HomePath C:\src\my-home
  powershell -File Register-HomeJob.ps1 -HomePath C:\src\my-home -Show
  powershell -File Register-HomeJob.ps1 -HomePath C:\src\my-home -Remove
#>
param(
  [Parameter(Mandatory = $true)][string]$HomePath,
  [switch]$Remove,
  [switch]$Show,
  [string]$Bash,
  [int]$DelayMinutes = 3,
  [switch]$DryRun
)
$ErrorActionPreference = 'Stop'

$homeFull = (Resolve-Path -LiteralPath $HomePath).Path
$caller = Join-Path $homeFull 'scripts\home-job'
$taskName = 'Home job (' + (Split-Path -Leaf $homeFull) + ')'

if ($Show) {
  $t = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
  if (-not $t) { Write-Output ('home-job: no task named "' + $taskName + '"'); exit 0 }
  $i = $t | Get-ScheduledTaskInfo
  Write-Output ('task: ' + $taskName + ' (' + $t.State + ')')
  foreach ($a in $t.Actions) { Write-Output ('action: ' + $a.Execute + ' ' + $a.Arguments) }
  foreach ($tr in $t.Triggers) { Write-Output ('trigger: ' + $tr.CimClass.CimClassName + ' delay ' + $tr.Delay) }
  Write-Output ('last run: ' + $i.LastRunTime + ', result ' + $i.LastTaskResult + '; next: ' + $i.NextRunTime)
  exit 0
}

if ($Remove) {
  if (-not (Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue)) { Write-Output ('home-job: no task named "' + $taskName + '"'); exit 0 }
  if ($DryRun) { Write-Output ('would remove: ' + $taskName); exit 0 }
  Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
  Write-Output ('removed: ' + $taskName)
  exit 0
}

if (-not (Test-Path -LiteralPath $caller)) { throw ('no thin caller at ' + $caller + ': update the home first') }
if (-not $Bash) {
  $git = Get-Command git.exe -ErrorAction SilentlyContinue
  if (-not $git) { throw 'git.exe is not on PATH: pass -Bash <path to Git''s bash.exe>' }
  # git.exe lives in <Git>\cmd or <Git>\bin (or <Git>\mingw64\bin); bash.exe in <Git>\bin
  $dir = Split-Path -Parent $git.Source
  $Bash = ''
  foreach ($c in @((Join-Path $dir 'bash.exe'), (Join-Path (Split-Path -Parent $dir) 'bin\bash.exe'), (Join-Path (Split-Path -Parent (Split-Path -Parent $dir)) 'bin\bash.exe'))) {
    if (-not $Bash -and (Test-Path -LiteralPath $c)) { $Bash = $c }
  }
  if (-not $Bash) { throw ('no bash.exe found near ' + $git.Source + ': pass -Bash') }
}

$user = $env:USERDOMAIN + '\' + $env:USERNAME
$delay = 'PT' + $DelayMinutes + 'M'
# A hidden PowerShell window starts bash, so the run shows no console window.
$callerSh = $caller -replace '\\', '/'
$inner = "& '" + $Bash + "' '" + $callerSh + "' --scheduled"
$psArgs = '-NoProfile -NonInteractive -WindowStyle Hidden -Command "' + $inner + '"'

if ($DryRun) {
  Write-Output ('would register: ' + $taskName + ' for ' + $user)
  Write-Output ('action: powershell.exe ' + $psArgs)
  Write-Output ('triggers: sign-in and unlock, delay ' + $delay)
  exit 0
}

$action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $psArgs -WorkingDirectory $homeFull
$logon = New-ScheduledTaskTrigger -AtLogOn -User $user
$logon.Delay = $delay
$cls = Get-CimClass -Namespace 'ROOT\Microsoft\Windows\TaskScheduler' -ClassName 'MSFT_TaskSessionStateChangeTrigger'
$unlock = New-CimInstance -CimClass $cls -ClientOnly
$unlock.StateChange = 8   # TASK_SESSION_UNLOCK
$unlock.UserId = $user
$unlock.Delay = $delay
$unlock.Enabled = $true
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
$settings = New-ScheduledTaskSettingsSet -MultipleInstances IgnoreNew -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 30)
$null = Register-ScheduledTask -TaskName $taskName -Action $action -Trigger @($logon, $unlock) -Principal $principal -Settings $settings -Description 'Home job: refreshes the home status page (home-kit-job).' -Force
Write-Output ('registered: ' + $taskName + ' (sign-in and unlock, delay ' + $delay + ')')
