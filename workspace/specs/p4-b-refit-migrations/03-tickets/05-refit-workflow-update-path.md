# 05: `/refit-workflow` update path and the authoring rule

Status: ready-for-agent
Check: `sh tools/lint-skills` passes; `grep -n "update path" skills/refit-workflow/SKILL.md` finds the new path; `grep -n "migration" DEVELOPING.md` shows the authoring rule; then a manual dry read: run the update path against the fixture project from `skills/refit/test.sh` and confirm one commit per migration, then one for the template merge, version moved last.
Blocked by: 01, 03, 04

**What to build:** `/refit-workflow` gains its update path, picked when the project has `workflow_version` (read as "seeded at") without `## Seeded from`; the merge path stays for repos never primed from the toolbox. The path wraps the `skills/refit/` script: shows the listed changes and pending migrations, asks the migration and conflict questions (never overwrites), commits one per migration then one for the template merge, opens one PR, and moves `workflow_version` forward last. There is no `/start-session` "toolbox: N changes" line (home's `sweep` already shows "seed behind the toolbox"). Refit is usable before Seeds lands. `DEVELOPING.md` gets the authoring rule: a change that moves, renames or deletes a project file, or retires a setting, ships its migration in the same PR.

**Blocked by:** 01 (project target for fresh files), 03 (merge), 04 (the migrations to run).

- [ ] The skill states how it picks the update path versus the merge path, and does not touch `## Seeded from` or `preset:`.
- [ ] Order is fixed: migrations (oldest first, one commit each), then one template-merge commit, then the version bump as the last step.
- [ ] Conflicts and ambiguous migrations (such as a `CLAUDE.md` with extra content) are asked, never auto-resolved.
- [ ] No edit adds a toolbox-changes line to `/start-session`.
- [ ] `DEVELOPING.md` states the authoring rule (decision 23 point 10) including that the PR names the migration in its `CHANGELOG.md` line.
- [ ] Skill passes `tools/lint-skills`; script mechanics stay in `skills/refit/`, not duplicated in the skill.
- [ ] One PR for this ticket.
