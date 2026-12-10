# P2-i Idea batch

Status: agreed 2026-12-03 (grilling, two rounds, 15 questions)
Roadmap: [P2-i](../../../roadmap.md). Builds the rest of decision ticket [41 Idea routing](../../../archive/maps/toolbox-roadmap/decisions/41-idea-routing.md) on top of P1-k's capture (home's `scripts/idea`) and P2-b's commit helper (home's `scripts/main-commit`).

## Why

Capture works: `/idea <text>` lands a dated line in home's `inbox/<machine>.md` at zero model tokens. Nothing moves those lines on, so the inbox only grows (14 lines on 2026-12-03, one an exact duplicate). This slice routes them in one approved batch, keeps a trail of every move, and surfaces the count at session start.

## What it is

- **Home:** `idea --list`, `--check` and `--clear`, and the safe removal they need in `main-commit`.
- **Toolbox:** the `idea` skill's no-text form becomes the batch; a new `ideas_file` setting; `/start-session` pushes, counts and offers the batch.

## Decisions

1. **Scope.** One spec, three tickets. Prompt hooks for agents other than Claude Code stay fog and move to the P2 refresh (no other agent is in use yet).
2. **`/idea` with no text runs the batch.** `--count` stays as a script mode; `/start-session` is its caller (decision 11).
3. **The batch is a fresh-context subagent** started by the `idea` skill's no-text branch, on the agent's lightest model tier, written `light` in the skill (Haiku for Claude Code; the matching small model elsewhere). The toolbox's model-choice setting replaces the word when it exists. Its load list is the skill's contract, and it loads nothing else:
   - the inbox lines (`sh scripts/idea --list`, decision 9);
   - per target repo: the `##` headings of its `ideas_file`; the Decisions and Fog sections of each active `workspace/maps/*/map.md`; the title and Status line of each ticket under `workspace/specs/*/03-tickets/` that is not done.

   It returns only the proposal table (decision 4). The main session shows it, takes the owner's answer, and applies it.

   **Tier trial:** each `## Log` line records whether the owner changed that row. If the owner changes more than about a third of the rows across the first three batches, the batch moves up to Sonnet (a line in the P2 bundle record either way).
4. **The table.** `# · idea (short) · repo · place · action`. The repo is the capture line's target; the batch doesn't re-decide it. Places: decision ticket, ticket note, fog, backlog (the ideas file), drop. The owner answers `yes` (apply all) or edits rows by number: `3 drop: <reason>`, `5 hold`, `7 -> backlog`. A row that creates a decision ticket or changes an open ticket's question is marked ⚠ and needs an explicit `N yes`.
5. **Where an idea lands.**
   - **Backlog:** a line under the ideas file's topic heading, ending in its origin `(idea YYYY-MM-DD · <project>)`.
   - **Ticket note:** appended to the ticket file under `## From the inbox (YYYY-MM-DD)`; lines routed to the same ticket on the same day share the heading.
   - **Fog:** a line in the map's Fog section, with its origin.
   - **Drop:** a line under `## Dropped` with its origin and a reason, never deleted.
   - **Merge:** duplicates (exact or near) become one line carrying every origin, `(idea 2026-12-03 · home; idea 2026-12-03 · home)`, with a `merged` log line.
6. **Every move is logged.** `## Log` at the end of each ideas file gets one line per move, merges and drops included: `YYYY-MM-DD · <idea, short> · inbox -> <file>[#heading] · <why>[ · changed]`. Undo is reverting the batch's commit in that repo.
7. **`ideas_file` setting.** Default `workspace/ideas.md` in `skills/settings/defaults.md`; Workflow sets `notes/ideas.md`. The batch creates a missing file with `## Ideas`, `## Log` and `## Dropped`, and adds `## Log` and `## Dropped` to an existing file that lacks them the first time it touches it. Old struck-through lines stay; Workflow's header line changes to "drops go to `## Dropped` with a reason".
8. **Commits.** One commit per repo the batch touches. The session project's changes go on the current session branch. Every other repo gets a `chore/ideas-YYYY-MM-DD` branch, pushed, with a PR on the `fast` track; the owner merges. Nothing is committed to any `main`, except home's `inbox/` through `main-commit`.
9. **Clearing the inbox.** Only after every destination commit has succeeded, the routed lines (dropped and merged ones included; held ones not) are removed with `sh scripts/idea --clear <file of lines>`: each listed line is removed from whichever `inbox/*.md` holds it, one `main-commit` change per inbox file. A line not found is an error before anything is written. The removal is applied to the file as it stands inside `main-commit`'s compare-and-swap loop, so an idea captured during the batch is never lost. This refines 41's "one `main-commit replace`": a `replace` built before the loop would drop that idea. `idea --list` prints the inbox lines, one per line, each prefixed by its file.
10. **`idea --check <ideas file>...`** exits 1, naming the line, when:
    - a line the `## Log` names, under a topic heading or `## Dropped`, has no `(idea YYYY-MM-DD · <project>)` origin;
    - a `## Log` line's destination file or heading doesn't exist;
    - a `## Dropped` line has no reason.

    Lines the log doesn't name are grandfathered. The batch runs it on every ideas file it changed before committing; exit 0 is required.
11. **`/start-session` surfacing.** When home's `scripts/idea` exists, the skill (not `session-facts`, which stays home-neutral) runs `sh scripts/idea --push` then `--count`, and prints one line, `Ideas: Workflow 10 · my-app 2 · home 2`. When the session project has 5 or more, it offers `/idea`.
12. **Ageing.** An idea's age is its origin date only; undated lines are never aged. The batch offers backlog lines older than 60 days as keep / drop rows. The 5 and the 60 are values decision 09's evidence may tune.

## Tickets

One file each in [`03-tickets/`](03-tickets), each with its own Sonnet implementer, branch and PR. Implementers don't edit shared backlog files (`docs/REFACTOR.md`); the main session does that after merge.

1. **Home check and clear** (home): decisions 9 and 10. First.
2. **Toolbox batch** (Workflow): decisions 2 to 8 and 12. Blocked by ticket 1.
3. **Start-session ideas line** (Workflow): decision 11. Independent.

## Done when

- [x] Ticket 1 merged; `idea-test.sh` and `main-commit-test.sh` pass, mutation-checked.
- [x] Tickets 2 and 3 merged; `lint-skills` and the settings test pass.
- [x] Check: the first real batch over the 2026-12-03 inbox ran: one table, the owner's answer applied, `idea --check` exit 0 on every ideas file touched, the duplicate merged, the routed lines gone from the inbox and the held ones still there.
- [x] P2 bundle record line; roadmap row P2-i `live`.

## Not doing

- Prompt hooks for other agents (fog, P2 refresh).
- Platform routes (GitHub issues, DevOps work items): 41's optional per-repo extra.
- An end-of-day trigger for the batch (decision 39's call).
- Migrating old struck-through ideas into `## Dropped`.
