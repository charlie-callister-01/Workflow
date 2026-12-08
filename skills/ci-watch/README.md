# ci-watch

A shared script folder, not a skill: it has no `SKILL.md`, and `/open-pr` calls it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It waits for a PR's checks and prints the result. It reads checks through the [`platform`](../platform/README.md) module (one-shot `ci_checks` and `ci_log` calls) and its settings through [`settings`](../settings/README.md). Spec: [P3-c Shipping 2](../../workspace/archive/specs/p3-c-shipping-2/spec.md).

Needs POSIX `sh`, `awk`, `sed`, `git`, and `gh` or `az`.

## Usage

```text
sh skills/ci-watch/ci-watch.sh <path> [<pr>]
```

One blocking call: run it in the background so the session is told when it ends. `<pr>` is the PR number; without it, the open PR of the current branch is used. It polls `ci_checks` every 15 s (`CI_WATCH_INTERVAL` overrides the interval, in seconds, for tests) and prints exactly one of:

- `ci: pass`
- `ci: fail`, then one `check: <name>` line per failing check, then the last 30 lines of the first failing check's log, or `log: <url>` when there is no log to read (always on azure)
- `ci: pending (timed out after <n>m)`, or `ci: pending (timed out after <n>m, no checks registered)` when no check ever appeared
- `ci: none`

Any pending check keeps it waiting; any failed check (cancelled counts) makes the result `fail`; skipped and neutral count as pass. Exit `0` when a result was printed, `2` on a usage error or a bad setting (the settings module checks `ship.*` against their kinds in `defaults.md`; `CI_WATCH_INTERVAL` must be a whole number; stderr: `bad setting: <key> must be <kind>, got '<value>'`), `3` on platform trouble (stdout: the `? (<why>)` line, also for "no open PR for <branch>").

## Settings

| Setting | Default | Meaning |
|---|---|---|
| `ship.ci_watch` | `auto` | `auto`: watch only if checks appear within `ship.ci_grace`, else `ci: none`. `on`: wait for checks until `ship.ci_timeout`; none by then gives the timed-out line. `off`: print `ci: none` without calling the platform. |
| `ship.ci_grace` | `90` | seconds `auto` waits for checks to appear |
| `ship.ci_timeout` | `20` | minutes to wait for pending checks |

The defaults live in `skills/settings/defaults.md` (`## Shipping`); the script has no fallbacks of its own: a `ship.*` key with no value (or one an older `defaults.md` lacks) exits 2 with `no value for <key>; is skills/settings/defaults.md installed?`. `ship.ci_tries` is read by `/open-pr`, not here. A project's `ci_command` setting replaces `ci_checks` (see the platform README).

## Test

`sh skills/ci-watch/test.sh` sets `ci_command` and `settings` lines in a fixture project (no fake `gh` or `az`; only the platform suite fakes them, from `tools/fakes/`).
