# 04: `distribute` seeds by stakes and audience

Status: ready-for-agent
Check: `sh skills/distribute/test.sh` and `sh skills/home-kit-sweep/test.sh` pass, with cases for: each stakes value pasting its seed's Checks block into a fresh `AGENTS.md`; `deploy yes` adding `deploy: on`; `personal` dropping the shared-only block and `shared` keeping it with no markers left; Working rules kept only with `--working-rules yes` on `shared`; `.githooks/` only for `everyday` and `production`; PR templates only for `shared`, per platform; no PLAN, phases or ADR template written; `## Seeded from` filled; the printed seeded-files list matching what was written; an unknown `--stakes` or `--preset` failing with usage; an existing `AGENTS.md` left untouched. `powershell -File tools/Install-Workflow.ps1 -Project <empty temp folder> -Stakes everyday -Audience personal -Platform azure -DryRun` prints `copy:` lines and a `workflow_version:`; `grep -rn preset skills/distribute tools templates skills/home-kit-sweep skills/settings/README.md` finds nothing.
Blocked by: 01, 02

**What to build:** `distribute --target project` takes the profile instead of a preset (spec, slice 2 point 1; decisions 3, 9, 10, 13, 14). Flags `--stakes spike|everyday|production`, `--audience personal|shared`, `--working-rules yes|no`, `--deploy yes|no`; `--preset` removed. `templates/files.txt` conditions become `stakes=<s>`, `audience=<a>`, `platform=<p>`; the `.githooks/` rows get `stakes=everyday` and `stakes=production`; the PR template rows `audience=shared` plus their platform; the PLAN, phases and ADR rows go. When it writes a seeded `AGENTS.md` fresh, it fills the seeded parts in sh: the Checks block cut from `seeds/<stakes>.md` (plus `deploy: on`), the shared-only and Working-rules blocks kept or deleted with their markers, and `## Seeded from` (`audience`, `stakes`, today, the toolbox commit) in the settings file. Every run prints `seeded: <file>` per file it wrote. Every other preset reader follows: `Install-Workflow.ps1` parameters, `home-kit-sweep` counting commits under `seeds/` instead of `presets/`, the settings README's wording. `presets/` itself stays until ticket 07.

- [ ] Flags, conditions and the `files.txt` rows as above.
- [ ] `AGENTS.md` and `## Seeded from` filled in sh on a fresh write only.
- [ ] `seeded:` lines printed, on dry run too.
- [ ] `Install-Workflow.ps1`, `home-kit-sweep`, settings README updated; `distribute` README updated.
- [ ] `distribute.sh` stays under 500 lines.
- [ ] `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit).
