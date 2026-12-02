---
name: open-pr
description: "[wf] Open a pull request in the session project the one approved way: PR body via /pr, an explainer only for code changes, then repo-facts pr-create. Use whenever a branch is ready for a PR."
tier: core
---

**Session project:** the repo named in the conversation; else the current folder if it has `docs/agents/workflow-settings.md`; else ask. Never guess between two repos. Make the first line of your output `Session project: <name> (<path>)`. Use `git -C <path>` for every git command and read the project's `docs/agents/workflow-settings.md` first; names in `backticks` below are its settings. Platform detail (merge type, text rules): its `docs/agents/platform.md`. `repo-facts` is a script folder next to this skill's folder (`sh <this skill's folder>/../repo-facts/repo-facts.sh`); if it isn't installed, run `pr_command` instead of `pr-create` (fill `<base>` with `main_branch`).

1. **Rebase first.** Stop if the branch is `main_branch` or the tree is dirty. Then `git -C <path> fetch`, `git -C <path> rebase --rebase-merges origin/<main_branch>` (keeps merge commits, such as tickets merged into an integration branch), `git -C <path> push --force-with-lease` (add `-u origin <branch>` when the branch has no upstream). On a conflict run `git -C <path> rebase --abort` and stop for `owner`; do not resolve it. This is the agent's only force push: only on its own session branch, never on `main_branch`.
2. **Check.** The branch is pushed. For code changes, `/pocock-code-review` has run and its fixes are in (a fix after the rebase: commit it, then repeat step 1).
3. **Kind of change.** `git -C <path> diff --name-only origin/<main_branch>...HEAD`. Code PR = any file matching `code_pattern`; otherwise docs-only.
4. **Explainer (code PRs, or when `owner` asks; optional skill).** If `/pr-explainer` is installed, run it; commit the file in `explainer_dir` and push.
5. **PR body.** Run `/pr`. Write the body to a temp file. Follow the platform file's Text rule (where it says ASCII only, use plain `+`/`-` sketches). If there is an explainer, add `Explainer: <link>`. End with the attribution line your agent adds to PRs, if it has one.
6. **Open it.** Run `repo-facts <path> pr-create --title <title> --body-file <file>`, the title in `commit_format`. The merge type for docs-only and code changes is in the platform file.
7. **Report** the PR link and the merge type. Do not complete or merge the PR; `owner` approves and completes it.
