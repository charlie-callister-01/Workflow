---
name: end-session
description: "[wf] Close a work session: when the branch's PR is open or merged, fold the session note into one LOG line and delete it; otherwise save the session and say the work continues."
disable-model-invocation: true
tier: core
---

**Session project:** the repo named in the conversation (a name, or its `short` from an `## Other repos` table); else the current folder if it has `docs/agents/workflow-settings.md`; else ask. Never guess between two repos. Make the first line of your output `Session project: <name> (<path>)`. Every git command is `git -C <path>`. Every file below is the project's. Read its `docs/agents/workflow-settings.md` first; names in `backticks` below are its settings. `session-facts` is a script folder next to this skill's folder (`sh <this skill's folder>/../session-facts/session-facts.sh`). Without it: read the session note (`workspace/sessions/<branch with / replaced by ->.md`) and `docs/LOG.md` by path, take `pr_state` from `repo-facts` (or `pr_list_command`), and write the LOG line and delete the note with plain `git`. `<main>` is the `main_branch:` line of the facts output (git's answer), never the `main_branch` setting.

1. **Facts, not memory.** `session-facts <path> --end`: branch, `dirty`, `pr_state`, `note`, and one `commit:` line per commit since the last LOG line. Report a dirty clone or another session's branch; no worktree offer. If code changed this session, run `test_command` in the project's folder and report failures honestly.
2. **`pr_state` is not `open` or `merged`** (`none`, or `?`): run `/save-session` (on `<main>` it first makes a `chore/` branch; say its name), say the work continues, and stop here.
3. **LOG words.** Write the final LOG line's words: what happened over the whole branch, folding in the note's scope, decisions and status, and the `commit:` lines. Name the PR (`PR #n`) and any ADRs (`ADRs nnnn`), and a PR in another repo as `<repo> #n`. Words only; the script writes `## <today>:`.
4. **Only when the settings name them and the files exist:** rewrite `status_file` (under ~40 lines: date; where we are; branches and PRs from step 1; test count; next action; caveats; remove anything no longer true) and `handoff_file` (under ~10 lines: "Read in order:" the 2-4 files the next session needs, STATUS first; "Skip:" what to ignore). Re-slice the phase Specs list in `phase_file`: mark a finished spec `done`, reorder, add `fix:` lines, drop; only the `next` spec gets detail. Update `plan_file` only if a phase changed state; add an ADR only if the decision is hard to reverse, surprising without context, and a real trade-off. Show the diff and commit it as `docs: update state files` after a yes.
5. **Fold.** `session-facts <path> fold --log "<words>"`. It deletes the note, commits `docs: end of session` and pushes; show its `commit:` and `push:` lines (a failed push: the commit is kept, not pushed). If `pr_state` is `merged`, that commit goes in a small docs-only PR via `/open-pr`; if `open`, the push already updates the PR.
6. **Reminders, one line each, only when they apply:** platform extras (see `docs/agents/platform.md`, e.g. mirror a spec to Boards); phase finished -> run `/thermo-nuclear-code-quality-review` over the phase diff, archive the phase's spec folders and do the branch sweep (step 7); something worth keeping -> offer `/vault-note`; end of day -> `/day-log` (both only if `vault_folder` is set).
7. **Branch sweep (phase end only).** `git -C <path> fetch --prune`, then list every remote and local branch except `<main>`. A branch counts as **merged** if `git -C <path> branch -r --merged origin/<main>` / `git -C <path> branch --merged origin/<main>` lists it, or its PR completed on the platform (squash merges hide it from git). Merged: delete it (`git -C <path> push origin --delete <branch>`; locally `git -C <path> branch -D` when it was squashed). Not merged: `git -C <path> tag archive/<name> <branch>` and `git -C <path> push origin archive/<name>` first, then delete. `throwaway/` branches are deleted without a tag (the abandoned PR is the record). `research/` branches (wayfinder findings, never merged) are tagged `archive/research-<name>` and deleted once their ticket has an `## Answer`. Show the list with the action for each; delete only after a yes.

## Verification

Run before reporting done; fix a failure, don't report past it.

| Check | Pass condition |
|---|---|
| First line | the first output line is `Session project: <name> (<path>)` |
| Facts | `session-facts <path> --end` output was read (`pr_state`, `dirty`, `commit:` lines) |
| Not open or merged | when `pr_state` is not `open` or `merged`: `/save-session` ran and the skill stopped at step 2 |
| Fold | when `pr_state` is `open` or `merged`: the `fold` output showed a `commit:` line and a `push:` line |
| LOG line | the words name the PR (`PR #n`) and any ADRs |
| Branch sweep | n/a unless a phase ended; otherwise the list with an action per branch was shown before any delete |
