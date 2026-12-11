# 01: an ambiguous short ref name no longer switches the main guard off

Status: ready-for-agent
Check: `sh tools/githooks-test.sh` and `sh skills/settings/test.sh` pass, including the new cases: a local branch named `origin/main` and a tag named `main` each still refuse a commit on `main`.
Blocked by: None (can start immediately)

**What to build:** The main guard learns the guarded branch name from `git symbolic-ref --short`. When a local branch is called `origin/main`, or a tag is called `main`, git prints the longer `remotes/origin/main` or `heads/main` to stay unambiguous, so the hooks guard the wrong name and commits to `main` pass. The reader of the default branch (`skills/settings/policy.sh` near line 92) and the matching read in `templates/.githooks/pre-commit` (near line 12) take the full ref (`refs/remotes/origin/HEAD`, `refs/heads/...`) and strip the prefix themselves. This finding was reproduced by a reviewer, but spec decision 1 still applies as a habit: the first step is the failing fixture case.

**Blocked by:** None (can start immediately).

- [ ] First step: a fixture case in `tools/githooks-test.sh` (and one in `skills/settings/test.sh` for the policy function) that creates a branch `origin/main` (and, separately, a tag `main`) and shows a commit to `main` is let through; it fails before the fix.
- [ ] `policy.sh` and `pre-commit` read the full ref and strip `refs/remotes/origin/` or `refs/heads/` in the script; no `--short`.
- [ ] The fix is made in `templates/.githooks/` and `skills/settings/`, and the changed hook files are copied to this repo's `.githooks/` in the same PR (spec decision 3).
- [ ] `sh tools/githooks-test.sh`, `sh skills/settings/test.sh` and their callers pass.
- [ ] `docs/REFACTOR.md` marks this finding done with the PR number; `CHANGELOG.md` has one line.
- [ ] One PR for this ticket (`fix/` branch).
