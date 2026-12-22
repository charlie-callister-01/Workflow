# repo-facts

A shared script folder, not a skill: it has no `SKILL.md`, and other skills call it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It is the **repo-facts module**: one deep module that asks git and the platform about one repo, the **session project**. `/start-session`, `/open-pr` and `/end-session` call it, `repos-registry status` takes its default-branch rule from it, and P1-h's `session-facts` builds on its summary. Spec: [P1-g Session project](../../workspace/archive/specs/p1-g-session-project/spec.md).

It needs POSIX `sh`, `git`, `awk` and `sed`, all of which come with Git for Windows, plus `gh` (github) or `az` (azure) for the PR lines.

## Usage

```text
sh skills/repo-facts/repo-facts.sh <path> [summary] [--no-fetch]
sh skills/repo-facts/repo-facts.sh <path> default-branch
sh skills/repo-facts/repo-facts.sh <path> prs
sh skills/repo-facts/repo-facts.sh <path> track [--small]
sh skills/repo-facts/repo-facts.sh <path> pr [--no-fetch]
sh skills/repo-facts/repo-facts.sh <path> pr-create --title <t> --body-file <f>
```

- `<path>`: any folder inside the repo; its top level is used. The command and options may come in any order after it.
- **`pr-create` is the only command that writes.** It opens a PR from the current branch into the default branch. Push the branch first. `summary` and `pr` fetch `origin` (only `--no-fetch` skips it); the other commands neither fetch nor write. `--small` belongs to `track` only.
- Exit codes: `0` done; `1` not a git repo, no default branch found, or `pr-create` failed (stderr says why); `2` usage error.

## Summary

About 10 `key: value` lines, in this order:

```text
project: my-app
path: C:/Users/<you>/source/repos/my-app
remote: https://github.com/<owner>/my-app.git
branch: feature/x
main_branch: main
behind: 0
ahead: 2
dirty: 1
newer_branches: origin/other
pr_state: open #12
prs: 1
pr: #12 Fix the thing (fix/thing)
```

| Line | Meaning |
|---|---|
| `remote` | `origin`'s URL, `-` if none |
| `fetch` | only when the fetch failed: `fetch: failed (<why>)`, after `remote` |
| `branch` | current branch, `(detached)` when HEAD is detached |
| `main_branch` | the default branch (below), `-` if none found |
| `behind`, `ahead` | commits against `origin/<main_branch>`; `?` when that ref doesn't exist |
| `dirty` | files `git status --porcelain` lists (`0` is clean) |
| `newer_branches` | remote branches whose last commit is newer than this branch's tip, newest first, without this branch's own `origin/` copy; `-` if none |
| `main_branch_note` | only when the settings file's `main_branch` disagrees with git; git wins, and `main_branch` is the value to use |
| `hooks` | only `hooks: off`, when the repo has a `.githooks/` folder and `core.hooksPath` is not `.githooks` (unset or another path); it does not travel with a clone. Left out otherwise. After `main_branch_note` |
| `pr_state` | the current branch's PR: `open #<n>`, else `merged #<n>`, else `none` (a closed or abandoned PR counts as none); `? (<why>)` when the platform can't answer (a malformed answer too: `? (pr_state_command printed: garbage)`) or HEAD is detached. Read through the platform module; `pr_state_command` overrides it, `pr_list_command` doesn't |
| `prs` | the number of open PRs, then one `pr:` line each; or `prs: ? (<why>)` |

`prs` prints the same `prs:` and `pr:` lines on their own.

## Default branch

The settings module's `guarded-branch` answer (`policy.sh`): `origin/HEAD`, else the `main_branch` setting (only when that branch exists), else `main`, else `master`; the same rule the git hooks use. When the setting names a branch other than the one found (`origin/HEAD` differs, or the setting's branch does not exist), git wins and the summary adds a `main_branch_note`. With none found, the command exits `1` and prints policy.sh's "no main branch found" line. This is the one home of the rule: `repos-registry status` calls `repo-facts default-branch`.

