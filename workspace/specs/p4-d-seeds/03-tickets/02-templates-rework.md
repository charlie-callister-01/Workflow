# 02: Templates for seeding

Status: ready-for-agent
Notes: between this ticket merging and ticket 06 merging, `/setup-workflow` still asks a preset and fills `<...>`: don't set up a new project in that window (refit is unaffected until 05).
Check: `grep -rn '<[a-z][^>]*>' templates/AGENTS.md templates/docs/agents/workflow-settings.md` shows no placeholder left (only text that must stay, each listed in the PR); `grep -rn 'preset' templates` finds nothing; `templates/AGENTS.md` has one shared-only block with one nested Working-rules block, each opened and closed by its markers; both PR templates have a `## Verification` section; the install smoke test in `docs/agents/workflow-settings.md` still prints `copy:` lines.
Blocked by: None (can start immediately)

**What to build:** the templates in the shape seeding needs (spec, slice 1 points 3 to 6). `templates/AGENTS.md`: a `## Checks` slot that `distribute` fills; one marked shared-only block (branch naming, never commit to `main`, decision 13's six-line flow and size table doable by hand with skill names only in brackets, "the Checks below apply to everyone", a pointer to the PR template's `## Verification`); inside it a marked Working-rules block (05); `## Workflow` trimmed to branch, commits and the Checks pointer, the preset line and the long pipeline gone. The settings template: `## Seeded from` (`audience`, `stakes`, `seeded`, `seed_version`) replaces `preset:`; `platform` and `agents` stay under "Who and how"; the "(presets full and fast-lane)" heading wording goes. Every placeholder in a seeded template becomes `{{...}}`. Two PR templates with `## Verification`: `templates/.github/pull_request_template.md` and `templates/.azuredevops/pull_request_template.md` (rows in `files.txt` come with ticket 04).

- [ ] `templates/AGENTS.md` reworked as above; marker names documented in a comment at the block.
- [ ] `## Seeded from` in the settings template; `preset:` gone.
- [ ] `{{...}}` placeholders in every seeded template.
- [ ] Both PR templates.
- [ ] `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit: `templates/`).
