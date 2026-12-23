# 06: Setup and refit ask the profile; "Protect `main`"

Status: ready-for-agent
Check: `sh tools/lint-skills` passes with `setup-workflow` and `refit-workflow` within their budgets; `grep -n preset skills/setup-workflow/SKILL.md skills/refit-workflow/SKILL.md` finds nothing but the old-preset defaults line in refit; both skills' `## Verification` tables have a `doc-check placeholders` row on the seeded files; `sh skills/doc-check/doc-check.sh links SETUP.md seeds` exits 0. A dry setup run into an empty temp repo (questionnaire answered with the defaults) shows the `distribute` call with `--stakes everyday --audience personal --platform github --working-rules no --deploy no`.
Blocked by: 03, 04, 05

**What to build:** the questionnaire wired into both skills (spec, slice 2 points 3, 4, 6; decisions 4, 5, 14, 15). `/setup-workflow` asks one numbered list with defaults, once, before anything is written: audience (`personal`), stakes (`everyday`), platform (`github`), agents (any number, `claude`), Working rules (only for `shared`; `no`), deploys? (`no`), and for `everyday` and `production` per detected stack (.NET, JS/TS) lint rules as errors (`yes`, applying the snippet from `seeds/README.md`). The answers go to `distribute` as flags. `/refit-workflow`: no `## Seeded from` asks the full list during `/align-audit`'s grill with defaults from the old preset and records the answers in `refit.md`'s header for 0010; `## Seeded from` present asks "has the profile changed?" (default no), and yes asks the list and offers the line diff. Both end with the placeholder row. `SETUP.md` gains "Protect `main`": branch protection for `everyday` and `production`, required reviewers by path for shared repos, GitHub and Azure steps.

- [ ] `/setup-workflow` questionnaire and `distribute` flags; placeholder row.
- [ ] `/refit-workflow` profile questions; placeholder row.
- [ ] `SETUP.md` "Protect `main`", linked from `seeds/README.md`.
- [ ] Word budgets kept (lowered after if the count drops).
- [ ] `CHANGELOG.md` one line; after merge, `powershell -File tools/Install-GlobalSkills.ps1`.
- [ ] One PR for this ticket (`feature/` branch, merge commit).
