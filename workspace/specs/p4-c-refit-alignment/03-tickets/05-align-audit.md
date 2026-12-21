# 05: `/align-audit`: open differences against the refit record

Status: ready-for-agent
Check: `sh tools/lint-skills` passes with `align-audit` in its budget list; `powershell -File tools/Install-GlobalSkills.ps1 -DryRun` (or its plan output) lists `align-audit` and the script folders it calls; a run of `/align-audit` on Fitness-App writes `workspace/refit/refit.md` with the documented table, and every row is either a real leftover or a checklist line fixed in this PR (the PR lists them).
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
- [ ] Global install carries the script folders it calls.
- [ ] Backfill run on Fitness-App; real leftovers fixed in a small Fitness-App PR, false alarms fixed in the checklist.
- [ ] `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit).
