# Session note: chore/p4-c-08-real-run

## Scope and decisions
- P4-c ticket 08, the real run: `workspace/specs/p4-c-refit-alignment/03-tickets/08-real-run-second-project.md`.
- Tickets 01-07 merged (07 in #203); global skills and home's copies refreshed from a1f7297.
- The second primed personal project is named in home only (preset full, primed at 00aefa0, far behind): stage by path, leave its uncommitted local database file out of every commit.
- Fitness-App's `/align-audit` runs first; its false alarms go into the checklist before the real run.
- One closing notes-track PR here: checklist findings, roadmap P4-c done, ticket 08 resolved. ADR 0028 already covers decisions 3, 5, 10 and 11: no new ADR unless the run overturns one.
- Run the real work in a fresh session from home.

## Status and next
- Not started. Open follow-ups from 07's fixture walk (in #203's notes): `distribute` rewrote 148 lines of `tools/Export-StandaloneHtml.ps1` (line endings?); the installer prints `workflow_version` but does not write it.
Next: check whether `distribute` keeps each file's line endings, then `/align-audit` on Fitness-App, then `/refit-workflow` on the second project from home.

## Files and tree
- To touch at the end: `skills/align-audit/` checklist, `workspace/roadmap.md` P4-c row, ticket 08.

## Checks run
Check: workspace/specs/p4-c-refit-alignment/03-tickets/08-real-run-second-project.md

## Open questions
- none
