# Owner-approved runs of user-only skills

Type: grilling
Style: rounds
Status: resolved
Blocked by: -

## Question

User-only skills (`to-spec`, `to-tickets`, `save-session`, `wayfinder`; `disable-model-invocation`) cost tokens and context when the agent hits the refusal and hands back. Should the owner be able to approve a step so the agent runs it, and what check decides what an agent may run? At minimum, skills that hand off to them should say "ask the owner to type the command".

From `notes/ideas.md` (two ideas 2026-12-03, one from the retro).

## Notes

- 2026-12-04 (P3-a grilling): the owner leans towards simply making `/save-session` agent-callable ("I don't see why that would be an issue"). P3-e's `/end-session` saves first through the `session-facts save` step until this ticket decides.

## Answer

Grilled 2026-12-04 (one round, owner's answers). For now; the owner expects the toolbox to redo these skills its own way later, and this answer holds until then.

1. **The toolbox's session skills:** `save-session`, `start-session` and `map-repo` become agent-callable (the flag is dropped from their frontmatter). `end-session` stays user-only, because it folds the note, pushes and at a phase end deletes branches.
2. **Owner-approved runs of Pocock's user-only skills:** a setting `skills.agent_callable: to-spec, to-tickets` makes the installer (`distribute`, home's `copy-skills`) drop `disable-model-invocation` from the listed skills when it copies them. With it comes one rule: the agent runs them only when the owner asked for that step in the conversation. The setting says which skills the owner's yes can unlock. `wayfinder`, `implement` and the rest stay user-only.
3. **Handing back the rest:** a skill that leads into a skill that stays user-only says "ask the owner to type `/x`" instead of trying to call it.

Carried by a new roadmap slice P3-j (see the P3 table). P3-e's `/end-session` calls `/save-session` once 1 is live.
