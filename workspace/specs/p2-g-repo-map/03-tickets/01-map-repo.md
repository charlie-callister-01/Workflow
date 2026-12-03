# 01 map-repo

Status: in progress
Blocked by: `chore/test-lib` merged
Spec: [P2-g Repo map](../spec.md), decisions 1 to 8 and 10
Repo: Workflow

## What

- `skills/map-repo/SKILL.md` (optional tier; runs the script, fills each `?` in "What it holds", shows the drift list; ends with a `## Verification` audit table), `skills/map-repo/map-repo.sh`, `skills/map-repo/layout.tsv`, `skills/map-repo/test.sh`.
- `USING.md` row for Repo map updated; `CHANGELOG.md` line.

## Check

`sh skills/map-repo/test.sh` passes every case in decision 10, mutation-checked (carry-forward ignored, archive not collapsed, naming rule removed: each caught); `sh tools/lint-skills` passes.
