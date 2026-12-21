# 07: `/refit-workflow` as one flow

Status: ready-for-agent
Check: `sh tools/lint-skills` passes with `refit-workflow` at or under its current budget, and `tools/skill-budgets.txt` lowered to its new word count; the skill has one flow with one switch (`--base` when `workflow_version` exists) and one verification table; a dry walk of the flow on a fixture project (the ticket's PR shows the commands and output) creates `chore/workflow-refit` with `refit.md` and the session note in its first commit, and each stage's commit rewrites the note's `Next:` line; a second, shorter walk on an unprimed fixture (no `workflow_version`) reaches step 5 (distribute) with the same order.
Blocked by: 01, 05, 06

**What to build:** one refit the agent can't get wrong, whatever state the project is in (spec decisions 2, 11, 12 and 13). The steps, each one line naming its tool plus a one-line *why*:
1. Resolve the session project as `start-session` does; show the CHANGELOG lines since `workflow_version` and the commit count.
2. Branch `chore/workflow-refit` (grill Q2).
3. `/align-audit --no-fix`: audit, explainer, grill with "align fully?", decisions into `refit.md`; the first commit carries `refit.md` and a session note in `save-session`'s shape (grill Q1).
4. Migrations through `refit.sh`, one commit each; each migration's questions asked at its own step (grill Q11).
5. `distribute` with `--base` when there is a `workflow_version` (previews from `merge_one`); each `conflict:` asked with its hunks; `merge:` rows applied by hand; `workspace/refit/update/` removed; one commit (grill Q4, Q11).
6. `/align-audit` again; its one alignment-fixes commit.
7. Set or redo `workflow_version`, last; the last commit changes only that line; it must equal `refit.md`'s "to" version (grill Q3).
8. `/open-pr`, given `refit.md`, the migration commits and `refit.sh pending` before and after (grill Q8); no push without a yes.

Each stage's commit rewrites the note's `Next:` line. Every edited file keeps its own line endings. The merge path is gone: a project without `workflow_version` takes the same flow with no `--base`. The skill says to run from home (where `grilling` is installed). It holds no rule another tool owns.

- [ ] `skills/refit-workflow/SKILL.md` rewritten: one flow, one verification table, within its current budget; budget lowered.
- [ ] `workspace/refit/` archived after the merge (the skill's last line says how).
- [ ] `USING.md` and `DEVELOPING.md` refit prose updated to the one flow.
- [ ] `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit).

## Comments

### From ticket 05's grill, 2026-12-21

- Step 3 (the opening audit) calls `/align-audit --no-fix`: it runs the audit and the grill (explainer, "align fully?", decisions into `refit.md`) and stops before any fix. The audit again after migrations calls `/align-audit` without the flag, which makes the `chore(workflow): alignment fixes` commit. The explainer and grill are not written again in this skill (05 grill Q6).
- Archiving `refit.md` to `workspace/archive/refit/<date>/` after the merge is this flow's step, not the audit's (05 grill Q15).

### Grill, 2026-12-21 (owner accepted every recommendation)

1. **Steps 2 and 3 collapse:** one step, `/align-audit --no-fix` (audit, explainer, grill, decisions into `refit.md`); the flow has 8 steps.
2. **Branch first:** `chore/workflow-refit` is made before the audit, so nothing waits uncommitted on `main`; the first commit still carries `refit.md` and the session note.
3. **`workflow_version`** is the sha distribute printed. If it is not `refit.md`'s "to" version (the toolbox moved mid-refit), stop and rerun the audit against the new sha; the verification table checks they match.
4. **`workspace/refit/update/` is never committed:** step 5 applies the merges, removes the folder, then commits; the verification table checks it is gone.
5. **`Next:` line:** `Next: refit step <N>, <step name> (<tool>)` in `workspace/sessions/chore-workflow-refit.md`, rewritten in the commit that finishes the step before.
6. **Archive:** straight after the merge, in the same session, a fast-lane `chore/refit-archive` PR that `git mv`s `workspace/refit/` to `workspace/archive/refit/<date>/`; one line in the skill.
7. **Dry-walk fixture:** a temp project installed with `tools/Install-Workflow.ps1 -Preset lite` from a toolbox commit before 0008 and 0009, `git init` and a first commit; walk steps 1-8 with no real push, "align fully: yes"; the PR shows commands and output.
8. **PR body:** `/open-pr` writes it from `refit.md`, the migration commits and `refit.sh pending` before and after; no body template in this skill.
9. **No-bloat check removed:** `/align-audit`'s checklist covers it (`agents-md`, `state`); the verification table keeps only "`refit.sh pending` is empty".
10. **One order for every project:** a project without `workflow_version` runs migrations before distribute too, with no second switch; a second dry walk on an unprimed fixture up to step 5 proves it, and a migration that breaks there is tightened in place (spec decision 9).
11. **Questions just in time:** each migration's questions at its own commit (0008's phase split included); each distribute `conflict:` at step 5 with its `merge_one` hunks; nothing changes before that question's answer.
12. **Session project:** `/refit-workflow <name>` from home resolves through `repos-registry list --only <name>`; no argument and no registry: the current folder; every command after is `git -C <path>`.
13. **No push without a yes:** the flow ends with the branch's `git log --oneline` and an empty `refit.sh pending`, then offers `/open-pr`.

Uses ticket 06's names: Checks get `DOC_CHECK` and `SETTINGS_SH` from `refit.sh`. Budget: today's skill is 861 words against its 743 line, so the rewrite cuts about 120 words.
