# P1-h Session note

Status: agreed 2026-12-01 (grilling, three rounds, plus an architecture review whose 8 candidates and 3 corrections were all adopted); live 2026-12-02 ([bundle record](../../../../notes/trials/p1-move-to-home.md); pass judged over the first 5 sessions after go-live)
Roadmap: [P1-h](../../../roadmap.md). From decision ticket [39 Session bookends](../../maps/toolbox-roadmap/decisions/39-session-bookends.md) (stage 1) and [decision 0018](../../../../docs/adr/0018-session-note-per-branch.md); review candidate 7 for the `Check:` line ([research](../../../research/2026-12-01-architecture-candidates-vs-decisions.md)); [decision 0024](../../../../docs/adr/0024-one-sh-body-shared-script-folders.md) for script folders. Builds on P1-g's [repo-facts](../../../../skills/repo-facts/README.md).

## Why

A session's state lives only in the conversation: after a `/clear` the owner re-explains where things were, and `/start-session` opens files (the README in `lite`, STATUS and HANDOFF in `full`) to infer what a few lines could say. This slice gives each session branch a **session note**, one script that reads and writes session state, and `/save-session`, so a session can be cleared safely and the next one starts from facts.

## What it is

- **`skills/session-facts/`**, the session-state module (0024: one POSIX `sh` body, a `README.md`, no `SKILL.md`, `tier: core`): the **only** script that reads or writes the session note and the LOG line. The model writes the words; the script does the mechanics.

  ```text
  sh session-facts.sh <path> [--end]                       # read: one call per session
  sh session-facts.sh <path> save --note <file> --log <text>   # write the note and LOG line, commit, push
  sh session-facts.sh <path> fold --log <text>                 # final LOG line, delete the note, commit, push
  ```

  `save` and `fold` are the only commands that write; its README says so. The note template `session-note.md` lives in this folder.
- **`skills/save-session/`**, a new skill (`tier: core`).
- **`repo-facts`** gains the session branch's PR state.
- **`/start-session`**, **`/end-session`** and **`/open-pr`** change (decisions 9 to 11).

## Decisions

1. **The session note.** `workspace/sessions/<branch with / replaced by ->.md` in every project, for example `workspace/sessions/feature-p1-h-session-note.md`; `save` creates the folder when missing. About 15 lines under five headings from `skills/session-facts/session-note.md`: Scope and decisions, Status and next (holding one `Next: ...` line), Files and tree, Checks run, Open questions. Facts git or the platform hold are pointed to, never copied in (39 point 1, 0020).
2. **Checks run** holds one `Check: ...` line: the check itself for a small change, or a path to the ticket or spec that holds it (review candidate 7). P1-i's `/open-pr` reads it through `session-facts`.
3. **Read output.** One call per session: `session-facts` runs `repo-facts <path> summary` once (one fetch) and passes its lines through, then adds:

   | Line | Meaning |
   |---|---|
   | `log` | the top LOG line (the one place the LOG tail is read) |
   | `log_on_main` | `yes` when that line is already on `origin/<main_branch>`, else `no` |
   | `note` | the note's path, or `none` |
   | `next`, `check` | the note's `Next:` and `Check:` lines, when there is a note |
   | `missed_save` | only `missed_save: yes`, when the branch has commits after the last commit that touched the note, counting only commits that touch something beyond the note and `docs/LOG.md` |
   | `map` | `<map.md path>: <open, unblocked, unclaimed decision numbers>` when an active map exists |

   `--end` adds one `commit: <hash> <subject>` line per commit since the last LOG line. Uncommitted work is `repo-facts`' `dirty` count, not a second list. Deferred to their slices: idea counts (P1-k), the `core.hooksPath` check (P2-d), toolbox changes since the seed version (P4), `sync-main` (P3), the markers row (P2-b).
