---
name: open-pr
description: "[wf] Open a pull request in the session project the one approved way: pick a PR track (fast, notes, code-fast, detail), write the body that track needs, add a run ## Verification for code, then repo-facts pr-create. Use whenever a branch is ready for a PR."
tier: core
---

**Session project:** the repo named in the conversation (a name, or its `short` from an `## Other repos` table); else the current folder if it has `docs/agents/workflow-settings.md`; else ask. Never guess between two repos. Make the first line of your output `Session project: <name> (<path>)`. Every git command is `git -C <path>`. Read the project's `docs/agents/workflow-settings.md` first; names in `backticks` below are its settings. Platform detail (merge type, text rules): its `docs/agents/platform.md`. `repo-facts`, `session-facts` and `settings` are script folders next to this skill's folder (`sh <this skill's folder>/../repo-facts/repo-facts.sh`, `.../session-facts/session-facts.sh`, `.../settings/settings.sh`); if `repo-facts` isn't installed, run `pr_command` instead of `pr-create` (fill `<base>` with `<main>`). Defaults (thresholds, paths, the track rules) are not stated here: `settings <path> get <key>`, or the settings module's `defaults.md`. `<main>` is the `main_branch:` line of the facts output (git's answer; `repo-facts <path> default-branch` prints it alone), never the `main_branch` setting.

**When to open.** One session branch carries the session's docs and notes to one PR at session end. A separate PR only for code, a second repo, or a merge `owner` wants mid-session. A session branch merges by the end of its session or within 2 days, never carrying unmerged into a third session.

1. **Rebase first.** Stop if the branch is `<main>` or the tree is dirty. Then `git -C <path> fetch`, `git -C <path> rebase --rebase-merges origin/<main>` (keeps merge commits, such as tickets merged into an integration branch), `git -C <path> push --force-with-lease` (add `-u origin <branch>` when the branch has no upstream). On a conflict run `git -C <path> rebase --abort` and stop for `owner`; do not resolve it. This is the agent's only force push: only on its own session branch, never on `<main>`.
2. **Track.** `session-facts <path> --no-fetch` (step 1 just fetched) for the `check:` line. `repo-facts <path> track`, adding `--small` when `check:` holds the check itself rather than a path to a ticket or spec. Print `track:` and `why:` first. `track: none`: nothing to open, stop. `track: ?`: say why and ask. You may escalate to `detail` on risk (say why); never go down.
3. **Review once per PR**, by track, never per ticket (tickets sharing a PR share one review): `detail` runs `/pocock-code-review` against the spec and its fixes go in (a fix after the rebase: commit it, then repeat step 1); `code-fast` is a self review of the diff; `fast` and `notes` none. The branch is pushed.
4. **Explainer** (`detail` only, or when `owner` asks; optional skill): if `/pr-explainer` is installed, run it; commit the file in `explainer_dir` and push.
5. **Body**, to a temp file, following the platform file's Text rule. End with the attribution line your agent adds to PRs, if it has one.
   - `fast`: no `/pr`; the title, 1 to 3 lines, the changed files.
   - `notes`: `## Summary` and one why line.
   - `code-fast`: the `/pr` body, then `## Verification`; no explainer.
   - `detail`: `Explainer: <link>` (if there is one), the `/pr` body, then `## Verification`.
6. **`## Verification`** (code tracks only; `fast` and `notes` write none). It holds, in order:
   - The `Check:` line. When it is a path, follow it to the ticket or spec and read its `## Check`. No `Check:` anywhere: ask `owner` for one before going on.
   - A runnable check: run it yourself in `<path>`; paste the command and about the last 20 lines of its real output. A manual check: its steps and result, marked `manual`.
   - The output of `settings <path> in-force`.

   When `settings <path> get verify.evidence` is `required` and there is no evidence (the check failed or can't run), refuse: report why and open nothing.
7. **Open it.** `repo-facts <path> pr-create --title <title> --body-file <file>`, the title in `commit_format`.
8. **Report** the PR link and the merge type (the platform file says which for this PR). Do not complete or merge the PR; `owner` approves and completes it.

## Verification

Run before reporting done; fix a failure, don't report past it.

| Check | Pass condition |
|---|---|
| First line | the first output line is `Session project: <name> (<path>)` |
| Rebase | the rebase and `push --force-with-lease` ran with no conflict (on a conflict: `rebase --abort` ran and the skill stopped) |
| Track | `track:` and `why:` were printed before the body was written |
| PR body | `## Verification` holds the `Check:` line, the real command output tail and the `settings in-force` output (code tracks only; `fast` and `notes` have none) |
| PR created | `repo-facts pr-create` printed a PR link |
| Report | the PR link and the merge type were reported; the PR was not merged |
