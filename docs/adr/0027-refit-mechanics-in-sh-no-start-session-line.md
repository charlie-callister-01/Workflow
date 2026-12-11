# Refit's mechanics are an sh script folder; no start-session toolbox line

Status: **accepted** (2026-12-10), P4-b grill. Amends [0012](0012-refit-updates-with-migrations.md) (decision 23 points 7 and 11).

**Refit's update mechanics (pending changes, migrations, three-way merges) are a shared `sh` script folder, `skills/refit/`, with a fixture `test.sh`; migrations are prose steps the agent carries out, and the script only lists them and runs their `Check:` lines. `/start-session` gets no "toolbox: N changes" line.**

Over: (a) the PowerShell script 0012 named, which predates [0024](0024-one-sh-body-shared-script-folders.md) and would be the one mechanics script without the fixture-test harness every other folder has; (b) a script per migration (`apply.sh`), more deterministic but heavy for small, judgment-heavy steps; (c) the start-session line, which needs the toolbox path inside every project while home's `sweep` already shows "seed behind the toolbox" for every repo.

Trade-off: an agent carrying out prose steps can drift from them; each migration's `Check:` run before and after catches a step not done. Projects without home's `sweep` hear about toolbox changes only when someone runs refit.

Reverse it if: a migration's `Check:` passes on a project the steps were not actually applied to, or a project outside home's registry falls behind unnoticed.
