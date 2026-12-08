# P3-c Platform depth (architecture pass)

Status: agreed 2026-12-07 (grilling, two rounds, 10 questions; see Grill notes)
Roadmap: P3-c, the architecture pass its spec plans after ticket 04 ([P3-c spec](../../../specs/p3-c-shipping-2/spec.md), "Tickets 02 and 03 notes" item 7). From: the architecture review of 2026-12-07 over `platform`, `ci-watch`, `sync-main`, `repo-facts`, `session-facts` and `settings`, read at `ae68368` (candidates 1-4). Depends on P3-c ticket 04 (with its review fix-ups, which add `pr_edit`) being merged.

## Why

The platform module is shallow where it matters. Each operation repeats the override, sign-in and `? (<why>)` handling by hand, and the copies already differ: `pr_state_command` and `pr_command` output is passed through unchecked, `create` skips the sign-in check, `ci_log` has no override and is the only operation that branches on the platform name, and `github_ci_checks` copies `run()`. `pr_edit` adds a seventh copy.

Because the module does not guarantee its answers, its callers each read them their own way. A bad `pr_state` answer is `none` in `repo-facts`, a refusal in `sync-main` and "no open PR" in `ci-watch`. Each caller's tests also fake `gh` and `az` (four fakes in four shapes), so they test the adapters again rather than the caller, and one `gh` flag change breaks four suites. Settings have the same problem one level down: each caller type-checks its own values and words the error its own way.

## What it is

1. **One dispatch path in `skills/platform/platform.sh`:** each operation described once, one runner applies the description, and the adapters are bare `gh` and `az` calls (review candidate 1).
2. **Guaranteed answers:** the platform module checks its own output. Callers branch on the first word and copy `?` reasons through (candidate 2).
3. **Caller tests at the platform seam:** only `skills/platform/test.sh` fakes `gh` and `az`, from one shared fake. Callers test through the `<op>_command` overrides (candidate 3).
4. **Typed settings:** `defaults.md` declares each key's kind, and the settings module checks values and reports bad ones in one form (candidate 4).

## Decisions

### Dispatch (ticket 01)

1. **One table, one runner.** Each operation is described once:
   - its argument count;
   - its override setting;
   - the environment names it hands an override;
   - its output check (decision 5);
   - whether it needs sign-in.

   One runner applies the description:
   1. Check the usage.
   2. Read the override.
   3. Resolve the platform.
   4. Check sign-in.
   5. Run the adapter or the override.
   6. Check the output.
   7. Print, or print one `?` line and exit 3.

   The `case "$op"` block shrinks to looking up the table. Adapters (`<platform>_<op>`) only call `gh` or `az` and turn platform words into normalised ones; they never print `?` lines or read settings.
2. **Every operation that reaches the platform has an override.** New: `ci_log_command` (environment `PR_CHECK_LINK`). Existing names stay: `pr_list_command`, `pr_state_command`, `pr_command`, `ci_command`, `pr_edit_command`. `signed_in` has none, because an override skips the sign-in check. This is what lets decision 9 test callers through overrides alone.
3. **The `ci_log` special case goes:** `azure_ci_log` is an adapter that exits 3 with `? (no log on azure)`, so the runner never branches on the platform name. The 30-line tail stays part of `ci_log`'s interface ("prints at most the last 30 lines"). The runner applies it to adapter and override output alike, so `last30` stops being a github-only helper.
4. **Sign-in is uniform:** every operation that calls `gh` or `az` checks sign-in first, `create` and `pr_edit` included. An override never does.

### Answers (ticket 02)

