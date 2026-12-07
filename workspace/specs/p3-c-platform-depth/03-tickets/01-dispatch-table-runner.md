# 01 Dispatch: one table, one runner

Status: ready-for-agent
Blocked by: none
Spec: [P3-c Platform depth](../spec.md), decisions 1-4, 15
Repo: Workflow

## What

Every platform operation is described once, and one runner applies the description. Callers see no change yet.

- `skills/platform/platform.sh`: one table entry per operation (argument count, override setting, environment names handed to an override, output check slot, needs sign-in). One runner applies it in the decision-1 order (usage, override, platform, sign-in, adapter or override, check, print or `?`). The `case "$op"` block only looks up the table: no per-operation override, sign-in or `?` code in it. Adapters (`<platform>_<op>`) only call `gh`/`az` and normalise words. They never print `?` lines or read settings.
- New override `ci_log_command` (environment `PR_CHECK_LINK`). Existing override names stay.
- `azure_ci_log` is an adapter that exits 3 with `? (no log on azure)`. The runner never branches on the platform name.
- The runner applies "at most the last 30 lines" to `ci_log` output from both the adapter and the override.
- Every `gh`/`az` operation checks sign-in first, `create` and `pr_edit` included. An override never does.
- `github_ci_checks` stops copying `run()`.
- Leave the output checks (decision 5) as pass-through slots. Ticket 02 fills them.
- `skills/platform/README.md` rewritten around the table: the operations, their overrides and environment names, sign-in.
- `CHANGELOG.md` line.

Not doing: answer checks and the caller simplifications (02), fake-CLI and test moves (03), settings kinds (04).

## Check

`sh skills/platform/test.sh` passes with new cases:
- `ci_log_command` override used, and its output cut to the last 30 lines;
- `create` and `pr_edit` signed out → exit 3 `?` line;
- azure `ci_log` → `? (no log on azure)`;
- an override skips the sign-in check.

`sh skills/repo-facts/test.sh`, `sh skills/session-facts/test.sh`, `sh skills/sync-main/test.sh`, `sh skills/ci-watch/test.sh` and `sh tools/lint-skills` pass with no edits to those suites. In `platform.sh`, the `case "$op"` block contains no `_command`, `need_signed_in` or `fail` text.
