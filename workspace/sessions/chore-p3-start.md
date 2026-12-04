# Session note: chore/p3-start

## Scope and decisions
- Branch for starting P3 (#112, the P2 refresh, is merged; this branch was made from `main` after it).
- 2026-12-04: P2 closed; P3 sliced into P3-a to P3-i (`workspace/roadmap.md`); decisions map `workspace/maps/p3-decisions/` (eight tickets, ADR 0026); architecture and bounded phase reviews in `docs/REFACTOR.md` (no High).
- Architecture candidates: 1+2 → P3-a, 5 → P3-c, 3+4 → P4 Refit, 6 → REFACTOR Low.
- 2026-12-04 plan tidy (#113, merged): a research pass placed all 53 ideas against the plan; the 15 orphans parked in the roadmap as *candidate ideas, not decided*; two dropped; `[x]` means routed; P2-e row corrected; map slice letters fixed.
- Idea backlog review deferred: P3-i's outdated-ideas check will do it.

## Status and next
- No code built yet on this branch; the plan is tidy.
Next: grill map ticket 05 (it unblocks P3-e Bookends 1), then spec P3-a Refactor highs 2 (settings module for every reader, branch-policy module; fold in REFACTOR's pre-push merge and session-facts main-guard Lows).

## Files and tree
- To touch: `workspace/maps/p3-decisions/decisions/05-*.md`, `workspace/specs/p3-a-*/`.

## Checks run
Check: workspace/maps/p3-decisions/map.md (ticket 05 resolved) and workspace/roadmap.md (P3-a row `in progress` with a spec link)

## Open questions
- `map-repo` keep-test (P2-g spec decision 9): recommended keep in the P2 bundle record; owner to confirm.
- Candidate idea "repo-facts track misjudged a script branch" is a bug: take it as a `fix/` PR sooner, or wait for P3-d?
