# 0004: drop STATUS and HANDOFF

## What and why

Session notes (`workspace/sessions/`) and the LOG replaced `STATUS.md` and `HANDOFF.md` (P3-f). The only content worth keeping is STATUS's "Next action".

## Steps

1. Find the files: the paths in the `status_file:` and `handoff_file:` settings, else `STATUS.md` and `HANDOFF.md` in the project root. If neither exists and neither setting is present, nothing to do.
2. Copy the "Next action" section of STATUS into a session note `workspace/sessions/<refit branch with / replaced by ->.md` (create the folder; append when the note exists).
3. `git rm` STATUS and HANDOFF.
4. Delete the `status_file:` and `handoff_file:` lines from `docs/agents/workflow-settings.md`.

Check: `test ! -e STATUS.md && test ! -e HANDOFF.md && ! grep -qs '^- \(status_file\|handoff_file\):' docs/agents/workflow-settings.md`

## Rollback

`git revert` this migration's commit.
