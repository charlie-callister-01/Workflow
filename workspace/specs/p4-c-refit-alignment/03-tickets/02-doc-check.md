# 02: `doc-check`: links and old names over live docs

Status: ready-for-agent
Check: `sh skills/doc-check/test.sh` passes: on a fixture repo, `links` reports a broken relative link in a live doc and exits 1, ignores one in the LOG and in an archive folder, and exits 0 once it is fixed; `names .scratch STATUS.md` lists the live-doc lines that mention either term with `<file>:<line>`, ignores the LOG and archive folders, and exits 0 when none are left; `sh tools/lint-skills` passes.
Blocked by: None (can start immediately)

**What to build:** one shared script folder that says what **live docs** are, so migrations, the audit and later CI all agree. Live docs: tracked markdown files, excluding the LOG file (`log_file` setting, default `docs/LOG.md`) and any `archive/` folder. `doc-check links [<path>]` checks that every relative markdown link in live docs (or under `<path>`) resolves (anchors ignored), and prints one line per broken link. `doc-check names <term>...` prints each live-doc line that still mentions any term. Exit 0 when clean, 1 when something is found, 2 on bad usage. A shared script folder with no `SKILL.md`, like the others since decision 0024 (spec decision 7).

- [ ] `skills/doc-check/` with the script, README and `test.sh`.
- [ ] One live-docs definition, used by both subcommands.
- [ ] Output lines are `<file>:<line>: <detail>`; exit codes 0, 1, 2 as above.
- [ ] Listed in `AGENTS.md`'s fixture-test list and in CI's suite list; `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit).
