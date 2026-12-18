# 03: migrations format and `skills/refit/`

Status: ready-for-agent
Check: `sh skills/refit/test.sh` passes: a fixture project with two migrations, one whose `Check:` fails, lists exactly that one as pending; after its step is applied by hand, `check` passes and the list is empty; `sh tools/lint-skills` passes.
Blocked by: None (can start immediately)

**What to build:** the toolbox can say which migrations a project still needs. A migration is `migrations/NNNN-<slug>.md`: what and why, prose steps for the agent (`git mv` for renames), one `Check:` shell command run from the project root that passes once the migration is applied, a rollback. No "applies from" field: a migration is pending when its `Check:` fails, and pending ones run in `NNNN` order (decision 12). `skills/refit/` is a shared `sh` script folder (no `SKILL.md`, decision 0024) with two commands: `pending --toolbox <path> <project>` prints one `pending: NNNN-<slug>` line per failing Check, read from `origin/main`; `check <NNNN> --toolbox <path> <project>` runs one Check and exits 0 or 1. Nothing about templates (that is `distribute`'s, decision 10).

- [ ] `migrations/README.md` (format, authoring rule pointer, ordering) and `migrations/0000-template.md`.
- [ ] `skills/refit/refit.sh` with `pending` and `check`; a Check that errors (not 0 or 1) is reported as `error: NNNN (...)`, never as done.
- [ ] `skills/refit/README.md` and `test.sh` (fixture toolbox with migrations, fixture project; pending, check, error cases); the folder is added to the fixture-test list in `AGENTS.md` and CI.
- [ ] `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit).
