# 08: Real run: refit the second primed personal project

Status: resolved
Check: the spec's Check (`workspace/specs/p4-c-refit-alignment/spec.md`, ## Check) passes. In the second project, the refit pull request has `refit.md` with a decision on every row and a commit on every align row, one commit per migration, one alignment-fixes commit, `workflow_version` in the last commit, a light track (notes, fast or code-fast; ticket 09 made the code count code lines only), `refit.sh pending` empty and `doc-check links` clean apart from links the owner kept (`align.keep`). The project's name appears nowhere in this repo.
Blocked by: 01, 02, 03, 04, 05, 06, 07

**What to build:** nothing new. The owner runs `/refit-workflow` from home on the second primed personal project (named in home only), after `tools/Install-GlobalSkills.ps1` and home's `scripts/copy-skills` have picked up 01-07. The findings go back into `/align-audit`'s checklist and the ideas list, as the first refit's did.

- [x] Global skills and home's copies refreshed from `origin/main`.
- [x] Refit run and its pull request opened in the second project.
- [x] New kinds of finding added to the checklist (a small PR here).
- [x] Roadmap row P4-c marked done; ADR 0028 records spec decisions 3, 5, 10 and 11.

## Result

The second project's refit PR merged 2026-12-22. It was 10 code lines: track detail before ticket 09, code-fast after.
`refit.sh pending` is empty; `doc-check links` shows only the two kept logo links.
CI is red on pre-existing web test failures, being fixed in that project.
Findings went to `notes/ideas.md` (2026-12-22 batch) and the align-audit checklist.
