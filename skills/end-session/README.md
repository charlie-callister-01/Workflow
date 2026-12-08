# end-session

The `/end-session` skill (`SKILL.md`) plus one helper script, `log-lines.sh`. The skill saves first, folds the session note into one `docs/LOG.md` line when the branch's PR is open or merged, writes a short LOG line into each other repo the session opened PRs in, and asks one lesson question. Roadmap P3-e; decision: map 05.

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
