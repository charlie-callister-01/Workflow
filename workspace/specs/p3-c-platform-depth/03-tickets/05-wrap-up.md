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

All of these pass:
- `sh skills/platform/test.sh`, `sh skills/repo-facts/test.sh`, `sh skills/session-facts/test.sh`, `sh skills/sync-main/test.sh`, `sh skills/ci-watch/test.sh`, `sh skills/settings/test.sh`, `sh tools/githooks-test.sh` and `sh tools/lint-skills`;
- spec Check items 1-3;
- `grep -rlE '\b(gh|az) (pr|auth|run|repos|account|pipelines)' skills --include=*.md --include=*.sh | grep -v '^skills/platform/'` prints nothing.
