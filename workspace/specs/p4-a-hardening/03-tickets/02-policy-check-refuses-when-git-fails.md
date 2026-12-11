# 02: policy `check` refuses a commit when git fails

Status: ready-for-agent
Check: `sh skills/settings/test.sh` passes, including the new case `policy.sh . check HEAD <bad sha>` exits non-zero with git's error shown.
Blocked by: None (can start immediately)

**What to build:** `policy_check_lines` in `skills/settings/policy.sh` (near line 140) builds the list of a commit's paths from a `git diff ... | tr` pipe, so the pipe's status is `tr`'s and a git failure ("fatal: bad object") ends as an allowed commit. Capture git's output and its status first, and refuse (non-zero exit, git's message on stderr) when git fails. The hooks pass valid ids so the hole is latent there; this closes it for every caller.

**Blocked by:** None (can start immediately).

- [ ] The fixture case (`policy.sh . check HEAD <bad sha>` currently prints "fatal: bad object" and exits 0) is written first and fails before the fix.
- [ ] git's output and status are captured before the list is processed; a failure refuses the check and prints git's message.
- [ ] A valid check still passes and a valid disallowed path is still refused (existing cases unchanged).
- [ ] `templates/.githooks/policy.sh` is the installed copy of this module: copy it in the same PR, and copy to this repo's `.githooks/` too (spec decision 3).
- [ ] `sh skills/settings/test.sh`, `sh tools/githooks-test.sh` and callers pass.
- [ ] `docs/REFACTOR.md` marks this finding done with the PR number; `CHANGELOG.md` has one line.
- [ ] One PR for this ticket (`fix/` branch).
