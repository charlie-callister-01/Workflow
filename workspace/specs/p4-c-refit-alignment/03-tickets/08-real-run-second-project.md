# 08: Real run: refit the second primed personal project

Status: ready-for-human
Check: the spec's Check (`workspace/specs/p4-c-refit-alignment/spec.md`, ## Check) passes. In the second project, the refit pull request has `refit.md` with a decision on every row and a commit on every align row, one commit per migration, one alignment-fixes commit, `workflow_version` in the last commit, a notes or fast track, `refit.sh pending` empty and `doc-check links` clean. The project's name appears nowhere in this repo.
Blocked by: 01, 02, 03, 04, 05, 06, 07

**What to build:** nothing new. The owner runs `/refit-workflow` from home on the second primed personal project (named in home only), after `tools/Install-GlobalSkills.ps1` and home's `scripts/copy-skills` have picked up 01-07. The findings go back into `/align-audit`'s checklist and the ideas list, as the first refit's did.

- [ ] Global skills and home's copies refreshed from `origin/main`.
- [ ] Refit run and its pull request opened in the second project.
- [ ] New kinds of finding added to the checklist (a small PR here).
- [ ] Roadmap row P4-c marked done; short ADR for spec decisions 3, 5, 10 and 11.

## From the inbox (2026-12-22)
- align-audit checklist: add finished work with open labels, unarchived finished folders, specs deleted instead of archived, machine-specific paths in settings, settings that repeat a built-in default, facts living only in a file about to be removed, a tracked run-once third-party skill (P4-c 08) (idea 2026-12-22 · Workflow)
- align-audit checklist: flag any live doc with its own next step or current state line that the plan or phase files contradict (P4-c 08) (idea 2026-12-22 · Workflow)
- align-audit checklist false alarms: build tickets in finished folders need no Check line; broken links in generated source files are not fixed by hand (P4-c 08) (idea 2026-12-22 · Workflow)
