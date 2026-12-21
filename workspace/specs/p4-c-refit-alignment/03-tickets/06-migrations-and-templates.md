# 06: Migrations tightened and added; template dead paths fixed

Status: ready-for-agent
Check: `sh skills/refit/test.sh` passes with new fixture cases: 0004 and 0005 are pending on a project whose docs still mention STATUS or `.scratch` and pass once they don't (LOG and archive mentions ignored); 0008 is pending on a project without the phase layout, passes with the layout, and passes with `layout: own`; 0009 is pending with `workflow_track` set and passes once removed; Checks reach `doc-check` through the variable `refit.sh` exports; `sh tools/lint-skills` passes; `sh skills/doc-check/test.sh` passes.
Blocked by: 02, 03

**What to build:** migrations that leave no old names behind, adopt the phase layout unless the owner keeps their own, and remove retired settings, plus the rules that keep later migrations right first time (spec decisions 5 and 9).
- **`refit.sh`** exports the `doc-check` script's location to every Check, in the same way it already runs Checks from the project root.
- **0004 tightened:**
  - adds a docs step and `doc-check names STATUS.md HANDOFF.md` to its Check;
  - writes its session note in `save-session`'s shape, with one `Next:` line taken from git or the platform rather than STATUS's text.
- **0005 tightened:**
  - adds a docs step and `doc-check names .scratch` to its Check;
  - rewrites `.git/info/exclude` entries and warns when they cover private data.
- **New 0008 phase layout:** the plan into `PLAN.md` plus phase files, specs into `workspace/pNN-<slug>/`. The owner decides the phase split. Its Check passes when the layout exists or `layout: own` is set, and it ends with `doc-check links`.
- **New 0009 retired settings:** removes what `settings.sh retired` lists, asking the owner where a reason says "replaced by" and the value matters. Its Check passes when nothing is listed.
- **The migrations README and template** gain two rules:
  - a migration may be tightened later, its Check stays safe to re-run, and a new number is for a new change only;
  - a migration that renames or retires something calls `doc-check names` with the old names.
- **Template fixes:**
  - `briefs.md` uses the `plan_file`, `phase_file` and `ideas_file` wording instead of toolbox-only paths;
  - `platform.md` drops or absolutises its toolbox-only link.

- [ ] `refit.sh` exports the `doc-check` path; its README says so.
- [ ] 0004 and 0005 tightened, each with rollback updated.
- [ ] 0008 and 0009 added from the template, each with Check and rollback.
- [ ] README and template rules added.
- [ ] `briefs.md` and `platform.md` fixed.
- [ ] `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit).
