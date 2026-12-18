# 05: the v2 migrations

Status: ready-for-agent
Check: `sh skills/refit/test.sh` passes with a fixture project shaped like a pre-v2 project (toolbox skill copies including `ship`, a project-only skill, `CLAUDE.md` = `@AGENTS.md`, STATUS with a "Next action", HANDOFF, `status_file`/`handoff_file` settings, `.scratch/` with an `archive/`, no `merge=union` line, no `agents:` line, `private_terms_check: on` without `private_terms_file`): `pending` lists all seven; after the steps are applied, each `check` passes and `pending` is empty; a fixture already on v2 lists none.
Blocked by: 03

**What to build:** the migrations that bring a pre-v2 project forward, as `migrations/0001-...` onward in this order, each with its Check and rollback (spec What it is 7):
(a) drop toolbox skill copies in `.claude/skills/` (name matches a toolbox skill, retired names such as `ship` included, or the description carries the `[wf` stamp; project-only skills stay);
(b) drop a `CLAUDE.md` whose whole content is `@AGENTS.md`, else a merge question for the owner;
(c) add `- agents: <list>` under "Who and how" in `docs/agents/workflow-settings.md` (ask the owner, default `claude`);
(e) STATUS and HANDOFF: copy STATUS's "Next action" into `workspace/sessions/<refit branch>.md`, delete both files, drop `status_file` and `handoff_file`;
(f) `.scratch/` becomes `workspace/` (`git mv` of tracked files, `.scratch/archive/` to `workspace/archive/`; ignore rules follow);
(g) `.gitattributes` gains `docs/LOG.md merge=union` when missing;
(h) a project with `private_terms_check: on` and no `private_terms_file` line gets the line (or a question when no terms file is found), so the check stops being silently off (P4-a ticket 06 only warns).
The letters follow decision 23; (d), preset to seed, is the Seeds slice's.

- [ ] Seven migration files, steps written for an agent, each Check a single command that fails before and passes after.
- [ ] Rollbacks are git commands (`git revert` of the migration's commit, or the reverse `git mv`).
- [ ] The fixture pre-v2 and v2 projects live in `skills/refit/test.sh`, not in `migrations/`.
- [ ] `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit).
