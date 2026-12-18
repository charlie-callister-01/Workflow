# P4-a Hardening

Status: done 2026-12-18 (13 tickets merged, #176 to #188); agreed 2026-12-11 (grouping approved by the owner)
Roadmap: P4 Hardening. From: the P3 phase-close review ([`docs/REFACTOR.md`](../../../docs/REFACTOR.md) "P3 phase close review (2026-12-11)", #174). Depends on P3 (done). Comes before P4-b Refit, so refit installs the fixed hooks and scripts into projects.

## Why

The P3 close review found holes in the main guard and the private-terms check, and scripts that write to a repo (move `main`, rewrite a worktree, report a push as queued) before the check that should stop them. Refit is about to copy these hooks and scripts into every project, so they get fixed first.

## What it is

One `fix/` ticket per finding below (two findings may share a ticket when they touch the same lines). Each finding's **Where**, **Problem**, **Fix** and **Evidence** are in `docs/REFACTOR.md` under the heading quoted here; the ticket restates them in its own words.

**Guard holes (hooks and policy):**
1. "High: in a new repo the hooks refuse the first commit on any branch but main"
2. "High: an `include` on the terms file's last line is skipped when it has no final newline"
3. "Medium: renaming a file away from a private name is refused"
4. "Medium: the private-terms check is silently off where the old `../home` default was relied on"
5. "Medium (pre-existing): with `color.ui=always` the private-terms check passes everything"
6. "Medium (pre-existing): an ambiguous short ref name switches the main guard off"
7. "Low: policy `check` allows a commit when git fails"

**Writes before a check:**
8. "High: log-lines moves a repo's main branch and worktree before the opt-in check refuses"
9. "Medium: `status --fetch` can move home's main branch and worktree"
10. "High: a push that can never succeed is reported as \"retries next time\" forever"
11. "Medium: a cross-repo LOG line on an open PR branch is overwritten by that repo's next save"
12. "Low: the same LOG line can land twice on main"

**Fakes:**
13. The fakes in `tools/fakes/` (`gh`, `az`) reject a flag the real CLI does not have, so a wrong flag fails the suite. Together with "High: auto-merge never turns on for Azure DevOps PRs", whose wrong `--merge-strategy` flag the fake let through: that fix lands here.

## Decisions

1. **Reproduce first.** A finding whose Evidence says "Not reproduced" or "from reading the code" (4, 9, 11 and any other) gets a first step: write the failing fixture case; if it cannot be made to fail, the ticket closes as "not reproduced" with that case kept as a regression test.
2. **Every fix comes with a fixture case** in the suite of the folder it touches (`tools/githooks-test.sh` for hooks, `skills/<folder>/test.sh` for script folders) that fails before the fix and passes after.
3. **Hook fixes land in `templates/.githooks/`** and are copied to this repo's `.githooks/` in the same PR; home's copy is refreshed by the owner after merge.
4. **Fakes are strict**: each fake keeps a list of the flags it accepts per command and exits 2 on any other, like the real CLI. Existing tests that pass a flag the real CLI lacks are fixed, not the fake loosened.
5. **Not in this slice:** the other Medium findings (a small-change lane), the other Azure findings (attached to the parked live Azure run, home spec 04 ticket 02), the remaining Lows (P4 refactor pass).
6. **One PR per ticket**, `fix/` branches; each PR's evidence is the touched suites plus their callers (AGENTS.md Commands).

## Done when

- [ ] Each of the 13 findings above is fixed or closed as "not reproduced" with its regression case kept.
- [ ] `tools/githooks-test.sh` and every touched `skills/<folder>/test.sh` pass; CI's mutation run passes.
- [ ] Each fixed finding in `docs/REFACTOR.md` is marked done with its PR number.
- [ ] `CHANGELOG.md` has one line per PR.

## Tickets

In `03-tickets/`.
