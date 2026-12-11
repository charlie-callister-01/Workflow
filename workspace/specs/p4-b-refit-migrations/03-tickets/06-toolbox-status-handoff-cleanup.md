# 06: Toolbox STATUS and HANDOFF clean-up

Status: ready-for-agent
Check: `grep -rn "STATUS.md\|HANDOFF.md" templates skills tools SETUP.md USING.md DEVELOPING.md` finds only migration files (no output otherwise; migrations live under `migrations/`, outside these paths, or are the only hits), plus `sh tools/lint-skills` and `sh skills/distribute/test.sh` pass.
Blocked by: 04

**What to build:** The toolbox stops shipping STATUS and HANDOFF. Delete `templates/docs/STATUS.md` and `HANDOFF.md`; remove the installer lines that copy them; `setup-workflow` stops creating them; `day-log` stops reading STATUS's "Next action" (it reads LOG and session notes instead); and the prose in `SETUP.md`, `USING.md`, `DEVELOPING.md`, `templates/docs/agents/issue-tracker.md` and the `settings` README no longer mentions them. Migration (e) from 04 already removes them from existing projects, so this lands after it, in a PR that names that migration.

**Blocked by:** 04 (the migration that removes the files from projects ships first, per the authoring rule).

- [ ] Both template files are gone and nothing in the paths of the Check line references them.
- [ ] `setup-workflow` and the installer create no STATUS or HANDOFF and no setting names `status_file` or `handoff_file` remains in templates or the settings README.
- [ ] `day-log` still works without STATUS (its text says where the next step now comes from).
- [ ] The PR's CHANGELOG line names migration (e).
- [ ] One PR for this ticket.
