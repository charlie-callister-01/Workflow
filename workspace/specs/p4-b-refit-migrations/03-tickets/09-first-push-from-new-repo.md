# 09: a brand-new repo can push its first branch

Status: ready-for-agent
Check: `sh tools/githooks-test.sh` passes, including new cases: a repo whose remote has no branches pushes `chore/workflow-setup` with the hooks on; a push to `main` in that repo is still refused; a repo with history and no resolvable main branch is still refused.
Blocked by: None (can start immediately)

**What to build:** `/setup-workflow` on a brand-new repo can push its setup branch. P4-a ticket 03 (#187) let the first commit through, but the pre-push hook still refuses the first push of a non-main branch while the remote has no `main` ("no main branch found"). When the remote has no branches yet (and the local repo has no main branch), guard the `main_branch` setting, else `main`, as the pre-commit fix does, instead of refusing. From the home inbox, 2026-12-18.

- [ ] First step: reproduce the refusal in a fixture (bare empty remote, `git init`, branch, commit, push).
- [ ] The fix lives in `skills/settings/policy.sh` or `templates/.githooks/pre-push`, shared with the pre-commit path where it can be; copies in `templates/.githooks/` and `.githooks/` byte-identical.
- [ ] `sh tools/githooks-test.sh`, `sh skills/settings/test.sh` and callers pass.
- [ ] `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`fix/` branch, merge commit).
