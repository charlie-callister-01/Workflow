# 04 Typed settings

Status: ready-for-agent
Blocked by: 02
Spec: [P3-c Platform depth](../spec.md), decisions 12-14
Repo: Workflow

## What

The settings module checks every value against the kind `defaults.md` declares, and callers drop their own checks.

- `skills/settings/defaults.md`: every key's comment starts with its kind (`[a|b|c]`, `[n]` or `[n 1..60]`, `[paths]`, `[text]`). The two `.githooks` copies (`.githooks/defaults.md`, `templates/.githooks/defaults.md`) stay byte-identical to it. `parse.awk` is unchanged.
- `settings.sh` checks on read:
  - a bad value → exit 2 `bad setting: <key> must be <kind>, got '<value>' (from <source>)`;
  - no value anywhere → exit 2 `no value for <key>; is skills/settings/defaults.md installed?`;
  - unset (empty or `<...>`) always passes.
- Multi-key `get`: one key prints the bare value (today's callers unchanged). Several keys print `<key>: <value>` lines in the order asked, and any bad or missing key fails the whole call with exit 2, naming the first.
- Callers drop their own checks:
  - `skills/ci-watch/ci-watch.sh` (its settings validation) and `platform.sh` read their keys in one multi-key call;
  - `skills/repo-facts/repo-facts.sh` (`pr.track`, `pr.fast_code_max_lines`) still prints `track: ?` with the settings module's reason;
  - `skills/open-pr/SKILL.md` reads `ship.*` through `settings.sh get`.
- `CUSTOMISING.md` links to `defaults.md` for kinds and does not repeat them.
- `CHANGELOG.md` line.

**Runs in parallel with 03.** This ticket owns `skills/settings/*`, the three `defaults.md` copies, the scripts `ci-watch.sh`, `repo-facts.sh` and `platform.sh` (settings reads only), `skills/open-pr/SKILL.md` and `CUSTOMISING.md`. In `skills/ci-watch/test.sh` and `skills/repo-facts/test.sh` it changes **only** the bad-setting cases (`ship.*`, `pr.track`, `pr.fast_code_max_lines` errors). 03 rewrites the rest of those files, so keep edits there small and self-contained.

## Check

Run the suites in parallel, not one after another (stopgap until the suite-speed ratchet lands): one background job per suite in a single shell command, then `wait`, then each log's tail, for example `T=$(mktemp -d); for s in platform repo-facts session-facts sync-main ci-watch; do sh skills/$s/test.sh > "$T/$s.log" 2>&1 & done; wait; tail -n 3 "$T"/*.log`. While iterating, run only the suite you are changing.

`sh skills/settings/test.sh` passes, with cases for a bad value per kind, a missing value, multi-key `get` (order, and failing on the first bad key) and a check that every key in `defaults.md` has a kind. `sh tools/githooks-test.sh`, `sh skills/ci-watch/test.sh`, `sh skills/repo-facts/test.sh`, `sh skills/platform/test.sh` and `sh tools/lint-skills` pass. A fixture with `ship.ci_tries: lots` makes `ci-watch` exit 2 with the `bad setting:` line, and a bad `pr.track` makes `repo-facts` print `track: ?` with the same reason. `cmp` shows the three `defaults.md` copies are identical.
