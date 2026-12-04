# idea (script folder)

`skills/idea/` is the `/idea` skill (`SKILL.md`) and also holds its script, `place.sh`, which applies the **owner-approved batch table** ([decision ticket 08](../../workspace/maps/p3-decisions/decisions/08-batch-placing-helper.md), roadmap P3-i; one `sh` body, [decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). **This README is the one home of the table's format and the file formats it writes**; `SKILL.md` points here.

`place.sh` decides nothing: every row says where its line goes. It writes the lines and the `## Log` entries. It does **not** commit, clear the inbox or run `idea --check`: the skill's steps 5 and 6 do those, in that order, so the inbox is cleared only after the check passes. (Decision 08 listed the clear among the helper's jobs; it stays in the skill so a failed check never loses an inbox line.) New decision tickets are written by the model, never by this script.

It needs POSIX `sh` and `awk`, and calls the settings module's [`settings.sh`](../settings/README.md) (a sibling folder) for each repo's `ideas_file`.

## Usage

```text
sh skills/idea/place.sh [--date YYYY-MM-DD] <table.tsv>
```

- `--date`: the batch date for headings and `## Log` lines. Default: today.
- Output on success: one `placed N: <place> -> <destination>` line per row, `place ok · N row(s)`, then one `ideas file: <path>` line per ideas file touched (the files for `idea --check`).
- Exit codes: `0` applied; `1` malformed table or row (stderr names the row and the fix); `2` usage error, or a target that cannot be written (no repo folder, missing ticket or map file, a merge target that matches no line or several); `3` a row asks for a new decision ticket (refused). Every non-zero exit leaves every file as it was: the table is checked in full first, and a failure while writing restores the files.

## The table

A TSV file, one row per approved line, **seven columns, none empty** (write `-` for none). Blank lines and lines starting with `#` are skipped. "Row N" in messages counts the remaining rows.

| # | Column | Holds |
|---|---|---|
| 1 | `idea` | the inbox line's text, verbatim (it is copied into the file and the log) |
| 2 | `repo` | the target repo's folder (absolute, or relative to where the script runs) |
| 3 | `place` | `backlog`, `ticket-note`, `fog`, `drop` or `merge`. `decision-ticket` is refused (exit `3`) |
| 4 | `target` | `backlog`: the topic heading text (created before `## Log` if missing). `ticket-note`: the ticket file, relative to the repo root. `fog`: the map file, relative to the repo root. `merge`: text that identifies the one existing line to join (outside `## Log`). `drop`: `-` |
| 5 | `origin` | `YYYY-MM-DD · <project>`; several joined with `;` for a merge (`2026-12-02 · a; 2026-12-03 · b`) |
| 6 | `reason` | why, for the `## Log` line (and the reason under `## Dropped`); required |
| 7 | `changed` | `changed` when the owner edited the row, else `-` |

## What it writes

The ideas file is the repo's `ideas_file` setting. A missing file is created with `# Ideas`, `## Ideas`, `## Log` and `## Dropped`; a missing `## Log` or `## Dropped` is added the first time (`## Log` before `## Dropped`). A line goes at the end of its section.

| Place | Written |
|---|---|
| `backlog` | `- [ ] <idea> (idea D · <project>)` under `## <topic>` |
| `ticket-note` | `- <idea> (idea D · <project>)` under `## From the inbox (YYYY-MM-DD)` in the ticket (one heading per ticket per day, created if missing) |
| `fog` | `- <idea> (idea D · <project>)` under `## Fog` in the map |
| `drop` | `- <idea> (idea D · <project>) · <reason>` under `## Dropped` |
| `merge` | no new line: every origin joins the matched line's last origin bracket, `(idea A · p; idea D · q)` |

Every row also adds `YYYY-MM-DD · <idea> · inbox -> <path>[#<heading>] · <reason>[ · changed]` under `## Log`, the format `idea --check` reads (path relative to the repo root).

## How to tell it's working

`test.sh` in this folder: a POSIX `sh` fixture test that builds throwaway git repos and tables in a temp folder (made-up names) and prints one `ok` or `FAIL` line per check. Cases: each place; a new topic; a missing ideas file (with a non-default `ideas_file`); a missing `## Log` and `## Dropped`; a merge with two origins and a merge with no matching line; two repos in one table; a decision-ticket row (exit `3`, a good row in the same table not written); malformed rows (column count, unknown place, bad origin, no reason, a bad row after a good one); a missing ticket file; no commit made. Run it with `sh skills/idea/test.sh`.