4. **The LOG rule**, in `save` and `fold` only: take the first LOG line not on `origin/<main_branch>` (the top line, unless a rebase put another session's line from `main` above it) and amend it when it is dated today; otherwise add a new line at the top, below the header. A line already on `main_branch` is never rewritten. An amend is a new commit that edits the line; never `git commit --amend` with a force push.
5. **`save`**: refuses on `main_branch` (exit 1, stderr says branch first); writes the note from `--note`, applies the LOG rule with `--log`, commits both as `docs: save session`, and pushes the session branch (`git push -u origin <branch>` on the first push, `git push` after). A failed push still exits `0` with `push: failed (<why>)`: the commit is kept and the skill says so.
6. **`fold`**: the same refusal and LOG rule; deletes the note and commits as `docs: end of session`, then pushes as `save` does.
7. **PR state in repo-facts.** The summary gains `pr_state: open #<n> | merged #<n> | none` for the current branch, answered by the github and azure adapters (`gh pr list --head <branch> --state all`; `az repos pr list --source-branch <branch> --status all`). `pr_list_command` stays the override for `prs` only; `pr_state` reads `? (<why>)` when the platform can't answer, as `prs` does.
8. **`/save-session`**: on `main_branch` or a detached HEAD it first makes a `chore/<slug>` branch, carrying the uncommitted work (the script still refuses `main_branch` as a backstop); then it writes the note's words and the LOG line's words, runs `session-facts <path> save`, lists anything still uncommitted (`dirty`), then says plainly "safe to clear". It never sweeps branches or gives reminders.
9. **`/end-session`**: runs `session-facts <path> --end`. When `pr_state` is `open` or `merged`, it writes the final LOG line (folding in the note) and runs `fold`; a merged PR means the commit goes in a small docs-only PR (unchanged from today). Otherwise it runs `/save-session` and says the work continues. The lesson question and idea offer are stage 2.
10. **`/start-session`** reads `AGENTS.md`, `workflow-settings.md` and the `session-facts` output (which carries the note's key lines), and stops there: no README. It reads STATUS and HANDOFF only when the settings name them (`status_file`, `handoff_file`) and the files exist, with no rule per preset. It reports `missed_save: yes` as "the last session may have ended without saving".
11. **`/open-pr` rebases first** (moved here from P1-i): `git -C <path> fetch`, `git -C <path> rebase --rebase-merges origin/<main_branch>`, then `git -C <path> push --force-with-lease`. On a conflict it runs `git rebase --abort` and stops for the owner. This is the agent's one force push, only ever on its own session branch.
12. **`merge=union`**: `docs/LOG.md merge=union` in this repo's `.gitattributes` and a new `templates/.gitattributes`, so both sessions' LOG lines survive local merges and rebases (39 point 8); decision 11 covers GitHub's merge button, which ignores it.
13. **Pushing.** The agent pushes its session branches in every repo, home included; the owner merges, deletes `main`-side history and does every other force push. Home's `AGENTS.md` line 22 changes to say so.
14. **Fallback** (34 point 12): each skill keeps one line: without `session-facts`, read the note and LOG by path and write them with plain `git`.
15. **Judging.** New baseline: median `start_context` (marker reader) of the first 5 finished home sessions that open with `/start-session` before P1-h goes live; the first two are `c0966021` (61,367) and `4f79856e` (59,122). Closed at 3 rows on 2026-12-02 (owner): `754260f8` (56,411) counts once its `/start-session` has ended, since `start_context` is fixed then; median 59,122. Pass: the median of the first 5 after go-live is lower. Watch items, not gates (0018's reverse conditions): the owner re-explains context after a `/clear`; a note is left on `main`.

## Tickets

One file each in [`03-tickets/`](03-tickets), numbered 01 to 06 (the list below is 0 to 5 in the same order). Built together on the integration branch `feature/p1-h-session-note`, one PR, merge commit.

0. **Baseline**: the new baseline section in the bundle record with the two rows above; the other three filled in as home sessions finish, before ticket 6. Home's `AGENTS.md` push line (decision 13), in a `chore/` branch in home. Check: the reader's rows match the table; home's line reads as decision 13.
1. **repo-facts PR state**: `pr_state` in both adapters (decision 7), README row, fixture cases with a fake `gh` and `az`: open, merged, none, platform unavailable. Check: `test.sh` passes.
2. **session-facts read**: `session-facts.sh` read and `--end` (decision 3), `session-note.md`, `README.md`, `test.sh` (temp repos with a bare remote: no note, a note with `Next:` and `Check:`, a missed save, a save-only commit that must not flag, LOG line on the branch versus on `main`, an active map, `--end` commits). Check: `test.sh` passes, mutation-checked.
3. **session-facts write**: `save` and `fold` (decisions 4 to 6), with fixture cases: add a line; amend today's line; a line already on `main`; a line from yesterday on the branch; after a rebase onto a `main` that gained another session's line; refuse on `main`; first push sets upstream; failed push; fold deletes the note. Check: `test.sh` passes, mutation-checked.
4. **Skills and attributes**: `save-session` (new), `end-session`, `start-session`, `open-pr` (decisions 8 to 11, 14); `.gitattributes` and `templates/.gitattributes` (decision 12), confirmed in an `Install-Workflow.ps1 -DryRun`; GLOSSARY's Session note entry gains the location. Check: wording review against 39 and this spec; home's copies refreshed with `copy-skills` after merge.
5. **Check and close**: a session started in home runs `/start-session Workflow`, makes a small docs change, `/save-session`, `/clear`, `/start-session Workflow` again (the next step comes from the note, nothing re-explained), then `/open-pr` (rebased) and `/end-session` (note folded and deleted). Bundle record line; P1-h `live`; "Working from home" guide updated; judging rows added as the next 5 sessions finish.

## Done when

- [ ] Both `test.sh` files pass, mutation-checked.
- [ ] The ticket 5 session works as described, and no session note reaches `main`.
- [ ] A project with no `session-facts` installed still starts and ends a session through the fallback.
- [ ] Bundle record line; `CHANGELOG.md` lines; roadmap `live`. The pass verdict follows once 5 post-live sessions have finished.

## Not doing

- The `/end-session` lesson question and idea offer, retiring STATUS and HANDOFF with the v1 migration, the README pointer (39 stage 2).
- Idea counts, the `core.hooksPath` check, seed-version changes, `sync-main`, the markers row (decision 3's deferred lines).
- The home status page (39 stage 3).
- A separate module for the map frontier: it stays in `session-facts` until a second caller needs it.
