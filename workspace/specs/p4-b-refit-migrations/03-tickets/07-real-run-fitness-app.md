# 07: Real run: refit Fitness-App to v2

Status: ready-for-agent
Check: In the Fitness-App clone on the refit branch, `git log --oneline` shows one commit per applied migration then one template-merge commit; `test ! -e .claude/skills/ship && test ! -e docs/STATUS.md && test ! -e docs/HANDOFF.md` succeeds (adjust paths to where the files sat); `grep workflow_version docs/agents/workflow-settings.md` shows the toolbox's current commit; one PR is open there.
Notes: Fitness-App is a public repo and the session is run from it as session project; this ticket is the P4 Finish half, and the owner merges.
Blocked by: 05, 06

**What to build:** Run `/refit-workflow` (update path) in Fitness-App, the oldest seed with the retired `ship` copy, so it exercises the most migrations. On its own branch it applies migrations (a), (b), (c), (e) one commit each, then one template-merge commit, moves `workflow_version` to the toolbox's commit last, and opens one PR for the owner. Refit writes only neutral process files there: no private repo names, paths or employer or customer names. Gaps the run exposes in the toolbox come back as new tickets or `fix/` branches, not patched silently in the PR.

**Blocked by:** 05 (the update path), 06 (the toolbox no longer ships STATUS and HANDOFF).

- [ ] One PR in Fitness-App, one commit per migration, then the merge commit, version bump last.
- [ ] No `.claude/skills/ship`, no STATUS or HANDOFF, `status_file` and `handoff_file` dropped.
- [ ] `workflow_version` equals the toolbox commit used.
- [ ] The spec's Check output (the three test and lint commands plus the grep) is pasted into the PR.
- [ ] Nothing private appears in the PR or the files it changes.
