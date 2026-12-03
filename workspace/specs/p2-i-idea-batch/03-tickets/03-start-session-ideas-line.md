# 03 Start-session ideas line

Status: done (#105)
Blocked by: none
Spec: [P2-i Idea batch](../spec.md), decision 11
Repo: Workflow

## What

- `skills/start-session/SKILL.md`: when home's `scripts/idea` exists, run `sh scripts/idea --push`, then `--count`; print one `Ideas: <repo> N · <repo> N` line in the report; at 5 or more for the session project, offer `/idea`. No change to `session-facts`.
- The report's "under 10 lines" still holds.
- `CHANGELOG.md` line.

## Check

`sh tools/lint-skills` passes; a real `/start-session wf` after `copy-skills` prints the `Ideas:` line with the inbox's counts.
