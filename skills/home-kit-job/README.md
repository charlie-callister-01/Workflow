# home-kit-job

A shared script folder, not a skill: it has no `SKILL.md` ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). Part of the home kit: `distribute --target home` installs it into a home's `.agents/skills` and the home keeps a thin caller, `scripts/home-job`. It holds the **Home job**: one unattended run that keeps the home's status page (`status/status.md` on `main`) current, and the script that schedules it on a Windows PC.

`job.sh`, one run, each step through a sibling kit folder, after `main-commit sync` brings local `main` level with origin (and with no credential prompt allowed: `GIT_TERMINAL_PROMPT=0`, `GCM_INTERACTIVE=never`):

1. [`home-kit-markers`](../home-kit-markers/README.md) and [`home-kit-machine-inventory`](../home-kit-machine-inventory/README.md) for this machine, each only when its `--due` says so;
2. [`home-kit-status`](../home-kit-status/README.md) with `--fetch --strict`, into the page's table;
3. the Due list: for every other machine named in `markers/` or `machines/` on `main`, both `--due` checks with that machine's override, then status's due lines, then one `failed:` line per failed step (a PR lookup that failed only because the repo has no workflow settings file stays a due line, matched through [`repos-registry`](../repos-registry/README.md));
4. the page (a `Last updated` line, the table, `## Due`) committed through [`home-kit-main-commit`](../home-kit-main-commit/README.md) as `chore(status): daily run`, also after a failed step, with the rows that could be built.

A run is **good** only when every step exited 0 and no output line held `queued:`; due items never fail it. Each run appends one line to the home's gitignored `.home-job.log` (the newest 200 are kept) and prints it as `home-job: <line>`:

```text
2026-01-05 08:15 good
2026-01-05 08:15 failed: <reason>; <reason>
```

`/start-session` reads that log for its `home job:` line. With `--scheduled`, a run does nothing once today already has a good line, so a failed run is retried at the next trigger; by hand it always runs. The job never touches Boards, and in the home writes only `main` (through `main-commit`) and the log.

Needs POSIX `sh`, `git`, and the five sibling folders above. The home needs `status/`, `markers/` and `machines/` as folder entries of its `scripts/main-paths`, and `.home-job.log` in its `.gitignore`.

## Usage

```text
sh job.sh --home <home> [--scheduled]
```

Options, environment and exit codes are in the header of `job.sh`. A home's caller finds the installed folder (`.agents/skills/home-kit-job/`) and runs the body with its own path and `"$@"`.

## Scheduling (Windows)

`Register-HomeJob.ps1` (PowerShell 5.1, no elevation) registers a scheduled task that runs `scripts/home-job --scheduled` under Git's bash as the signed-in user, at sign-in and at every unlock, each after a 3-minute delay for the network. It stores no password (interactive logon), runs one instance at a time and stops a run after 30 minutes. Register it on one PC only: two PCs would overwrite the same page.

```text
powershell -File .agents/skills/home-kit-job/Register-HomeJob.ps1 -HomePath <home> [-DryRun]   # register (or replace)
powershell -File .agents/skills/home-kit-job/Register-HomeJob.ps1 -HomePath <home> -Show       # the task and its last result
powershell -File .agents/skills/home-kit-job/Register-HomeJob.ps1 -HomePath <home> -Remove     # unregister
```

The task is named `Home job (<home folder name>)`. `-Bash` names Git's `bash.exe` when it is not found beside `git.exe`; `-DelayMinutes` changes the delay.

## Test

```text
sh skills/home-kit-job/test.sh    # job.sh in a throwaway home with stub kit folders; ends with a mutation phase
```

Fixtures use made-up machines and repos; nothing touches a real repo. `Register-HomeJob.ps1` has no fixture test (it only calls the Task Scheduler cmdlets); check it with `-DryRun`.
