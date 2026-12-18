# Session note: chore/p4-b-tickets

## Scope and decisions
- P4-b Refit and migrations: spec `workspace/specs/p4-b-refit-migrations/spec.md`, revised 2026-12-18 after a thermo-nuclear-style plan review (decision 7 changed, 9-13 added): one `templates/files.txt` list, owned vs seeded files, template merges in `distribute --target project --base`, migrations pending when `Check:` fails, `project.sh` + `lib.sh` beside `distribute.sh`, migrations (f) `.scratch/` -> `workspace/` and (g) `merge=union` added, (c) `agents:` line defined.
- Gaps filled by the agent, owner to confirm on reading: (c) asks agents, default `claude`; owned-file manifest at `docs/agents/.distribute-manifest`; `Export-StandaloneHtml.ps1` owned and unconditional; refit work folder `workspace/refit/`.

## Status and next
- Spec revised, committed and pushed; `03-tickets/` still empty. Proposed 9-ticket breakdown awaiting the owner's OK: 01 prefactor lib.sh (-); 02 files.txt + project install + launcher + setup-workflow + STATUS/HANDOFF templates gone (01); 03 migrations format + skills/refit (-); 04 --base three-way merge (02); 05 v2 migrations a,b,c,e,f,g (03); 06 /refit-workflow update path + authoring rule (04, 05); 07 STATUS/HANDOFF prose clean-up (05); 08 Fitness-App real run (06, 07); 09 fix/ first push on a brand-new repo (-).
Next: owner answers the two questions (split 01 out of project install? 07 blocked only by 05?), then write the ticket files with /to-tickets, update the spec's ticket table to match, and open the PR.

## Files and tree
- `workspace/specs/p4-b-refit-migrations/spec.md`, `workspace/roadmap.md` (P4-b row); next: `workspace/specs/p4-b-refit-migrations/03-tickets/NN-*.md`, P4-a format (Status, Check, Blocked by lines).

## Checks run
Check: workspace/specs/p4-b-refit-migrations/spec.md (## Check); each ticket carries its own `Check:` line.

## Open questions
- Split ticket 01 (lib.sh prefactor) from project install, making 9 tickets?
- Ticket 07 (prose clean-up) blocked by 05 only, parallel with 06?
