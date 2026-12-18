# P4-b Refit and migrations

Status: agreed 2026-12-10 (grilling, two rounds, 8 questions); revised 2026-12-18 after a plan review (decision 7 changed, 9-13 added, tickets re-cut).
Roadmap: P4 Refit and migrations. From: [decision 23](../../archive/maps/toolbox-roadmap/decisions/23-update-workflow.md#answer) / [0012](../../../docs/adr/0012-refit-updates-with-migrations.md), as amended by [0027](../../../docs/adr/0027-refit-mechanics-in-sh-no-start-session-line.md); P3-f decision 1 (STATUS and HANDOFF go); decision [43](../../archive/maps/toolbox-roadmap/decisions/43-directory-and-design.md) (`workspace/` replaces `.scratch/`); decision [06](../../archive/maps/toolbox-roadmap/decisions/06-multi-agent-projects.md) point 5 (the `agents:` line); architecture review 2026-12-04 (candidates 3, 4). Depends on P3 (done) and P4-a (done).

## Why

Projects primed before v2 (Fitness-App at `61d2625`, and another personal project) still carry toolbox skill copies (Fitness-App a retired `ship` copy), a `CLAUDE.md` shim, STATUS, HANDOFF and `.scratch/`. Refit has only its merge path: nothing brings a primed project forward, and nothing can move, rename or delete a project file. Hook fixes (P4-a) have no way into a project. `Install-Workflow.ps1` is its own copier beside `distribute`: which file goes where lives only in its `if` lines, it copies from the toolbox working tree, and the toolbox still ships STATUS and HANDOFF.

## What it is

1. **One file list, `templates/files.txt`**: one row per project file, `<kind> <source> <destination> [condition]`. Kind is **owned** (the toolbox's: replaced on every install, never edited in the project: `.githooks/*` with the policy module, `docs/agents/platform.md`, `tools/New-AzurePr.ps1`, `tools/Export-StandaloneHtml.ps1`) or **seeded** (the project's after the first copy: `AGENTS.md`, `CLAUDE.md`, `docs/agents/*` other than `platform.md`, `docs/LOG.md`, `.gitattributes`, the `full` preset's PLAN, phase and ADR templates). Conditions are `preset=<p>` and `platform=<p>`, nothing else. Install, update and (later) Seeds all read this list; no copier keeps its own.
2. **`distribute --target project`**: the distribution module's third target, plan then apply, from `origin/main` via `git archive` like the other targets. `distribute.sh` checks its arguments and hands the project target to a sibling `project.sh` early; what both need (extract from a ref, the manifest plan and apply) moves to a shared `lib.sh`, so `distribute.sh` gains no project branches and stays under 500 lines. Owned files follow the skills rules: a committed manifest `docs/agents/.distribute-manifest` (one line per owned file) and `copy`/`replace`/`remove` plan lines. Seeded files are copied only when missing (`copy`, else `skip: exists`). It stages the hooks executable and sets `core.hooksPath` as the installer does today, and prints `workflow_version: <the origin/main sha it extracted>`. `tools/Install-Workflow.ps1` becomes a thin launcher, like `Install-GlobalSkills.ps1`. No skill copies in projects (06, 35): `-Skills` goes.
3. **Update is the same target with a base**: `distribute --target project --base <version>` reads `files.txt` at both refs (a fixed table stands in for versions older than the file, reproducing `Install-Workflow.ps1`'s mapping) and, for each seeded file the toolbox changed since the base, three-way merges with `git merge-file` (base = the template at `<version>`, theirs = now, ours = the project's file) into `workspace/refit/update/`, printing `merge-clean:` or `conflict:` per file. A seeded file whose row is gone prints `retired:` (its migration handles it). Owned files are replaced, as in a fresh install.
4. **Migrations**: toolbox files `migrations/NNNN-<slug>.md`: what and why, prose steps the agent carries out (`git mv` for renames), a `Check:` shell command that passes once the migration is applied, a rollback. A migration is pending when its `Check:` fails; pending ones run in `NNNN` order, one commit each. A migration meant for only some projects says so in its `Check:`.
5. **`skills/refit/`**: a shared `sh` script folder that lists the pending migrations (each `Check:` run in the project) and re-runs one `Check:` after it is applied. Nothing else: template work is `distribute`'s.
6. **Refit's update path** (decision 23 points 2-5, 9, 11): `/refit-workflow` runs `skills/refit/` and `distribute --target project --base <workflow_version> --dry-run`, shows both, asks the migration and conflict questions, then commits one per migration and one for the owned files and template merges, opens one PR, and moves `workflow_version` forward last.
7. **The v2 migrations** (decision 23 point 8 a-c, P3-f, 39, 43): (a) drop toolbox skill copies in `.claude/skills/` (name matches a toolbox skill or carries the `[wf` stamp; project-only skills stay); (b) drop a `CLAUDE.md` whose whole content is `@AGENTS.md`, else a merge question; (c) add `- agents: <list>` under "Who and how" in `docs/agents/workflow-settings.md` (the agents the project expects; ask, default `claude`); (e) STATUS and HANDOFF removed: copy STATUS's "Next action" into a session note `workspace/sessions/<refit branch>.md`, delete both files, drop the `status_file` and `handoff_file` settings; (f) `.scratch/` becomes `workspace/` (`git mv` of the tracked files; `.scratch/archive/` becomes `workspace/archive/`); (g) `.gitattributes` gains `docs/LOG.md merge=union` when missing; (h) `private_terms_file` added where `private_terms_check: on` has none (or a question when no terms file is found).
8. **Toolbox clean-up**: the toolbox stops installing STATUS and HANDOFF in ticket 02 (no `files.txt` rows, templates deleted, `setup-workflow` no longer creating them); the prose goes in ticket 07: `day-log` reading STATUS's "Next action", `SETUP.md`, `USING.md`, `DEVELOPING.md`, `templates/docs/agents/issue-tracker.md`, the `settings` README. `/refit-workflow` uses `workspace/refit/` in place of `.scratch/workflow-refit/`. The authoring rule (decision 23 point 10) goes into `DEVELOPING.md`: a change that moves, renames or deletes a seeded file, or retires a setting, ships its migration in the same PR; a change to an owned file needs none.

## Decisions

1. **Preset to seed waits for Seeds.** Migration (d) of decision 23 (map `preset:` to a seed, write `## Seeded from`, retire `preset:` and `workflow_version`) ships in the Seeds slice through this slice's mechanism, with the `preset=` conditions in `files.txt` replaced. Refit is usable before Seeds lands.
2. **`sh`, not PowerShell** (amends 0012 / point 11; [0027](../../../docs/adr/0027-refit-mechanics-in-sh-no-start-session-line.md)): the mechanics are shared `sh` script folders with fixture `test.sh`, like every script folder since 0024. PowerShell stays only as thin launchers.
3. **Fitness-App is the refit target** for P4's Finish: oldest seed and the retired `ship` copy, so it runs the most migrations. Public repo: refit writes only neutral process files.
4. **Agent follows, script checks**: a migration's steps are prose the agent carries out (they need judgment, such as "is this `CLAUDE.md` only `@AGENTS.md`?"); the script lists them and runs each `Check:`. No per-migration `apply.sh`.
5. **`workflow_version` is the version** until Seeds: the merge base, moved forward last. Seeds' migration turns it into `## Seeded from`. It is always an `origin/main` commit (decision 11).
6. **No `/start-session` "toolbox: N changes" line** (amends 0012 / point 7): home's `sweep` already shows "seed behind the toolbox" per repo.
7. **Never overwrite a seeded file; owned files are replaced** (revised 2026-12-18; was "the project target never overwrites"). Owned files are the toolbox's and byte-tested against their source (`tools/githooks-test.sh`), so a project edit there is a bug. No `--force`; a fresh re-prime is refit's re-seed path.
8. **Spec then tickets**, one PR per ticket.
9. **One file list drives install and update** (2026-12-18): `templates/files.txt`, read at any ref, replaces `Install-Workflow.ps1`'s `if` lines. Over: porting the `if`s to `sh` and rebuilding them in refit, which needs the mapping at the old version too.
10. **Template merges live in the project target, not `skills/refit/`** (2026-12-18): install and update are one operation with an optional base; `skills/refit/` only lists and checks migrations. Over: two scripts writing toolbox files into a project.
11. **Install from `origin/main` and record that sha** (2026-12-18): the installer read the working tree and recorded its `HEAD`, which can be a commit `origin/main` lacks, and so no merge base.
12. **A migration is pending when its `Check:` fails** (2026-12-18): no "applies from (version)" field; `NNNN` sets the order.
13. **The project target is its own file** (2026-12-18): `project.sh` beside `distribute.sh`, sharing `lib.sh`, so the skill targets' tiers, lint, Pocock and beta logic and the project logic stay out of each other's way.

## Tickets

One file per ticket in `03-tickets/` (revised 2026-12-18; the first cut's seven tickets were replaced, none had started).

| # | Ticket | Depends on |
|---|---|---|
| 01 | Prefactor: `distribute`'s extract and manifest code into a shared `lib.sh`, no behaviour change | - |
| 02 | `templates/files.txt` (owned and seeded rows, conditions; no STATUS or HANDOFF rows, both templates deleted; `agents:` line in the settings template); `distribute --target project` through `project.sh` (owned files with a manifest, seeded copied when missing, hooks staged and `core.hooksPath`, `workflow_version:` = the `origin/main` sha); `Install-Workflow.ps1` a thin launcher without `-Skills`; `/setup-workflow` steps 2, 4 and 5 updated | 01 |
| 03 | `migrations/` format (`migrations/README.md`, template) and `skills/refit/` listing pending migrations (`Check:` fails) and re-checking one; README, `test.sh` | - |
| 04 | `--base <version>` on the project target: `files.txt` at both refs, the fixed table for older versions, `git merge-file` into `workspace/refit/update/`, `merge-clean:`/`conflict:`/`retired:` lines; `test.sh` cases | 02 |
| 05 | The v2 migrations (a), (b), (c), (e), (f), (g), (h) as `migrations/0001-...` onward, each with Check and rollback, tested on fixture projects | 03 |
| 06 | `/refit-workflow` update path wired to 03-05 (decision 23 points 5, 9), work folder `workspace/refit/`; authoring rule in `DEVELOPING.md` | 04, 05 |
| 07 | Toolbox STATUS/HANDOFF prose clean-up (What it is, 8), parallel with 06 | 05 |
| 08 | Real run: refit Fitness-App to v2 on a branch, one PR there | 06, 07 |
| 09 | `fix/`: a brand-new repo can push its first branch while the remote has no `main` (the pre-push hook still refuses; P4-a ticket 03, #187, fixed only the first commit) | - |

## Check

Check: `sh skills/distribute/test.sh`, `sh skills/refit/test.sh`, `sh tools/githooks-test.sh` and `sh tools/lint-skills` pass; `wc -l < skills/distribute/distribute.sh` is under 500; `grep -rn "STATUS.md\|HANDOFF.md" templates skills tools SETUP.md USING.md DEVELOPING.md` finds only migration files. Then the real run: `/refit-workflow` in Fitness-App opens one PR with one commit per migration, no `.claude/skills/ship`, no STATUS, HANDOFF or `.scratch/`, an `agents:` line, hooks byte-identical to the toolbox's, and `workflow_version` moved to an `origin/main` commit.

## Done when

- [ ] The Check above passes and its output is in the PRs.
- [ ] Fitness-App's refit PR is open for the owner (P4 Finish, half).
- [ ] Roadmap row P4 Refit and migrations marked done; ADR 0027 accepted; a short ADR records decisions 7, 9 and 10 (owned and seeded files, one list, merges in the project target).

## Not doing

- Preset to seed, `## Seeded from`, deleting `presets/` (Seeds slice).
- A `/start-session` toolbox-changes line (decision 6).
- `--force` overwrite of seeded files (decision 7).
- Conditions beyond `preset=` and `platform=` in `files.txt`.
- Upstream sources as a list (candidate idea, still not decided; stays in `notes/ideas.md`).
- Refitting the other primed personal project (after Fitness-App, its own session).
