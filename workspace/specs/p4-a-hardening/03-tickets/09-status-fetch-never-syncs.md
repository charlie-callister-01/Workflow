# 09: `status --fetch` never moves home's main branch or worktree

Status: ready-for-agent
Check: `sh skills/home-kit-status/test.sh` passes, including the new case: `status --fetch` against a fixture home whose local `main` is behind `origin` and checked out leaves the ref and worktree unchanged.
Blocked by: None (can start immediately)

**What to build:** `status --fetch` can fast-forward home's local `main` and rewrite the worktree that has it checked out, which breaks status's promise never to write to a repo. `skills/home-kit-status/status.sh` near line 56 passes `IDEA_NO_SYNC=$nosync`, which is empty under `--fetch`, so `idea --count` runs main-commit's sync. Always pass `IDEA_NO_SYNC=1` (counting needs no sync).

**Blocked by:** None (can start immediately).

- [ ] Evidence is "not reproduced; from reading the code" (spec decision 1): first step is the failing fixture case (`--fetch`, `main` behind and checked out, compare ref and a tracked file before and after). If it cannot be made to fail, close as "not reproduced" and keep the case as a regression test.
- [ ] If it fails: `IDEA_NO_SYNC=1` is always passed; inbox counts are unchanged in both modes.
- [ ] `sh skills/home-kit-status/test.sh` and `sh skills/home-kit-idea/test.sh` (a caller of the same env switch) pass.
- [ ] `docs/REFACTOR.md` marks this finding done (or "not reproduced") with the PR number; `CHANGELOG.md` has one line.
- [ ] One PR for this ticket (`fix/` branch).
