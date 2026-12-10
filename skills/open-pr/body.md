# open-pr: three-question check, body and checks

Read from `SKILL.md` steps 3 and 7 and the closing Verification.

## Three-question check (step 3)

- `Works: <the evidence command> → <result>`
- `Matches plan: <source> → yes | no (<what differs>)`: against the ticket row or spec the `Check:` line points to (its Touch and Not doing scope); when `Check:` holds the check itself, the session note's "Scope and decisions"; with neither, `Matches plan: n/a (no plan)`, which does not stop.
- `Simple: yes | no (<what could go>)`

Any `no`, or a failed check, stops: ask `owner`. It happens before step 5, so the helper never meets it.

## Body (step 7)

The track picks the body; the mode only adds or drops the review, the explainer and the wait:

| track | Show | Ask |
|---|---|---|
| `fast` | title, 1 to 3 lines, the changed files | the same |
| `notes` | the `fast` body plus `## Summary` and one why line | the same |
| `code-fast` | `## Summary` and `## Evidence` only, no Merge Danger, then `## Verification` | the same |
| `detail` | the `code-fast` body, no explainer line | `Explainer: <link>` (if any), the `/pr` body, then `## Verification` |

Every row also gets the `CI:` and `Ship:` lines (step 9); `fast` and `notes` get a `## Verification` holding only those two. Before the CI watch, write `CI: pending` and the real `Ship:` line (per `ci.md`) in `## Verification`; after the watch, replace the `CI: pending` line with the real `CI:` line.

On a `detail` Ask body: an escalation reason (a `code-fast` branch raised to `detail`) goes in the body's first line, `Escalated: <why>`; review findings left unfixed by choice go in a `## Review notes` section just before `## Verification`, one line each with the reason.

**`## Verification`** (code tracks): the settled `Check:` line from step 3, pasted verbatim (never `n/a` when one exists), the three lines from step 3, a runnable check you run yourself in `<path>` with its command and the last ~20 lines of real output (a manual check: steps and result, marked `manual`), and `settings <path> in-force`. `verify.evidence` `required` with no evidence: refuse, open nothing.

**Escalated from `code-fast`** (step 2): step 0 printed no `explainer:` line (`repo-facts` prints it only for a `detail` track it computes itself, and cannot see your escalation). Write it by hand: `explainer recommended: yes, because <changed code file> is code, not a test file`; `no` when only test files or docs changed (`git -C <path> diff --name-only origin/<main>...HEAD`).

## Final checks (run before reporting done; fix a failure)

| Check | Pass condition |
|---|---|
| First line | the first output line is `Session project: <name> (<path>)` |
| Rebase | the rebase and `push --force-with-lease` ran with no conflict (else `rebase --abort` ran and the skill stopped) |
| Track | `track:`, `why:` and `mode:` were printed before the body was written |
| Check | code tracks: the three lines are in `## Verification`; a `no` stopped the run |
| PR body | code tracks: `## Verification` holds the `Check:` line, the output tail and `settings in-force` |
| PR created | `repo-facts pr-create` printed a PR link |
| CI | `ci.md` was followed: one `CI:` and one `Ship:` line are in the PR's `## Verification` and the PR was updated |
| Merge | only a Show PR of track `fast` or `notes` with `ship.automerge.docs` on and `CI: pass` was set to auto-merge |
| Report | the PR link, the merge type and the `CI:` line were reported |
