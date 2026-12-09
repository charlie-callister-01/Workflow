# sync-main

A shared script folder, not a skill: it has no `SKILL.md`, and other skills call it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It cleans up after a session branch's PR has merged. Spec: [P3-b Shipping 1](../../workspace/archive/specs/p3-b-shipping-1/spec.md), decisions 2-4 and 10.

Needs POSIX `sh`, `git`, `awk`, `sed` and the platform module `../platform/platform.sh` (which calls `gh` or `az`, so github and azure both work). It finds the main branch with `../settings/policy.sh guarded-branch`. A missing settings or platform module refuses (`refused: platform module not found: <path>`).

## Usage

```text
sh skills/sync-main/sync-main.sh <path> [--remove-worktree]
```

It acts on the branch checked out at `<path>`. To clean up a lane (a linked worktree), the caller passes that worktree's own path; a call from the main clone while it is on main refuses (`already on <main>`). Exit codes: `0` done; `1` refused or failed; `2` usage error.

The PR state comes from `sh ../platform/platform.sh <path> pr_state <branch>` ([P3-c Shipping 2](../../workspace/archive/specs/p3-c-shipping-2/spec.md), decision 10), so a `pr_state_command` override applies too. The module checks its answer, so a malformed one (an override printing `garbage`) arrives as a `? (<source> printed: ...)` line and refuses with that reason; sync-main only switches on the first word.

## Output lines

One line per action, in this order:

- `switched <main>` (main clone only, when it was not on main)
- `detached <name>` or `removed <name>` (linked worktree only)
- `pulled <main> <old>..<new>`, or `pulled <main> up to date`
- `deleted <branch>`
- `refused: <why>`: nothing was changed, exit 1
- `failed: <why>`: it stopped partway, exit 1; the lines printed before it say what was done

`fetch --prune origin` runs before the checks, so a refusal may still have updated remote-tracking refs. No `pruned` line is printed.

## What it does

1. Checks, changing nothing but remote-tracking refs. Any failure prints one `refused: <why>` line and exits 1:
   - no branch checked out, or already on the main branch;
   - no guarded branch found (P3-a decision 4);
   - the tree is dirty;
   - the PR is not merged: `pr_state` says `open` (`refused: PR #<n> is open`), or `none` or `closed` (`refused: no merged PR for <branch>`);
   - `pr_state` cannot answer fully: exit 3 gives `refused: <why>` (the module's reason, such as `gh not signed in`), and a merged PR with head commit `-` (unknown, from the platform or an override) gives `refused: merged PR #<n> has no head commit`;
   - the branch has commits not on `origin/<branch>` (when that remote branch still exists);
   - the local tip is not the merged PR's head commit or an ancestor of it (a reused branch name, or commits pushed after the merge; a head commit not available locally refuses too): `refused: <branch> has commits not in merged PR #<n>`;
   - local main has commits not on `origin/<main>`;
   - on the linked-worktree path, main is checked out in a different linked worktree (`refused: <main> is checked out in <worktree>`).
2. Acts. A failure from here on prints `failed: <why>` (exit 1) after the lines for what was already done:
   - in the main clone: `switched <main>`, then fast-forwards main to `origin/<main>`;
   - when `<path>` is a linked worktree holding the branch: main is fast-forwarded wherever it lives, then the worktree is detached at `origin/<main>` and kept (`detached <name>`), or with `--remove-worktree` removed (`removed <name>`);
   - `pulled <main> <old>..<new>` (or `pulled <main> up to date`);
   - `deleted <branch>`: `git branch -D`, safe only because the merged-PR check passed (a squash merge leaves the branch off main's history).

The remote branch is never deleted: the platform does that on merge (GitHub's "delete branch on merge"). A squash-merged branch needs no special case.

## Test

`sh skills/sync-main/test.sh`: fixture repos with a bare origin and `pr_state_command` lines in their settings (no fake `gh` or `az`; the platform suite owns those cases): merged, open, none, garbage and failing answers, missing-module refusals.
