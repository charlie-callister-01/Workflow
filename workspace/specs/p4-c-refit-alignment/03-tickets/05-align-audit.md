# 05: `/align-audit`: open differences against the refit record

Status: ready-for-agent
Check: `sh tools/lint-skills` passes with `align-audit` in its budget list (500); `powershell -File tools/Install-GlobalSkills.ps1 -DryRun` (or its plan output) lists `align-audit`, and the skill reaches `doc-check` and `settings` in the toolbox clone through `workflow-repo.txt`; `sh skills/settings/test.sh` passes with an `align.keep` case; a run of `/align-audit` on Fitness-App writes `workspace/refit/refit.md` with the documented table, and every row is either a real leftover or a checklist line fixed in this PR (the PR lists them).
Blocked by: 02, 03

**What to build:** one command that tells the owner where a project differs from the toolbox and what is still undecided, used at both ends of a refit and between refits (spec decisions 3 and 4). A global skill with one mode. It reads `workspace/refit/refit.md` when it exists and reports **open differences**: rows with no decision, plus rows decided `align` that still differ. Rows decided `keep` are silenced.

The skill owns:
- **The record format:** a header (from and to `workflow_version`, date, the "align fully?" default) and one table, `# | area | difference | project (path) | toolbox (path) | recommend | decision | setting | commit`.
- **The row-matching rule:** same area and paths means the same row, so reruns never duplicate.
- **The checklist**, run first by a review subagent (default model), then a free pass. It is seeded from the Fitness-App findings:
  - each piece of state in one place;
  - every spec has a `Status:` line;
  - every ticket has a `## Check`;
  - `settings.sh retired` is empty;
  - `AGENTS.md` matches the template;
  - `doc-check names` for the retired names is clean;
  - no toolbox-only paths;
  - `doc-check links` is clean.
- **The hand-over:** a short explainer, then a grill in rounds through `grilling`. Agreed fixes go in one commit (`chore(workflow): alignment fixes`), and kept rows get `decision: keep` plus a `setting` when the choice must last.

New kinds of finding become checklist lines.

- [ ] `skills/align-audit/SKILL.md` (tier global, `needs:` names `doc-check` and `settings`), within a budget set in `tools/skill-budgets.txt`.
- [ ] The record format and row-matching rule written once, in this skill.
- [ ] The checklist as its own file next to the skill, so it can grow without touching the skill's prose.
- [ ] The skill runs `doc-check` and `settings` from the toolbox clone named in `workflow-repo.txt`, at `origin/main` (grill Q1); no change to `distribute`.
- [ ] `align.keep` list setting in the settings defaults, default empty (grill Q19).
- [ ] Backfill run on Fitness-App; real leftovers fixed in a small Fitness-App PR, false alarms fixed in the checklist.
- [ ] `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit).

## Comments

### Grill, 2026-12-21 (owner accepted every recommendation)

1. **Script folders:** the skill calls `doc-check` and `settings` in the toolbox clone through the `workflow-repo.txt` the global install writes next to it (as `/refit-workflow` finds the toolbox). `needs:` names both; `distribute --target global` is unchanged.
2. **Toolbox side:** the toolbox clone's `origin/main` after a fetch, never its working tree; the header's "to" version is that commit.
3. **Who writes `refit.md`:** the review subagent is read-only and returns rows; the main session applies the row-matching rule and writes the file.
4. **`area` is a fixed vocabulary:** one area per checklist section plus `other` (free pass), kept in the checklist file; an empty path cell is `-`.
5. **Commits:** the audit writes `refit.md` and prints open differences, and never commits. The only commit is the hand-over's `chore(workflow): alignment fixes`, never on `main`: on `main` it offers `chore/workflow-align` first.
6. **The skill owns the hand-over** (explainer, grill, fixes commit), written once. `/refit-workflow` calls it at step 2 with `--no-fix` (stops after the grill: decisions recorded, no fixes, because migrations come first) and at step 5 without it.
7. **"`AGENTS.md` matches the template"** checks structure only: the template's section headings, the `## Checks` block and the settings pointer. Prose differences are not findings.
8. **Budget:** 500 words in `tools/skill-budgets.txt`; the checklist file is outside it.
9. **Fitness-App backfill:** its real leftovers go in a separate Fitness-App PR on a `chore/` branch; this ticket's PR lists the rows and links it. False alarms become checklist fixes in this ticket's PR.
10. **"Align fully?"** is the grill's first question. Yes: every undecided row recommended `align` is decided `align` unasked; the grill covers rows recommended `keep` or `merge`, plus any the owner picks. No: every row is grilled.
11. **`recommend`** is filled by the subagent: `align`, `keep` or `merge` (take the toolbox's version, carry over this project's addition), with a short reason in `difference`.
12. **Checklist lines are `run: <command>` or `review:`.** The main session runs the `run:` lines (`doc-check links`, `doc-check names`, `settings.sh retired`) itself; the subagent gets the `review:` lines and the free pass. Each line carries its area.
13. **Toolbox-only paths** are a fixed list in the checklist file: `workspace/roadmap.md`, `notes/trials/`, `notes/ideas.md`, `guides/`, `tools/`. A project doc or template naming one instead of its setting (`plan_file`, `phase_file`, `ideas_file`) is a finding.
14. **After archive, only settings silence a row.** A `keep` with no setting comes back at the next audit on purpose; the grill asks "should this last?" on every `keep`, and yes means a setting.
15. **Archiving `refit.md`** is not this skill's job: ticket 07's flow does it after the merge. The audit creates or updates the live file only, and starts a fresh one when there is none.
16. **Cells:** a `keep` row has `commit: -` and `setting: <key>: <value>` or `-`. `align` and `merge` rows get the short hash of the commit that made the change; a decided `align` row with no commit is open.
17. **Nothing open:** one line, `align-audit: no open differences (<n> kept)`; the record is still written (header date and version); no grill.
18. **Checklist `unless: <key>=<value>`:** read through `settings.sh get`; the line is skipped when the value matches (for example `layout=own` silences the phase-layout line).
19. **`align.keep`:** a list setting in the project's `## Checks` block of `<area>:<project path>` entries; the audit skips matching rows. A `keep` that turns up in a second project becomes a checklist line with its own `unless:` instead (a toolbox PR).
20. **Row numbers are append-only:** reruns keep existing numbers and give new rows the next one; rows are never renumbered or deleted.
