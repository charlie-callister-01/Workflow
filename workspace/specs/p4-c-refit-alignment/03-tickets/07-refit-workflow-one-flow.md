# 07: `/refit-workflow` as one flow

Status: ready-for-agent
Check: `sh tools/lint-skills` passes with `refit-workflow` at or under its current budget, and `tools/skill-budgets.txt` lowered to its new word count; the skill has one flow with one switch (`--base` when `workflow_version` exists) and one verification table; a dry walk of the flow on a fixture project (the ticket's PR shows the commands and output) creates `chore/workflow-refit` with `refit.md` and the session note in its first commit, and each stage's commit rewrites the note's `Next:` line.
Blocked by: 01, 05, 06

**What to build:** one refit the agent can't get wrong, whatever state the project is in (spec decisions 2, 11, 12 and 13). The steps, each one line naming its tool plus a one-line *why*:
1. Resolve the session project as `start-session` does; show the CHANGELOG lines since `workflow_version` and the commit count.
2. `/align-audit` writes `refit.md`.
3. A short explainer, then the grill through `grilling`, with "align fully with the toolbox?" setting the default.
4. Branch `chore/workflow-refit`; the first commit carries `refit.md` and a session note in `save-session`'s shape.
5. Migrations through `refit.sh`, one commit each.
6. `distribute` with `--base` when there is a `workflow_version` (previews from `merge_one`); `merge:` rows applied by hand; one commit.
7. `/align-audit` again; one alignment-fixes commit.
8. Set or redo `workflow_version`, last; the last commit changes only that line.
9. Write the PR body (migrations, decisions, audit result), then `/open-pr`.

Each stage's commit rewrites the note's `Next:` line. Every edited file keeps its own line endings. The merge path is gone: a project without `workflow_version` takes the same flow with no `--base`. The skill says to run from home (where `grilling` is installed). It holds no rule another tool owns.

- [ ] `skills/refit-workflow/SKILL.md` rewritten: one flow, one verification table, within its current budget; budget lowered.
- [ ] `workspace/refit/` archived after the merge (the skill's last line says how).
- [ ] `USING.md` and `DEVELOPING.md` refit prose updated to the one flow.
- [ ] `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit).

## Comments

### From ticket 05's grill, 2026-12-21

- Step 2 calls `/align-audit --no-fix`: it runs the audit and the grill (explainer, "align fully?", decisions into `refit.md`) and stops before any fix. The audit again after migrations calls `/align-audit` without the flag, which makes the `chore(workflow): alignment fixes` commit. The explainer and grill are not written again in this skill (05 grill Q6).
- Archiving `refit.md` to `workspace/archive/refit/<date>/` after the merge is this flow's step, not the audit's (05 grill Q15).
