# session-facts

A shared script folder, not a skill: it has no `SKILL.md`, and other skills call it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It is the **session-state module**: the only script that reads or writes the **session note** and the LOG line. The model writes the words; the script does the mechanics. `/start-session`, `/save-session` and `/end-session` call it. Spec: [P1-h Session note](../../workspace/archive/specs/p1-h-session-note/spec.md).

It needs POSIX `sh`, `git`, `awk` and `sed`, all of which come with Git for Windows, and [`repo-facts`](../repo-facts/README.md) beside this folder (`../repo-facts/repo-facts.sh`). It reads the LOG path from the `log_file` setting through the [settings module](../settings/README.md) (a sibling folder; default `docs/LOG.md` in its `defaults.md`; missing module: exit `1`). Every `docs/LOG.md` below means that file.

**Keep identical:** the session-project paragraph (from `**Session project:**` to its first `git -C <path>`.) lives inline in `/save-session`, `/end-session` and `/open-pr` and must stay word for word the same, so change it in all three; `tools/lint-skills` fails when they differ.

## Usage

```text
sh skills/session-facts/session-facts.sh <path> [--end] [--no-fetch]         # read
sh skills/session-facts/session-facts.sh <path> save --note <file> --log <text>   # write: see below
sh skills/session-facts/session-facts.sh <path> fold --log <text>
```

- `<path>`: any folder inside the repo; its top level is used.
- `save` and `fold` never fetch and never ask the platform: they take the branch from `git symbolic-ref` and the main branch from `repo-facts <path> default-branch`.
- Output lines pass `repo-facts`' `main_branch_note` through when the settings file's `main_branch` disagrees with git; `note:` is only ever the session note.
- The read call runs `repo-facts <path> summary` once (one fetch of `origin`) and writes nothing. Run it once per session. `--no-fetch` is passed through to `repo-facts` and skips that fetch (use it when the branch was just fetched, as `/open-pr` has); read only, `save` and `fold` refuse it (exit `2`).
- The read call's exit codes: `0` done; `1` not a git repo, or `repo-facts` missing or failing (stderr says why); `2` usage error. `save` and `fold` are below.

## Output

Every line of `repo-facts`' summary first, unchanged and in its order (see its README), then:

```text
log: ## 2026-12-01: P1-h ticket 03, session-facts read
log_on_main: no
note: workspace/sessions/feature-p1-h-session-note.md
next: write the README.
check: sh skills/session-facts/test.sh
missed_save: yes
map: workspace/maps/my-effort/map.md: 02, 05
```

On a branch with no note (such as `main` after a session saved from a worktree), `note: none` is followed by the newer branches that hold one:

```text
note: none
other_note: feature/p1-i-checks: ticket 05 on this branch.
```

| Line | Meaning |
|---|---|
| `log` | the top LOG line: the first `## ` line of `docs/LOG.md` in the working tree; `none` when there is no LOG or no line |
| `log_on_main` | `yes` when that exact line is in `origin/<main_branch>:docs/LOG.md`, else `no`; left out when `log` is `none` |
| `note` | the session note's path, `workspace/sessions/<branch with / replaced by ->.md`, or `none` (also when HEAD is detached) |
| `next`, `check` | the note's first `Next: ` and `Check: ` lines, without the label; `-` when the note has none. Only when there is a note |
| `other_note` | only when `note` is `none`: one `other_note: <branch>: <Next line or ->` line per branch in `newer_branches` whose `origin/` copy holds its own session note, newest first. A session saved from another worktree, or before the clone switched branch, is found this way; no line when none has a note |
| `missed_save` | only `missed_save: yes`, when this branch has commits after the last commit that touched the note that touch something beyond the note and `docs/LOG.md`. Merges, and the commits a merge brings in, are skipped (`--first-parent --no-merges`). Left out when the note was never committed |
| `map` | one line per active map, `workspace/maps/<effort>/map.md` whose `Status:` is not `closed`: `<path>: <frontier>`, the decision numbers whose `Status:` is `open` and whose `Blocked by:` numbers are all `resolved`, or `-` when there are none. No line without an active map |
| `commit` | `--end` only: one `commit: <short hash> <subject>` line per commit since the last commit that changed `docs/LOG.md` (since `origin/<main_branch>` when none did), oldest first, merges skipped |

Uncommitted work is `repo-facts`' `dirty` count, not a second list. Lines `repo-facts` adds later (such as `pr_state`) pass through with no change here.

## save and fold

```text
sh skills/session-facts/session-facts.sh <path> save --note <file> --log <text>
sh skills/session-facts/session-facts.sh <path> fold --log <text>
```

