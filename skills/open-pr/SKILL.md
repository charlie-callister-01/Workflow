---
name: open-pr
description: "[wf] Open a pull request in the session project: pick a PR track (fast, notes, code-fast, detail) and Show or Ask, run the three-question check for code, write the body it needs, then repo-facts pr-create. Use whenever a branch is ready for a PR."
tier: core
---

**Session project:** the repo named in the conversation (a name, or its `short` from an `## Other repos` table); else the current folder if it has `docs/agents/workflow-settings.md`; else ask. Never guess between two repos. Make the first line of your output `Session project: <name> (<path>)`. Every git command is `git -C <path>`. Read the project's `docs/agents/workflow-settings.md` first; names in `backticks` below are its settings. Platform detail (merge type, text rules) is in its `docs/agents/platform.md`. `repo-facts`, `session-facts`, `settings`, `ci-watch` and `platform` are script folders next to this skill's folder (`sh <this skill's folder>/../repo-facts/repo-facts.sh`, and so on). Without `repo-facts`, run `pr_command` instead of `pr-create` (fill `<base>` with `<main>`). Defaults (thresholds, paths, track rules) are not stated here: `settings <path> get <key>`, or the settings module's `defaults.md`. `<main>` is the `main_branch:` line of the facts output (git's answer), never the `main_branch` setting.

**When to open.** One session branch carries the session's docs and notes to one PR at session end. A separate PR only for code, a second repo, or a merge `owner` wants mid-session. A session branch merges by session end or within 2 days, never carrying unmerged into a third session.

0. **Facts.** `repo-facts <path> pr` (once): `branch`, `dirty`, `pushed`, `track`, `why`, `explainer` (`detail` only), `pr_state`. `pr_state: merged #<n>`: stop with `pr_state: merged #<n>: nothing to open`; never run `sync-main`. `pr_state: open #<n>`: say so and stop unless `owner` wants it updated.
1. **Rebase first.** Stop if the branch is `<main>` or the tree is dirty. `git -C <path> fetch`, `git -C <path> rebase --rebase-merges origin/<main>`, `git -C <path> push --force-with-lease` (add `-u origin <branch>` when there is no upstream). On a conflict run `git -C <path> rebase --abort` and stop for `owner`. The agent's only force push: its own session branch.
2. **Track and mode.** `session-facts <path> --no-fetch` for the `check:` line. Take `track` and `why` from step 0 (`repo-facts <path> track --small` when `check:` holds the check itself, not a path). Print `track:` and `why:` first. `track: none`: stop. `track: ?`: say why and ask. You may escalate to `detail` on risk (say why); never go down. Then `settings <path> get ship.mode`: `auto` is **Show** for `fast` and `notes`, **Ask** for `code-fast` and `detail`; `show` or `ask` forces one. Print `mode: show|ask`.
3. **Three-question check** (`code-fast` and `detail`), before the body; keep the three lines for step 7. First settle the `Check:` line here, in the main session: follow a path to its `## Check`; none anywhere: ask `owner` and wait.
   - `Works: <the evidence command> → <result>`
   - `Matches plan: <source> → yes | no (<what differs>)`: against the ticket row or spec the `Check:` line points to (its Touch and Not doing scope); when `Check:` holds the check itself, the session note's "Scope and decisions"; with neither, `Matches plan: n/a (no plan)`, which does not stop.
   - `Simple: yes | no (<what could go>)`

   Any `no`, or a failed check, stops: ask `owner`. Both happen before step 5, so the helper never meets them.
4. **Review once per PR**, never per ticket. Ask only (a Show PR has none): `detail` runs the `review` setting's skill against the spec and its fixes go in (a fix after the rebase: commit it, repeat step 1); `code-fast`, and `fast` or `notes` under a forced Ask, get a self review of the diff.
5. **Handoff**, once step 4 is done and nothing waits on `owner`. If your agent can start subagents, run steps 6 to 10 in one, on the `ship.helper` tier (`settings <path> get ship.helper`), passing it the settled `Check:` line and the three lines; otherwise run them inline. It reports only the link, the merge type, the `CI:` line and anything it stopped on; a conflict it meets comes back to the main session.
6. **Explainer** (Ask on `detail`, or when `owner` asks; optional skill). Copy step 0's `explainer:` line as `explainer recommended: yes|no, because <why>`. `settings <path> get pr.explainer`: `ask` runs `/pr-explainer` on `owner`'s yes, `always` runs it, `off` never offers it. Commit the file in `explainer_dir` and push; if you cannot publish the page, the main session does.
7. **Body**, to a temp file, per the platform file's Text rule. End with your agent's PR attribution line, if it has one. The track picks the body; the mode only adds or drops the review, the explainer and the wait:

   | track | Show | Ask |
   |---|---|---|
   | `fast` | title, 1 to 3 lines, the changed files | the same |
   | `notes` | the `fast` body plus `## Summary` and one why line | the same |
   | `code-fast` | `## Summary` and `## Evidence` only, no Merge Danger, then `## Verification` | the same |
   | `detail` | the `code-fast` body, no explainer line | `Explainer: <link>` (if any), the `/pr` body, then `## Verification` |

   Every row also gets the `CI:` and `Ship:` lines (step 9); `fast` and `notes` get a `## Verification` holding only those two.

   **`## Verification`** (code tracks): the `Check:` line from step 3, the three lines from step 3, a runnable check you run yourself in `<path>` with its command and the last ~20 lines of real output (a manual check: steps and result, marked `manual`), and `settings <path> in-force`. `verify.evidence` `required` with no evidence: refuse, open nothing.
8. **Open it.** `repo-facts <path> pr-create --title <title> --body-file <file>`, the title in `commit_format`.
9. **CI, then the lines.** Follow `ci.md` next to this file: watch CI, fix red runs, write the `CI:` and `Ship:` lines into `## Verification` (on every track), update the PR.
10. **Show auto-merge**, per `ci.md`: only track `fast` or `notes` (never a code PR, even under a forced Show), Show, `ship.automerge.docs` `on`, and a passing `CI:` line.
11. **Report** the PR link, the merge type (the platform file says which) and the `CI:` line. Never merge the PR yourself except through step 10; otherwise `owner` does.

## Verification

Run before reporting done; fix a failure.

| Check | Pass condition |
|---|---|
| First line | the first output line is `Session project: <name> (<path>)` |
| Rebase | the rebase and `push --force-with-lease` ran with no conflict (else `rebase --abort` ran and the skill stopped) |
| Track | `track:`, `why:` and `mode:` were printed before the body was written |
| Check | code tracks: the three lines are in `## Verification`; a `no` stopped the run |
| PR body | code tracks: `## Verification` holds the `Check:` line, the output tail and `settings in-force` |
| PR created | `repo-facts pr-create` printed a PR link |
| CI | `ci.md` was followed: one `CI:` and one `Ship:` line are in the PR's `## Verification` and the PR was updated |
| Merge | only a Show PR of track `fast` or `notes` with `ship.automerge.docs` on and `CI: pass` was set to auto-merge |
| Report | the PR link, the merge type and the `CI:` line were reported |
