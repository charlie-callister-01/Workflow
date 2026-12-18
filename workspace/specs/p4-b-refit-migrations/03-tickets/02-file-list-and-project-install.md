# 02: one file list and `distribute --target project`

Status: ready-for-agent
Check: `sh skills/distribute/test.sh` passes with the new project cases; `powershell -File tools/Install-Workflow.ps1 -Project <empty temp folder> -Preset full -Platform azure -DryRun` prints `copy:` lines from `templates/files.txt` and a `workflow_version:` that `git merge-base --is-ancestor <sha> origin/main` accepts; `sh tools/githooks-test.sh` passes.
Blocked by: 01

**What to build:** a project install that reads one data file. `templates/files.txt` lists every project file, one row each: `<kind> <source> <destination> [condition]`, kind `owned` (the toolbox's: `.githooks/*` with the policy module, `docs/agents/platform.md` from `platforms/<p>.md`, `tools/New-AzurePr.ps1` on azure, `tools/Export-StandaloneHtml.ps1`) or `seeded` (the project's after the first copy: `AGENTS.md`, `CLAUDE.md`, the other `docs/agents/*`, `docs/LOG.md`, `.gitattributes`, the full preset's PLAN, phase and ADR template), condition `preset=<p>` or `platform=<p>` only. `distribute --target project --to <project> --preset <p> --platform <p>` hands off early to a new `project.sh` (sharing `lib.sh`): from `origin/main`, owned files planned against a committed manifest `docs/agents/.distribute-manifest` (`copy`/`replace`/`remove`), seeded files copied only when missing (`copy`, else `skip: exists`), the `CLAUDE.md`-without-`AGENTS.md` case kept as today (skip, refit moves it); hooks staged executable and `core.hooksPath` set as `Install-Workflow.ps1` does now; last line `workflow_version: <origin/main sha>`. Spec What it is 1-2, decisions 7, 9, 11, 13.

- [ ] `templates/files.txt` with a header comment explaining the columns; no STATUS or HANDOFF rows; `templates/docs/STATUS.md` and `HANDOFF.md` deleted.
- [ ] The settings template gains `- agents: <claude>` under "Who and how" (decision 06 point 5).
- [ ] `project.sh` and the `--target project` hand-off; `distribute.sh` stays under 500 lines and gains no other project branches.
- [ ] `tools/Install-Workflow.ps1` is a thin launcher like `Install-GlobalSkills.ps1` (finds Git's sh, passes `-Project`, `-Preset`, `-Platform`, `-DryRun`); `-Skills` is gone; no skill is copied into a project.
- [ ] `skills/setup-workflow/SKILL.md`: step 2 drops the optional-skills question, step 4's command drops `-Skills`, step 5 no longer fills STATUS or HANDOFF.
- [ ] `test.sh` cases: plan into an empty folder; apply; second run replaces owned files only; an edited seeded file is skipped; a `platform=azure` row only on azure; a `preset=full` row only on full; `.githooks` with policy module byte-identical to `skills/settings/`; `workflow_version` is the `origin/main` sha even when the toolbox clone is on another branch.
- [ ] `skills/distribute/README.md` gets the project target and drops its "join in P4" sentence; `AGENTS.md` and `DEVELOPING.md` lines naming `Install-Workflow.ps1`'s behaviour updated; `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit).
