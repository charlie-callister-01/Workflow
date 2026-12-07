# end-session

The `/end-session` skill (`SKILL.md`) plus one helper script, `log-lines.sh`. The skill saves first, folds the session note into one `docs/LOG.md` line when the branch's PR is open or merged, writes a short LOG line into each other repo the session opened PRs in, and asks one lesson question. Roadmap P3-e; decision: map 05.

## log-lines.sh

```text
sh skills/end-session/log-lines.sh <repo-path> "<words>"
```

One repo per call; the skill loops. `<words>` is the sentence with its tail, for example `Shipped the thing (from a tool session, tool PR #5)`; the script adds the same `## <today>: ` header `fold` writes. The PR numbers in the words (`PR #n`) say which open PR belongs to the session.

Per repo, in order:

1. No `docs/LOG.md` on the repo's main branch: `skipped (no docs/LOG.md)`; the file is never created.
2. Append the line to the main branch with [`branch-commit`](../branch-commit/README.md). It runs the allow-list check, so it refuses unless the repo's `main_paths_file` has `docs/LOG.md append`.
3. If that refused and the repo has an open PR (read through `repo-facts <path> prs`, so the platform module) named in the words, append to that PR's branch instead.
4. Otherwise `skipped (no main opt-in, no open PR)`. It never opens a docs-only PR.

It never touches a clone's working tree or checked-out branch. A failed push keeps the commit on the local branch (`branch-commit` retries on its next push).

Output, one line: `log: <repo> ok <branch>`, `log: <repo> skipped (<why>)`, `log: <repo> failed <why>`.

Exit: `0` ok, `3` skipped, `1` failed, `2` usage error. One repo failing or skipping never stops the loop: the skill keeps going with the next repo and shows every line.

Needs POSIX `sh`, `git`, `awk`, `sed` and the sibling folders `branch-commit`, `repo-facts` and `settings`.

## Test

`sh skills/end-session/test.sh`: fixture repos with bare remotes in a temp folder and a fake `gh`: opted in (line on main), not opted in with an open PR (line on the PR branch), not opted in and no PR, no `docs/LOG.md`, a failing push (commit kept), and a two-repo loop in which the first repo fails.
