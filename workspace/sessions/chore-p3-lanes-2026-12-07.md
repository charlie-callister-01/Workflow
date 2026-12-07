# Session note: chore/p3-lanes-2026-12-07

## Scope and decisions
- P3 lanes from home. Merged today: P3-a 01-04 (#122, #132), P3 decisions map (#123), beta naming (#124), P3-b spec, 01-03 (#126, #128-#130), P3-c spec, 01-03 (#127, #131, #134, #135), fixture-suite speed (#133: mutations opt-in, full suites in CI `fixture-tests` on Linux, ~2 min), home #21.
- Evidence rule now in AGENTS.md/DEVELOPING.md: run only affected suites plus callers locally; CI runs everything.
- P3-c spec notes 1-7 (session branch): ci_command may print raw platform words; STALE=pass, expired=fail, bad ship.* exits 2; ticket 04 notes; one architecture pass after 04.
- branch-commit `replace` replay overwrite: known limit; follow-up idea in home inbox with target `?` (route to Workflow).

## Status and next
- P3-c ticket 04 (`feature/p3-c-wiring`, worktree `Workflow-p3b2`): Sonnet implementer was running at save (open-pr CI loop and `CI:` line, ship.* defaults into settings with CUSTOMISING rows, ci-watch fallbacks dropped). Check the branch for its commit; if missing or partial, rerun the brief from the spec's ticket 04 row and notes 6.
- Then: two-axis review, `/open-pr` detail (CI `fixture-tests` is the full run).
- Then `/improve-codebase-architecture` over platform, ci-watch, sync-main, repo-facts (spec note 7), one `fix/` PR.
- Then P3-c real run (code PR shows `CI: pass...`, docs PR `CI: skipped`), roadmap rows P3-a, P3-b, P3-c done; session-branch PR (its merge gives P3-b's real-run check on the next `/start-session wf`).
- Parked: P3-e (unblocked), P3-j (usage), knowledge idea held.
Next: check `feature/p3-c-wiring` for ticket 04's commit; review it and `/open-pr` (detail).

## Files and tree
- Worktrees `Workflow-p3a`, `Workflow-p3b`, `Workflow-p3c` free (detached at main); `Workflow-p3b2` holds `feature/p3-c-wiring`.

## Checks run
Check: workspace/specs/p3-c-shipping-2/spec.md

## Open questions
- None open for the owner.
