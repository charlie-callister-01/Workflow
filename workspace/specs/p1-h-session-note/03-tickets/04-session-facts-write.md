# 04 session-facts write

Status: ready-for-agent
Blocked by: 03
Spec: [P1-h Session note](../spec.md), decisions 4 to 6

## What

`save` and `fold` in `skills/session-facts/session-facts.sh`, README section.

## Check

`test.sh` passes, mutation-checked: add a line; amend today's line; a line already on `main`; yesterday's line on the branch; after a rebase onto a `main` that gained another session's line; refuse on `main`; first push sets upstream; failed push; fold deletes the note.
