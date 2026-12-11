# Session note: chore/p4-plan

## Scope and decisions
- P4 planning branch: P4-b Refit and migrations spec (`workspace/specs/p4-b-refit-migrations/spec.md`, 7 tickets in `03-tickets/`), ADR 0027, roadmap note that the P3 close review is done (#174).
- Grill 2026-12-10, 8 answers: preset-to-seed waits for Seeds; refit mechanics in an sh folder `skills/refit/`; Fitness-App is the refit target; agent follows migration prose, script runs `Check:`; `workflow_version` is the version until Seeds; no start-session toolbox line; project target never overwrites; spec then tickets.
- Owner agreed a roadmap refit: new P4-a Hardening first (guard holes #1-7, writes-before-check #12 #13 #14 #37 #38, fakes reject unknown flags; about 13 tickets, code-read-only findings as "reproduce first"), Refit becomes P4-b; a small-change lane for the other Medium findings (#21 #31-33 #35 #36 #43); the 5 Azure findings (#18 #20 #23 #25 #30) attach to the parked live Azure run (home spec 04 ticket 02); Lows stay in `docs/REFACTOR.md` for the P4 refactor pass. Finding numbers are the session's grouped list; `docs/REFACTOR.md` "P3 phase close review" holds them all.

## Status and next
- Pushed, no PR yet. #172, #173, #174 merged.
Next: roadmap refit on this branch (rows above, P3 Finish count rule "Workflow and home combined, 7 of 10", map 04 lesson: split the phase-close review by area across sessions), then a Sonnet ticket-writer for the P4-a Hardening tickets (owner approves the table), then `/open-pr`.

## Files and tree
- To touch: `workspace/roadmap.md` (P3 Left at close, P4 table), `workspace/specs/p4-a-hardening/`.

## Checks run
Check: roadmap P4 table has P4-a Hardening before P4-b Refit; every Hardening ticket has a `Check:` line; the private-terms pre-push hook passes (no private project names in toolbox files).

## Open questions
- none
