# Session note: fix/p3-c-platform-depth

## Scope and decisions
- Integration branch for the P3-c platform-depth pass: workspace/specs/p3-c-platform-depth/spec.md, tickets in its 03-tickets/ (01-05). One commit per ticket, merged into this branch; one PR at the end (decision 16).
- Tickets written with /to-tickets and approved. 03 and 04 run in parallel after 02 (file split in each ticket); everything else in order.
- Spec Check 2 grep tightened to `\b(gh|az) (pr|auth|run|repos|account|pipelines)`, because the loose grep also matched "through".
- Ticket 01 implementer's own calls, for 02's review: adapters that exit 3 pass their `?` line through, and other failures become `? (<label> failed: …)`; `signed_in` adapters print yes/no; the check slot is a `cat` pass-through.
- Suites are slow (callers ~33 min serially), so tickets 02-05 run them in parallel as a stopgap; the ratchet idea is in the home inbox.

## Status and next
- 01 is merged into this branch; main has been merged in. 02-05 are not started.
Next: ticket 02 (answers) by a Sonnet implementer in its own worktree branched from this branch, merged back by fast-forward; then 03 and 04 in parallel; then 05; then code-review and /open-pr.

## Files and tree
- Worktree ../Workflow-depth holds this branch. Ticket worktrees are made per ticket and removed after merge.
- Other lanes: feature/p3-e-bookends-1 also touches USING.md and guides/systems-map.md (ticket 05 will touch them too; rebase at PR time).

## Checks run
Check: workspace/specs/p3-c-platform-depth/spec.md

## Open questions
- none
