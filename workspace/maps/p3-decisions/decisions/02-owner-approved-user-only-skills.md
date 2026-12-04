# Owner-approved runs of user-only skills

Type: grilling
Style: rounds
Status: open
Blocked by: -

## Question

User-only skills (`to-spec`, `to-tickets`, `save-session`, `wayfinder`; `disable-model-invocation`) cost tokens and context when the agent hits the refusal and hands back. Should the owner be able to approve a step so the agent runs it, and what check decides what an agent may run? At minimum, skills that hand off to them should say "ask the owner to type the command".

From `notes/ideas.md` (two ideas 2026-12-03, one from the retro).

## Notes

- 2026-12-04 (P3-a grilling): the owner leans towards simply making `/save-session` agent-callable ("I don't see why that would be an issue"). P3-e's `/end-session` saves first through the `session-facts save` step until this ticket decides.
