---
name: end-session
description: "[wf] Close a work session: save first; when the branch's PR is open or merged, fold the session note into one LOG line, add a LOG line to each other repo the session opened PRs in, then ask a lesson question; otherwise say the work continues."
disable-model-invocation: true
tier: core
---

**Session project:** the repo named in the conversation (a name, or its `short` from an `## Other repos` table); else the current folder if it has `docs/agents/workflow-settings.md`; else ask. Never guess between two repos. Make the first line of your output `Session project: <name> (<path>)`. Every git command is `git -C <path>`. Every file below is the project's. Read its `docs/agents/workflow-settings.md` first; names in `backticks` below are its settings. `session-facts` is a script folder next to this skill's folder (`sh <this skill's folder>/../session-facts/session-facts.sh`); without it see `README.md` ("Without session-facts"). `<main>` is the `main_branch:` line of the facts output.
1. **Facts, not memory.** `session-facts <path> --end`: branch, `dirty`, `pr_state`, `note`, and one `commit:` line per commit since the last LOG line. Report a dirty clone or another session's branch. Code changed: run `test_command`, report failures.
2. **Save first, always.** Follow `<this skill's folder>/../save-session/SKILL.md` inline, skipping its closing "Safe to clear." On `<main>`, and on a merged PR, it first makes a `chore/` branch; say its name and re-run `session-facts <path> --end`; use those facts. **`pr_state` is not `open` or `merged`**: after the save, say the work continues, write no per-repo lines, go to step 9 and stop.
3. **LOG words.** What happened over the whole branch. Name the PR (`PR #n`) and any ADRs; a PR in another repo is `<repo> #n`.
4. **Only when the settings name the files and they exist:** rewrite `status_file` (under ~40 lines) and `handoff_file` (under ~10 lines), re-slice the phase Specs list in `phase_file`, update `plan_file` and add an ADR only when it applies (rules: `README.md`, "State files"). Show the diff; commit `docs: update state files` after a yes.
5. **Fold.** `session-facts <path> fold --log "<words>"`. It deletes the note, commits `docs: end of session`, pushes; show its `commit:` and `push:` lines. `merged`: that commit goes in a small docs-only PR via `/open-pr`; `open`: the push updates the PR.
6. **LOG lines in other repos** (only `open` or `merged`, after the fold). Resolve each `<repo> #n` PR in the LOG words through `repos-registry` (none: say so, skip). Propose one sentence per repo (`<what happened> (from a <project> session, <project> PR #n)`). Write nothing until the owner confirms. Then per repo run `sh <this skill's folder>/log-lines.sh <repo-path> "<sentence>" <repo-n>` (`<repo-n>` is that repo's own PR number, digits only) and show its result line; a failure never stops the others; never open a docs-only PR (`README.md`, "Other repos").
7. **Reminders, one line each, only if they apply:** platform extras; phase finished -> the main chat runs `/code-review max` over the whole phase diff last, then one trim pass on the biggest skills, informed by the lesson lines on unneeded steps, budgets lowered in `tools/skill-budgets.txt` (`README.md`, "Phase close"); archive the phase's spec folders and do the branch sweep (step 8); something worth keeping -> offer `/vault-note`; end of day -> `/day-log` (both only if `vault_folder` is set).
8. **Branch sweep (phase end only).** `git -C <path> fetch --prune`, then list every remote and local branch except `<main>`, each with its action as `README.md` ("Branch sweep") says. Show the list; delete only after a yes.
9. **Lesson questions** (every path, once, at the end, skippable): "Anything to change in how we work, from this session? (a lesson, or skip)" and "Which step or section of a skill wasn't needed this session? (or skip)". Each non-empty answer is one line: if the starting folder has `scripts/idea`, run `sh scripts/idea 'lesson · <answer>'` (the second: `'unneeded step · <answer>'`) from it and show its output line; else print the answer for the owner to capture.

## Verification

Run before reporting done; fix a failure.

| Check | Pass condition |
|---|---|
| Facts, first line | first line is `Session project: <name> (<path>)`; `session-facts <path> --end` was read |
| Save first | save-session ran first; its `commit:` and `push:` lines were shown |
| Not open or merged | work-continues line said, no per-repo lines, lesson questions asked, then stop |
| Fold | `open` or `merged`: `fold` showed `commit:` and `push:` lines; the LOG words name the PR and any ADRs |
| Other repos | list confirmed before any `log-lines.sh` call; each `log:` line shown |
| Lesson questions | asked once at the end; each non-empty answer went to `scripts/idea` or was printed |
| Branch sweep | n/a unless a phase ended; otherwise the list was shown before any delete |
