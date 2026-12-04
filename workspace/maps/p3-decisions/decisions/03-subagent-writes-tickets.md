# Subagent writes the tickets

Type: grilling
Style: nail
Status: resolved
Blocked by: 02

## Question

Once a spec's decisions are settled, should a subagent write the tickets to save main-session context? Which model tier, and how is its output checked? Depends on 02 if `to-tickets` stays user-only.

From `notes/ideas.md` (idea 2026-12-03).

## Answer

Grilled 2026-12-04 (one round, owner's answers), after ticket 02.

1. **Yes, a subagent writes the tickets.** Once a spec is agreed and the owner says "yes, tickets", a fresh subagent runs `to-tickets` with only the spec as context. The main chat sees only the list it returns. This depends on P3-j unlocking `to-tickets` for the agent on the owner's ask.
2. **Tier:** Sonnet. Slicing takes judgement about order and size, so it is too much for the light tier, but it is not design work.
3. **How its output is checked:** the subagent returns one table, `# · title · depends on · Check:`, plus a coverage list from each spec decision to its tickets. The main chat refuses the table if a ticket has no `Check:` line (ticket 01) or a decision has no ticket. Then the owner approves the table.
4. **Where it lands:** a ticket-writer brief in P3-h's brief template, beside the implementer and reviewer briefs.

Carried by roadmap row P3-h.
