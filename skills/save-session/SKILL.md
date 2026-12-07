---
name: save-session
description: "[wf] Save the session so the context can be cleared: write the session note and the LOG line, commit, push, and say \"safe to clear\"."
disable-model-invocation: true
tier: core
---

**Session project:** the repo named in the conversation (a name, or its `short` from an `## Other repos` table); else the current folder if it has `docs/agents/workflow-settings.md`; else ask. Never guess between two repos. Make the first line of your output `Session project: <name> (<path>)`. Every git command is `git -C <path>`. `session-facts` is a script folder next to this skill's folder (`sh <this skill's folder>/../session-facts/session-facts.sh`). Without it, write the note at `workspace/sessions/<branch with / replaced by ->.md` and the LOG line (`## YYYY-MM-DD: <words>` at the top of `docs/LOG.md`) by hand and commit and push with plain `git`. `<main>` is the `main_branch:` line of the facts output (git's answer), never the `main_branch` setting.

1. **Read.** `session-facts <path>`: take `branch`, `note`, `log` and `pr_state`.
   - **PR merged** (`pr_state: merged #<n>`; no need for `owner` to say so): run `sh <this skill's folder>/../sync-main/sync-main.sh <path>` and show its lines. A dirty tree makes it refuse (a save usually has uncommitted work): then `git -C <path> fetch` and `git -C <path> switch -c chore/<topic>-<date> origin/<main>` (the work comes along; the old branch stays for `sync-main` later). Another refusal or failure: report it and stop. After a clean sync, `git -C <path> switch -c chore/<topic>-<date>` from `<main>`. `<topic>` is two to four kebab-case words, `<date>` is `YYYY-MM-DD` (add `-2` if taken). Print `branch: <new> (PR #<n> merged; saved on a new branch)` and save there (`session-facts <path>` again for `note` and `log`).
   - **No session branch** (the branch is `<main>`, or HEAD is detached): first `git -C <path> switch -c chore/<slug>`, `<slug>` being two to four kebab-case words for this session's work (add `-2` if taken). Uncommitted work comes with it; nothing is committed to `<main>`. Say the branch name in the report. Local `<main>` commits that `origin/<main>` lacks move onto the new branch and are pushed with the save; say so.
2. **Note words.** Write `session-note.md` (in the `session-facts` folder) for this branch to a temp file: five headings, one `Next:` line, one `Check:` line (the check itself, or the path to the ticket or spec that holds it). If a note exists (`note:` is a path), start from it and update it. Point to facts git or the platform hold (branches, PRs, commits, `dirty`), never copy them. About 15 lines.
3. **LOG words.** One line of words only (the script adds `## <today>:`). A same-day save replaces that day's line, so the words cover the whole day's work on this branch, not just the change since the last save.
4. **Save.** `session-facts <path> save --note <temp file> --log "<words>"`.
5. **Report.** Show its `commit:` and `push:` lines. If `push: failed (...)`: say the commit is kept and not pushed. List anything still uncommitted (`git -C <path> status --short`).
6. Say "Safe to clear." Nothing else: no branch sweeps, no reminders.

## Verification

Run before reporting done; fix a failure.

| Check | Pass condition |
|---|---|
| First line | the first output line is `Session project: <name> (<path>)` |
| Branch | the branch is not `<main>` and HEAD is not detached (a `chore/<slug>` branch was made when it was) |
| Save output | the `commit:` and `push:` lines of `session-facts <path> save` were shown |
| LOG line | `docs/LOG.md` has a `## <today>:` line at the top |
| Clean tree | `git -C <path> status --short` was run and anything uncommitted was listed |
| Last words | the reply ends with "Safe to clear." |
