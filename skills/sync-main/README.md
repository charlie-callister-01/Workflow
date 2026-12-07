# sync-main

A shared script folder, not a skill: it has no `SKILL.md`, and other skills call it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It cleans up after a session branch's PR has merged. Spec: [P3-b Shipping 1](../../workspace/specs/p3-b-shipping-1/spec.md), decisions 2-4 and 10.

Needs POSIX `sh`, `git`, `awk` and `gh` (github only for now). It finds the main branch with `../settings/policy.sh guarded-branch`.

## Usage

```text
sh skills/sync-main/sync-main.sh <path> [--remove-worktree]
```

It acts on the branch checked out at `<path>`. Exit codes: `0` done; `1` refused; `2` usage error.

## What it does

1. Checks, changing nothing (it only runs `fetch --prune origin`). Any failure prints one `refused: <why>` line and exits 1:
   - no branch checked out, or already on the main branch;
   - no guarded branch found (P3-a decision 4);
   - the tree is dirty;
   - the PR is not merged: `gh pr list --head <branch> --state all` shows an open PR, or no merged one (none, or closed unmerged);
   - the branch has commits not on `origin/<branch>`; when that remote branch is gone (deleted on merge) the local tip must be the merged PR's head commit or an ancestor of it;
   - local main has commits not on `origin/<main>`.
2. Acts:
   - in the main clone: `switched <main>`, then fast-forwards main to `origin/<main>`;
   - when `<path>` is a linked worktree holding the branch: main is fast-forwarded wherever it lives, then the worktree is detached at `origin/<main>` and kept (`detached <name>`), or with `--remove-worktree` removed (`removed <name>`);
   - `pulled <main> <old>..<new>` (or `pulled <main> up to date`);
   - `deleted <branch>`: `git branch -D`, safe only because the merged-PR check passed (a squash merge leaves the branch off main's history);

The remote branch is never deleted: the platform does that on merge (GitHub's "delete branch on merge"). A squash-merged branch needs no special case.

## Test

`sh skills/sync-main/test.sh`: fixture repos with a bare origin and a fake `gh` first on the PATH.
