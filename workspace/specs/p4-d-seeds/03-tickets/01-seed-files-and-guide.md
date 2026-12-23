# 01: Seed files and the Seeds guide

Status: ready-for-agent
Check: `seeds/spike.md`, `seeds/everyday.md` and `seeds/production.md` each hold exactly one `<!-- seed:checks -->` … `<!-- /seed:checks -->` block whose lines match the spec's table (`awk` between the markers shows four lines for spike and production, five for everyday); `seeds/README.md` names every Checks setting from `skills/settings/` defaults plus `plan.review`, `adr`, `high_risk`, `gate.pre_push`, `deploy`; `sh skills/doc-check/doc-check.sh links seeds` exits 0; `sh tools/lint-skills` passes.
Blocked by: None (can start immediately)

**What to build:** the seed content the rest of the slice reads. One file per stakes value, each a two-line intro, the literal `## Checks` block between markers a script can cut on, and an "Also seeds" list (`.githooks/` for `everyday` and `production`; a pointer to "Protect `main`" in `SETUP.md`, written in ticket 06). Lines per the spec's table: `production`'s screenshot rule is a trailing comment on `verify.evidence`, not a new value. `seeds/README.md` is the module's guide (spec, slice 1 point 2; decision 37 point 6). Nothing reads these files yet: `distribute` starts in ticket 04.

- [ ] `seeds/spike.md`, `everyday.md`, `production.md` with the marked Checks block and "Also seeds".
- [ ] `seeds/README.md`: what each stakes value seeds and why; every Checks setting with values and how to switch it on, off-by-default ones included; what `deploy: on` brings in; lint snippets (.NET `.editorconfig` severities, ESLint for JS/TS); how to tell it works (`## Seeded from` plus `## Verification`).
- [ ] The Shipping guide and `templates/docs/agents/change-flows.md` link to `seeds/README.md` instead of repeating settings.
- [ ] `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, squash: docs only).
