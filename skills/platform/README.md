# platform

A shared script folder, not a skill: it has no `SKILL.md`, and other scripts call it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It is the one place that runs `gh` (github) or `az repos` (azure) for a project's pull requests. `repo-facts` calls it; `sync-main` and `ci-watch` call it too. Spec: [P3-c Shipping 2](../../workspace/specs/p3-c-shipping-2/spec.md).

It is **called, not sourced**, the same pattern as `skills/settings/policy.sh`. It needs POSIX `sh`, `awk`, `sed`, the `settings` folder next to it, and `gh` or `az`.

## Usage

```text
sh skills/platform/platform.sh <path> signed_in
sh skills/platform/platform.sh <path> open_prs
sh skills/platform/platform.sh <path> pr_state <branch>
sh skills/platform/platform.sh <path> create <base> <head> <title> <body-file>
sh skills/platform/platform.sh <path> ci_checks <pr>
sh skills/platform/platform.sh <path> ci_log <link>
sh skills/platform/platform.sh <path> pr_edit <pr> <body-file>
```

Inputs are arguments only. The platform comes from the project's `platform:` setting (`github` or `azure`); every call runs in the project folder.

| Operation | Prints |
|---|---|
| `signed_in` | `yes` or `no` |
| `open_prs` | one `<number><TAB><title><TAB><branch>` row per open PR |
| `pr_state <branch>` | `<open\|merged\|closed> #<n> <head-sha>` for the branch's newest PR (open first, then merged, then closed), or `none`. `<head-sha>` is `-` when unknown. Platform words (`MERGED`, `active`, `completed`, `abandoned`) never come out. |
| `create` | what the CLI prints: the new PR's URL (github) or id (azure) |
| `ci_checks <pr>` | one `<pass\|fail\|pending><TAB><name><TAB><link>` row per check (none: no checks yet). github: `gh pr checks`; azure: the PR's build policies, the link is the run URL. Skipped, neutral and github `STALE` (a superseded check) are `pass`; cancelled and azure `expired` (never finishes) are `fail`; unknown words stay `pending`. |
| `ci_log <link>` | the last 30 lines of the failing run's log. github: `gh run view <id> --log-failed`, the id from the link. azure: exit 3, `? (no log on azure)` |
| `pr_edit <pr> <body-file>` | replaces the PR's body with the file's text; prints what the CLI prints. github: `gh pr edit <pr> --body-file <file>`; azure: `az repos pr update --id <pr> --description` with the file read in |

`open_prs`, `pr_state`, `ci_checks`, `ci_log` and `pr_edit` need a signed-in CLI; `create` lets the CLI report its own failure.

## Exit codes

- `0` done.
- `2` usage error.
- `3` platform problem: stdout is one `? (<why>)` line, e.g. `? (gh not signed in)`, `? (gh pr list failed: HTTP 502)`, `? (no platform: line in workflow-settings.md)`.

## Overrides

A setting `<op>_command` replaces one operation on any platform. It runs in the project folder, and its output is passed on unchanged apart from the row clean-up above.

| Setting | Replaces | Prints |
|---|---|---|
| `pr_list_command` | `open_prs` | the `open_prs` rows |
| `pr_state_command` | `pr_state` | the `pr_state` words; the branch is in `$PR_BRANCH` |
| `pr_command` | `create` | anything; `<title>`, `<file>` and `<base>` become quoted variables |
| `ci_command` | `ci_checks` | the `ci_checks` rows (any platform words; the PR number is in `$PR_NUMBER`) |
| `pr_edit_command` | `pr_edit` | anything; the PR number is in `$PR_NUMBER`, the body file's path in `$PR_FILE` |

An override that fails gives `? (<setting> failed: <first error line>)`.

## Not here

`ps1` ports and REST fallbacks (`gh api`, `az devops invoke`).

## Test

`sh skills/platform/test.sh` uses a fake `gh` and `az`.
