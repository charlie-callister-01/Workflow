# Migrations

A migration moves a project that was set up from an older toolbox to the current one: a seeded file renamed or deleted, a setting retired. Template content changes are not migrations: `distribute` merges those ([P4-b spec](../workspace/specs/p4-b-refit-migrations/spec.md), decision 10).

## Format

One file per migration: `migrations/NNNN-<slug>.md`, `NNNN` four digits. Copy [`0000-template.md`](0000-template.md); it has these parts:

- **What and why**: one short paragraph.
- **Steps**: prose the agent carries out in the project (`git mv` for renames, so history follows). Judgment calls are asked of the owner, not scripted.
- **`Check:`**: one line, `Check: <shell command>` (optionally in backticks), run by `sh -c` from the project root. Exit `0` means the migration is applied, `1` means it is pending, anything else is an error and never counts as done. A migration meant for only some projects says so in its Check (it passes when the project does not need it).
- **Rollback**: how to undo the steps.

## Ordering

There is no "applies from" version field: a migration is pending when its Check fails. Pending ones run in `NNNN` order, one commit each. Numbers are never reused or renumbered.

## Running them

[`skills/refit/`](../skills/refit/README.md) lists the pending ones (`pending`) and re-runs one Check (`check`), reading the files from the toolbox's `origin/main`. `0000-template.md` is never listed.

## Authoring rule

A change that moves, renames or deletes a seeded file, or retires a setting, ships its migration in the same PR; a change to an owned file needs none. (The rule's full text goes into `DEVELOPING.md` in P4-b ticket 06.)
