# P2-b Evidence

Status: agreed 2026-12-03 (grilling, three rounds, 16 questions)
Roadmap: [P2-b](../../../roadmap.md). From decision ticket [09 Evolution loop and evidence](../../../archive/maps/toolbox-roadmap/decisions/09-evolution-loop.md) and [decision 0019](../../../../docs/adr/0019-trials-per-module-weekly-review.md), both amended here (decisions 1 and 2). Uses P1-a's [marker reader](../../../../skills/marker-reader/README.md). Shares a home helper with P2-e Home upkeep (decision 7).

## Why

Every later evaluation needs numbers from before it starts. Claude Code keeps transcripts for 30 days, so unless a row per session is saved, the baselines that P5's trials will need are lost. This slice starts collecting those rows now and sets up the trial-file format and index. Trials themselves wait until P5.

## What it is

- **Toolbox (this repo):** the trial template `notes/trials/_template.md`, `notes/trials.md` as an index, a P2 bundle record, the roadmap and ADR edits. Documentation only.
- **Home:** `scripts/main-commit`, a shared helper that commits straight to home's `main`, split out of `scripts/idea`; `scripts/main-paths`, the one list of folders allowed on `main`; and `scripts/markers`, the hand-run sweep that writes one row per home session to `markers/<machine>.tsv`.

## Decisions

1. **Build first, trial later** (amends 0019). P2 to P4 modules go live the way P1's slices did: no trial gate, one line per slice in a bundle record per phase (what changed, the check that showed it works, any problem). Proper trials (trial file, pass condition, keep / tune / drop) start at P5 Evolution, using the baselines the markers sweep has collected meanwhile. Recorded in a new ADR that amends 0019.
2. **Markers come from a sweep, not from `session-facts --end`** (amends 09 point 3). Writing at session end misses sessions that end with `/save-session` and `/clear`, undercounts the session still running, and adds a commit to home's `main` every session. `session-facts` does not change.
3. **What the sweep reads.** Only home's transcript folder under `~/.claude/projects/` and those of home's worktrees. Other folders on the machine hold sessions outside this setup and are never read. A session started directly inside a project gets no row.
4. **Where it lives.** `scripts/markers` in home (private, like `scripts/idea`), POSIX `sh`, calling the installed `.agents/skills/marker-reader/marker-reader.sh`; fixture test `scripts/markers-test.sh`.
5. **The file.** `markers/<machine>.tsv` (lowercased hostname, as in `inbox/`), append-only, one row per session, tab-separated with a header row: the marker reader's columns in its order, then `project` and `flow`. `flow` is `n/a` until P4 Routing is live. Decision 09's "modules on", "skills used" and "peak context %" wait until a P5 trial needs them.
   - Added 2026-12-08 (P3-g): the reader appends `wall_min` and `active_min` after `sub_tokens`, so home's `project` and `flow` now follow them ([reader README](../../../../skills/marker-reader/README.md)).
6. **Rows.**
   - The session id is the key: a session already in the file is never added again.
   - A transcript changed in the last 60 minutes is treated as still running and left for the next sweep. That includes the session running the sweep.
   - `project` is the name from the transcript's first `Session project:` line, or `-` when there is none.
   - The marker reader's `n/a` rows are kept: a gap shows.
7. **The shared commit helper**, also used by P2-e (`machines/<machine>.md`):

   ```text
   sh scripts/main-commit append  <path> <line> -m <message>   # append one line to <path> (created if missing)
   sh scripts/main-commit replace <path> <file> -m <message>   # set <path> to <file>'s contents
   sh scripts/main-commit push                                  # push queued commits
   sh scripts/main-commit sync                                  # fetch and bring local main level with origin (no output)
   ```

   - It commits straight to local `main` with the plumbing now in `scripts/idea`: sync with `origin`, compare-and-swap, 3 tries. It never touches the working tree, except to fast-forward a worktree that has `main` checked out. Then it pushes; a failed push leaves the commit queued on local `main`.
   - It prints one line: `pushed`, `queued: <reason>`, or `unchanged` (a `replace` with the same contents makes no commit). It exits 0 when the commit is written or nothing needed writing, and 1 when nothing could be written, with the reason on stderr.
   - `scripts/main-paths` lists the folders allowed on `main`, one per line (`#` comments): `inbox/`, `markers/`, `machines/`. The helper refuses any other path, and `.githooks/pre-commit` reads the same list instead of its hard-coded `inbox/`.
   - `scripts/idea` keeps its command line and output and calls `main-commit append` underneath. `idea --push` calls `main-commit push`.
   - `replace` commits carry a `main-commit: replace` trailer in their message, and `..` is refused only as a whole path part.
   - P2-e builds it (2026-12-03); P2-b reuses it.
