# 0008: phase layout

## What and why

The toolbox plans in phases: one plan file (`PLAN.md`) listing the phases, one file per phase, and each spec in its own folder `workspace/pNN-<slug>/`. A project with its plans in some other shape adopts this so the skills (and later audits) find plan, phases and specs where they expect them. An owner who prefers their own layout sets `layout: own` and this migration then counts as applied.

## Steps

1. If `docs/agents/workflow-settings.md` has `- layout: own`, nothing to do. If `workspace/refit/refit.md` records `layout: own` and the settings file is still missing, nothing to do yet: the migration stays pending until step 2's late line is added.
2. Read what the project has: its plan or roadmap, its phase or milestone notes, its specs. Ask the owner how to split the work into phases (names, order, which spec belongs to which). Do not decide the split alone. If the owner wants to keep their layout instead, add `- layout: own` to the settings file and stop. On an unprimed project (no settings file yet) do not create the file: it would be a stub and distribute would then skip the real settings seed. Record the choice as a row in `workspace/refit/refit.md` (setting `layout: own`), leave this migration pending, and once distribute has seeded the file add the line in its own migration-0008 commit (`chore(workflow): migration 0008 phase-layout`); re-check then.
3. Plan: create the plan file (the `plan_file` setting, default `docs/PLAN.md`) from the toolbox's `templates/docs/PLAN.md`, one row per phase. Create one phase file per phase (the folder of the `phase_file` setting, default `docs/phases/P-NN.md`) from `templates/docs/phases/P-NN.md`. Move existing plan text into them with `git mv` where a file maps to one phase, else copy the text across and `git rm` the old file.
4. Specs: move each spec folder to `workspace/pNN-<slug>/` for its phase (`git mv`); finished ones go under `workspace/archive/`. Set `spec_folder:` to `workspace/pNN-<slug>/` if it says otherwise.
5. Links: run `sh "$DOC_CHECK" links` from the project root (`$DOC_CHECK` is the path `refit.sh` gives every Check; outside refit use `skills/doc-check/doc-check.sh` in the toolbox). Fix each broken link it lists (a moved file's old path), and re-run until it prints nothing.

Check: `[ "$(sh "$SETTINGS_SH" . get layout)" = own ] || { p=$(sh "$SETTINGS_SH" . get plan_file); f=$(sh "$SETTINGS_SH" . get phase_file); test -f "${p:-docs/PLAN.md}" && set -- "$(dirname "${f:-docs/phases/P-NN.md}")"/*.md && test -f "$1"; }`

## Rollback

`git revert` this migration's commit (or, to keep the old layout on purpose, add `- layout: own`). The Check is safe to re-run.
