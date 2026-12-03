# 02 Hooks-off line

Status: in progress
Blocked by: `chore/test-lib` merged
Spec: [P2-d Hooks](../spec.md), decision 7
Repo: Workflow

## What

- `skills/repo-facts`: print `hooks: off` when the repo has `.githooks/` and `core.hooksPath` isn't `.githooks`; nothing otherwise. `session-facts` carries the line through.
- `skills/start-session/SKILL.md`: the Facts step reports `hooks: off` and offers `git -C <path> config core.hooksPath .githooks`. The report stays under 10 lines.
- READMEs of the two script folders, if they list output lines. `CHANGELOG.md` line.

## Check

`sh skills/repo-facts/test.sh` and `sh skills/session-facts/test.sh` pass with new cases (no `.githooks/`: no line; `.githooks/` and unset: `hooks: off`; set: no line), mutation-checked; `sh tools/lint-skills` passes.
