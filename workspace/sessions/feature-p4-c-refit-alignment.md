# Session note: feature/p4-c-refit-alignment

## Scope and decisions
- P4-c Refit alignment: spec `workspace/specs/p4-c-refit-alignment/spec.md`, tickets `03-tickets/01-08`, from `workspace/research/2026-12-21-fitness-app-refit-findings.md`.
- Grill Q1-Q27, plan review R1-R10 (grilled as Q28-Q40, Q38'): one refit flow; one-mode `/align-audit` against `refit.md`; kept choices are settings; `merge_one` in the distribute lib; `doc-check`; `[retired]` settings; no refit track (owned files and renames out of the code count).
- The second refit target is never named in this repo.

## Status and next
- Spec, tickets and roadmap row are in PR #196 (notes track, squash). Tickets not started.
- `chore/p4-b-after-merge-2026-12-18` (main clone) holds the CONTEXT.md P4-b update; ticket 08 closure was done in another session.
Next: owner merges #196; then tickets 01-04 in parallel (Sonnet implementers), then 05 and 06, then 07.

## Files and tree
- Worktree `../Workflow-wt/p4-c-refit-alignment`; the main clone is used by another session.

## Checks run
Check: workspace/specs/p4-c-refit-alignment/spec.md (## Check); per ticket, its Check line.

## Open questions
- Pre-push private-terms check is skipped from a worktree (relative `../home/` path); checked by hand here, 0 hits. Idea captured in home's inbox.
