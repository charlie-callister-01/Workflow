# Session note: chore/p4-plan

## Scope and decisions
- P4 planning branch: P3 close review findings filed (`docs/REFACTOR.md`), P4-b Refit spec, ADR 0027, seven tickets; roadmap refit with P4-a Hardening before P4-b; P4-a spec and 13 `fix/` tickets (`workspace/specs/p4-a-hardening/`).
- Owner approved the Hardening grouping (2026-12-11): guard holes (7 findings), writes before a check (5), strict fakes plus the Azure auto-merge fix. Other Mediums go to a small-change lane, Azure findings to the parked live Azure run, Lows to the P4 refactor pass.
- Finding 4's refit half (add `private_terms_file`) is a checklist item on P4-b ticket 04.
- P3 Finish count is Workflow and home combined: 7 of 10 on 2026-12-11.

## Status and next
- PR open, Show, notes track, CI skipped (docs).
Next: owner merges the PR; then build P4-a: tickets 02, 04, 07, 09, 12 have no blockers (Sonnet implementer lanes, one `fix/` PR each).

## Files and tree
- `workspace/roadmap.md`, `workspace/specs/p4-a-hardening/`, `workspace/specs/p4-b-refit-migrations/`, `CHANGELOG.md`.

## Checks run
Check: roadmap P4 table has P4-a Hardening before P4-b Refit; every Hardening ticket has a `Check:` line; the private-terms pre-push hook passes. All three passed 2026-12-11.

## Open questions
- Ticket 10 (cross-repo LOG line): implementer picks one of the two fixes and says why, unless the owner chooses first.
