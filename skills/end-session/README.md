# end-session

The `/end-session` skill (`SKILL.md`) plus one helper script, `log-lines.sh`. The skill saves first, folds the session note into one `docs/LOG.md` line when the branch's PR is open or merged, writes a short LOG line into each other repo the session opened PRs in, and asks two lesson questions (a lesson, and which step wasn't needed). Roadmap P3-e; decision: map 05.

## log-lines.sh

```text
sh skills/end-session/log-lines.sh <repo-path> "<words>" [<pr-number>]
```

One repo per call; the skill loops. `<words>` is the sentence with its tail, for example `Shipped the thing (from a tool session, tool PR #5)`; the script adds the same `## <today>: ` header `fold` writes. `<pr-number>` is optional and is the TARGET repo's own PR number (the `<repo> #n` the session named), passed by the skill; the script never reads `#n` out of the words, because those end with the session project's PR.

Per repo, in order:

1. No `docs/LOG.md` on the repo's main branch: `skipped (no docs/LOG.md)`; the file is never created.
2. Append the line to the main branch with [`branch-commit`](../branch-commit/README.md). It runs the allow-list check, so it refuses unless the repo's `main_paths_file` has `docs/LOG.md append`.
3. If that refused and `<pr-number>` is an open PR of the repo (read once through `repo-facts <path> prs`, so the platform module), append to that PR's branch instead. Skipped (`PR branch <b> has unpushed local commits`) when the local branch is ahead of `origin/<b>`, so someone's unpushed work is never pushed.
4. Otherwise `skipped (no main opt-in, no open PR)` (or `no PR number given`). It never opens a docs-only PR.

It never checks anything out or switches a clone's branch. A worktree that has the target branch checked out is moved along with it by `branch-commit` (a two-way `read-tree`, so uncommitted edits survive unless they conflict); its warnings, such as "run git reset --keep", are passed on to stderr. The repo name in the output comes from the `origin` URL, falling back to the folder name. With the repo opted in but no local main branch, one is made from `origin/main`. A failed push keeps the commit on the local branch (`branch-commit` retries on its next push).

Output, one line: `log: <repo> ok <branch>`, `log: <repo> skipped (<why>)`, `log: <repo> failed <why>`.

Exit: `0` ok, `3` skipped, `1` failed, `2` usage error. One repo failing or skipping never stops the loop: the skill keeps going with the next repo and shows every line.

Needs POSIX `sh`, `git`, `awk`, `sed` and the sibling folders `branch-commit`, `repo-facts` and `settings`.

## Test

`sh skills/end-session/test.sh`: fixture repos with bare remotes in a temp folder and a fake `gh`: opted in (line on main), not opted in with an open PR (line on the PR branch), not opted in and no PR, no `docs/LOG.md`, the target PR number differing from the session's (and an unrelated PR sharing the session's number being ignored), an unpushed local PR branch, a checked-out PR branch with a dirty `docs/LOG.md`, no local main in a worktree, a failing push (commit kept), and a two-repo loop in which the first repo fails.

## State files (step 4)

Detail for SKILL step 4, only when the settings name the files and they exist. `status_file` (under ~40 lines): date; where we are; branches and PRs from step 1; test count; next action; caveats; remove anything no longer true. `handoff_file` (under ~10 lines): "Read in order:" the 2-4 files the next session needs, STATUS first; "Skip:" what to ignore. Re-slice the phase Specs list in `phase_file`: mark a finished spec `done`, reorder, add `fix:` lines, drop; only the `next` spec gets detail. Update `plan_file` only if a phase changed state; add an ADR only if the decision is hard to reverse, surprising without context and a real trade-off.

## Without session-facts, and the save step

If the `session-facts` script folder is missing, read the session note (`workspace/sessions/<branch with / replaced by ->.md`) and `docs/LOG.md` by path, take `pr_state` from `repo-facts` (or `pr_list_command`), and write the LOG line and delete the note with plain `git`. `<main>` is the `main_branch:` line of the facts output (git's answer), never the `main_branch` setting. `save-session` is user-only until P3-j; then step 2 becomes a plain skill call.

## Phase close (step 7)

When a phase finishes, the main chat runs `/code-review max` over the whole phase diff (from the merge-base of the phase's first PR to `main`) as the last step before the phase is marked done; findings become `fix/` tickets in the next phase and are not a blocker. Then one trim pass on the biggest skills (see `tools/skill-budgets.txt`), informed by the lesson lines on unneeded steps (step 9's second question): cut or move what was never needed, and lower the budgets in `tools/skill-budgets.txt`.

## Branch sweep (step 8)

**Merged** means `git -C <path> branch -r --merged origin/<main>` / `git -C <path> branch --merged origin/<main>` lists it, or its PR completed on the platform (squash merges hide it from git). Merged: delete it (`git -C <path> push origin --delete <branch>`; locally `git -C <path> branch -D` when squashed). Not merged: first `git -C <path> tag archive/<name> <branch>` and `git -C <path> push origin archive/<name>`, then delete. `throwaway/` branches are deleted without a tag (the abandoned PR is the record). `research/` branches (wayfinder findings, never merged) are tagged `archive/research-<name>` and deleted once their ticket has an `## Answer`.

## Other repos (step 6)

One repo, one sentence, even when the repo has several PRs. Remember each repo's own `#n`. The registry is the starting folder's `AGENTS.md` `## Other repos` table. Each repo's script call is independent; a skip or failure is shown and the loop continues.
