# Session note: chore/p3-lanes-2026-12-07

## Scope and decisions
- P3 lanes from home. Merged today: P3-a 01-03 (#122), P3 decisions map (#123), beta naming (#124), P3-b spec (#126), P3-c spec (#127), P3-b 01 `repo-facts pr` (#128), 02 `sync-main` (#129).
- P3-c spec: ticket 01 note 1 "called, not sourced" confirmed; note 2 allows a bare `none`; new "Tickets 02 and 03 notes" (wait loop in `ci-watch`, 15 s; `ci_checks` rows `<pass|fail|pending> name link`; `sync-main` refuses when `pr_state` can't answer or the sha is `-`).
- branch-commit: a queued `replace` replayed onto a moved origin overwrites origin's change to that file. Owner chose known limit (README line, uncommitted in `Workflow-p3a`) plus a follow-up idea (in home inbox with target `?`: route it to Workflow).
- Ideas batch: 3 Workflow ideas routed to `notes/ideas.md` (0 rows changed); the knowledge idea is held (knowledge has no `ideas_file`).
- Cleaned up worktrees `Workflow-beta`, `-p3c`, `-p3i` and their local branches.

## Status and next
- Merged: Workflow #130 P3-b 03 wiring, home #21 grill explainer rule. Home skills refreshed (copy-skills); sync-main run by hand on home and `Workflow-p3b` (worked; the spec real run still waits for this branch's PR to merge).
- P3-a 04 `feature/p3-a-branch-commit` (worktree `Workflow-p3a`): rebased, explainer 18ae0dc (https://claude.ai/artifact/VWvC3CSFM37mLgHbGA6qdT). Test run in flight, output in the scratchpad file `p3a-checks.txt` (if it is gone, rerun `sh skills/branch-commit/test.sh`, ~40 min). Then commit the README known-limit line, `/open-pr` detail (review already done: 64f4f9d fix-ups).
- Merged: P3-c 01 platform #131. Open: P3-a 04 branch-commit #132 (rebased after #131, AGENTS.md list merged; suite not rerun, docs-only conflict). Worktrees `Workflow-p3b` and `Workflow-p3b2` are free (detached at main).
- AGENTS.md fixture-test list: whichever of branch-commit and platform merges second needs a rebase (one-line conflict).
- After merges: P3-b real run (`/start-session wf` reports `deleted <branch>`; `/save-session` on a merged branch saves on a new branch), roadmap rows P3-a/P3-b done; P3-c 02 and 03 implementers in parallel, then 04.
- P3-j on hold (usage low).
Next: first a small `fix/` PR for fixture-suite speed (from `notes/ideas.md` "Quick mode for slow fixture suites"; owner approved 2026-12-07): mutations behind a `--mutations` flag, evidence runs only the affected suites plus callers, no rerun after a docs-only rebase, full suites in CI on Linux. Then merge #132 (owner) and start P3-c 02 and 03 implementers in parallel.

## Files and tree
- Worktrees: `Workflow-p3a` (branch-commit), `Workflow-p3b` (free, detached at main), `Workflow-p3b2` (platform).

## Checks run
Check: workspace/specs/p3-c-shipping-2/spec.md

## Open questions
- P3-e can start once branch-commit merges; P3-j when usage allows.
