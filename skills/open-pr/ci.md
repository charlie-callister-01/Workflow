# CI watch, the CI line and the Ship line

Read by the PR mechanics (SKILL.md step 5 onward). `<ps>` is `sh <absolute path of the platform folder>/platform.sh <path>` (an absolute script path: a relative one fails with `settings module not found`), `<pr>` the PR number from `pr-create`.

## Watch

Read the settings in one call, `settings <path> get ship.ci_watch ship.ci_tries ci.skip_docs` (it checks them: exit 2 is a bad `ship.*` setting, so stop and say why). `fast` or `notes` track with `ci.skip_docs` `on`: skip the watch; the line reads `CI: skipped (docs, ci.skip_docs)`. `ship.ci_watch` `off`: skip, `CI: skipped (ship.ci_watch off)`. Else run `sh <open-pr folder>/../ci-watch/ci-watch.sh <path> <pr>` in the background (you are told when it ends; no polling turns). Each run is one try (`<n>`); `ship.ci_tries` is how many red runs you accept. Act on its one result:

- `ci: pass` or `ci: none`: done.
- `ci: fail`: fix the cause named by the `check:` and log lines, commit, `git -C <path> push`, watch again. After `ship.ci_tries` red runs: stop and report.
- `ci: pending (timed out after <m>m)` or `... , no checks registered)`: stop with no fix. The reason is in the line; do not call the platform yourself.
- A `?` line (exit 3) or exit 2 (`bad setting:` line): stop, say why.

Without `ci-watch` or `platform`: no watch, `CI: none (ci-watch not installed)`.

## The CI line

`<n>` = runs watched. Minutes: only the timed-out line has them (`<m>` from `ci-watch`; neither it nor `platform` returns a run duration). For `pass`, write the line without minutes; never guess them:

- `CI: pass after <n> tries` (green the first time is 1 try)
- `CI: none`
- `CI: skipped (docs, ci.skip_docs)` or `CI: skipped (ship.ci_watch off)`
- `CI: gave up after <n> tries (<checks>)`
- `CI: timed out after <m>m`, plus ` (no checks registered)` when the ci-watch line says so
- `CI: none (<why>)` for a `?` line or a bad setting

## The Ship line

`Ship: <show|ask> (<mode>, track <track>) · automerge <on|off> · ci_watch <value> · ci_tries <n> · helper <tier>`: the `ship.mode` setting as `<mode>`, the others as read (`automerge` is `ship.automerge.docs`, `helper` is `ship.helper`).

## Record, then merge when Show allows it

Put the `CI:` and `Ship:` lines in the body file's `## Verification` (on `fast` and `notes`, create that section holding only these two lines), then `<ps> pr_edit <pr> <file>`.

Auto-merge: only when the track is `fast` or `notes` (never a code PR, even when `ship.mode` forces Show), the PR is Show, `ship.automerge.docs` is `on` and the `CI:` line reads `pass` (not `none`, `skipped`, `gave up` or `timed out`): `<ps> pr_automerge <pr> squash`. `set` is done; a `?` line or non-zero exit: report the reason and leave the PR for the owner.
