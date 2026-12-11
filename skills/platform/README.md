# platform

A shared script folder, not a skill: it has no `SKILL.md`, and other scripts call it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It is the one place that runs `gh` (github) or `az repos` (azure) for a project's pull requests. `repo-facts` calls it; `sync-main` and `ci-watch` call it too. Specs: [P3-c Shipping 2](../../workspace/archive/specs/p3-c-shipping-2/spec.md), [P3-c Platform depth](../../workspace/archive/specs/p3-c-platform-depth/spec.md).

It is **called, not sourced**, the same pattern as `skills/settings/policy.sh`. It needs POSIX `sh`, `awk`, `sed`, the `settings` folder next to it, and `gh` or `az`.

```text
sh skills/platform/platform.sh <path> <operation> [<args>]
```

Inputs are arguments only. The platform comes from the project's `platform:` setting (`github` or `azure`); every call runs in the project folder.

## The table

Each operation is one line of the table at the top of `platform.sh`: its argument count, its override setting, the environment names an override gets, the output filter and check, whether it needs sign-in, and the CLI labels used in error lines. One runner applies the line in this order: usage, override, platform, sign-in, adapter or override, check, print or one `?` line. The runner never branches on the platform name. To add an operation, add a table line and a `github_<op>` and `azure_<op>` adapter.

| Operation | Prints | Override setting | Environment handed to the override | Sign-in |
|---|---|---|---|---|
| `signed_in` | `yes` or `no` | none | | no |
| `open_prs` | one `<number><TAB><title><TAB><branch>` row per open PR | `pr_list_command` | none | yes |
| `pr_state <branch>` | `<open\|merged\|closed> #<n> <head-sha>` for the branch's newest PR (open first, then merged, then closed), or `none`. `<head-sha>` is `-` when unknown. Platform words never come out. | `pr_state_command` | `PR_BRANCH` | yes |
| `create <base> <head> <title> <body-file>` | the new PR's link or id: the first line holding a URL, else the first non-empty line (azure's `pr_command` prints several lines) | `pr_command` | `PR_BASE`, `PR_TITLE`, `PR_FILE`; `<title>`, `<file>`, `<base>` in the command become quoted variables | yes |
| `ci_checks <pr>` | one `<pass\|fail\|pending><TAB><name><TAB><link>` row per check (none: no checks yet). github: `gh pr checks`; azure: the PR's build policies, the link is the run URL. Skipped, neutral and github `STALE` are `pass`; cancelled and azure `expired` are `fail`; unknown words stay `pending`. | `ci_command` | `PR_NUMBER` | yes |
| `ci_log <link>` | at most the last 30 lines of the failing run's log. github: `gh run view <id> --log-failed`, the id from the link. azure: exit 3, `? (no log on azure)` | `ci_log_command` | `PR_CHECK_LINK` | yes |
| `pr_edit <pr> <body-file>` | replaces the PR's body with the file's text; prints what the CLI prints | `pr_edit_command` | `PR_NUMBER`, `PR_FILE` | yes |
| `pr_automerge <pr> <method>` | `set`. Turns on auto-merge; `<method>` is `squash`, `merge` or `rebase` (anything else: exit 3, `? (unknown merge method: <m>)`). github: `gh pr merge --auto --<method>`; azure: auto-complete with `--squash true` (squash) or `--squash false` (merge); `rebase` is refused with `? (azure auto-complete cannot rebase ...)` since the CLI cannot set it. The CLI's own words are dropped. | `pr_automerge_command` | `PR_NUMBER`, `PR_METHOD` | yes |

## Adapters

`<platform>_<op>` functions only call `gh` or `az` and turn platform words into normalised ones. They read no settings and print no `?` lines, with one exception: a refusal that needs no CLI call (`azure_ci_log`, a link with no run id) is exit 3 with one `? (<why>)` line on stdout, which the runner passes on. A CLI failure is a non-zero exit with the reason on stderr; the runner words it as `? (<label> failed: <first error line>)`.

## Sign-in

Every operation that calls `gh` or `az` checks sign-in first, `create` and `pr_edit` included: `? (gh not signed in)`. An override never does, and `signed_in` itself has no override.

## Overrides

A setting `<op>_command` replaces the adapter on any platform. It runs in the project folder with the environment names above set. Its output goes through the same filter as the adapter's (so `ci_command` rows and `ci_log_command` lines are normalised and cut like the adapter's). An override that fails gives `? (<setting> failed: <first error line>)`.

## Exit codes (the whole interface callers may rely on)

- `0` answer: the checked answer is on stdout.
- `2` usage error: the message is on stderr.
- `3` platform problem: stdout is exactly one `? (<why>)` line, and nothing a caller needs is on stderr. E.g. `? (gh not signed in)`, `? (gh pr list failed: HTTP 502)`, `? (no platform: line in workflow-settings.md)`.

Callers branch on the first word of stdout (`?`, or the answer's own first word) and copy the reason through; they never parse stderr or re-check an answer.

## Checked answers

The runner judges every answer after the filter and before printing it. A failed check is exit 3 with `? (<source> printed: <first line, cut to 60 chars>)` (`nothing` when empty), where `<source>` is the override setting name or the adapter's CLI label (`gh pr list`).

| Operation | Check |
|---|---|
| `pr_state` | exactly one line: `open\|merged\|closed #<digits> <sha or ->`, or `none` |
| `open_prs` | rows of `<digits><TAB><title><TAB><branch>` (none is fine); `refs/heads/` is stripped here, once; a row with more than three fields keeps its first three |
| `ci_checks` | rows of `<pass\|fail\|pending><TAB><name><TAB><link>` after normalising (none is fine); a two-field row (`<status><TAB><name>`) gets an empty link; any other row is not normalised and fails |
| `create` | at least one non-empty line; any shape beyond that passes, because the PR already exists once the CLI exits 0 (a deliberate relaxation of "exactly one line") |
| `pr_automerge` | exactly one line, `set` |
| `pr_edit`, `ci_log`, `signed_in` | none: `pr_edit` counts by its exit code only |

## Not here

`ps1` ports and REST fallbacks (`gh api`, `az devops invoke`).

## Test

`sh skills/platform/test.sh` uses a fake `gh` and `az`.
