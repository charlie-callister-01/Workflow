---
name: end-session
description: "[wf] Close a work session: save first; when the branch's PR is open or merged, fold the session note into one LOG line, add a LOG line to each other repo the session opened PRs in, then ask a lesson question; otherwise say the work continues."
disable-model-invocation: true
tier: core
---

**Session project:** the repo named in the conversation (a name, or its `short` from an `## Other repos` table); else the current folder if it has `docs/agents/workflow-settings.md`; else ask. Never guess between two repos. Make the first line of your output `Session project: <name> (<path>)`. Every git command is `git -C <path>`. Every file below is the project's. Read its `docs/agents/workflow-settings.md` first; names in `backticks` below are its settings. `session-facts` is a script folder next to this skill's folder (`sh <this skill's folder>/../session-facts/session-facts.sh`); without it see `README.md` ("Without session-facts"). `<main>` is the `main_branch:` line of the facts output (git's answer), never the `main_branch` setting.
1. **Facts, not memory.** `session-facts <path> --end`: branch, `dirty`, `pr_state`, `note`, and one `commit:` line per commit since the last LOG line. Report a dirty clone or another session's branch; no worktree offer. Code changed: run `test_command`, report failures.
2. **Save first, always.** Follow `<this skill's folder>/../save-session/SKILL.md` inline, minus its "Safe to clear." On `<main>`, and on a merged PR, it first makes a `chore/` branch; say its name and re-run `session-facts <path> --end`; use those facts. **`pr_state` is not `open` or `merged`**: after the save, say the work continues, write no per-repo lines, go to step 9 and stop.
3. **LOG words.** What happened over the whole branch, folding in the note's scope, decisions and status and the `commit:` lines. Name the PR (`PR #n`) and any ADRs (`ADRs nnnn`); a PR in another repo is `<repo> #n`. Words only; the script writes `## <today>:`.
4. **Only when the settings name the files and they exist:** update `status_file`, `handoff_file`, `phase_file`, `plan_file` and any ADR by the rules in `README.md` ("State files"). Show the diff; commit `docs: update state files` after a yes.
5. **Fold.** `session-facts <path> fold --log "<words>"`. It deletes the note, commits `docs: end of session`, pushes; show its `commit:` and `push:` lines (a failed push: commit kept, not pushed). `merged`: that commit goes in a small docs-only PR via `/open-pr`; `open`: the push updates the PR.
6. **LOG lines in other repos** (only `open` or `merged`, after the fold). Resolve each `<repo> #n` PR in the LOG words through `repos-registry` (none: say so, skip). Propose one sentence per repo (`<what happened> (from a <project> session, <project> PR #n)`). Write nothing until the owner confirms, edits or adds. Then per repo run `sh <this skill's folder>/log-lines.sh <repo-path> "<sentence>" <repo-n>` (`<repo-n>`: that repo's own PR number) and show its result line; never open a docs-only PR (`README.md`, "Other repos").
7. **Reminders, one line each, only if they apply:** platform extras (`docs/agents/platform.md`, e.g. mirror to Boards); phase finished -> the main chat runs `/code-review max` over the whole phase diff, then one trim pass on the biggest skills from the unneeded-step lesson lines, budgets lowered in `tools/skill-budgets.txt` (`README.md`, "Phase close"); archive the phase's spec folders and do the branch sweep (step 8); something worth keeping -> offer `/vault-note`; end of day -> `/day-log` (both need `vault_folder`).
8. **Branch sweep (phase end only).** `git -C <path> fetch --prune`, then list every remote and local branch except `<main>`, each with its action (`README.md`, "Branch sweep"). Show the list; delete only after a yes.
9. **Lesson questions** (every path, once, skippable): "Anything to change in how we work, from this session? (a lesson, or skip)" and "Which step or section of a skill wasn't needed this session? (or skip)". Each non-empty answer is one line: if the starting folder has `scripts/idea`, run `sh scripts/idea 'lesson · <answer>'` (the second: `'unneeded step · <answer>'`) from it and show its output line; else print the answer for the owner to capture.

## Verification

Run before reporting done; fix a failure.

| Check | Pass condition |
|---|---|
| Facts, first line | first line is `Session project: <name> (<path>)`; `session-facts <path> --end` was read |
| Save first | save-session ran first; its `commit:` and `push:` lines shown |
| Not open or merged | work-continues line said, no per-repo lines, lesson questions asked, then stop |
| Fold | `open` or `merged`: `fold` showed `commit:` and `push:` lines; the LOG words name the PR and any ADRs |
| Other repos | list confirmed before any `log-lines.sh` call; each `log:` line (or the no-registry line) shown |
| Lesson questions | asked once at the end; each non-empty answer went to `scripts/idea` or was printed |
| Branch sweep | phase end only: list shown before any delete |
