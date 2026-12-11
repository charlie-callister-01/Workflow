# 11: the same LOG line does not land twice on main

Status: ready-for-agent
Check: `sh skills/end-session/test.sh` passes, including the new case: log-lines writes a line to `main`, a same-day save amends the same text into the PR branch, the branch merges with the union driver, and `docs/LOG.md` holds the line once.
Blocked by: 10

**What to build:** After a PR merges, `main`'s LOG can hold the same line twice. `skills/end-session/log-lines.sh` (near line 62) writes the line to `main`, a same-day save amends the same text into the branch's LOG, and the union merge driver for `docs/LOG.md` keeps both. Fix: skip the `main` insertion when the PR branch already carries the line, or drop exact duplicates when saving (choose one and say why in the PR).

**Blocked by:** 10 (same script, and both change where and when log-lines inserts a line).

- [ ] Failing case first, at the git level: the sequence above with the union driver set as in the repo's `.gitattributes`; today the line appears twice.
- [ ] The chosen fix leaves one copy; a line that differs only slightly is not treated as a duplicate (exact match only).
- [ ] `sh skills/end-session/test.sh` and callers pass.
- [ ] `docs/REFACTOR.md` marks this finding done with the PR number; `CHANGELOG.md` has one line.
- [ ] One PR for this ticket (`fix/` branch).
