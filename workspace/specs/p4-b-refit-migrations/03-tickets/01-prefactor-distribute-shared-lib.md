# 01: prefactor: distribute's extract and manifest code in a shared lib.sh

Status: ready-for-agent
Check: `sh skills/distribute/test.sh` passes with no test changed; `wc -l < skills/distribute/distribute.sh` is smaller than before; home's `sh scripts/copy-skills --dry-run` prints the same plan as before the change.
Blocked by: None (can start immediately)

**What to build:** make the project target (ticket 02) an easy change. The parts of `distribute.sh` a second target needs, extracting paths of a ref with `git archive`, and the manifest plan (`copy`/`replace`/`remove`/`skip` against `.distribute-manifest`) and apply, move into `skills/distribute/lib.sh`, sourced by `distribute.sh`. No behaviour changes: same output, same exit codes, same manifest. Spec decision 13.

- [ ] `lib.sh` holds the extract and manifest plan/apply functions with a short header comment; `distribute.sh` sources it from the extracted toolbox ref or beside itself in a way that still works when home's `copy-skills` runs a temp copy of the script (check how `policy.sh` is found today and follow it).
- [ ] The skill-only logic (tiers, lint refusal, Pocock, beta, unlock, junction) stays in `distribute.sh`.
- [ ] `sh skills/distribute/test.sh` and its callers' tests pass unchanged; `sh tools/lint-skills` passes.
- [ ] `skills/distribute/README.md` names `lib.sh` in one line; `CHANGELOG.md` has one line.
- [ ] One PR for this ticket (`chore/` branch, merge commit).
