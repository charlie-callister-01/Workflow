---
name: open-pr
description: "[wf] Open a pull request in the session project: pick a PR track (fast, notes, code-fast, detail) and Show or Ask, run the three-question check for code, write the body it needs, then repo-facts pr-create. Use whenever a branch is ready for a PR."
tier: core
---

**Session project:** the repo named in the conversation (a name, or its `short` from an `## Other repos` table); else the current folder if it has `docs/agents/workflow-settings.md`; else ask. Never guess between two repos. Make the first line of your output `Session project: <name> (<path>)`. Every git command is `git -C <path>`. Read the project's `docs/agents/workflow-settings.md` first; names in `backticks` below are its settings. Platform detail (merge type, text rules) is in its `docs/agents/platform.md`. `repo-facts`, `session-facts`, `settings`, `ci-watch` and `platform` are script folders next to this skill's folder (`sh <this skill's folder>/../repo-facts/repo-facts.sh`, and so on). Without `repo-facts`, run `pr_command` instead of `pr-create` (fill `<base>` with `<main>`). Defaults (thresholds, paths, track rules) are not stated here: `settings <path> get <key>`, or the settings module's `defaults.md`. `<main>` is the `main_branch:` line of the facts output (git's answer), never the `main_branch` setting.

**When to open.** One session branch carries the session docs and notes to one PR at session end. A separate PR only for code, a second repo, or a merge `owner` wants mid-session. A session branch merges by session end or within 2 days, never carrying unmerged into a third session.

0. **Facts.** `repo-facts <path> pr` (once): `branch`, `dirty`, `pushed`, `track`, `why`, `explainer` (`detail` only), `pr_state`. `pr_state: merged #<n>`: stop with `pr_state: merged #<n>: nothing to open`; never run `sync-main`. `pr_state: open #<n>`: say so and stop unless `owner` wants it updated.
1. **Rebase first.** Stop if the branch is `<main>` or the tree is dirty. `git -C <path> fetch`, `git -C <path> rebase --rebase-merges origin/<main>`, `git -C <path> push --force-with-lease` (`-u origin <branch>` if no upstream). On a conflict run `git -C <path> rebase --abort` and stop for `owner`. The agent's only force push: its own session branch.
2. **Track and mode.** `session-facts <path> --no-fetch` for the `check:` line. Take `track` and `why` from step 0 (`repo-facts <path> track --small` when `check:` holds the check itself). Print `track:`, `why:` first. `track: none`: stop. `track: ?`: say why and ask. You may escalate to `detail` on risk (say why); never go down. Then `settings <path> get ship.mode`: `auto` is **Show** for `fast` and `notes`, **Ask** for `code-fast` and `detail`; `show` or `ask` forces one. Print `mode: show|ask`.
3. **Three-question check** (`code-fast` and `detail`), before the body; keep the three lines for step 7. Settle the `Check:` line here, in the main session: follow a path to its `## Check`; none anywhere: ask `owner` and wait. The three lines: `body.md`. Any `no`, or a failed check, stops: ask `owner`.
4. **Review once per PR**, never per ticket. Ask only (a Show PR has none): `detail` runs the `review` setting's skill against the spec and its fixes go in (a fix after the rebase: commit it, repeat step 1); `code-fast`, and `fast` or `notes` under a forced Ask, get a self review of the diff.
5. **Handoff**, once step 4 is done and nothing waits on `owner`. If your agent can start subagents, run steps 6 to 10 in one, on the `ship.helper` tier (`settings <path> get ship.helper`), passing it the settled `Check:` line and the three lines; otherwise run them inline. It reports only the link, merge type, `CI:` line and anything it stopped on; a conflict comes back to the main session.
6. **Explainer** (Ask on `detail`, or when `owner` asks; optional skill). Copy step 0's `explainer:` line as `explainer recommended: yes|no, because <why>`. `settings <path> get pr.explainer`: `ask` runs `/pr-explainer` on `owner`'s yes, `always` runs it, `off` never offers it. Commit the file in `explainer_dir` and push; if you cannot publish, the main session does.
7. **Body**, to a temp file, per the platform file's Text rule. End with your agent's PR attribution line, if it has one. Body per track and mode, and `## Verification`: `body.md` (`verify.evidence` `required` with no evidence: refuse, open nothing).
8. **Open it.** `repo-facts <path> pr-create --title <title> --body-file <file>`, the title in `commit_format`.
9. **CI, then the lines.** Follow `ci.md` next to this file: watch CI, fix red runs, write the `CI:` and `Ship:` lines into `## Verification` (on every track), update the PR.
10. **Show auto-merge**, per `ci.md`: only track `fast` or `notes` (never a code PR, even under a forced Show), Show, `ship.automerge.docs` `on`, and a passing `CI:` line.
11. **Report** the PR link, the merge type (the platform file says which) and the `CI:` line. Never merge the PR yourself except through step 10; otherwise `owner` does.

## Verification

Run before reporting done; fix a failure. Pass table: `body.md`.
