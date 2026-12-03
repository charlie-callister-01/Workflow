# 01 Toolbox hooks

Status: done (#109)
Blocked by: `chore/test-lib` merged (both touch the test harness)
Spec: [P2-d Hooks](../spec.md), decisions 1 to 6 and 9
Repo: Workflow

## What

- `templates/.githooks/pre-commit` and `templates/.githooks/pre-push` per decisions 1 to 4: guarded branch from `origin/HEAD`, else `main_branch`, else `main`; `main_paths_file` allow-list in both hooks; `private_terms_check` (default `off`) gating today's private-terms logic, moved from `.githooks/pre-push`. Settings read from `docs/agents/workflow-settings.md` with `sed` (decision 5).
- `main_paths_file` and `private_terms_check` rows in `skills/settings/defaults.md` and `CUSTOMISING.md`.
- This repo moves onto the template: `.githooks/` becomes a copy of `templates/.githooks/`; `docs/agents/workflow-settings.md` sets `private_terms_check: on`.
- `tools/Install-Workflow.ps1` copies `templates/.githooks/` and runs `git config core.hooksPath .githooks` (decision 6); `/setup-workflow` and `/refit-workflow` say so in one line each; the `-DryRun` smoke test shows the copy.
- `tools/githooks-test.sh` on `tools/test-lib.sh` (decision 9); CI paths filter gains `templates/.githooks/**`.
- `CHANGELOG.md` line.

## Check

`sh tools/githooks-test.sh` passes every case in decision 9, mutation-checked (allow-list ignored, check gate ignored, `origin/HEAD` lookup removed: each caught); `sh tools/lint-skills` and `sh skills/settings/test.sh` pass (drift check sees both keys); the install `-DryRun` into an empty temp folder lists `.githooks/pre-commit` and `.githooks/pre-push`.
