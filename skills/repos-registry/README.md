# repos-registry

A shared script folder, not a skill: it has no `SKILL.md`, and other skills call it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It reads a home repo's `## Other repos` table and prints one row per repo, optionally with each repo's workflow version and how far behind the toolbox it is.

**Status: built** by **P1-g Session project** ticket 2 (`repos-registry.sh` and `test.sh`; [roadmap](../../workspace/roadmap.md)). Its first caller is `/start-session`'s repo list (decision ticket [36 Working from home](../../workspace/archive/maps/toolbox-roadmap/decisions/36-working-from-home.md), point 2); P2-e Home E, upkeep (home's sweep) reuses it. **This README is the one home of the interface**: the script is built to it, and a home repo's own notes point here rather than restating it. The table's contents live only in the home repo, never here.

The default-branch lookup below goes through [`skills/repo-facts/`](../repo-facts/README.md) (`default-branch`), so the rule lives in one place. Settings lines (read from other repos at a ref with `git show`, which `settings get` cannot do) are parsed by the settings module's [`parse.awk`](../settings/README.md), a sibling folder: if it is missing, the script stops with exit `2`.

It needs only POSIX `sh`, `awk` and `git`. It reads files and git, and never writes, clones or fetches: callers fetch first if they want fresh numbers.

## Usage

```text
sh skills/repos-registry/repos-registry.sh list   [--header] [--only <name-or-short>] <registry-file>
sh skills/repos-registry/repos-registry.sh status [--header] [--only <name-or-short>] [--toolbox <path>] <registry-file>
```

- `--header`: print the column names first (`short` last).
- `<registry-file>`: the `AGENTS.md` that holds the `## Other repos` table. Relative paths in the table resolve against this file's folder.
- `--only <x>`: print just the row whose `name` or `short` equals `<x>`, case-insensitively. The registry's own repo works too. An unknown name or short is an error.
- `--toolbox <path>`: the toolbox clone that versions are compared against. Default: the `workflow_repo:` line in the registry repo's own `docs/agents/workflow-settings.md`, resolved against that repo's folder. With no toolbox found, `version` is still printed and `behind` is `?`.
- Exit codes: `0` success; `1` malformed table or unknown `--only` name or short (stderr says what to fix, stdout is empty); `2` usage error or registry file not found.

## The table it reads

The first markdown table under the `## Other repos` heading, up to the next `## ` heading:

```markdown
## Other repos

| name | path | clone URL | kind | what it is |
|---|---|---|---|---|
| my-app | ../my-app | https://github.com/<owner>/my-app.git | personal | one line on what it is |
```

Cells are trimmed and surrounding backticks removed. Each of these is a fail-loud error: exit `1`, empty stdout, and one stderr line per problem naming the line number and the fix:

