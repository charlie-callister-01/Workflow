# Map: P3 decisions

Label: wayfinder:map
Started: 2026-12-04
Status: open

## Destination

Every decision the P2 refresh parked is settled and has a home in the roadmap: a slice, a row's notes, a line in a skill or `AGENTS.md`, or a reason it was dropped. The map closes when its frontier and fog are empty ([decision 0021](../../../docs/adr/0021-maps-close-into-a-destination.md)); it has no single destination file, since each answer lands where it applies.

## Notes

- This map is the backlog → map → ticket → roadmap pipeline ([decision 0026](../../../docs/adr/0026-decision-backlog-is-a-map.md)): `notes/ideas.md` holds raw ideas, a decision an idea needs becomes a ticket here, and a resolved ticket points to the roadmap row or file that carries it. Research and reviews for a ticket go under `workspace/research/` and are linked from the ticket.
- Tracker rules: `docs/agents/issue-tracker.md`, "Wayfinding operations".
- Pick tickets blocking a P3 slice first: 01 and 03 shape P3-h Lane rules, 08 shapes P3-i Batch helper.

## Decisions so far

- 05 End-session LOG lines in every repo: yes, for repos the session pushed to or opened a PR in; lines committed without a checkout; `main` versus branch left to the P3-a spec. Carried by P3-a and P3-e ([answer](decisions/05-log-lines-every-repo.md#answer)).

## Fog

- Whether the outdated-ideas check (P3-i) should also scan this map's open tickets.
