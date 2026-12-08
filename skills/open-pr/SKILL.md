---
name: open-pr
description: "[wf] Open a pull request in the session project: pick a PR track (fast, notes, code-fast, detail), write the body it needs, add a run ## Verification for code, then repo-facts pr-create. Use whenever a branch is ready for a PR."
tier: core
---

**Session project:** the repo named in the conversation (a name, or its `short` from an `## Other repos` table); else the current folder if it has `docs/agents/workflow-settings.md`; else ask. Never guess between two repos. Make the first line of your output `Session project: <name> (<path>)`. Every git command is `git -C <path>`. Read the project's `docs/agents/workflow-settings.md` first; names in `backticks` below are its settings. Platform detail (merge type, text rules) is in its `docs/agents/platform.md`. `repo-facts`, `session-facts`, `settings`, `ci-watch` and `platform` are script folders next to this skill's folder (`sh <this skill's folder>/../repo-facts/repo-facts.sh`, `.../session-facts/session-facts.sh`, `.../settings/settings.sh`, `.../ci-watch/ci-watch.sh`, `.../platform/platform.sh`). Without `repo-facts`, run `pr_command` instead of `pr-create` (fill `<base>` with `<main>`). Without `ci-watch` or `platform`, skip steps 8 and 9 and write `CI: none (ci-watch not installed)` in the report. Defaults (thresholds, paths, track rules) are not stated here: `settings <path> get <key>`, or the settings module's `defaults.md`. `<main>` is the `main_branch:` line of the facts output (git's answer; `repo-facts <path> default-branch` prints it alone), never the `main_branch` setting.

**When to open.** One session branch carries the session's docs and notes to one PR at session end. A separate PR only for code, a second repo, or a merge `owner` wants mid-session. A session branch merges by session end or within 2 days, never carrying unmerged into a third session.

0. **Facts.** `repo-facts <path> pr` (once): `branch`, `dirty`, `pushed`, `track`, `why`, `pr_state`. `pr_state: merged #<n>`: stop with `pr_state: merged #<n>: nothing to open`; never run `sync-main` (unmerged work may follow). `pr_state: open #<n>`: the PR exists; say so and stop unless `owner` wants it updated. `pr` takes no `--small`: step 2 uses its `track` and `why`, and calls `repo-facts <path> track --small` only when `check:` holds the check itself.
1. **Rebase first.** Stop if the branch is `<main>` or the tree is dirty. `git -C <path> fetch`, `git -C <path> rebase --rebase-merges origin/<main>` (keeps merge commits, such as tickets merged into an integration branch), `git -C <path> push --force-with-lease` (add `-u origin <branch>` when the branch has no upstream). On a conflict run `git -C <path> rebase --abort` and stop for `owner`; do not resolve it. The agent's only force push: its own session branch, never `<main>`.
2. **Track.** `session-facts <path> --no-fetch` (step 1 just fetched) for the `check:` line. Take `track` and `why` from step 0 (`--small` when `check:` holds the check itself, not a path to a ticket or spec: run `repo-facts <path> track --small`). Print `track:` and `why:` first. `track: none`: stop. `track: ?`: say why and ask. You may escalate to `detail` on risk (say why); never go down.
3. **Review once per PR**, by track, never per ticket: `detail` runs `/code-review high` on the branch against the spec and its fixes go in (a fix after the rebase: commit it, then repeat step 1); `code-fast` is a self review of the diff; `fast` and `notes` none.
4. **Explainer** (`detail` only, or when `owner` asks; optional skill): if `/pr-explainer` is installed, run it; commit the file in `explainer_dir` and push.
5. **Body**, to a temp file, per the platform file's Text rule. End with your agent's PR attribution line, if it has one.
   - `fast`: no `/pr`; the title, 1 to 3 lines, the changed files.
   - `notes`: `## Summary` and one why line.
   - `code-fast`: the `/pr` body, then `## Verification`; no explainer.
   - `detail`: `Explainer: <link>` (if there is one), the `/pr` body, then `## Verification`.
6. **`## Verification`** (code tracks only). It holds, in order:
   - The `Check:` line. When it is a path, follow it to the ticket or spec and read its `## Check`. No `Check:` anywhere: ask `owner` for one first.
   - A runnable check: run it yourself in `<path>`; paste the command and about the last 20 lines of its real output. A manual check: its steps and result, marked `manual`.
   - The output of `settings <path> in-force`.

   When `settings <path> get verify.evidence` is `required` and there is no evidence (the check failed or can't run), refuse: report why, open nothing.
7. **Open it.** `repo-facts <path> pr-create --title <title> --body-file <file>`, the title in `commit_format`.
8. **Watch CI.** Read the settings in one call, `settings <path> get ship.ci_watch ship.ci_tries ci.skip_docs` (it checks them: exit 2 is a bad `ship.*` setting, so stop and say why). `fast` or `notes` track with `ci.skip_docs` `on`: skip this step and step 9 reads `CI: skipped (docs, ci.skip_docs)`. `ship.ci_watch` `off`: skip, `CI: skipped (ship.ci_watch off)`. Else run `sh <this skill's folder>/../ci-watch/ci-watch.sh <path> <pr>` in the background (the session is told when it ends; no polling turns). Each run is one try (`<n>`), and `ship.ci_tries` is how many red runs you accept. Act on its one result:
   - `ci: pass` or `ci: none`: done.
   - `ci: fail`: fix the cause named by the `check:` and log lines, commit, `git -C <path> push`, watch again. After `ship.ci_tries` red runs: stop and report.
   - `ci: pending (timed out after <m>m)` or `ci: pending (timed out after <m>m, no checks registered)`: stop with no fix. The reason is already in the line; do not call the platform yourself.
   - A `?` line (exit 3) or exit 2 (the settings module's `bad setting:` line): stop, say why.
9. **Record the CI line.** Pick it (`<n>` = runs watched, `<m>` = minutes since step 7):
   - `CI: pass after <n> tries, <m>m` (green the first time is 1 try)
   - `CI: none`
   - `CI: skipped (docs, ci.skip_docs)` or `CI: skipped (ship.ci_watch off)`
   - `CI: gave up after <n> tries (<checks>)`
   - `CI: timed out after <m>m`, plus ` (no checks registered)` when the ci-watch line says so
   - `CI: none (<why>)` for a `?` line or a bad setting

   Put it in the body file's `## Verification`; on the `fast` and `notes` tracks create that section holding only this line. Then update the PR: `sh <this skill's folder>/../platform/platform.sh <path> pr_edit <pr> <file>`.
10. **Report** the PR link, the merge type (the platform file says which) and the `CI:` line. Do not complete or merge the PR; `owner` does.

## Verification

Run before reporting done; fix a failure.

| Check | Pass condition |
|---|---|
| First line | the first output line is `Session project: <name> (<path>)` |
| Rebase | the rebase and `push --force-with-lease` ran with no conflict (on a conflict: `rebase --abort` ran and the skill stopped) |
| Track | `track:` and `why:` were printed before the body was written |
| PR body | `## Verification` holds the `Check:` line, the real command output tail and the `settings in-force` output (code tracks only; `fast` and `notes` have none) |
| PR created | `repo-facts pr-create` printed a PR link |
| CI | ci-watch ran in the background (or was skipped for `ci.skip_docs` or `ship.ci_watch: off`), it was run again after a fix up to `ship.ci_tries` red runs, a timeout got no fix, and one `CI:` line is in the PR's `## Verification` and the PR was updated via `pr_edit` |
| Report | the PR link, the merge type and the `CI:` line were reported; the PR was not merged |
