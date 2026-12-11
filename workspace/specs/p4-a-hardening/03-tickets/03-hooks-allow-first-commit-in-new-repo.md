# 03: the hooks allow the first commit on a non-main branch in a new repo

Status: ready-for-agent
Check: `sh tools/githooks-test.sh` passes, including the new cases: `git init`, `git checkout -b feature/x`, hooks on, first commit succeeds; an empty remote cloned and branched before the first commit succeeds; a repo with history and no main branch is still refused.
Blocked by: 01

**What to build:** `/setup-workflow` on a brand-new repo cannot commit: step 3 branches to `chore/workflow-setup`, step 4 seeds the hooks, step 6's commit is refused with "no main branch found". With no commits there is no `origin/HEAD` and no existing `main_branch`, `main` or `master`, and `policy_guarded_branch` (used at `templates/.githooks/pre-commit` near line 18 and `pre-push` near line 32) refuses. Fix: when the repo has no commits yet, guard the `main_branch` setting (or `main`) instead of refusing. Keep the tested refusal for a repo that has history and no main branch.

**Blocked by:** 01 (both rewrite how `policy_guarded_branch` and the pre-commit header read the branch name; run them in order to avoid a conflict).

- [ ] First step: the failing case (`git init`, `checkout -b feature/x`, hooks on, `git commit`; today `pre-commit: refusing to commit: no main branch found.`), plus the empty-remote-clone variant.
- [ ] With no commits, the guarded name is the `main_branch` setting, else `main`; a commit to that name is still guarded, a commit elsewhere is allowed.
- [ ] A repo with commits and no resolvable main branch is still refused (existing test stays green).
- [ ] Changes are in `templates/.githooks/` (`pre-commit`, `pre-push`) and `skills/settings/policy.sh` plus its installed copy; copy to this repo's `.githooks/` in the same PR.
- [ ] `skills/setup-workflow/SKILL.md` steps 3 to 6 are checked against the fix and need no change (or the change is named in the PR).
- [ ] `sh tools/githooks-test.sh`, `sh skills/settings/test.sh` and callers pass.
- [ ] `docs/REFACTOR.md` marks this finding done with the PR number; `CHANGELOG.md` has one line.
- [ ] One PR for this ticket (`fix/` branch).
