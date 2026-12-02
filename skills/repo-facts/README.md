# repo-facts

A shared script folder, not a skill: it has no `SKILL.md`, and other skills call it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It is the **repo-facts module**: one deep module that asks git and the platform about one repo, the **session project**. `/start-session`, `/open-pr` and `/end-session` call it, `repos-registry status` takes its default-branch rule from it, and P1-h's `session-facts` builds on its summary. Spec: [P1-g Session project](../../workspace/specs/p1-g-session-project/spec.md).

It needs POSIX `sh`, `git`, `awk` and `sed`, all of which come with Git for Windows, plus `gh` (github) or `az` (azure) for the PR lines.

## Usage

```text
sh skills/repo-facts/repo-facts.sh <path> [summary] [--no-fetch]
sh skills/repo-facts/repo-facts.sh <path> default-branch
sh skills/repo-facts/repo-facts.sh <path> prs
sh skills/repo-facts/repo-facts.sh <path> pr-create --title <t> --body-file <f>
```

- `<path>`: any folder inside the repo; its top level is used. The command and options may come in any order after it.
- **`pr-create` is the only command that writes.** It opens a PR from the current branch into the default branch. Push the branch first. `summary` fetches `origin` (only `--no-fetch` skips it); the other commands neither fetch nor write.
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
| `note` | only when the settings file's `main_branch` disagrees with git: git wins |
| `pr_state` | the current branch's PR: `open #<n>`, else `merged #<n>`, else `none` (a closed or abandoned PR counts as none); `? (<why>)` when the platform can't answer or HEAD is detached. Always the adapter: `pr_list_command` doesn't change it |
| `prs` | the number of open PRs, then one `pr:` line each; or `prs: ? (<why>)` |

`prs` prints the same `prs:` and `pr:` lines on their own.

## Default branch

`origin/HEAD`, else `main`, else `master` (remote-tracking or local). The settings file's `main_branch` never chooses it. This is the one home of the rule: `repos-registry status` calls `repo-facts default-branch`.

## Platform

Every setting is read through the shared settings module, [`../settings/README.md`](../settings/README.md), one `get` call per key (it looks at the Checks lines, then `docs/agents/workflow-settings.md`, then the defaults; `repo-facts` reads `platform`, `main_branch`, `pr_list_command` and `pr_command`). The module is a sibling folder: if it is missing, every command except `default-branch` stops with `settings module not found` and exit `1` (an installation fault, not a session problem). `repo-facts` only tests whether the settings file exists, for the wording of the failure lines below.

| `platform:` | `prs` runs | `pr_state` runs | `pr-create` runs |
|---|---|---|---|
| `github` | `gh pr list --state open --json number,title,headRefName --jq ...` | `gh pr list --head <branch> --state all --json number,state --jq ...` | `gh pr create --base <default> --head <branch> --title <t> --body-file <f>` |
| `azure` | `az repos pr list --status active --query ... --output tsv` | `az repos pr list --source-branch <branch> --status all --query ... --output tsv` | `az repos pr create --source-branch <branch> --target-branch <default> --title <t> --description <file contents>` |

Every platform command runs inside the project folder (`gh` has no `-C`; `az` detects the organisation and project from the remote). **Azure is tested with a fake `az` only**, and is unproven on a real Azure repo until a work project uses it.

**Overrides**: `pr_list_command` replaces the adapter's `prs`; its output is formatted when it prints tab-separated `number title branch` rows, and passed on as `pr: <line>` otherwise. `pr_command` replaces `pr-create`: `<title>`, `<file>` and `<base>` (the default branch) are filled in as quoted shell variables, so a title with quotes or `$` is safe. Both run in the project folder. An override bypasses the adapter's sign-in check and the default-branch rule for the base unless it uses `<base>`; the seeded github `pr_command` uses it.

**Failures** in reads never stop a session: the CLI missing, not signed in or failing, no settings file, no `platform:` line, or an unknown platform each give `prs: ? (<why>)` and `pr_state: ? (<why>)` with exit `0`. In `pr-create` the same problems exit `1`.

## How to tell it's working

- `sh skills/repo-facts/test.sh` builds throwaway repos in a temp folder, puts a fake `gh` and `az` first on the `PATH` (the real ones are left off it), and prints one `ok` or `FAIL` line per check (55 checks, about 25 s on Windows). It covers the summary lines, fetch and `--no-fetch`, the commands each adapter builds and the folder they run in, both overrides (with `<base>` and an unfilled template value), every failure line, the settings folder missing, `pr_state` (open, merged, none, closed counted as none, platform unavailable, detached HEAD, both adapters), and the default-branch rule (`origin/HEAD` set and missing, `main` before `master`, `master`, none, a `main_branch` mismatch).
- Mutation check, done when built: swapping `main` and `master` in the rule, or listing every remote branch as newer, each fails a check; so do putting `merged` before `open` in `pr_state`, or counting a closed PR as merged.
- On a real repo: `sh skills/repo-facts/repo-facts.sh .` prints the summary in about 2 s.
