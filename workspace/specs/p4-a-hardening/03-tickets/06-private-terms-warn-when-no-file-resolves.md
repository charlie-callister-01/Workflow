# 06: the private-terms check warns when it is on and no file resolves

Status: ready-for-agent
Check: `sh tools/githooks-test.sh` passes, including the new case: `private_terms_check: on` with no `private_terms_file` line prints a one-line warning on stderr and the push still goes ahead; with a file the check runs and prints no warning.
Blocked by: 04

**What to build:** A repo with `private_terms_check: on` and no `private_terms_file` line pushes with no check and no message (`templates/.githooks/pre-push` near line 44). P3 dropped the `../home` default and treats an empty result as "no file: no check", so repos that relied on the default lost the check when their hooks were re-seeded. When the check is on and no file resolves, print one warning line on stderr (naming the missing `private_terms_file` setting). Update `guides/working-from-home.md` (near line 54), which still describes the old default.

**Blocked by:** 04 (same hook file, nearby lines in the terms-file reading).

- [ ] Evidence is "not reproduced; from reading the code" (spec decision 1): first step is the failing fixture case; if the hook already warns, close as "not reproduced" and keep the case as a regression test.
- [ ] The warning is one line on stderr and does not change the exit status (a missing file stays "no check", now visible).
- [ ] `guides/working-from-home.md` states the file must be named and no longer implies the `../home` default.
- [ ] Copy the changed hook to this repo's `.githooks/` in the same PR.
- [ ] Out of this ticket: "have refit add the `private_terms_file` line" belongs to P4-b refit (see the report's questions); this ticket only leaves a note in the PR body.
- [ ] `sh tools/githooks-test.sh` and callers pass.
- [ ] `docs/REFACTOR.md` marks this finding done (or "not reproduced") with the PR number; `CHANGELOG.md` has one line.
- [ ] One PR for this ticket (`fix/` branch).
