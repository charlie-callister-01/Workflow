# Where the Check: line rule lives

Type: grilling
Style: nail
Status: resolved
Blocked by: -

## Question

Specs and tickets carry a `Check:` line at define (decision 31 point 1), but nothing tells `to-spec` or `to-tickets` (Pocock's skills) to write one; only `/open-pr` asks at the end. Where does the rule live: a change-flows or `AGENTS.md` line, a toolbox wrapper's self-check, or the P3-h brief template?

From `notes/ideas.md` (idea 2026-12-03), raised in the P2-f grilling.

## Answer

Grilled 2026-12-04 (one round, owner's answers). The rule lives in two places, each caught by a different party; no wrapper around Pocock's skills, no new hook:

1. **At define:** one Working-rules line in the `AGENTS.md` template and in this repo's `AGENTS.md`: a spec or ticket isn't finished until it has a `Check:` line (`verify.check_line`). Every session reads it, including ones running `to-spec` and `to-tickets`, which the toolbox can't edit.
2. **Before building:** the P3-h brief template says an implementer handed a ticket with no `Check:` line stops and asks, and doesn't build.

`/open-pr` stays the last catch. Carried by roadmap row P3-h.
