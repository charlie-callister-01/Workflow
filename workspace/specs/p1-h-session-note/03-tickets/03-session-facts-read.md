# 03 session-facts read

Status: ready-for-agent
Blocked by: -
Spec: [P1-h Session note](../spec.md), decisions 1 to 3, 14

## What

New shared script folder `skills/session-facts/` (decision 0024; `README.md`, `session-facts.sh`, `session-note.md`, `test.sh`): the read call and `--end`, passing through `repo-facts` summary lines (one call; find `repo-facts.sh` beside this folder, `../repo-facts/`).

## Check

`test.sh` passes, mutation-checked: temp repos with a bare remote; no note; a note with `Next:` and `Check:`; a missed save; a save-only commit that must not flag; LOG line on the branch versus on `main`; an active map; `--end` commits.
