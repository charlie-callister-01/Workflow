# home-kit-machine-inventory

A shared script folder, not a skill: it has no `SKILL.md` ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). Part of the home kit: `distribute --target home` installs it into a home's `.agents/skills` and the home keeps a thin caller. It holds `machine-inventory.sh`: writes the home's `machines/<machine>.md` (tools with versions and paths, installed skills, what is missing) and commits it to main through [`home-kit-main-commit`](../home-kit-main-commit/README.md), one file per machine, replaced on every run.

Needs POSIX `sh`, `git`, and `home-kit-main-commit` (with `branch-commit` and `settings`) installed beside this folder.

## Usage

```text
sh machine-inventory.sh --home <home> [--no-commit | --due]
```

`--home <home>` must be the first argument: the home repo (its `machines/`, `.agents/skills`, `scripts/main-paths`, `docs/agents/workflow-settings.md`). Everything after it is the old command line, unchanged; `--no-commit` writes the file only, `--due` is read-only. Options, output, test env vars (`INVENTORY_MACHINE`, `INVENTORY_PATH`) and exit codes are in the header of `machine-inventory.sh`. A home's caller finds the installed folder (`.agents/skills/home-kit-machine-inventory/`) and runs the body with its own path and `"$@"`.

## Test

```text
sh skills/home-kit-machine-inventory/test.sh    # machine-inventory.sh in throwaway repos with fake tools; ends with a mutation phase
```

Fixtures use made-up machines and tools; nothing touches a real repo.
