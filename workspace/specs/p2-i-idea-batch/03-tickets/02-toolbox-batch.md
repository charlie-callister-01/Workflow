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

## Contract with `idea --check` (from ticket 1)

The batch writes lines `idea --check` can verify; ticket 1 checks exactly these:

- A `## Log` line is `YYYY-MM-DD · <idea> · inbox -> <path>[#<heading>] · <why>[ · changed]`. `<idea>` is copied verbatim from the line the batch placed (a substring of it, not a paraphrase), so the check can find that line; a short idea that matches several lines is too short. `<path>` is relative to the root of the repo holding the ideas file (`notes/ideas.md#Dropped`, not `ideas.md#Dropped`).
- A placed line ends with its origin `(idea YYYY-MM-DD · <project>)`, merged ones `(idea D · p; idea D · p)`.
- A `## Dropped` line puts the reason after the origin: `- <idea> (idea D · p) · <reason>`.

## Check

`sh tools/lint-skills` and `sh skills/settings/test.sh` pass (the drift check sees the new key in `CUSTOMISING.md`). The spec's Done-when batch run is the real check, done by the main session with the owner after merge and `copy-skills`.
