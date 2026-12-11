# 01: `distribute --target project` and a thin `Install-Workflow.ps1`

Status: ready-for-agent
Check: `sh skills/distribute/test.sh` passes, including the new project-target cases (plan, apply, existing file skipped, `.githooks` with the policy module, no skill copies).
Blocked by: None (can start immediately)

**What to build:** The distribution module gets its third target, `project`. Given a project folder it prints a copy plan, then applies it: it copies the templates, the platform files and `.githooks/` together with the installed policy module (`policy.sh`, `parse.awk`, `defaults.md`) into the project. It never overwrites a file that exists (those are refit's merge job) and has no `--force`; a fresh re-prime is refit's re-seed path. No skill copies go into projects. `Install-Workflow.ps1` becomes a thin launcher over `distribute --target project`, the way `Install-GlobalSkills.ps1` already is over `--target global`. The distribute README documents the target and drops the "join in P4" sentence.

**Blocked by:** None (can start immediately).

- [ ] `distribute.sh --target project --to <dir>` supports `--dry-run` and prints the plan before any change, in the existing plan format.
- [ ] A file already in the project is reported as skipped and left byte-identical; there is no `--force` option (usage error, exit 2).
- [ ] `.githooks/` lands with the policy module files; no `.claude/skills` or `.agents/skills` copies are made.
- [ ] `Install-Workflow.ps1` only parses its arguments and calls the `sh` script; it copies nothing itself and no longer copies STATUS or HANDOFF.
- [ ] `skills/distribute/README.md` has the project target in its usage and "What it copies" table; `test.sh` has the four case groups above.
- [ ] `sh tools/lint-skills` still passes.
- [ ] One PR for this ticket.
