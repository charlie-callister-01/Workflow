# 07: STATUS and HANDOFF prose clean-up

Status: resolved
Notes: the Check's grep also excludes skills/home-kit-status/ (home's own STATUS.md, not a project file) and skills/refit/test.sh (pre-v2 fixtures); templates/docs/STATUS.md, HANDOFF.md and their Install-Workflow.ps1 rows go in ticket 02.
Check: `grep -rn "STATUS.md\|HANDOFF.md" templates skills tools SETUP.md USING.md DEVELOPING.md` finds only migration files; `sh tools/lint-skills` passes.
Blocked by: 05

**What to build:** the toolbox stops telling anyone about STATUS and HANDOFF (P3-f decision 1). Ticket 02 already removed the templates and install rows; this removes the prose: `day-log` reads the session note's `Next:` (or the top LOG line) instead of STATUS's "Next action"; `SETUP.md`, `USING.md`, `DEVELOPING.md`, `templates/docs/agents/issue-tracker.md` (also its `.scratch/` wording, now `workspace/`) and the `settings` README drop them; the `status_file` and `handoff_file` settings are retired from `skills/settings/defaults.md` with a pointer to migration (e). Spec What it is 8.

- [ ] Every hit of the Check's grep outside `migrations/` is gone or rewritten.
- [ ] `status_file` and `handoff_file` retired in the settings defaults; `sh skills/settings/test.sh` passes; the policy-module copies in `templates/.githooks/` and `.githooks/` updated if `defaults.md` changed (`sh tools/githooks-test.sh` passes).
- [ ] `day-log` within its word budget.
- [ ] `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`chore/` branch, merge commit).
