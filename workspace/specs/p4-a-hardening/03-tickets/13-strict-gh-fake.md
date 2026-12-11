# 13: a strict `gh` fake

Status: ready-for-agent
Check: `sh skills/platform/test.sh` passes, including the new case: the `gh` fake exits 2 on a flag not in its per-command list, and every suite that uses the fake still passes with the flags the real CLI has.
Blocked by: 12

**What to build:** The `gh` fake in `tools/fakes/gh` accepts any flag, so a wrong flag in a script or test never fails the suite (the Azure auto-merge bug was this, with `az`). Apply spec decision 4 to `gh`: the fake keeps a list of the flags it accepts per command (`pr create`, `pr view`, `pr list`, `pr merge`, `pr checks`, `run list`, `auth status` and any other it answers) and exits 2 on any other, like the real CLI. Where an existing test or script passes a flag the real `gh` lacks, fix the test or script; do not loosen the fake.

**Blocked by:** 12 (it sets the shape of the strict fake, its flag-list layout and its test helper; `gh` follows the same shape and the two share `tools/fakes/` and `skills/platform/test.sh`).

- [ ] First step: the case that a bogus flag on a `gh` command exits 2 (fails with today's fake).
- [ ] The accepted-flag lists come from the real CLI's documented flags, not from the flags the tests happen to use.
- [ ] Every suite that runs `tools/fakes/gh` passes (grep `fakes/gh`: platform, ci-watch, repo-facts, open-pr kits and others); any wrong flag found is fixed at its source and named in the PR.
- [ ] `docs/REFACTOR.md` marks the gh half of the fakes finding done with the PR number (the finding is done with ticket 12 and this one); `CHANGELOG.md` has one line.
- [ ] One PR for this ticket (`fix/` branch).
