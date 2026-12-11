# 02: `migrations/` format and the `skills/refit/` listing and Check runner

Status: ready-for-agent
Check: `sh skills/refit/test.sh` passes (list pending migrations since a version, skip an already-applied one, run Check before and after, report a failing Check) and `sh tools/lint-skills` passes.
Blocked by: None (can start immediately)

**What to build:** The migration format and the first half of refit's mechanics. `migrations/README.md` and a template define a migration file `migrations/NNNN-<slug>.md`: what and why, applies from (version) and to which projects, prose steps the agent carries out (`git mv` for renames), a `Check:` shell command, and a rollback. A new shared `sh` script folder `skills/refit/` (no per-migration `apply.sh`: the agent follows the prose, the script checks) takes a project and its `workflow_version` and lists the toolbox changes since that version and the pending migrations, oldest first. It runs each migration's `Check:` before (already applied: skip) and after the agent's steps, and reports the result. `workflow_version` is read as the project's version (until Seeds). It has a README and a fixture `test.sh`, like every script folder since 0024. Migrations are toolbox files; nothing lands in projects.

**Blocked by:** None (can start immediately).

- [ ] `migrations/README.md` and a template state the five parts (what and why, applies from and to, steps, `Check:`, rollback) and the authoring order "oldest first, one commit each".
- [ ] The script lists pending migrations since a given version, oldest first, and lists changed toolbox files since it (templates, platforms).
- [ ] Before-Check passing means the migration is reported "already applied: skip"; after-Check is run on demand and its exit status is reported.
- [ ] No per-migration script exists; steps stay prose.
- [ ] `skills/refit/README.md` and `test.sh` exist; `test.sh` uses fixture migrations in a throwaway toolbox.
- [ ] Beta migrations (`beta/migrations/`) are out of scope; note as not done in the README only if the script ignores them.
- [ ] One PR for this ticket.