8. **The sweep commits once per run.** All new rows go in one `main-commit append` call per sweep, or one `replace` of the whole file. Ticket 3 picks whichever keeps the helper simpler, without changing the helper's interface.
9. **When it runs.** By hand: `sh scripts/markers`, at least every few weeks (transcripts last 30 days). A reminder line goes in home's `workspace/CONTEXT.md`. No hook, and no `/start-session` step.
10. **Trial template.** `notes/trials/_template.md` with these headings: Module; Project (named generically if private); Markers (one line each: baseline, target, drop if); Usage (always measured); Review by; Results; Opinion (optional, never a marker); Verdict (keep / tune / drop); What was learned. It absorbs `notes/trials/agent-trial-template.md`, which is deleted once its content is folded in.
11. **`notes/trials.md` becomes an index**, one line per trial: module, review by, verdict, link. Its one row (AGENTS.md as the main file, kept 2026-11-23) moves to `notes/trials/agents-md-main-file.md`. The P1 bundle record and the new P2 bundle record get index lines marked "bundle record, no gate".
12. **Roadmap edits.**
    - P2's intro loses "From P2-b on, each new module starts as a trial with a trial file" and points to decision 1.
    - P2-b's row: "P1-h judged against P1-a" and the "weekly review due" line are dropped. The P1-h verdict is already in the bundle record, against the home baseline.
    - P2-h Minimal weekly review merges into P5's "Full weekly review", together with the "weekly review due" line.
    - P2's finish becomes: "the markers file has a row for every home session since P2-b went live, and the trial template exists".
    - P3 and P4's finish lines lose their trial-file and verdict conditions.
    - "How to read this page" and the standing principle on evaluations say trials start at P5.
13. **P2-b's own evaluation**: none beyond its check. P2-b goes live under decision 1, with a line in the P2 bundle record.

## Tickets

One file each in [`03-tickets/`](03-tickets). Ticket 1 is in this repo; tickets 2 and 3 are in home, each on its own branch and PR.

1. **Toolbox docs**: decisions 1, 2 and 10 to 12; the new ADR; the P2 bundle record `notes/trials/p2-module-kit-and-evidence.md`; `CHANGELOG.md` line.
2. **Home commit helper and hook**: decision 7, in home. Reuse: P2-e Home upkeep is building it to this interface (2026-12-03).
3. **Home markers sweep**: decisions 3 to 6, 8 and 9, in home.

## Done when

- [x] Ticket 1 merged: template, index, roadmap and ADR read as decisions 1 and 10 to 12.
- [x] `scripts/main-commit-test.sh`, `scripts/idea-test.sh`, `scripts/pre-commit-test.sh` and `scripts/markers-test.sh` pass in home, mutation-checked.
- [x] A real sweep on this machine wrote a row for every finished home session in the last 30 days, in one commit on home's `origin/main`. A second sweep straight after adds nothing.
- [x] P2 bundle record line; roadmap row P2-b `live`.

## Not doing

- Trials, pass conditions and verdicts (P5).
- The weekly review, its "due" line, and `retro` (P5).
- Rows for other agents, cloud sessions, or sessions started outside home.
- Plan usage %, Actions minutes, "modules on", "skills used".
- Any change to `session-facts` (see below).

## Open from the roadmap row

The P2-b row also carries the refactor backlog's "session-facts fetches and lists PRs when it only needs the branch". This spec's markers no longer touch `session-facts`, so that entry has nothing to share with P2-b. Ticket 1 moves it in the roadmap to a small change after P2-j.
