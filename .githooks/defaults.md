# Settings defaults

The toolbox's defaults for the settings module (see `skills/settings/README.md` in the toolbox). The last source in the order: a `## Checks` line or a line in `docs/agents/workflow-settings.md` wins over these. Form: `- key: value  # reason`. A value that is empty or a `<...>` placeholder counts as unset (`pr.track` below).

## Checks

The `everyday` values from decision ticket 31 (Verification).

- verify.check_line: required  # every change is defined with a Check line
- verify.evidence: required  # a code PR carries the command that was run and its real output
- review: code-review  # code PRs get a review pass
- review.small-change: self  # a small change is reviewed by the author only
- autonomy: normal  # the agent asks at the usual decision points

## PR tracks

Read by `/open-pr` and `repo-facts track` to pick the PR track.

- pr.track: <unset>  # unset: the track is chosen from the diff; fast, notes, code-fast or detail forces one
- pr.track.notes_paths: docs/adr/ workspace/specs/ workspace/research/  # docs here make a docs-only PR the notes track (space-separated path prefixes)
- pr.fast_code_max_lines: 100  # a code diff under this many added plus removed lines is code-fast (provisional)

## Session files

Read by `session-facts` for the LOG file it reads and writes, and by the `idea` batch for the ideas file.

- log_file: docs/LOG.md  # the session LOG, one line per session
- ideas_file: workspace/ideas.md  # the project's ideas file: the `idea` batch files backlog ideas and its Log and Dropped sections here

## Git hooks

Read by the hooks in `templates/.githooks/` (seeded into `.githooks/`), not by the settings script.

- main_paths_file: <unset>  # unset: no exceptions on the guarded branch; else a file of allowed paths, one per line: a folder (inbox/), an exact file (docs/LOG.md), or "<path> append" for append-only (only added lines may reach the branch)
- private_terms_check: off  # on: pre-push refuses commits that mention a term in the private deny-list

## Shipping

Read by `ci-watch` and `/open-pr` (the CI loop after a PR is opened).

- ship.ci_watch: auto  # auto: watch only when checks appear within ship.ci_grace; on: wait for checks until ship.ci_timeout; off: never watch
- ship.ci_tries: 3  # CI runs (one ci-watch each) /open-pr watches before it gives up: green first time is 1 try; after this many red runs it stops and reports
- ship.ci_timeout: 20  # minutes to wait for pending checks
- ship.ci_grace: 90  # seconds auto waits for checks to appear
