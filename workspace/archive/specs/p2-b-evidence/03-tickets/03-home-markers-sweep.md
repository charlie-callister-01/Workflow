# 03 Home markers sweep

Status: done (2026-12-03, home #14)
Blocked by: 02 (P2-e's home PR)
Spec: [P2-b Evidence](../spec.md), decisions 3 to 6, 8 and 9
Repo: home (its own branch and PR)

## What

- `scripts/markers`: find home's transcript folder and its worktrees' folders under `~/.claude/projects/`, skip session ids already in `markers/<machine>.tsv` and transcripts changed in the last 60 minutes, run `.agents/skills/marker-reader/marker-reader.sh` on the rest, and add `project` (the first `Session project:` line, else `-`) and `flow` (`n/a`). Commit all new rows through `main-commit` in one call. With no new rows, it makes no commit.
- The header row on first write. Print one summary line: rows added, skipped as running, and the helper's line.
- `scripts/markers-test.sh` with fixture transcripts in a temp `HOME`.
- Home's `AGENTS.md` repo map line; a reminder line in home's `workspace/CONTEXT.md` (decision 9).

## Check

`sh scripts/markers-test.sh` passes, mutation-checked on the dedup key, the 60-minute skip, the folder filter and the project line. Then a real `sh scripts/markers` on this machine adds a row for every finished home session in the last 30 days in one commit on `origin/main`, and a second run straight after prints 0 rows added.
