# 05 Wrap-up

Status: ready-for-agent
Blocked by: 03, 04
Spec: [P3-c Platform depth](../spec.md), Done when, decision 16
Repo: Workflow

## What

- Run the spec's full Check and confirm every Done-when row, with output, for the PR's `## Verification`.
- `CHANGELOG.md`: one line for the pass as a whole, if tickets 01-04 have not already said it.
- `guides/systems-map.md` and `USING.md`: update lines where an interface changed (platform overrides and exit interface, multi-key `settings get`, `ci-watch` timeout reason).
- `docs/REFACTOR.md`: close the entries this pass resolves (architecture review candidates 1-4).
- No roadmap edit. Report the P3-c roadmap row note, and the main chat writes it at PR time.

## Check

Run the suites in parallel, not one after another (stopgap until the suite-speed ratchet lands): one background job per suite in a single shell command, then `wait`, then each log's tail, for example `T=$(mktemp -d); for s in platform repo-facts session-facts sync-main ci-watch; do sh skills/$s/test.sh > "$T/$s.log" 2>&1 & done; wait; tail -n 3 "$T"/*.log`. While iterating, run only the suite you are changing.

All of these pass:
- `sh skills/platform/test.sh`, `sh skills/repo-facts/test.sh`, `sh skills/session-facts/test.sh`, `sh skills/sync-main/test.sh`, `sh skills/ci-watch/test.sh`, `sh skills/settings/test.sh`, `sh tools/githooks-test.sh` and `sh tools/lint-skills`;
- spec Check items 1-3;
- `grep -rlE '\b(gh|az) (pr|auth|run|repos|account|pipelines)' skills --include=*.md --include=*.sh | grep -v '^skills/platform/'` prints nothing.
