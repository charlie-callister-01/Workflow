# home-kit-main-commit

A shared script folder, not a skill: it has no `SKILL.md` ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It is the first script of the home kit: a home's own scripts live here, `distribute --target home` installs them into the home's `.agents/skills`, and each home keeps a thin caller. `main-commit.sh` commits one file change straight to the home's main branch (through [`branch-commit`](../branch-commit/README.md)) for the folder entries of the home's `scripts/main-paths`.

Needs POSIX `sh`, `git`, and `branch-commit` (with `settings`) installed beside this folder.

## Usage

```text
sh main-commit.sh --home <home> append  <path> <line> -m <msg>
sh main-commit.sh --home <home> replace <path> <file> -m <msg>
sh main-commit.sh --home <home> remove  <path> <lines-file> -m <msg>
sh main-commit.sh --home <home> push | sync
```

`--home <home>` must be the first argument: the home repo, whose `scripts/main-paths` and `docs/agents/workflow-settings.md` are read. Everything after it is the old command line, unchanged. Prints one line: `pushed`, `queued: <reason>`, `unchanged` or `nothing queued (push)`. Exit `0` written (or nothing to do), `1` nothing written (reason on stderr).

Only folder entries of `main-paths` (a line ending in `/`) are allowed; exact-file and `<path> append` entries are for the hooks and `branch-commit` callers.

A home's caller finds the installed folder (`.agents/skills/home-kit-main-commit/main-commit.sh`) and runs it with its own path and `"$@"`.

## Test

`sh skills/home-kit-main-commit/test.sh`: throwaway clones and bare remotes in a temp folder; never touches a real repo.
