# Session note: chore/p3-lanes-2026-12-07

## Scope and decisions
- P3 lanes from home. Done today: P3-a 01-03 (#122), P3 decisions map closed (#123), beta naming (#124), P3-b spec (#126), P3-c spec (#127), P3-b ticket 01 `repo-facts pr` (#128) and ticket 02 `sync-main` (#129).
- The P3-c spec was grilled in two rounds (`workspace/specs/p3-c-shipping-2/spec.md`). The ticket 01 grill (the platform module) is recorded under its "Ticket 01 notes". "Called, not sourced" is provisional: revisit it now that P3-b 01 and 02 have merged.
- sync-main deletes a branch only when its tip is inside the merged PR's head commit. That was a review fix. The P3-b spec's output-line list is updated to match.
- New home rule: an explainer comes before any grill round (home branch `chore/grill-explainer-rule`, pushed, no PR yet).

## Status and next
- P3-a ticket 04 `feature/p3-a-branch-commit` (worktree `Workflow-p3a`): origin is still at b677d9e. Check the worktree for the fix-up commit, then run `/open-pr` (detail).
- P3-b ticket 03 (wiring: /start-session, /save-session, /open-pr, systems-map, USING) is unblocked now that 01 and 02 have merged. P3-c building is unblocked once 03 is in, or now for ticket 01.
- Open owner calls, written in #128 and #129: `repo-facts pr` fetches by default; sync-main never deletes the remote branch.
Next: check `Workflow-p3a` for the branch-commit fix-up and run `/open-pr` on it; then start P3-b ticket 03 (Sonnet), with the P3-c ticket 01 Q1 revisit alongside it.

## Files and tree
- Worktrees `Workflow-p3b`, `Workflow-p3b2` and `Workflow-beta` hold merged branches. Clean them up with sync-main (pass each worktree's path) or by hand. `Workflow-p3c` holds `chore/p3-c-ticket-01-notes`, now folded into this branch, so it can be deleted.
- `skills/idea/README.md` still links ticket 08 at the old map path; fix it on `feature/p3-i-batch-helper`.

## Checks run
Check: workspace/specs/p3-b-shipping-1/spec.md

## Open questions
- Slow suites (distribute ~25 min, repo-facts ~15, branch-commit ~10, sync-main ~1): the idea is in the home inbox.
