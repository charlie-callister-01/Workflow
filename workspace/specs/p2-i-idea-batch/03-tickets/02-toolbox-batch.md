# 02 Toolbox batch

Status: not started
Blocked by: ticket 01
Spec: [P2-i Idea batch](../spec.md), decisions 2 to 8 and 12
Repo: Workflow

## What

- `skills/idea/SKILL.md`: the no-text branch runs the batch: decision 3's load list and `light` tier, decision 4's table and answers, decision 5's places, decision 6's log, decision 8's commits, then `idea --check`, then `idea --clear`. With text: unchanged.
- `ideas_file` in `skills/settings/defaults.md` (default `workspace/ideas.md`) and its row in `CUSTOMISING.md`; this repo's `docs/agents/workflow-settings.md` sets `notes/ideas.md`; the setup template gets the line.
- `notes/ideas.md`: header line per decision 7; `## Log` and `## Dropped` added.
- `CHANGELOG.md` line.

## Check

`sh tools/lint-skills` and `sh skills/settings/test.sh` pass (the drift check sees the new key in `CUSTOMISING.md`). The spec's Done-when batch run is the real check, done by the main session with the owner after merge and `copy-skills`.
