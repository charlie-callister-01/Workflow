# Session note: chore/p3-start

## Scope and decisions
- Branch for starting P3 (#112, the P2 refresh, is merged; this branch was made from `main` after it).
- 2026-12-04: P2 closed; P3 sliced into P3-a to P3-i (`workspace/roadmap.md`); decisions map `workspace/maps/p3-decisions/` (eight tickets, ADR 0026); architecture review and bounded phase review filed in `docs/REFACTOR.md` (no High).
- Architecture candidates: 1+2 → P3-a, 5 → P3-c, 3+4 → P4 Refit, 6 → REFACTOR Low.

## Status and next
- Nothing built on this branch yet.
Next: spec P3-a Refactor highs 2 (settings module for every reader, branch-policy module; fold in REFACTOR's pre-push merge and session-facts main-guard Lows), and grill map ticket 05 (P3-e waits on it).

## Files and tree
- To touch: `workspace/specs/p3-a-*/`, `workspace/maps/p3-decisions/decisions/05-*.md`.

## Checks run
Check: workspace/roadmap.md (P3-a row `in progress` with a spec link) and workspace/maps/p3-decisions/map.md (ticket 05 resolved)

## Open questions
- `map-repo` keep-test (P2-g spec decision 9): recommended keep in the P2 bundle record; owner to confirm.
