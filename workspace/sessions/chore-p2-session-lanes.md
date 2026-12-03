# Session note: chore/p2-session-lanes

## Scope and decisions
- P2 run in parallel lanes from home, slices built by Sonnet subagents in their own worktrees, PRs opened from the main session. Ruleset on `main` (id 28650562): PR required, admin bypass.
- P2-i grilled (two rounds, 15 questions): `workspace/specs/p2-i-idea-batch/spec.md`, 12 decisions, three tickets. Batch runs on the `light` tier (Haiku) with a tier trial; inbox clearing is a re-read-inside-the-loop `main-commit` mode, not a plain `replace` (decision 9).
- REFACTOR Lows done: #102 (repos-registry `--only`), #103 (settings), #104 (one session-project paragraph, lint-checked), all merged.
- Ratchet: parallel implementers never edit shared backlog files (`docs/REFACTOR.md`); the main session removes fixed entries after merge (adjacent deletions conflicted on #103 and #104; inbox idea captured).

## Status and next
- Lane worktrees removed. #102-#104 changed `skills/`: run `sh scripts/copy-skills` in home.
Next: copy-skills in home, then send Sonnet implementers on P2-i ticket 1 (home: `idea --list/--check/--clear`) and ticket 3 (`/start-session` `Ideas:` line) in parallel; ticket 2 after ticket 1. Then the `tools/test-lib.sh` Low, P2-d and P2-g grillings, then the P2 refresh.

## Files and tree
- `workspace/specs/p2-i-idea-batch/` (spec and tickets), `workspace/roadmap.md` (P2-i `in progress`), `CHANGELOG.md`.

## Checks run
Check: workspace/specs/p2-i-idea-batch/spec.md (Done when)

## Open questions
- Close P2 now, with P2-d, P2-g and P2-i moved into the refresh, or after they are built?
- Lint wants beta folders named `<skill>-beta`, while distribute installs `beta/skills/<x>` as `<x>-beta`: settle one rule before the first beta skill (#101 report).
