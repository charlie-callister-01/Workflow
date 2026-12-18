# 0003: add the agents setting

## What and why

Skills and hooks now read `agents:` to know which agents the project expects (decision 06), so they install and check the right files. A project primed before v2 has no such line.

## Steps

1. Ask the owner which agents the project uses (a comma-separated list, for example `claude` or `claude, codex`). Default `claude`.
2. In `docs/agents/workflow-settings.md`, add one line `- agents: <list>` under the `## Who and how` heading, exactly where and as the template (`templates/docs/agents/workflow-settings.md`) has it: right after the `platform:` line (after `preset:` when there is no `platform:` line). Copy the template's `agents:` line as it stands (`- agents: claude`, spaces and comment included) and change only the value when the owner named other agents. If an `agents:` line is already there, change it instead: the file keeps exactly one.

Check: `[ ! -f docs/agents/workflow-settings.md ] || [ "$(grep -c '^- agents:' docs/agents/workflow-settings.md)" = 1 ]`

## Rollback

`git revert` this migration's commit.
