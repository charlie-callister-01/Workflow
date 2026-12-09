# home-kit-markers

A shared script folder, not a skill: it has no `SKILL.md` ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). Part of the home kit: `distribute --target home` installs it into a home's `.agents/skills` and the home keeps a thin caller. It holds `markers.sh`: one row per finished home session (the home and its worktrees only; sessions under 60 minutes old or already recorded are skipped) in the home's `markers/<machine>.tsv`, committed to main in one [`home-kit-main-commit`](../home-kit-main-commit/README.md) `replace` call. It migrates a file from before the reader's `wall_min` and `active_min` columns and stops on any other header mismatch.

Needs POSIX `sh`, `git`, `awk`, and these siblings beside this folder: `home-kit-main-commit` (with `branch-commit` and `settings`) and [`marker-reader`](../marker-reader/README.md).

## Usage

```text
sh markers.sh --home <home> [--due]
```

`--home <home>` must be the first argument: the home repo (its `markers/`, `scripts/main-paths`, `docs/agents/workflow-settings.md` and git worktrees). Everything after it is the old command line, unchanged; options, output, env vars (`MARKER_READER`, `MARKERS_MACHINE`) and exit codes are in the header of `markers.sh`. `--due` is read-only. The siblings are found beside this folder, never from the home. A home's caller finds the installed folder (`.agents/skills/home-kit-markers/`) and runs the body with its own path and `"$@"`.

## Test

```text
sh skills/home-kit-markers/test.sh    # markers.sh in throwaway repos and a temp HOME; ends with a mutation phase
```

Fixtures use made-up machines and transcripts; nothing touches a real repo or `~/.claude`.
