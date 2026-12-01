# session-facts

A shared script folder, not a skill: it has no `SKILL.md`, and other skills call it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It is the **session-state module**: the only script that reads or writes the **session note** and the LOG line. The model writes the words; the script does the mechanics. `/start-session`, `/save-session` and `/end-session` call it. Spec: [P1-h Session note](../../workspace/specs/p1-h-session-note/spec.md).

It needs POSIX `sh`, `git`, `awk` and `sed`, all of which come with Git for Windows, and [`repo-facts`](../repo-facts/README.md) beside this folder (`../repo-facts/repo-facts.sh`).

## Usage

```text
sh skills/session-facts/session-facts.sh <path> [--end]
```

- `<path>`: any folder inside the repo; its top level is used.
- The read call runs `repo-facts <path> summary` once (one fetch of `origin`) and writes nothing. Run it once per session.
- `save` and `fold` (the only commands that write: the note, the LOG line, a commit and a push) come in P1-h ticket 04.
- Exit codes: `0` done; `1` not a git repo, or `repo-facts` missing or failing (stderr says why); `2` usage error.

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

| Line | Meaning |
|---|---|
| `log` | the top LOG line: the first `## ` line of `docs/LOG.md` in the working tree; `none` when there is no LOG or no line |
| `log_on_main` | `yes` when that exact line is in `origin/<main_branch>:docs/LOG.md`, else `no`; left out when `log` is `none` |
| `note` | the session note's path, `workspace/sessions/<branch with / replaced by ->.md`, or `none` (also when HEAD is detached) |
| `next`, `check` | the note's first `Next: ` and `Check: ` lines, without the label; `-` when the note has none. Only when there is a note |
| `missed_save` | only `missed_save: yes`, when this branch has commits after the last commit that touched the note that touch something beyond the note and `docs/LOG.md`. Merges, and the commits a merge brings in, are skipped (`--first-parent --no-merges`). Left out when the note was never committed |
| `map` | one line per active map, `workspace/maps/<effort>/map.md` whose `Status:` is not `closed`: `<path>: <frontier>`, the decision numbers whose `Status:` is `open` and whose `Blocked by:` numbers are all `resolved`, or `-` when there are none. No line without an active map |
| `commit` | `--end` only: one `commit: <short hash> <subject>` line per commit since the last commit that changed `docs/LOG.md` (since `origin/<main_branch>` when none did), oldest first, merges skipped |

Uncommitted work is `repo-facts`' `dirty` count, not a second list. Lines `repo-facts` adds later (such as `pr_state`) pass through with no change here.

## The session note

`session-note.md` in this folder is the template: about 15 lines under five headings (Scope and decisions, Status and next, Files and tree, Checks run, Open questions), with one `Next: ...` line and one `Check: ...` line. `Check:` holds the check itself for a small change, or the path to the ticket or spec that holds it. Point to facts git or the platform hold; never copy them in.

**Fallback** without this folder: read the note and `docs/LOG.md` by path, and write them with plain `git`.

## How to tell it's working

- `sh skills/session-facts/test.sh` builds throwaway repos with a bare remote in a temp folder and prints one `ok` or `FAIL` line per check (24 checks, about 30 s on Windows). It covers the pass-through of every `repo-facts` line, no note, a note with `Next:` and `Check:`, a missed save, a save-only commit and a LOG-only commit that must not flag, a merge of `main` that must not flag, the LOG line on the branch versus on `main`, active, closed and status-less maps with their frontier, `--end` commits, no LOG, and the usage and repo errors.
- Mutation check, done when built: breaking any one rule (the top LOG line, comparing with `origin/<main_branch>`, the note's file name, the `Next:` line, either exclusion or the merge skip in `missed_save`, the closed-map skip, the open-only frontier, the blockers, the `--end` order or range) fails a check.
- On a real repo: `sh skills/session-facts/session-facts.sh .` prints the summary plus the session lines in about 3 s.
