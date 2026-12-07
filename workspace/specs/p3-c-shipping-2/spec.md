# P3-c Shipping 2

Status: agreed 2026-12-07 (grilling, two rounds, 17 questions)
Roadmap: P3-c. From: [decision 15](../../archive/maps/toolbox-roadmap/decisions/15-after-implementation.md#answer) points 5, 8, 9, 10 and 11 (stage 3), the P2 architecture review's candidate 5 (complete platform adapters) and the medium [`docs/REFACTOR.md`](../../../docs/REFACTOR.md) entry "repo-facts adapters take their inputs through globals". Depends on P3-b (building starts once P3-b tickets 01 and 02 have merged; this spec can merge before).

## Why

After `/open-pr` opens a PR, nobody watches CI: a red check is found later by the owner. The platform calls are spread out: `repo-facts` holds github and azure adapters that read their inputs from globals and answer only some operations, and `sync-main` calls `gh` directly, so it is GitHub-only. A third copy for CI would make every new platform three changes.

## What it is

1. **A shared `platform` module** (`skills/platform/platform.sh`), called by `repo-facts`, `sync-main` and `ci-watch` (see Ticket 01 notes), with one function per operation for each platform.
2. **`skills/ci-watch/`** (new shared script folder, one `sh` body): one blocking run that waits for a PR's checks and prints the result in a line or a few.
3. **The CI fix loop in `/open-pr`**, with four `ship.*` defaults and a `CI:` line in the PR's `## Verification`.

## Decisions

1. **One `platform` module.** Operations: `signed_in`, `open_prs`, `pr_state`, `create`, `ci_checks`, `ci_log`, for `github` (`gh`) and `azure` (`az repos`, `az pipelines`). Each function takes its inputs as arguments (one comment line per function naming them), which closes the REFACTOR entry. They return **normalised** words: `open` / `merged` / `closed` for a PR, `pass` / `fail` / `pending` / `none` for CI. Callers never see platform words (`MERGED`, `completed`, `active`).
2. **Overrides per operation**, not a third adapter. Any one operation can be replaced on any platform by an `<op>_command` setting run in the project folder. `pr_list_command` (prs) and `pr_command` (create) keep their names; new: `pr_state_command`, `ci_command`. An override must print the same normalised words.
3. **`ci-watch` is its own folder** (it waits, unlike `repo-facts`' quick read-only views; one more observable module). Usage: `sh skills/ci-watch/ci-watch.sh <path> [<pr>]`. One blocking call, run in the background so the session is notified when it ends (no polling turns). It prints exactly one of:
   - `ci: pass`
   - `ci: fail` plus one `check: <name>` line per failing check and the last ~30 lines of the failing log
   - `ci: pending (timed out after <n>m)`
   - `ci: none`
4. **Azure CI depth:** status, failing check names and the run URL from the PR's build policies; no log tail (it needs REST, see 9).
5. **`ship.ci_watch: auto | on | off`.** `auto` watches only when checks appear within `ship.ci_grace` seconds of the start, else `ci: none`. `on` waits for checks until `ship.ci_timeout` (for platforms whose checks register slowly). `off` never watches (slow or flaky CI, or no automatic fixes wanted).
6. **The loop lives in `/open-pr`**, `ci-watch` reports one run. On `ci: fail`, `/open-pr` fixes, pushes and watches again, up to `ship.ci_tries`, then stops and reports. On a timeout it stops and reports without a fix. On the `fast` or `notes` track with `ci.skip_docs: on` it skips `ci-watch` entirely.
7. **The trace:** `/open-pr` adds one `CI:` line to the PR's `## Verification`: `CI: pass after <n> tries, <m>m`, `CI: none`, `CI: skipped (docs, ci.skip_docs)`, `CI: skipped (ship.ci_watch off)`, `CI: none (<why>)` (platform trouble or a bad `ship.*` setting), `CI: gave up after <n> tries (<checks>)` or `CI: timed out after <m>m`. It is the evidence decision 15's stage-3 trial is measured on.
8. **Defaults** in `skills/settings/defaults.md` under a new `## Shipping` section: `ship.ci_watch: auto`, `ship.ci_tries: 3`, `ship.ci_timeout: 20` (minutes), `ship.ci_grace: 90` (seconds). `ship.mode` and `ship.automerge.docs` wait for P3-d.
9. **`sh` only:** no `ps1` port, no `gh api` or `az devops invoke` REST fallback (P3-b decision 9).
10. **`sync-main` moves onto `pr_state`**, which gives it Azure.

## Tickets

| # | Ticket | Depends on |
|---|---|---|
| 01 | `skills/platform/`: the module (decisions 1, 2) with today's operations (`signed_in`, `open_prs`, `pr_state`, `create`), README, `test.sh` with its own fake `gh` and `az` for each operation on both platforms and each override; `repo-facts` uses it with its output unchanged (its `test.sh` and fakes untouched); remove the REFACTOR entry. See "Ticket 01 notes" | P3-b 01, 02 merged |
| 02 | `skills/ci-watch/`: adds `ci_checks` and `ci_log` to the module; decisions 3-5, README, `test.sh` with fake `gh` and `az` (pass, fail with log tail, azure fail without log, pending timeout, `auto` with no checks, `on`, `off`, `ci_command` override) | 01 |
| 03 | `sync-main` calls `pr_state` (decision 10); `test.sh` gains azure cases with a fake `az` | 01 |
| 04 | Wiring: `/open-pr` loop, docs skip and `CI:` line (decisions 6, 7); the four defaults (decision 8) and their rows in `skills/settings/README.md`; CHANGELOG; Shipping lines in `guides/systems-map.md` and `USING.md` | 02 |

### Ticket 01 notes

Grilled 2026-12-07, one round; note 1 confirmed in a second.

1. **Called, not sourced** (confirmed 2026-12-07 after P3-b merged: `sync-main` and `repo-facts` both call `policy.sh` this way): `sh ../platform/platform.sh <path> <op> [args]`, the same pattern as `settings/policy.sh`, so the module can be run by hand and tested alone, and its names stay out of the caller's. A caller stops with exit 1 when the folder is not installed next to it.
2. **`pr_state` prints `<open|merged|closed> #<n> <head-sha>`, or a bare `none` when the branch has no PR** (azure: `lastMergeSourceCommit`; `-` when the sha is unknown). `sync-main` needs the sha when the remote branch is gone; `repo-facts` drops it.
3. **Exit codes:** 0 with the result; 2 usage; 3 a platform problem (no `platform:` line, CLI missing, not signed in, the call failed), with one `? (<why>)` line on stdout. Callers keep their own wording around it (`prs: ? (...)`, `refused: ...`).
4. **Existing overrides keep their output:** `pr_list_command` prints `number<TAB>title<TAB>branch` rows and `pr_command` prints the PR link, as today. Only the new `pr_state_command` and `ci_command` print the normalised words.
5. **CI operations wait for ticket 02**, so ticket 01 is a pure refactor.

### Tickets 02 and 03 notes

Grilled 2026-12-07, one round.

1. **The wait loop lives in `ci-watch`** (02): it calls `ci_checks` every 15 s until the checks finish, the grace ends or the timeout; the platform module stays one-shot calls, so github, azure and a `ci_command` override wait the same way. The interval is fixed, not a setting; an environment variable overrides it in tests. Not `gh pr checks --watch` (github only, no grace).
2. **`ci_checks` prints one row per check** (02): `<pass|fail|pending><TAB><name><TAB><link>`; no rows means no checks yet. `ci-watch` derives the result: any `pending` waits, any `fail` fails, else pass. Skipped and neutral count as `pass`, cancelled as `fail`. `ci_log <link>`: github takes the run id from the link (`gh run view <id> --log-failed`, last 30 lines); azure exits 3 with `? (no log on azure)` and `ci-watch` prints the URL instead (decision 4). A `ci_command` override prints the same rows.
3. **`sync-main` refuses when `pr_state` cannot answer fully** (03): a platform problem (exit 3) gives `refused: <why>`; a merged PR whose head sha is `-` gives `refused: merged PR #<n> has no head commit`. Nothing changes in either case (decision 3: unsure means refuse); the same holds for a `pr_state_command` that prints `-`.
4. **`ci_command` may print raw platform words** (02 review, owner 2026-12-07): the module normalises them, so an override need not print `pass`/`fail`/`pending` itself; this loosens decision 2 for `ci_command` only.
5. **State mapping** (02 review): GitHub `STALE` counts as `pass`, Azure `expired` as `fail`; a bad `ship.*` value exits 2 (3 stays platform trouble).
6. **For ticket 04:** `ship.ci_watch: on` with no checks ever registered ends as `ci: pending (timed out ...)`; the `CI:` line says `CI: timed out after <m>m (no checks registered)` in that case. Ticket 04 also moves the four `ship.*` defaults into `defaults.md` with CUSTOMISING rows (and a row for `ci_command`) and drops ci-watch's hardcoded fallbacks.
7. **After ticket 04:** one `/improve-codebase-architecture` pass over `platform`, `ci-watch`, `sync-main` and `repo-facts` together (the `ci_log` dispatch special case, `github_ci_checks` copying `run()`, `last30`, the `? (<why>)` parsing each caller does), then one `fix/` PR, before P3-c closes.

## Ticket 04 notes (review, owner 2026-12-07)

- `ship.ci_tries` counts watches: one try is one `ci-watch` run, "CI: pass after 1 tries" is green first time, and `/open-pr` gives up after `ship.ci_tries` red runs.
- New platform operation `pr_edit <pr> <body-file>` (github `gh pr edit`, azure `az repos pr update`) with a `pr_edit_command` override (`$PR_NUMBER`, `$PR_FILE`); `/open-pr` calls it instead of naming `gh` or `az`.
- Distinct `CI:` lines: `ship.ci_watch: off` is `CI: skipped (ship.ci_watch off)`; ci-watch exit 3 or 2 is `CI: none (<why>)`.

## Check

Check: `sh skills/platform/test.sh`, `sh skills/repo-facts/test.sh`, `sh skills/ci-watch/test.sh`, `sh skills/sync-main/test.sh` and `sh tools/lint-skills` pass. Then the real run in Workflow:
1. A code PR that touches `skills/` (so `lint-skills` CI runs) shows `CI: pass after 1 tries, <m>m` (or more tries) in its `## Verification`.
2. A docs PR shows `CI: skipped (docs, ci.skip_docs)`.

## Done when

- [ ] The Check above passes and its output is in the PR.
- [ ] No script outside `skills/platform/` calls `gh` or `az` directly.
- [ ] The REFACTOR entry "repo-facts adapters take their inputs through globals" is removed.
- [ ] Roadmap row P3-c marked done.

## Not doing

- `ship.mode`, `ship.automerge.docs`, Show / Ask (P3-d).
- Acting on review comments (only when the owner asks, decision 15 point 5).
- A `ps1` port; REST fallbacks.
- A real Azure run: follow-up in an Azure project, not a Done-when row.