## Platform

Every setting is read through the shared settings module, [`../settings/README.md`](../settings/README.md), one `get` call per key (it looks at the Checks lines, then `docs/agents/workflow-settings.md`, then the defaults; `repo-facts` reads `main_branch` and, for `track`, `pr.track`, `code_pattern`, `pr.fast_code_max_lines`, `pr.test_paths` and `pr.track.notes_paths`). The module is a sibling folder: if it is missing, every command (`default-branch` included, since it asks `policy.sh`) stops with `settings module not found` and exit `1` (an installation fault, not a session problem). `platform`, `pr_list_command`, `pr_state_command` and `pr_command` are read by the platform module, [`../platform/README.md`](../platform/README.md), which `repo-facts` calls (not sources) for every PR operation; it is a sibling folder too, and `repo-facts` stops with `platform module not found` and exit `1` when it is missing. The failure lines below are the module's `? (<why>)` lines.

The `gh` and `az` commands each `platform:` runs are listed in the platform README; this skill names none.
Every platform command runs inside the project folder. **Azure is tested with a fake `az` only** (in the platform suite), and is unproven on a real Azure repo until a work project uses it.

**Overrides** (run by the platform module): `pr_list_command` replaces the adapter's `prs`; its output is formatted when it prints tab-separated `number title branch` rows, and passed on as `pr: <line>` otherwise. `pr_state_command` replaces `pr_state` (it prints `<open|merged|closed|none> #<n> <sha>`; the branch is in `$PR_BRANCH`). `pr_command` replaces `pr-create`: `<title>`, `<file>` and `<base>` (the default branch) are filled in as quoted shell variables, so a title with quotes or `$` is safe. Both run in the project folder. An override bypasses the adapter's sign-in check and the default-branch rule for the base unless it uses `<base>`; the seeded github `pr_command` uses it.

**Failures** in reads never stop a session: the CLI missing, not signed in or failing, no settings file, no `platform:` line, or an unknown platform each give `prs: ? (<why>)` and `pr_state: ? (<why>)` with exit `0`. In `pr-create` the same problems exit `1`.

## Track

