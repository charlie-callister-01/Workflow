# 04: The v2 migrations (a), (b), (c), (e)

Status: ready-for-agent
Check: `sh skills/refit/test.sh` passes with fixture projects for each migration (Check fails before, passes after the steps; rollback restores the fixture), and `sh tools/lint-skills` passes.
Blocked by: 02

**What to build:** The migrations a project primed before v2 needs, as `migrations/0001-...` onward, oldest first, each with a `Check:` and a rollback, using the format from 02:

- (a) drop toolbox skill copies in `.claude/skills/`: only where the name matches a toolbox skill or the description carries the `[wf` stamp; project-only skills stay.
- (b) drop a `CLAUDE.md` whose whole content is `@AGENTS.md`; otherwise it becomes a merge question for the owner.
- (c) add the `agents:` line to `workflow-settings.md`.
- (e) remove STATUS and HANDOFF: copy STATUS's "Next action" into a session note on the refit branch, delete both files, drop `status_file` and `handoff_file`.

Migration (d) (`preset:` to seed, `## Seeded from`) is not here: it ships in the Seeds slice through this mechanism.

**Blocked by:** 02 (the format and Check runner).

- [ ] Four migration files exist, numbered in order, each with what and why, applies from and to, prose steps, `Check:` and rollback.
- [ ] Fixture projects cover: a toolbox copy plus a project-only skill (only the copy goes); a `CLAUDE.md` that is exactly `@AGENTS.md` and one with other content (stays, flagged as a question); a missing `agents:` line; STATUS and HANDOFF present.
- [ ] Each `Check:` fails on an unmigrated fixture and passes after the steps, and passes on an already-migrated one (skip).
- [ ] The (e) steps put "Next action" in a session note before deleting STATUS.
- [ ] No migration (d) and no `## Seeded from` writing.
- [ ] A project with `private_terms_check: on` and no `private_terms_file` line gets the line added (or a question when no terms file is found), so the check stops being silently off (P4-a ticket 06 only warns).
- [ ] One PR for this ticket.
