# P3-b Shipping 1

Status: agreed 2026-12-07 (grilling, three rounds, 13 questions)
Roadmap: P3-b. From: [decision 15](../../archive/maps/toolbox-roadmap/decisions/15-after-implementation.md#answer) points 6, 8 and 10, [decision 39](../../archive/maps/toolbox-roadmap/decisions/39-session-bookends.md), [0024](../../../docs/adr/0024-one-sh-body-shared-script-folders.md). Depends on P3-a (`policy.sh guarded-branch`).

## Why

After the owner merges a PR, the agent switches the clone to `main`, pulls, deletes the merged branch (git can't see a squash merge, so the platform must say it merged) and frees any worktree that holds it, all by hand and only after the owner says "merged". A save made after the merge lands on a dead branch. `/open-pr` gathers its facts in several separate `repo-facts` calls.

## What it is

1. **`repo-facts <path> pr`** (the `pr-facts` view of decision 15): about 6 lines, `branch`, `dirty`, `pushed` (yes when the branch has an upstream and is not ahead of it), `track` and `why`, `pr_state`. Read-only, built from code `repo-facts` already has; `/open-pr` calls it once.
2. **`skills/sync-main/`** (new shared script folder, one `sh` body): after a merge, switches to `main`, pulls, deletes the merged local branch and prunes. It finds `main` with `policy.sh guarded-branch` and the PR state with `gh` directly (onto the shared platform module in P3-c). It prints one line per action: `switched <main>`, `pulled <main> <old>..<new>` or `pulled <main> up to date`, `deleted <branch>`, `detached <worktree>`, `removed <worktree>`; or one `refused: <why>` (nothing changed) or `failed: <why>` (stopped partway, after the lines above it). Updated 2026-12-07 after the build: no `pruned` line (`fetch --prune` runs before the checks), and the local tip must be in the merged PR's head commit.

## Decisions

1. **`pr-facts` is a `repo-facts` command**, not its own folder, because its lines are views over repo facts.
2. **`sync-main` is its own folder.** `repo-facts` stays read-only except `pr-create`.
3. **Safety:** a branch is deleted only when `pr_state` is `merged #<n>`. `sync-main` refuses, changing nothing, when the tree is dirty or the branch has commits that are not on its remote. No guarded branch found: refuse (P3-a decision 4).
4. **Worktrees:** when the merged branch is checked out in another worktree, that worktree is detached at `origin/<main>` and kept (lanes reuse it). `--remove-worktree` removes it instead (opt-in).
5. **`/start-session`** runs `sync-main` automatically when `pr_state` is merged and the tree is clean, and puts its action lines in the report. It also runs when the owner says "merged".
6. **`/save-session`** checks `pr_state` first. When the branch's PR has merged it runs `sync-main`, creates a new session branch from `main` (`chore/<topic>-<date>`), prints `branch: <new> (PR #<n> merged; saved on a new branch)` and saves there. The owner no longer has to say "merged" mid-session.
7. **`/open-pr`** on a branch whose PR has merged stops with `pr_state: merged #<n>: nothing to open`; it never runs `sync-main` (unmerged work may follow).
8. **`/end-session`** always runs the save step first, then folds, so the merged check lives only in save (P3-e, which reworks `/end-session`).
9. **`sh` only**: no `ps1` port, no `gh api` REST fallback until a cloud session needs one.
10. **Cheap on context:** `repo-facts pr` about 6 lines, `sync-main` one line per action.

## Tickets

| # | Ticket | Depends on |
|---|---|---|
| 01 | `repo-facts <path> pr`: the six lines, README row, `test.sh` cases (clean and dirty, pushed and ahead and no upstream, each `pr_state`) | - |
| 02 | `skills/sync-main/`: decisions 2-4 and 10, README, `test.sh` with fixture repos and a fake `gh` (squash-merged branch deleted, unpushed commits refused, dirty tree refused, open PR refused, worktree detached, `--remove-worktree`, no guarded branch refused) | - |
| 03 | Wiring: `/start-session` (decision 5), `/save-session` (decision 6), `/open-pr` calls `repo-facts pr` and stops on merged (decision 7); CHANGELOG, Shipping lines in `guides/systems-map.md` and `USING.md` | 01, 02 |

## Check

Check: `sh skills/repo-facts/test.sh`, `sh skills/sync-main/test.sh` and `sh tools/lint-skills` pass. Then the real run in Workflow, after a session branch's PR is merged:
1. `/start-session wf` reports `deleted <branch>` and the clone is on `main`.
2. `/save-session` on a branch whose PR has merged saves on a new branch from `main` and says so.

## Done when

- [ ] The Check above passes and its output is in the PR.
- [ ] No skill tells the agent to switch, pull or delete a merged branch by hand.
- [ ] Roadmap row P3-b marked done.

## Not doing

- `sync-main --sweep` (archive tags for unmerged branches): parked in `notes/ideas.md`.
- After-merge rebase of sibling PRs and `/open-pr` resolving CHANGELOG conflicts; `CHANGELOG.md merge=union` goes in P3-f instead.
- `ci-watch` and complete platform adapters (P3-c); Show / Ask (P3-d).
- `/end-session` changes (P3-e).
