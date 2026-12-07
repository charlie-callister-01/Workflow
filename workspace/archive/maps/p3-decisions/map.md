# Map: P3 decisions

Label: wayfinder:map
Started: 2026-12-04
Status: closed (2026-12-07)

## Destination

Every decision the P2 refresh parked is settled and has a home in the roadmap: a slice, a row's notes, a line in a skill or `AGENTS.md`, or a reason it was dropped. The map closes when its frontier and fog are empty ([decision 0021](../../../../docs/adr/0021-maps-close-into-a-destination.md)); it has no single destination file, since each answer lands where it applies.

## Notes

- This map is the backlog → map → ticket → roadmap pipeline ([decision 0026](../../../../docs/adr/0026-decision-backlog-is-a-map.md)): `notes/ideas.md` holds raw ideas, a decision an idea needs becomes a ticket here, and a resolved ticket points to the roadmap row or file that carries it. Research and reviews for a ticket go under `workspace/research/` and are linked from the ticket.
- Tracker rules: `docs/agents/issue-tracker.md`, "Wayfinding operations".
- Every ticket is resolved.

## Decisions so far

- 05 End-session LOG lines in every repo: yes, for repos the session pushed to or opened a PR in; lines committed without a checkout; `main` versus branch left to the P3-a spec. Carried by P3-a and P3-e ([answer](decisions/05-log-lines-every-repo.md#answer)).
- 01 Where the `Check:` line rule lives: a Working-rules line in the `AGENTS.md` template and this repo's, plus the P3-h brief template's stop-and-ask; no wrapper, no hook. Carried by P3-h ([answer](decisions/01-check-line-rule.md#answer)).
- 08 Batch placing helper: `skills/idea/place.sh` applies the approved table as TSV; the outdated-ideas check is a model step in the same batch that also flags (never closes) open decision tickets. Carried by P3-i ([answer](decisions/08-batch-placing-helper.md#answer)). Clears the fog line.
- 02 Owner-approved runs of user-only skills: `save-session`, `start-session`, `map-repo` agent-callable; `skills.agent_callable` lets the installer unlock `to-spec` and `to-tickets`, run only on the owner's ask; the rest hand back with "type `/x`". Carried by P3-j ([answer](decisions/02-owner-approved-user-only-skills.md#answer)).
- 03 Subagent writes the tickets: yes, a fresh Sonnet subagent runs `to-tickets` from the spec alone and returns a `# · title · depends on · Check:` table and a decision-to-ticket coverage list, which the main chat checks before the owner approves. Carried by P3-h ([answer](decisions/03-subagent-writes-tickets.md#answer)).
- 06 Beta skill folder naming: the folder keeps the plain name (`beta/skills/<x>/`), `distribute` adds `-beta` on install, `lint-skills` changes to match. Carried by a `fix/beta-skill-naming` PR ([answer](decisions/06-beta-folder-naming.md#answer)).
- 07 `/pr-explainer` on `detail` PRs: a `pr.explainer: ask | always | off` setting, default `ask`; `/open-pr` prints a one-line recommendation and runs it on the owner's yes. Carried by P3-d ([answer](decisions/07-pr-explainer-on-detail.md#answer)).
- 04 Review cadence: once per PR (two read-only reviewers on `detail` and code PRs, `small-change: self` kept), plus one `/code-review max` over the phase diff at phase close, findings becoming next-phase `fix/` tickets. Carried by P3-h ([answer](decisions/04-review-cadence.md#answer)).
- Closed 2026-12-07: frontier and fog empty; every answer has its home above.

## Fog

(none: the outdated-ideas question was settled by ticket 08)
