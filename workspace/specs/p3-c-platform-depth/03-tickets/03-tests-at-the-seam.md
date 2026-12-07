# 03 Tests at the platform seam

Status: ready-for-agent
Blocked by: 02
Spec: [P3-c Platform depth](../spec.md), decisions 9-11
Repo: Workflow

## What

Only the platform suite fakes `gh` and `az`. Callers are tested through the `<op>_command` overrides.

- `tools/fakes/`: one shared fake `gh` and one `az`, driven by fixture files or environment. Toolbox-only: never installed (`tools/Install-Workflow.ps1` must not copy it).
- `skills/platform/test.sh` moves onto `tools/fakes/` and owns every adapter case: normalising, sign-in, CLI failures, the azure log refusal, each decision-5 check and each override.
- The `repo-facts`, `session-facts`, `sync-main` and `ci-watch` suites drop their fake CLIs. They set `<op>_command` lines in their fixture settings that print normalised answers, or garbage for the malformed cases. They test caller behaviour (branching, wording, waiting), not `gh` flags. No case reaches into `platform.sh` functions or reads its stderr.
- `CHANGELOG.md` line.

**Runs in parallel with 04.** This ticket owns `tools/fakes/`, `skills/platform/test.sh`, and the `test.sh` files of `repo-facts`, `session-facts`, `sync-main` and `ci-watch`, **except** the bad-setting cases in `skills/ci-watch/test.sh` and `skills/repo-facts/test.sh` (the `ship.*`, `pr.track` and `pr.fast_code_max_lines` error cases), which 04 owns. Leave those cases' expected output as you find them. Change no script outside the test files and `tools/fakes/`.

## Check

Run the suites in parallel, not one after another (stopgap until the suite-speed ratchet lands): one background job per suite in a single shell command, then `wait`, then each log's tail, for example `T=$(mktemp -d); for s in platform repo-facts session-facts sync-main ci-watch; do sh skills/$s/test.sh > "$T/$s.log" 2>&1 & done; wait; tail -n 3 "$T"/*.log`. While iterating, run only the suite you are changing.

`sh skills/platform/test.sh`, `sh skills/repo-facts/test.sh`, `sh skills/session-facts/test.sh`, `sh skills/sync-main/test.sh` and `sh skills/ci-watch/test.sh` pass. `grep -lE '\b(gh|az) (pr|auth|run|repos|account|pipelines)' skills/*/test.sh` lists only `skills/platform/test.sh`. `powershell -File tools/Install-Workflow.ps1 -Project <empty temp folder> -Preset full -Platform azure -Skills core,pr-explainer -DryRun` lists nothing under `tools/fakes/`.
