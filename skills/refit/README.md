# refit

A shared script folder, not a skill: it has no `SKILL.md`, and other skills call it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It lists the migrations a project still needs and re-runs one migration's `Check:`. Nothing about templates: that is [`distribute`](../distribute/README.md)'s. **This README is the one home of the interface**; the migration file format is in [`migrations/README.md`](../../migrations/README.md).

Built by P4-b ticket 03. Needs POSIX `sh`, `awk` and `git`. It never writes anywhere.

## Usage

```text
sh skills/refit/refit.sh pending --toolbox <path> <project>
sh skills/refit/refit.sh check <NNNN> --toolbox <path> <project>
```

- `--toolbox <path>`: the toolbox clone. Migrations are read from its `origin/main` (never the working tree), so the caller fetches first.
- `<project>`: the project root; every `Check:` runs from there.
- `pending`: one line per migration, in `NNNN` order, for each Check that fails: `pending: NNNN-<slug>`. A Check that errors (exit other than 0 or 1) or a migration with no `Check:` line prints `error: NNNN (<why>)` and is never treated as done. Exit `0`; `1` if any error line was printed. A clean project prints nothing.
- `check <NNNN>`: run that one Check. Exit `0` it passes (applied), `1` it fails (pending), `2` it errored or the migration is not on `origin/main` (stderr says `error: NNNN (...)`).
- **Variables a Check can use.** Every Check runs from the project root with two variables set, the paths of the shared scripts that sit next to `refit/` (so a Check needs no toolbox path): `DOC_CHECK` (`skills/doc-check/doc-check.sh`: `sh "$DOC_CHECK" names <term>...` and `links`, over live docs) and `SETTINGS_SH` (`skills/settings/settings.sh`: `sh "$SETTINGS_SH" . get <key>` and `retired`). Both exit `0` for nothing found and `1` for something found, so a Check can end on one. The project must be a git repo for them.
- `0000-template.md` is skipped. Other exit `2` cases: usage error, missing toolbox or project folder, no `origin/main`.

`sh skills/refit/test.sh` is the fixture test.
