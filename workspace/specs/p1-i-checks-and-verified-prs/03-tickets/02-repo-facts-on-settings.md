# 02 repo-facts on the settings module

Status: ready-for-agent
Blocked by: 01
Spec: [P1-i Checks and verified PRs](../spec.md), `repo-facts` decision

## What

`repo-facts` drops its own settings parser and reads every setting it uses (`platform`, `main_branch`, `code_pattern`, `pr_command`, `pr_list_command`) through the settings module, found as a sibling script folder. Its output does not change. Its README's "the settings resolver replaces this in P1-i" sentence becomes a pointer to the settings module's README, which lists `repo-facts` as a caller.

## Acceptance criteria

- [ ] No settings parsing is left in `repo-facts`.
- [ ] Every existing `repo-facts` and `session-facts` fixture check passes unchanged.
- [ ] Both READMEs name the connection.

## Check

`sh skills/repo-facts/test.sh` and `sh skills/session-facts/test.sh` pass with no edits to their existing checks.
