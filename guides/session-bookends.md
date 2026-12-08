# Session bookends

Every session starts and ends the same way, and `/clear` is safe at any point because the state is in files. Module row: [systems map](systems-map.md#3-modules).

## What it is

| Piece | Where | Job |
|---|---|---|
| Session note | `workspace/sessions/<branch, / replaced by ->.md` in the project | About 15 lines per branch: scope, status, files, checks, open questions, one `Next:` and one `Check:` line. Template: `skills/session-facts/session-note.md` |
| `session-facts` | `skills/session-facts/` (a script folder, not a skill) | The only code that reads or writes the note and the LOG line. Reads: branch, PRs, note, `missed_save`. Writes: `save` and `fold` (commit and push). [README](../skills/session-facts/README.md) |
| `/start-session` | `skills/start-session/` | Picks the session project, reads its rules, calls `session-facts` once, proposes the next step |
| `/save-session` | `skills/save-session/` | Writes the note and the day's LOG line, commits, pushes, says "Safe to clear." |
| `/end-session` | `skills/end-session/` | PR open or merged: folds the note into one LOG line and deletes the note. Otherwise saves (`/save-session`'s steps) and says the work continues |
| LOG line | `docs/LOG.md`, one `## YYYY-MM-DD: words` line per session | The permanent record of a session; the note is the temporary one |
| Home | the starting folder (`AGENTS.md` with an `## Other repos` table) | `/start-session <name>` picks the session project from it. All git commands use that project's path |

Not built yet: home `status` (P3 Session bookends). `/end-session` asks the lesson question and offers the idea capture (P3-e). Markers rows do not come from `/end-session`: home's markers sweep writes them (P2-b, [ADR 0025](../docs/adr/0025-build-first-trial-from-p5-markers-from-a-sweep.md)).

## Why

One note per branch, in git, so a new session or a new worktree can pick up without chat history. Decision: [ADR 0018](../docs/adr/0018-session-note-per-branch.md), ticket [39](../workspace/archive/maps/toolbox-roadmap/decisions/39-session-bookends.md). Without it, STATUS files go stale and the next session guesses.

## How to use it

```mermaid
flowchart LR
  S["/start-session"] --> W["work + /open-pr"]
  W -. "before /clear" .-> V["/save-session"]
  V -.-> W
  W --> E["/end-session"]
```

1. **Owner:** `/start-session` (add a repo name or short from home's table, e.g. `/start-session wf`; with a table and no name the agent asks). The agent prints `Session project: <name> (<path>)`, reads the project's `docs/agents/workflow-settings.md` (and `AGENTS.md` if the session started elsewhere), runs `session-facts` once, and reports in under 10 lines: branch current or behind, a dirty clone, open PRs, `missed_save`, and a proposed next step. The next step is the first that applies: the note's `Next:`, a note on another branch (`other_note`), an active map's frontier, the top LOG line. **Owner** confirms the step before work starts.
2. **Work** on a branch, never `main`. Open PRs only with `/open-pr`.
3. **Owner, any time:** `/save-session`, for example before a `/clear`. The agent writes the note (updating it if one exists) and the LOG words for the whole day so far, runs `session-facts save`, shows the `commit:` and `push:` lines and ends with "Safe to clear." On `main` or a detached HEAD it first makes a `chore/<slug>` branch. A second save on the same day replaces that day's LOG line.
4. **Owner:** `/end-session` when the work is done. The agent runs `session-facts --end` (branch, `dirty`, `pr_state`, one `commit:` per commit since the last LOG line) and runs `test_command` if code changed.
   - `pr_state` is not `open` or `merged`: it runs `/save-session` and says the work continues.
   - `open` or `merged`: it writes the final LOG line (names `PR #n` and any ADRs), updates `status_file` and `handoff_file` only if the project names them, then runs `session-facts fold`: deletes the note, commits `docs: end of session`, pushes. After a merge, that commit goes in a small docs PR through `/open-pr`.
   - It ends with the reminders that apply (platform extras, phase-end review and branch sweep, `/vault-note`, `/day-log`).

**If the note or STATUS disagrees with git or the platform, trust git and the platform.** `/start-session` says which one disagreed.

## How to configure it

| Setting | Default | Effect |
|---|---|---|
| `log_file` | `docs/LOG.md` | Where `session-facts` reads and writes the LOG line. In `skills/settings/defaults.md` |
| `test_command` | the project's | `/end-session` runs it when code changed |
| `status_file`, `handoff_file`, `phase_file`, `plan_file` | unset | Only when named in `docs/agents/workflow-settings.md` and the file exists: `/start-session` reads them, `/end-session` rewrites them |
| `main_branch`, `pr_list_command` | the project's | `session-facts` takes `main` from git and only compares the setting; without `session-facts`, `pr_list_command` gives the PR state |
| `vault_folder` | unset | Turns on the `/vault-note` and `/day-log` reminders |

Only `log_file` is in the defaults file today; the rest are read from the project's `workflow-settings.md` (moving them is a [REFACTOR](../docs/REFACTOR.md) entry). Full list: [CUSTOMISING.md](../CUSTOMISING.md).

## How to tell it's working

- After a save: `workspace/sessions/<branch>.md` exists, a `docs: save session` commit is pushed, and `docs/LOG.md` has a `## <today>:` line at the top.
- After `/end-session` on an open or merged PR: the note is gone and the LOG line names the PR.
- `sh skills/session-facts/session-facts.sh .` prints the facts in about 3 seconds. `missed_save: yes` means commits landed after the last save: the last session may have ended without one.
- Fixture test: `sh skills/session-facts/test.sh` (a few minutes on Windows); every line must start `ok`.