`save` and `fold` are the only commands that write: the note, the LOG line, a commit and a push. The read call never does. The model writes the words; the script does the mechanics.

- `--log <text>` is the words only. The script writes `## <today>: <text>` (so a `(7)` session counter is not kept: write it into the words if wanted). Today is `date +%F`; `SESSION_FACTS_TODAY=YYYY-MM-DD` overrides it (the tests use this).
- **Refuses** on `main_branch` and on a detached HEAD: exit `1`, stderr says to branch first, nothing is written.
- **The LOG rule** (both commands, in `docs/LOG.md`): the first `## ` entry that is not in `origin/<main_branch>:docs/LOG.md` is the branch's own. When it starts `## <today>:` or `## <today> (`, that line is replaced (an amend is a new commit that edits the line; never `git commit --amend`, never a force push). Otherwise a new line goes in at the top, below the header (the title and its intro), one blank line between entries. A line already on main is never rewritten. Skipping the lines already on main is what keeps a rebased branch right: after a rebase onto a main that gained another session's line, that line stays untouched and this branch's own line is the one amended. No `docs/LOG.md`: one is created with a minimal header (`# Log` and an intro line). The repo's `merge=union` attribute keeps both sessions' lines through a rebase.
- **`save`** copies `--note <file>` to `workspace/sessions/<branch with / replaced by ->.md` (creating the folder), applies the LOG rule, stages and commits only those two paths as `docs: save session` (other dirty or staged files stay as they are). When neither path changed, no empty commit is made: `commit: none`.
- **`fold`** applies the LOG rule, deletes the note (fine when it is absent), and commits the note's removal and the LOG as `docs: end of session`.
- **Push**, after the commit in both: `git push -u origin <branch>` when the branch has no upstream, plain `git push` otherwise. A failed push does not fail the command: the commit is kept, the exit code is `0` and the output says so. It also pushes when `commit: none` (an earlier commit may be unpushed).

Output, always two lines:

```text
commit: 3f9a1c2 docs: save session
push: ok
```

| Line | Meaning |
|---|---|
| `commit` | `<short hash> <subject>`, or `none` when nothing changed |
| `push` | `ok`, or `failed (<why>)` with the reason on one line (git's `rejected`, `fatal` or `error` line) |

Exit codes: `0` done (also when the push failed); `1` not a git repo, `repo-facts` failing, or a refusal on `main_branch` or a detached HEAD; `2` usage error: no `--note` or no `--log` where required, a `--note` file that does not exist, an unknown command, an option that does not belong to the command.

## The session note

`session-note.md` in this folder is the template: about 15 lines under five headings (Scope and decisions, Status and next, Files and tree, Checks run, Open questions), with one `Next: ...` line and one `Check: ...` line. `Check:` holds the check itself for a small change, or the path to the ticket or spec that holds it. Point to facts git or the platform hold; never copy them in.

**Fallback** without this folder: read the note and `docs/LOG.md` by path, and write them with plain `git`.

## How to tell it's working

- `sh skills/session-facts/test.sh` builds throwaway repos with a bare remote in a temp folder and prints one `ok` or `FAIL` line per check (62 checks, about 70 s on Windows). It covers the pass-through of every `repo-facts` line, no note, newer branches with and without their own note (`other_note`), a note with `Next:` and `Check:`, a missed save, a save-only commit and a LOG-only commit that must not flag, a merge of `main` that must not flag, the LOG line on the branch versus on `main`, active, closed and status-less maps with their frontier, `--end` commits, no LOG, and the usage and repo errors; for `save` and `fold`: a new LOG line, an amend (a new commit, never `--amend`), nothing changed, a line already on `main`, yesterday's line, a rebase onto a `main` with another session's line, the refusals on `main` and a detached HEAD, the first push setting the upstream, a failed push, only the note and LOG committed, no LOG file, fold deleting the note, and the usage errors.
- Mutation check, done when built: breaking any one rule (the amend-today test, the on-`main` test, the insert position, the upstream choice, the push-failure exit code, the note's path, the fold deletion, either refusal, the commit paths, `commit: none`, the top LOG line, comparing with `origin/<main_branch>`, the note's file name, the `Next:` line, the `other_note` call, its note-exists skip and its `Next:` text, either exclusion or the merge skip in `missed_save`, the closed-map skip, the open-only frontier, the blockers, the `--end` order or range) fails a check.
- On a real repo: `sh skills/session-facts/session-facts.sh .` prints the summary plus the session lines in about 3 s.
