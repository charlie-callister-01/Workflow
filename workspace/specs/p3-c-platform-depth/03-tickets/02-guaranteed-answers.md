# 02 Answers: checked output, callers branch on the first word

Status: ready-for-agent
Blocked by: 01
Spec: [P3-c Platform depth](../spec.md), decisions 5-8
Repo: Workflow

## What

The platform module guarantees its answers, so every caller gives a bad answer one meaning.

- The runner's output checks (decision 5): `pr_state`, `open_prs` (strip `refs/heads/` here, once), `ci_checks` (after normalising), `create` (exactly one non-empty line), and `pr_edit` (exit code only). A failed check is exit 3 with `? (<source> printed: <first line, cut to 60 chars>)`, where `<source>` is the override name or the adapter label.
- The strict exit interface (decision 6) is written once in `skills/platform/README.md`: exit 0 answer, exit 2 usage on stderr, exit 3 exactly one `? (<why>)` line on stdout.
- Callers branch, they do not parse (decision 7):
  - `repo-facts` (`plat`, `format_prs`, its `pr_state` reading) switches on the first word and prints the `?` reason as `prs: ?` / `pr_state: ?`;
  - `sync-main` stops reading platform stderr, re-splitting state words and checking number and sha;
  - `ci-watch` stops handling `open #` itself.
- `ci-watch` timeout line: `ci: pending (timed out after <m>m, no checks registered)` when no check ever appeared (decision 8). `skills/open-pr/SKILL.md` stops calling `platform.sh ci_checks` itself and copies the reason into its `CI:` line.
- Caller tests: update the cases whose expected wording changes. They may keep the fake CLI they have; ticket 03 moves them.
- `CHANGELOG.md` line.

Not doing: moving caller tests onto overrides (03), settings checks (04).

## Check

Run the suites in parallel, not one after another (stopgap until the suite-speed ratchet lands): one background job per suite in a single shell command, then `wait`, then each log's tail, for example `T=$(mktemp -d); for s in platform repo-facts session-facts sync-main ci-watch; do sh skills/$s/test.sh > "$T/$s.log" 2>&1 & done; wait; tail -n 3 "$T"/*.log`. While iterating, run only the suite you are changing.

`sh skills/platform/test.sh` passes with one malformed-answer case per check in decision 5 and the `refs/heads/` strip. `sh skills/repo-facts/test.sh`, `sh skills/session-facts/test.sh`, `sh skills/sync-main/test.sh`, `sh skills/ci-watch/test.sh` (including a timeout-with-no-checks case) and `sh tools/lint-skills` pass.

Then, in a fixture project whose `pr_state_command` prints `garbage`:
- `repo-facts` prints `pr_state: ? (pr_state_command printed: garbage)`;
- `sync-main` refuses with the same reason;
- `ci-watch` exits 3 with it.
