# 01 Home check and clear

Status: in review (fix-ups done)
Blocked by: none
Spec: [P2-i Idea batch](../spec.md), decisions 9 and 10
Repo: home

## What

- `sh scripts/idea --list`: every inbox line on `main`, one per line, as `<inbox file><TAB><line>`.
- `sh scripts/idea --clear <file>`: remove each line listed in `<file>` from whichever `inbox/*.md` holds it, one `main-commit` change per inbox file. A line not found: exit 1 before writing.
- `main-commit` gains a mode that applies the removal to the file as it stands inside its compare-and-swap loop (for example `main-commit remove <path> <lines-file> -m <msg>`), so a line appended during the batch survives. Output and exit codes as the other modes.
- `sh scripts/idea --check <ideas file>...`: decision 10's three rules; exit 1 naming each failing line, 0 when clean.
- Home's `AGENTS.md` repo map lines for the new modes.

## Check

`sh scripts/idea-test.sh` and `sh scripts/main-commit-test.sh` pass with new cases: list; clear across two machine files; clear with a missing line writes nothing; a line appended between read and commit survives a clear; check passes a clean file and fails each of the three rules; grandfathered lines pass. Mutation-checked on the re-read inside the loop and on each check rule.