5. **The platform module checks every answer before printing it.** Anything that fails its check is exit 3 with `? (<source> printed: <first line, cut to 60 chars>)`, where `<source>` is the override name or the adapter label. The checks:
   - `pr_state`: exactly `open|merged|closed #<digits> <sha or ->`, or `none`.
   - `open_prs`: rows of `<digits><TAB><title><TAB><branch>`. `refs/heads/` is stripped here, once.
   - `ci_checks`: rows of `<pass|fail|pending><TAB><name><TAB><link>` after normalising (P3-c note 4 still lets `ci_command` print raw platform words).
   - `create`: exactly one non-empty line (the PR's link or id), so `pr_command` keeps printing the link (P3-c ticket 01 note 4).
   - `pr_edit`: only its exit code counts; any output is passed through.
6. **The exit-code interface is strict:**
   - exit 0: answer on stdout;
   - exit 2: usage error, message on stderr;
   - exit 3: exactly one `? (<why>)` line on stdout, nothing a caller needs on stderr.

   It is written once in the platform README, and every caller relies only on it.
7. **Callers branch, they do not parse.**
   - `repo-facts` (`plat`, `format_prs`, the `pr_state` reading) switches on the first word and prints the `?` reason as its `prs: ?` / `pr_state: ?` line.
   - `sync-main` stops reading platform stderr, re-splitting the state words and checking the number and sha.
   - `ci-watch` stops handling `open #` itself.
   - Every caller gives a malformed answer the same meaning as platform trouble.
8. **`ci-watch` says why a timeout happened:** its timeout line becomes `ci: pending (timed out after <m>m, no checks registered)` when no check ever appeared. `/open-pr` stops calling `platform.sh ci_checks` itself and copies the reason into its `CI:` line.

### Tests (ticket 03)

9. **Caller tests drive the platform module through overrides,** not fake CLIs. `repo-facts`, `session-facts`, `sync-main` and `ci-watch` tests set `<op>_command` lines in their fixture settings that print normalised answers, or garbage for the malformed cases. They test caller behaviour (branching, wording, waiting), not `gh` flags. The overrides are the third adapter at the platform seam, so the seam is real and needs no test-only hook.
10. **One shared fake `gh` and `az`,** in `tools/fakes/` (next to `tools/test-lib.sh`, toolbox-only, never installed). Driven by fixture files or environment, and used only by `skills/platform/test.sh`. That suite owns every adapter case: normalising, sign-in, CLI failures, the azure log refusal, and each check in decision 5. It also covers each override.
11. **Tests stay at the interfaces:** no caller test reaches into `platform.sh` functions or reads its stderr.

### Settings (ticket 04)

12. **`defaults.md` declares each key's kind** in a bracket at the start of the key's own comment: `- ship.ci_watch: auto  # [auto|on|off] auto watches only when…`. The kinds:
   - `[a|b|c]`: one of a list;
   - `[n]` or `[n 1..60]`: a whole number, optionally bounded;
   - `[paths]`: space-separated path prefixes;
   - `[text]`: free text.

   Every key carries a bracket; `skills/settings/test.sh` fails on a key without one. Unset (empty or `<...>`) always passes the check, and there is no `required` marker: every key that needs a value has a default. Defaults and kinds stay in `defaults.md` only ([0020](../../../../docs/adr/0020-one-home-per-fact.md)); `CUSTOMISING.md` links there rather than repeating kinds. `parse.awk` already drops comments, so the hooks' parser copy is unchanged; the two `.githooks` copies of `defaults.md` stay byte-identical.
13. **The settings module checks on read.** A value that breaks its kind is exit 2 with `bad setting: <key> must be <kind>, got '<value>' (from <source>)`. A key with no value anywhere, defaults included, is exit 2 with `no value for <key>; is skills/settings/defaults.md installed?`. `settings.sh <path> get` with one key prints the bare value (today's callers unchanged); with several keys it prints `<key>: <value>` lines in the order asked, and any bad or missing value fails the whole call with exit 2 naming the first bad key, so `ci-watch` and `platform` read in one process per run, not one per key per poll.
14. **Callers drop their own checks:** `ci-watch` (lines 35-43 at `ae68368`) and `repo-facts` (`pr.track`, `pr.fast_code_max_lines`, lines 136-154). `repo-facts` still prints `track: ?`, with the settings module's reason. Markdown skills that need a checked value (`/open-pr`'s `ship.*`) call `settings.sh get` the same way.

### Shape

15. **`sh` only, two platform adapters plus overrides** ([0024](../../../../docs/adr/0024-one-sh-body-shared-script-folders.md) unchanged). No third platform, no REST fallback, no `ps1` port.
16. **One branch, one PR:** `fix/p3-c-platform-depth`, one commit per ticket, merged with a merge commit (`skills/` change), so ticket commits stay bisectable. A ticket's suites pass before the next one starts.

## Tickets

| # | Ticket | Depends on |
|---|---|---|
| 01 | Dispatch: table and runner (decisions 1-4); `ci_log_command`; `pr_edit` and `create` moved onto the runner; platform README rewritten around the table; `skills/platform/test.sh` gains the new override and sign-in cases; caller suites pass unchanged | P3-c 04 merged |
| 02 | Answers: checks in the runner (5), strict exit interface in the README (6); `repo-facts`, `sync-main`, `ci-watch` simplified (7); `ci-watch` timeout reason and `/open-pr` step updated (8); malformed-answer cases in `skills/platform/test.sh` | 01 |
| 03 | Tests: `tools/fakes/` gh and az (10); `skills/platform/test.sh` moves onto them; `repo-facts`, `session-facts`, `sync-main`, `ci-watch` tests move onto overrides with no fake CLI (9, 11) | 02 |
| 04 | Settings: kinds in `defaults.md` and its copies (12); checks, the missing-value message and multi-key `get` (13); `ci-watch`, `repo-facts`, `platform` and `/open-pr` use them (14); `skills/settings/test.sh` bad-value cases and the every-key-has-a-kind check; CUSTOMISING links to `defaults.md` for kinds | 02 |
| 05 | Wrap-up: CHANGELOG line, systems map and USING lines where an interface changed, REFACTOR entries closed, P3-c roadmap row notes the pass | 01-04 |

## Check

Check: `sh skills/platform/test.sh`, `sh skills/repo-facts/test.sh`, `sh skills/session-facts/test.sh`, `sh skills/sync-main/test.sh`, `sh skills/ci-watch/test.sh`, `sh skills/settings/test.sh`, `sh tools/githooks-test.sh` and `sh tools/lint-skills` pass. Then, in a fixture project whose `pr_state_command` prints `garbage`:
1. `repo-facts` prints `pr_state: ? (pr_state_command printed: garbage)`, `sync-main` refuses with the same reason, and `ci-watch` exits 3 with it. One meaning, three callers.
2. `grep -lE '\b(gh|az) (pr|auth|run|repos|account|pipelines)' skills/*/test.sh` lists only `skills/platform/test.sh` (tightened from `'gh \|az '`, which also matched words ending in "gh", such as "through").
3. A `ship.ci_tries: lots` line makes `ci-watch` exit 2 with the settings module's `bad setting:` line.

## Done when

- Every operation is one table entry. The `case "$op"` block has no per-operation override, sign-in or `?` code, and no caller outside `skills/platform/` names `gh` or `az`, Markdown included.
- No caller parses `? (...)`, platform stderr or state words beyond the first word.
- Only `skills/platform/test.sh` fakes `gh` or `az`.
- No caller type-checks a setting itself.
- The Check above passes, with its output in the PR's `## Verification`.

## What it means for P3-d

P3-d (Shipping 3: Show for docs, Ask for code, the three-question check, `pr.explainer`) starts after this pass merges and builds on it. Its spec inherits these rules:

1. **New platform calls are table entries.** Show needs a merge or auto-merge operation, for example `pr_merge <pr> <method>`. It is added as one dispatch-table entry (decision 1):
   - a github and an azure adapter;
   - a `pr_merge_command` override (decision 2);
   - an answer check (decision 5);
   - the strict exit interface (decision 6).

   No skill names `gh` or `az`. Where azure cannot do something, its adapter refuses with exit 3, like `azure_ci_log`.
2. **New settings declare their kind** in `defaults.md` (decision 12):
   - `ship.mode`: one of a list, values set by P3-d;
   - `ship.automerge.docs`: on or off;
   - `pr.explainer`: one of `ask, always, off`.

   `/open-pr` reads them through `settings.sh get` and does no checking of its own (decision 14).
3. **Callers branch on first words.** The Show/Ask decision in `/open-pr` reads `pr_state` and `ci-watch` results by their first word and copies `?` reasons into its report, the same way as decision 7.
4. **Tests go through overrides** (decision 9). P3-d's `/open-pr` and merge paths are tested with `<op>_command` lines in fixtures. Only `skills/platform/test.sh` gains fake-CLI cases for the new operation (decision 10).
5. **The `CI:` line stays the evidence.** Show's auto-merge waits on `ci-watch`'s result. Its reasons are the ones `ci-watch` prints, including `no checks registered` (decision 8).

## Out of scope

- A third platform, REST fallbacks, `ps1` ports.
- `ship.mode`, `ship.automerge.docs`, Show / Ask (P3-d).
- The distribution module and installs taking every script folder a skill calls (Refit and migrations).
- Session skills' fallback prose for a missing script folder.

## Grill notes

Grilled 2026-12-07, two rounds; every recommendation accepted.

1. **Kind syntax:** a bracket at the start of the key's comment (decision 12), not a kinds table or a separate file.
2. **Caller tests:** through overrides only, no `PLATFORM_SH` stand-in. Callers only ever see "not signed in" as a `?` line, which an override that fails or prints garbage produces (decision 9).
3. **Light output checks:** `create` must print one non-empty line; `pr_edit` is judged by its exit code (decision 5).
4. **Log tail:** "at most the last 30 lines" stays in `ci_log`'s interface, applied by the runner (decision 3).
5. **Multi-key `get`:** one key gives a bare value; several give `key: value` lines; any bad key fails the call (decision 13).
6. **Uniform sign-in:** every `gh`/`az` operation checks it, `create` and `pr_edit` included (decision 4).
7. **Settings in this PR:** kinds sit in comments, so the hooks' parser is unchanged; ticket 04 stays in `fix/p3-c-platform-depth` (decision 16).
8. **Every key has a kind:** `[text]` for free text, enforced by `skills/settings/test.sh` (decision 12).
9. **No kinds in CUSTOMISING:** it links to `defaults.md` (decision 12, ticket 04).
10. **Unset passes:** no `required` marker (decision 12).
