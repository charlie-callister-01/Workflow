# platform

A shared script folder, not a skill: it has no `SKILL.md`, and other scripts call it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It is the one place that runs `gh` (github) or `az repos` (azure) for a project's pull requests. `repo-facts` calls it; `sync-main` and `ci-watch` call it too. Specs: [P3-c Shipping 2](../../workspace/specs/p3-c-shipping-2/spec.md), [P3-c Platform depth](../../workspace/specs/p3-c-platform-depth/spec.md).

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
| `create <base> <head> <title> <body-file>` | what the CLI prints: the new PR's URL (github) or id (azure) | `pr_command` | `PR_BASE`, `PR_TITLE`, `PR_FILE`; `<title>`, `<file>`, `<base>` in the command become quoted variables | yes |
| `ci_checks <pr>` | one `<pass\|fail\|pending><TAB><name><TAB><link>` row per check (none: no checks yet). github: `gh pr checks`; azure: the PR's build policies, the link is the run URL. Skipped, neutral and github `STALE` are `pass`; cancelled and azure `expired` are `fail`; unknown words stay `pending`. | `ci_command` | `PR_NUMBER` | yes |
| `ci_log <link>` | at most the last 30 lines of the failing run's log. github: `gh run view <id> --log-failed`, the id from the link. azure: exit 3, `? (no log on azure)` | `ci_log_command` | `PR_CHECK_LINK` | yes |
| `pr_edit <pr> <body-file>` | replaces the PR's body with the file's text; prints what the CLI prints | `pr_edit_command` | `PR_NUMBER`, `PR_FILE` | yes |

## Adapters

`<platform>_<op>` functions only call `gh` or `az` and turn platform words into normalised ones. They read no settings and print no `?` lines, with one exception: a refusal that needs no CLI call (`azure_ci_log`, a link with no run id) is exit 3 with one `? (<why>)` line on stdout, which the runner passes on. A CLI failure is a non-zero exit with the reason on stderr; the runner words it as `? (<label> failed: <first error line>)`.

## Sign-in

Every operation that calls `gh` or `az` checks sign-in first, `create` and `pr_edit` included: `? (gh not signed in)`. An override never does, and `signed_in` itself has no override.

## Overrides

A setting `<op>_command` replaces the adapter on any platform. It runs in the project folder with the environment names above set. Its output goes through the same filter as the adapter's (so `ci_command` rows and `ci_log_command` lines are normalised and cut like the adapter's). An override that fails gives `? (<setting> failed: <first error line>)`.

## Exit codes

- `0` done.
- `2` usage error.
- `3` platform problem: stdout is one `? (<why>)` line, e.g. `? (gh not signed in)`, `? (gh pr list failed: HTTP 502)`, `? (no platform: line in workflow-settings.md)`.

## Not here

`ps1` ports and REST fallbacks (`gh api`, `az devops invoke`). Answer checks come with ticket 02 of the platform-depth spec (the table's check slot passes everything through for now).

## Test

`sh skills/platform/test.sh` uses a fake `gh` and `az`.