`repo-facts <path> track [--small]` tells `/open-pr` how much PR it owes. It is read-only and never fetches: it compares the committed diff of the branch with `origin/<main_branch>` (the [default branch](#default-branch), three-dot, so only this branch's own changes) and prints exactly two lines:

```text
track: code-fast
why: code, 42 code lines < 300
```

`track` is one of `fast`, `notes`, `code-fast`, `detail`, `none` (no changes) or `?` (it cannot say; `why` names the problem and the exit code is still `0`). Rules, first match wins:

| # | Rule | Track | `why` |
|---|---|---|---|
| 1 | setting `pr.track` is `fast`, `notes`, `code-fast` or `detail` | that value | `forced by pr.track` |
| 1 | `pr.track` is anything else | `?` | `pr.track is '<value>' (want ...)` |
| - | no `origin/<main_branch>` | `?` | `no origin/<main>` |
| - | no changed files | `none` | `no changes against origin/<main>` |
| 2 | any changed file matches `code_pattern` (an ERE) and `--small` was given | `code-fast` | `code, --small` |
| 2 | ... else added plus removed lines over the changed files that match `code_pattern` only (docs and other files do not count; renames detected: a move inside `code_pattern` counts only its edited lines, one that crosses it counts its code side in full; past git's rename limit moves count in full) are under `pr.fast_code_max_lines` | `code-fast` | `code, 42 code lines < 300` |
| 2 | ... else | `detail` | `code, 340 code lines >= 300` |
| 3 | docs only, and a changed file starts with one of the space-separated prefixes in `pr.track.notes_paths` | `notes` | `docs only, <first file> is under <prefix>` |
| 4 | else | `fast` | `docs only, no notes path` |

Two kinds of change are left out of every count above, and out of the changed-file list that decides `code_pattern` and `notes_paths`: files the project's distribute manifest lists as owned (`docs/agents/.distribute-manifest`, rows `<file> owned <sha>`, read from the merge base with `origin/<main_branch>`, so a branch cannot exclude its own change by editing the manifest; no manifest means nothing is left out), and pure renames (100% similarity, both paths) whose two paths sit on the same side of `code_pattern`; a pure rename that crosses it counts in full. If nothing else changed the track is `fast` (`docs only, only owned files and pure renames changed`) with no `explainer` line, so a refit or archive pull request lands on a light track by itself. A rename with edits still counts as before. There is no refit track and no branch-name rule.

Binary files count 0 lines. With `code_pattern` unset every change counts as docs and `why` says so. A non-numeric `pr.fast_code_max_lines` gives `track: ?`. A forced `pr.track` is checked first, so it answers even when `origin/<main>` is missing. Settings read (through the [settings module](../settings/README.md)): `pr.track`, `code_pattern`, `pr.fast_code_max_lines`, `pr.track.notes_paths`. `/open-pr` calls this command and passes `--small` when the change is small. Exit codes as for the other read commands.

On the `detail` track (computed or forced) `track` prints a third line, `explainer: yes (<file> is code, not a test file)` or `explainer: no (<why>)`: `yes` when a changed file matches `code_pattern` and is not a test path, `no` for test-only or docs changes. A test path is a name glob from `pr.test_paths` matched on the file name, or a directory ending in `/` matched at any depth. `/open-pr` copies the line; `pr.explainer` decides what to do with it. No other track prints it.

## PR facts

`repo-facts <path> pr [--no-fetch]` gives `/open-pr` its facts in one call: six lines (seven on the `detail` track, which adds the `explainer:` line), read-only, fetching like `summary` (`--no-fetch` skips it; a failed fetch adds a `fetch: failed (<why>)` line first).

```text
branch: feature/x
dirty: 0
pushed: no (ahead 2)
track: code-fast
why: code, 42 code lines < 300
pr_state: open #12
```

| Line | Meaning |
|---|---|
| `branch` | as in the summary |
| `dirty` | as in the summary |
| `pushed` | `yes` when the branch has an upstream and is not ahead of it; else `no (no upstream)` or `no (ahead <n>)` |
| `track`, `why`, and `explainer` on `detail` | exactly what [`track`](#track) prints (same code) |
| `pr_state` | as in the summary, same adapter and failure lines |

Exit codes as for the other read commands (`1` when no default branch is found).

## How to tell it's working

- `sh skills/repo-facts/test.sh` builds throwaway repos in a temp folder, sets `<op>_command` lines in the fixture settings (no fake `gh` or `az`; the platform suite owns the adapter cases), and prints one `ok` or `FAIL` line per check (102 checks). It covers the summary lines, fetch and `--no-fetch`, the folder overrides run in, the overrides (with `<base>` and an unfilled template value), every failure line, the settings folder missing, `pr_state` (open, merged, none, closed counted as none, platform unavailable, detached HEAD, both adapters), and the default-branch rule (`origin/HEAD` set and missing, `main` before `master`, `master`, none, a `main_branch` mismatch), the `hooks: off` line (no `.githooks/`, unset, set to `.githooks`, set to another path), `pr` (six lines in order, the explainer line on detail, pushed none, yes and ahead, fetch and failed fetch, `--small` rejected, not a git repo, a closed-only PR counted as none), and `track` (each track, forced, invalid forced, `--small`, the 299 and 300 line edge, binary files, committed changes only, no changes, no `origin/<main>`, two output lines).
- Mutation check, done when built: flipping the `track` rules one at a time (`--small` inverted, `<` to `<=`, notes prefix match, `pr.track` ignored, `none` to `fast`, lines counting added only) each fails a check; swapping `main` and `master` in the rule, or listing every remote branch as newer, each fails a check; so do putting `merged` before `open` in `pr_state`, or counting a closed PR as merged.
- On a real repo: `sh skills/repo-facts/repo-facts.sh .` prints the summary in about 2 s.
