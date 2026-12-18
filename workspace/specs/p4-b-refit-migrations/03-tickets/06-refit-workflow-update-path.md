# 06: `/refit-workflow` update path and the authoring rule

Status: ready-for-agent
Check: `sh tools/lint-skills` passes; a dry walk of the new update path on the 05 fixture pre-v2 project (owner or agent following `skills/refit-workflow/SKILL.md`) produces one commit per migration, one commit for owned files and template merges, and `workflow_version` moved to the `origin/main` sha in the last commit; the walk's output is in the PR.
Blocked by: 04, 05

**What to build:** a primed project can be brought forward with one command. `/refit-workflow` on a project with `workflow_version` takes the update path (decision 23 points 2-5, 9, 11): runs `refit pending` and `distribute --target project --base <workflow_version> --dry-run`, shows both, asks the migration questions and each `conflict:`, then on a `chore/workflow-update` branch commits one per migration (oldest first, re-running its `check`), one for the owned files and resolved merges, and moves `workflow_version` forward last; offers `/open-pr`. The merge path (no `workflow_version`, or a foreign workflow) stays, its work folder moved from `.scratch/workflow-refit/` to `workspace/refit/`; it no longer names retired skills by hand, migration (a) does that. `DEVELOPING.md` gets the authoring rule (decision 23 point 10): a change that moves, renames or deletes a seeded file, or retires a setting, ships its migration in the same PR; an owned-file change needs none.

- [ ] `skills/refit-workflow/SKILL.md` update path and verification table rows for it; within its word budget (`tools/skill-budgets.txt`).
- [ ] Merge path uses `workspace/refit/`; the hand-written `ship` deletion is replaced by a pointer to the migrations.
- [ ] `DEVELOPING.md` authoring rule; `CHANGELOG.md` one line.
- [ ] After merge: `powershell -File tools/Install-GlobalSkills.ps1` noted in the PR as the owner's step.
- [ ] One PR for this ticket (`feature/` branch, merge commit).
