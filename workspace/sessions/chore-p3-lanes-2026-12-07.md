# Session note: chore/p3-lanes-2026-12-07

## Scope and decisions
- P3 lanes from home: P3-a ticket 04 (`skills/branch-commit/`), map tickets 04/06/07 grilled and the P3 decisions map closed (#123), beta naming fix (#124), P3-b spec grilled and merged (#126, `workspace/specs/p3-b-shipping-1/spec.md`), P3-b ticket 01.
- Review cadence (map 04): one two-axis review per PR, `/code-review max` over the phase diff at phase close.
- P3-b: `/save-session` and `/start-session` run `sync-main` on a merged PR; this save was made by hand that way (#126 had merged).

## Status and next
- Ticket 04: built (b677d9e); review fix-ups (per-commit policy check, deleted-file rebuild, legacy `main-commit:` trailers, usage exit 2, smells) running or done on `feature/p3-a-branch-commit` in `Workflow-p3a`; then `/open-pr` (detail).
- P3-b ticket 01 `repo-facts <path> pr`: done on `feature/p3-b-repo-facts-pr` (1a8b5b5, `Workflow-p3b`); needs its two-axis review and PR.
- #124 open (merge commit).
Next: check `feature/p3-a-branch-commit` for the fix-up commit and run `/open-pr` on it; then start P3-b ticket 02 (`sync-main`, Sonnet) paired with the P3-c grill.

## Files and tree
- Worktrees: `Workflow-p3a` (ticket 04), `Workflow-p3b` (P3-b 01), `Workflow-beta` (#124, remove after merge).
- `skills/idea/README.md` still links ticket 08 at the old map path: fix on `feature/p3-i-batch-helper`.

## Checks run
Check: workspace/specs/p3-a-refactor-highs-2/spec.md

## Open questions
- Slow suites (distribute ~25 min, repo-facts ~15, branch-commit ~10): idea in home inbox.
