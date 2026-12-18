# 08: real run: refit Fitness-App to v2

Status: ready-for-human
Check: the spec's Check (`workspace/specs/p4-b-refit-migrations/spec.md`, ## Check) passes; in Fitness-App, the refit PR has one commit per migration, no `.claude/skills/ship`, no STATUS, HANDOFF or `.scratch/`, an `agents:` line, hooks byte-identical to the toolbox's, and `workflow_version` an `origin/main` commit.
Blocked by: 06, 07

**What to build:** P4's Finish, half: the owner runs `/refit-workflow` in Fitness-App (primed at `61d2625`, preset full) after `Install-GlobalSkills.ps1`, with the agent following the skill. Fitness-App is public: only neutral process files change. Findings go back to the toolbox as `fix/` tickets, not hand edits in Fitness-App.

- [ ] Refit PR open in Fitness-App for the owner.
- [ ] Each migration's Check output and the template merge plan quoted in that PR.
- [ ] A LOG line in this repo naming the Fitness-App PR; roadmap row P4-b marked done; ADR 0027 accepted; a short ADR for decisions 7, 9 and 10.
