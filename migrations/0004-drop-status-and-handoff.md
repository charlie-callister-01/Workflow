# 0004: drop STATUS and HANDOFF

## What and why

Session notes (`workspace/sessions/`) and the LOG replaced `STATUS.md` and `HANDOFF.md` (P3-f). The only content worth keeping is STATUS's "Next action". Prose that still points at the old files is dead, so the docs step removes it too.

## Steps

1. Find the files: the paths in the `status_file:` and `handoff_file:` settings, else `STATUS.md` and `HANDOFF.md` in the project root or in `docs/` (older installs put them in `docs/`). If neither exists, neither setting is present and the docs step below finds nothing, nothing to do.
2. Write a session note `workspace/sessions/<refit branch with / replaced by ->.md` in `save-session`'s shape (the five headings of the toolbox's `skills/session-facts/session-note.md`; create the folder; update the note when it exists). Its one `Next:` line is the next step from git (the branch's open work, or the next commit to make) or from the platform (an open PR or ticket), not STATUS's text: STATUS may be stale. Keep any STATUS detail still true under "Scope and decisions".
3. `git rm` STATUS and HANDOFF.
4. Delete the `status_file:` and `handoff_file:` lines from `docs/agents/workflow-settings.md`.
5. Docs: run `sh "$DOC_CHECK" names STATUS.md HANDOFF.md` from the project root (`$DOC_CHECK` is the path `refit.sh` gives every Check; outside refit use `skills/doc-check/doc-check.sh` in the toolbox). Each line it lists, in live docs (the LOG and `archive/` folders are skipped), points at a file that no longer exists: reword it to the session note and the LOG, or delete it. Re-run until it prints nothing.

Check: `test ! -e STATUS.md && test ! -e HANDOFF.md && test ! -e docs/STATUS.md && test ! -e docs/HANDOFF.md && ! tr -d '\r' < docs/agents/workflow-settings.md 2>/dev/null | grep -q '^- \(status_file\|handoff_file\):' && sh "$DOC_CHECK" names STATUS.md HANDOFF.md`

## Rollback

`git revert` this migration's commit (the doc rewording, the note and the removals are all in it). The Check is safe to re-run.