- the header cells not exactly `name | path | clone URL | kind | what it is`, or those five plus `short`;
- a row without exactly as many cells as the header (five or six; a `|` or tab inside a cell is not supported);
- `name` empty, or not unique (including against the registry's own repo);
- `path` empty, or absolute (paths are relative, 36 point 2);
- `kind` not `personal` or `shared` (decision ticket 07 and [decision 0010](../../docs/adr/0010-repo-profile-is-a-seed.md));
- `short` not lowercase `[a-z0-9-]+`, or clashing (case-insensitively) with any name or any other short, the registry's own name and short included;
- the section, header row or separator row missing.

**`short`** is an optional sixth column: a short handle for the row (for example `/start-session <short>`). A table without it works as before and every `short` prints `-`. In a six-column table an empty `short` cell, or `-`, means no short for that row and prints `-`; it is not an error. The registry's own repo takes its short from the `registry_short:` line in its `docs/agents/workflow-settings.md` (parsed like the other settings lines, trailing comment ignored), or `-` when the line is missing; the same character and clash rules apply to it.

## Output (tab-separated)

**The registry's own repo is always the first row**, derived, never written in the table: `name` is its folder's name, `path` its folder, `url` its `origin` remote (`-` if none), `kind` `personal`, `what` `home repo (this registry)`, `short` from `registry_short:` (or `-`).

Paths are printed absolute (POSIX form, `.` and `..` collapsed, lexically when the folder is missing) and may contain spaces.

**`list`**: `name`, `path`, `url`, `kind`, `what`, `short`. No git commands except the registry repo's remote.

**`status`**: the first five `list` columns, then the eight below, then `short` as the last column:

| Column | Values |
|---|---|
| `present` | `yes`, or `missing` when the path doesn't exist or isn't a git repo |
| `instructions` | `AGENTS.md`, else `CLAUDE.md`, else `-` (working tree) |
| `branch` | the default branch git gives; `-` when none is found |
| `settings` | where `workflow-settings.md` was read: `origin/<branch>`, `<branch>` (local), `worktree`, or `-` (no file) |
| `version` | the toolbox commit the repo records; `-` not primed; `?` when the toolbox clone can't resolve it |
| `track` | `production`, or `beta` when the settings say `workflow_track: beta` |
| `behind` | file count (below); `-` when `version` is `-`; `?` when it can't be computed |
| `note` | `-`, or `main_branch=<x>` when the file's `main_branch` disagrees with `branch` |

A missing repo prints `-` in every column after `present`.

## How the status columns are worked out

- **Default branch**, without a fetch: the settings module's `guarded-branch` answer (`origin/HEAD` with `origin/` stripped; else the working tree's `main_branch` setting, only when that branch exists; else the first of `main` or `master` that exists, remote-tracking or local); if none, `branch` is `-`, the working tree is read and `settings` is `worktree`. The settings file is read with `git show` from `origin/<branch>` when that ref exists, else from the local `<branch>`. `note` is only set when the setting of the file read at that ref disagrees with the branch (origin/HEAD wins over the setting, and a setting naming a branch that does not exist loses to `main` or `master`, so it shows as the note).
- **Version** (decision ticket [23 Update workflow](../../workspace/archive/maps/toolbox-roadmap/decisions/23-update-workflow.md), points 5 and 9): the version line under `## Seeded from` when that section exists (its format is set when seeding is built; until then a `- version: <commit>` line, parsed like a settings line, and if the section has none the v1 line is used); otherwise the v1 `workflow_version:` value, trailing comment ignored; otherwise `-`.
- **Behind** (decision ticket 23 points 3, 4 and 7): files changed between `version` and the toolbox's local `origin/main` under `templates/` and `platforms/`, plus `beta/templates/` on the beta track: the same set `git diff --stat` shows. Files only until the toolbox has `migrations/`; from then, add the migration files added since `version`. Computed every run, stored nowhere ([decision 0020](../../docs/adr/0020-one-home-per-fact.md)).

Settled in the build: an empty `clone URL` or `what it is` cell prints `-`; a `workflow_repo:` value loses a trailing `(comment)` (this repo's reads `. (this repo)`); a folder inside another repo counts as `missing`.

## How to tell it's working

`test.sh` in this folder: a POSIX `sh` fixture test that builds throwaway git repos and a made-up registry file in a temp folder for each case, and prints one `ok` or `FAIL` line per check on stdout, stderr and the exit code (about 3 minutes on Windows). Cases: seeded, v1 and unprimed repos; `origin/HEAD` set and missing; `main` and `master`; a `main_branch` mismatch; the beta track; an unresolvable version; a missing path; a repo with no remote; the registry's own row; `AGENTS.md`, `CLAUDE.md` and no instruction file; every table error (exit `1`, empty stdout); `--only` with a known and an unknown name, by short and in mixed case; the six-column table with `short`, `registry_short` present and absent, and every `short` error; a path with spaces. Fixtures use made-up names only. Mutation checks done: when built (P1-g), read the working tree instead of `origin/<branch>`; for the `short` column, make the name side of the clash check case-sensitive, which the `BB`/`bb` case caught. Each time: watch a case fail, restore it. Plus one real run on a home repo's `AGENTS.md`, shown in the P1-g PR conversation, never committed. Toolbox CI runs `test.sh` from P2-c Toolbox CI and lint.
