# Session note: chore/p2-session-lanes

## Scope and decisions
- P2 run in parallel lanes from home (Sonnet implementers in worktrees, two read-only reviewers per `detail` PR, Sonnet fix-ups, PRs from the main session). All ten P2 slices now live; specs `workspace/specs/p2-d-hooks/`, `p2-g-repo-map/`, `p2-i-idea-batch/`.
- 2026-12-04: home's `claude-idea` hook let bare `/idea` through to the batch (home #17); P2-d ticket 3 reviewed and merged (home #18); P2-d and P2-i closed out (bundle lines, roadmap `live`).
- First idea batch: whole inbox routed (40 lines; home #20, the private app #70), inbox empty. Five decision rows parked in `notes/ideas.md` Direction for the refresh; owner's new idea: a backlog → map → ticket → roadmap pipeline holding progress, research and reviews, with an outdated-ideas check. Tier trial batch 1: 7 of 40 rows changed, Haiku stays.

## Status and next
- Session PR #111 (notes track, squash) awaiting merge; merge it today (two-day rule).
Next: merge #111, then the P2 refresh in a fresh session: close P2 from the bundle records, re-cut later phases, decide the pipeline idea and turn the five parked decision rows into tickets.

## Files and tree
- Everything committed. Ticket 3's corrected worktree note is in `workspace/specs/p2-d-hooks/03-tickets/03-home-onto-template.md`.

## Checks run
Check: workspace/roadmap.md (every P2 row `live`) and notes/trials/p2-module-kit-and-evidence.md (one line per P2 slice)

## Open questions
- Beta folder naming: lint wants `<skill>-beta`, distribute installs `beta/skills/<x>` as `<x>-beta`; settle before the first beta skill.
- `/pr-explainer` on `detail` PRs: skipped on #106, #108, #109 and home #18; keep skipping for script and test changes, or always run it?
- Batch apply needed a hand-written plan file and inserter; fold a placing helper into the `idea` skill?
