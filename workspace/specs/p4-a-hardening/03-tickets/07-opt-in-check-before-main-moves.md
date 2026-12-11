# 07: branch-commit and log-lines check the opt-in before moving anything

Status: ready-for-agent
Check: `sh skills/branch-commit/test.sh` and `sh skills/end-session/test.sh` pass, including the new cases: with no `docs/LOG.md append` entry, local `main` behind `origin` and checked out, log-lines prints "skipped" (exit 3) and `main` and the worktree are unchanged; the same with a conflicting local edit leaves ref, index and worktree untouched.
Blocked by: None (can start immediately)

**What to build:** On a repo that has not opted in to LOG lines on `main`, `/end-session` prints "skipped" but has already fast-forwarded the local `main` and rewritten the worktree that has it checked out. branch-commit's writer loop calls `sync_branch` (`skills/branch-commit/branch-commit.sh` near line 361, doing `update-ref` and `read-tree -m -u`) before `check_queue` (near line 368) refuses, and `skills/end-session/log-lines.sh` (near line 62) uses that refusal as its opt-in test. Fix: run `check_queue` before `sync_branch` moves anything, and have log-lines read the `docs/LOG.md append` opt-in itself before it calls branch-commit. Also show branch-commit's stderr when it refuses (today log-lines shows it only on success, so the warning from the conflicting-edit case was swallowed).

**Blocked by:** None (can start immediately).

- [ ] Failing cases first, both reproduced in a fixture (plain behind-and-checked-out case; conflicting local edit leaving a moved ref and a staged revert).
- [ ] `check_queue` runs before `sync_branch`; a refused call changes no ref, index or file.
- [ ] log-lines reads the opt-in itself and skips without calling branch-commit when it is absent; its output line and exit 3 stay as they are.
- [ ] log-lines shows branch-commit's stderr when branch-commit fails.
- [ ] Opted-in repos behave as before (existing cases green).
- [ ] `sh skills/branch-commit/test.sh`, `sh skills/end-session/test.sh` and callers (`skills/save-session`, home kits that call main-commit) pass.
- [ ] `docs/REFACTOR.md` marks this finding done with the PR number; `CHANGELOG.md` has one line.
- [ ] One PR for this ticket (`fix/` branch).
