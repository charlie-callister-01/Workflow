# P4-b Refit and migrations

Status: agreed 2026-12-10 (grilling, two rounds, 8 questions)
Roadmap: P4 Refit and migrations. From: [decision 23](../../archive/maps/toolbox-roadmap/decisions/23-update-workflow.md#answer) / [0012](../../../docs/adr/0012-refit-updates-with-migrations.md), as amended by [0027](../../../docs/adr/0027-refit-mechanics-in-sh-no-start-session-line.md); P3-f decision 1 (STATUS and HANDOFF go); architecture review 2026-12-04 (candidates 3, 4). Depends on P3 (done). The P3 phase-close `/code-review max` findings join as `fix/` tickets.

## Why

Projects primed before v2 (Fitness-App at `61d2625`, and another personal project) still carry toolbox skill copies (Fitness-App a retired `ship` copy), a `CLAUDE.md` shim, STATUS and HANDOFF. Refit has only its merge path: nothing brings a primed project forward, and nothing can move, rename or delete a project file. `Install-Workflow.ps1` is its own copier beside `distribute`, and the toolbox still ships STATUS and HANDOFF.

## What it is

1. **`distribute --target project`**: the distribution module's third target, plan then apply, copying `templates/`, the platform files and `.githooks/` with the installed policy module into a project, never overwriting a file that exists (refit's merge handles those). No skill copies in projects (06, 35). `tools/Install-Workflow.ps1` becomes a thin launcher over it, like `Install-GlobalSkills.ps1`.
2. **Migrations**: toolbox files `migrations/NNNN-<slug>.md`: what and why, applies from (version) and to which projects, prose steps the agent carries out (`git mv` for renames), a `Check:` shell command, a rollback. One commit each, oldest first.
3. **Refit's update path** (decision 23 points 2-5, 9, 11): a shared `sh` script folder (`skills/refit/`) lists the toolbox changes and pending migrations since the project's version, runs each migration's `Check:` before (already applied: skip) and after, and three-way merges changed templates into `.scratch/workflow-update/` with `git merge-file` (base = template at the project's version, theirs = template now, ours = the project's file), reporting clean merges and conflicts. `/refit-workflow`'s update path wraps it: shows the result, asks conflict and migration questions, commits one per migration then one for the template merge, one PR, moves the version forward last.
4. **The v2 migrations** (decision 23 point 8 a-c, plus P3-f): (a) drop toolbox skill copies in `.claude/skills/` (name matches a toolbox skill or carries the `[wf` stamp; project-only skills stay); (b) drop a `CLAUDE.md` whose whole content is `@AGENTS.md`, else a merge question; (c) add the `agents:` line; (e) STATUS and HANDOFF removed: copy STATUS's "Next action" into a session note on the refit branch, delete both files, drop `status_file` and `handoff_file`.
5. **Toolbox clean-up**: `templates/docs/STATUS.md` and `HANDOFF.md`, the installer lines that copy them, `setup-workflow` creating them, `day-log` reading STATUS's "Next action", the prose in `SETUP.md`, `USING.md`, `DEVELOPING.md`, `templates/docs/agents/issue-tracker.md` and the `settings` README. The authoring rule (decision 23 point 10) goes into `DEVELOPING.md`: a change that moves, renames or deletes a project file, or retires a setting, ships its migration in the same PR.

## Decisions

1. **Preset to seed waits for Seeds.** Migration (d) of decision 23 (map `preset:` to a seed, write `## Seeded from`, retire `preset:` and `workflow_version`) ships in the Seeds slice through this slice's mechanism. Refit is usable before Seeds lands.
2. **`sh`, not PowerShell** (amends 0012 / point 11; [0027](../../../docs/adr/0027-refit-mechanics-in-sh-no-start-session-line.md)): the mechanics are a shared `sh` script folder with a fixture `test.sh`, like every script folder since 0024. PowerShell stays only as thin launchers.
3. **Fitness-App is the refit target** for P4's Finish: oldest seed and the retired `ship` copy, so it runs the most migrations. Public repo: refit writes only neutral process files.
4. **Agent follows, script checks**: a migration's steps are prose the agent carries out (they need judgment, such as "is this `CLAUDE.md` only `@AGENTS.md`?"); the script lists them and runs each `Check:`. No per-migration `apply.sh`.
5. **`workflow_version` is the version** until Seeds: the merge base, the start point for changes and migrations, moved forward last. Seeds' migration turns it into `## Seeded from`.
6. **No `/start-session` "toolbox: N changes" line** (amends 0012 / point 7): home's `sweep` already shows "seed behind the toolbox" per repo, and the line would need the toolbox path inside every project.
7. **Project target copies templates only and never overwrites**; no `--force`. A fresh re-prime is refit's re-seed path.
8. **Spec then tickets**, one PR per ticket.

## Tickets

| # | Ticket | Depends on |
|---|---|---|
| 01 | `distribute --target project` (decision 7) and `Install-Workflow.ps1` as a thin launcher; `distribute` README and `test.sh` cases (plan, apply, existing file skipped, `.githooks` with policy module) | - |
| 02 | `migrations/` format (`migrations/README.md`, template) and `skills/refit/` listing pending migrations and running their `Check:` lines; README, `test.sh` | - |
| 03 | `skills/refit/` three-way template merge into `.scratch/workflow-update/` with `git merge-file`, clean and conflict report; `test.sh` cases | 02 |
| 04 | The v2 migrations (a), (b), (c), (e) as `migrations/0001-...` onward, each with Check and rollback, tested on fixture projects | 02 |
| 05 | `/refit-workflow` update path wired to 02-04 (decision 23 points 5, 9); authoring rule in `DEVELOPING.md` | 01, 03, 04 |
| 06 | Toolbox STATUS/HANDOFF clean-up (What it is, 5) | 04 |
| 07 | Real run: refit Fitness-App to v2 on a branch, one PR there | 05, 06 |

## Check

Check: `sh skills/distribute/test.sh`, `sh skills/refit/test.sh` and `sh tools/lint-skills` pass; `grep -rn "STATUS.md\|HANDOFF.md" templates skills tools SETUP.md USING.md DEVELOPING.md` finds only migration files. Then the real run: `/refit-workflow` in Fitness-App opens one PR with one commit per migration, no `.claude/skills/ship`, no STATUS or HANDOFF, and `workflow_version` moved to the toolbox's commit.

## Done when

- [ ] The Check above passes and its output is in the PRs.
- [ ] Fitness-App's refit PR is open for the owner (P4 Finish, half).
- [ ] Roadmap row P4 Refit and migrations marked done; ADR 0027 accepted.

## Not doing

- Preset to seed, `## Seeded from`, deleting `presets/` (Seeds slice).
- A `/start-session` toolbox-changes line (decision 6).
- `--force` overwrite in the project target (decision 7).
- Upstream sources as a list (candidate idea, still not decided; stays in `notes/ideas.md`).
- Refitting the other primed personal project (after Fitness-App, its own session).
