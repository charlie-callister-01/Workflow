# Trial: AGENTS.md as the main file

Moved from the old board in `notes/trials.md` (decision 11 of the [P2-b spec](../../workspace/archive/specs/p2-b-evidence/spec.md)). This trial ran before the trial template existed, so it has the old board's columns rather than the template's headings. The second-agent guide that went with it is now the last section of [`_template.md`](_template.md).

- **Change**: instructions in `AGENTS.md`, `CLAUDE.md` only `@AGENTS.md` ([decision 0006](../../docs/adr/0006-agents-md-source.md)). Beta copies: `beta/templates/AGENTS.md`, `beta/templates/CLAUDE.md`, `beta/tools/Install-Workflow.ps1`, `beta/skills/setup-workflow/`, `beta/skills/refit-workflow/`.
- **Should improve (success check)**: a second agent (Antigravity CLI) follows the same rules with no second instruction file, and Claude Code behaves as before; switching agents mid-work needs no re-explaining.
- **Track**: beta.
- **Trial project**: a personal GitHub project (switched by hand, following the second-agent section of the template); this repo.
- **Started**: 2026-11-22.
- **Rollback** (it moved project files): `git rm CLAUDE.md`, `git mv AGENTS.md CLAUDE.md`, remove `workflow_track: beta`, delete local `.agents/`.
- **Notes**: first use of the beta track, built by hand: refit can't install `beta/` yet (ticket 17), and the global setup/refit stay production. Findings went in the project's `.scratch/<agent>-trial.md`, summary to `workspace/research/`.
- **Verdict**: **keep** (2026-11-23): promoted as the first v2 change; beta copies moved over production. First impressions (slow but solid; too many permission prompts, then a stalled session) in `workspace/research/2026-11-24-agents-instruction-files-and-skill-folders.md`; the full write-up is still open. Shim dropped by ticket 06 (2026-11-24).
