# 03: `doc-check placeholders`

Status: ready-for-agent
Check: `sh skills/doc-check/test.sh` passes: on a fixture, `placeholders a.md b.md` prints `<file>:<line>: {{name}}` for each `{{...}}` left and exits 1, ignores `<base>` and other `<...>` text, exits 0 on clean files, and exits 2 with no file or a missing file; `sh tools/lint-skills` passes.
Blocked by: None (can start immediately)

**What to build:** the leftover-placeholder scan (spec decision 12; decision 37 point 8 narrowed): `doc-check placeholders <file>...` checks exactly the files it is given (setup and refit pass the files `distribute` seeded), finds only the `{{...}}` form, prints one `<file>:<line>: <placeholder>` line each, and exits 0 clean, 1 found, 2 bad usage. Unlike `links` and `names` it does not use the live-docs set, since seeded files include non-markdown ones (`.githooks/` scripts, YAML).

- [ ] `placeholders` subcommand in `skills/doc-check/`, README updated.
- [ ] Fixture cases in `test.sh` as in the Check.
- [ ] `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit).
