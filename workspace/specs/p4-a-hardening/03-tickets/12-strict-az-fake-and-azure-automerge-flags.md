# 12: a strict `az` fake, and the Azure auto-merge flags fixed behind it

Status: ready-for-agent
Check: `sh skills/platform/test.sh` passes, including the new cases: the `az` fake exits 2 on a flag not in its per-command list (shown with `--merge-strategy`), and `azure_pr_automerge` calls `az repos pr update` with `--auto-complete true --squash true` for squash, `--squash false` for merge, and refuses `rebase`.
Blocked by: None (can start immediately)

**What to build:** Every Azure `pr_automerge` call fails, so a docs PR with `ship.automerge.docs` on is never merged automatically: `azure_pr_automerge` (`skills/platform/platform.sh` near line 235) passes `--merge-strategy`, which `az repos pr update` does not have. The test asserts that flag (`skills/platform/test.sh` near line 262) and `tools/fakes/az` accepts any flag, so the suite stayed green. First make the fake strict (spec decision 4): `tools/fakes/az` keeps a list of the flags it accepts per command and exits 2 on any other with an "unrecognized arguments" message like the real CLI. Then the strict fake fails the old test and the adapter; fix the adapter to `--auto-complete true --squash true` for squash and `--squash false` for merge, refuse `rebase` (the CLI cannot set it), and fix the test's expectation. Any other existing test that passes an az flag the real CLI lacks is fixed, not the fake loosened.

**Blocked by:** None (can start immediately).

- [ ] First step: the strict-fake case showing the current adapter call fails (this is the reproduce step; the finding was confirmed from the CLI reference, not a real az run).
- [ ] `tools/fakes/az` lists accepted flags per command (every command the suites call) and exits 2 on anything else.
- [ ] `azure_pr_automerge` uses the flags above; `rebase` is refused with a clear message and the callers' "not enabled" path handles it.
- [ ] Every suite that uses the az fake passes: `sh skills/platform/test.sh`, plus the other suites that run `tools/fakes/az` (grep `fakes/az`), and callers.
- [ ] `skills/platform/README.md` and `platforms/azure.md` mention the squash/merge-only limit if they list auto-merge strategies.
- [ ] `docs/REFACTOR.md` marks the Azure auto-merge finding and the az half of the fakes finding done with the PR number; `CHANGELOG.md` has one line.
- [ ] One PR for this ticket (`fix/` branch).
