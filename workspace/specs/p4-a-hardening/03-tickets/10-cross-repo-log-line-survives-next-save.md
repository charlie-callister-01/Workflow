# 10: a cross-repo LOG line on an open PR branch survives that repo's next save

Status: ready-for-agent
Check: `sh skills/end-session/test.sh` passes, including the new case: log-lines adds a line to another repo's open PR branch, that repo's own same-day save runs, and both lines are in `docs/LOG.md`.
Blocked by: 07

**What to build:** A line that `/end-session` adds to another repo's open PR branch is lost when that repo's own session saves later the same day. `skills/end-session/log-lines.sh` (near line 83) prepends it at the top of `docs/LOG.md`, and session-facts' save rule replaces the top same-day line for the branch, which is now the foreign line. Fix: insert the line below the branch's own entry, or have the save rule replace only its own line (pick one in the ticket and say why; the save rule lives in `skills/session-facts/`, so that suite is touched if it changes).

**Blocked by:** 07 (07 changes the top of `log-lines.sh`'s flow; both edit the same script).

- [ ] Evidence is "not reproduced; from reading the code" (spec decision 1): first step is the failing fixture case (foreign line added, then the repo's own save the same day). If the line survives, close as "not reproduced" and keep the case as a regression test.
- [ ] If it fails: the fix keeps the foreign line and the branch's own entry both present, and a second save the same day still replaces only its own entry.
- [ ] `sh skills/end-session/test.sh`, plus `sh skills/session-facts/test.sh` if the save rule changed, and callers pass.
- [ ] `docs/REFACTOR.md` marks this finding done (or "not reproduced") with the PR number; `CHANGELOG.md` has one line.
- [ ] One PR for this ticket (`fix/` branch).
