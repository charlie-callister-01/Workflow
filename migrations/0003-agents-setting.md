# 0003: add the agents setting

## What and why

Skills and hooks now read `agents:` to know which agents the project expects (decision 06), so they install and check the right files. A project primed before v2 has no such line.

## Steps

1. Ask the owner which agents the project uses (a comma-separated list, for example `claude` or `claude, codex`). Default `claude`.
2. In `docs/agents/workflow-settings.md`, add `- agents: <list>` as a line under the `## Who and how` heading (after the `preset:` line when there is one).

Check: `[ ! -f docs/agents/workflow-settings.md ] || grep -q '^- agents:' docs/agents/workflow-settings.md`

## Rollback

`git revert` this migration's commit.
