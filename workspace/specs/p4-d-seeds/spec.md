# P4-d Seeds

Status: ready-for-agent
Notes: agreed 2026-12-23 (grilling, two rounds, Q1-Q16).
Roadmap: P4 Seeds, after P4-c and before Routing. From: decisions [37](../../archive/maps/toolbox-roadmap/decisions/37-seed-files.md) and [07](../../archive/maps/toolbox-roadmap/decisions/07-repo-profile.md) ([0017](../../../docs/adr/0017-seed-files-per-stakes.md), [0010](../../../docs/adr/0010-repo-profile-is-a-seed.md)); decision 31 (the Checks lines per stakes); P4-b and P4-c (`templates/files.txt`, `distribute --target project`, migrations, the one refit flow).

## Why

Projects are still primed by **preset** (`full`, `fast-lane`, `lite`, `team`), a word that hides behaviour and that decision 07 retired:
- `distribute.sh` and `project.sh` take `--preset`, and `templates/files.txt` rows are conditioned on `preset=full`.
- `templates/AGENTS.md` carries `## Workflow (preset: ...)` and the whole pipeline, with no `## Checks` section and no shared-only block.
- `templates/docs/agents/workflow-settings.md` has a `preset:` line; `/setup-workflow` asks for a preset; `/refit-workflow` passes one to `distribute`.
- A project's Checks lines are written by hand, so nothing ties them to how much rides on the project.
- Placeholders left in seeded files go unnoticed, and the `<...>` form clashes with text that must stay (`--base <base>` in `pr_command`).

Tag `v2.0` needs a project set up the v2 way, and Routing builds on the reworked `AGENTS.md` template.

## What it is

The repo profile (audience, stakes, platform, agents) is a **seed**: read only by setup and refit, recorded under `## Seeded from`, and turned into concrete lines the project owns.

**Slice 1, the content.**
1. **`seeds/`**, one file per stakes value: `spike.md`, `everyday.md`, `production.md`. Each holds a two-line intro, the literal `## Checks` block between `<!-- seed:checks -->` and `<!-- /seed:checks -->`, and an "Also seeds" list (`.githooks/` for `everyday` and `production`; the "Protect `main`" pointer).

   | Setting | spike | everyday | production |
   |---|---|---|---|
   | `verify.check_line` | optional | required | required |
   | `verify.evidence` | none | required | required `# plus a screenshot for UI changes` |
   | `review` | none | code-review | code-review |
   | `review.small-change` | - | self | - |
   | `autonomy` | loose | normal | ask-first |

2. **`seeds/README.md`**, the module's guide: what each stakes value seeds and why; every Checks setting with its values and how to switch it on, the off-by-default ones included (`plan.review`, `adr`, `high_risk`, `gate.pre_push`, `deploy`); what `deploy: on` brings in (a smoke test after deploy, the release check, a log review a day later); the lint snippets per stack (.NET `.editorconfig` severities, ESLint for JS/TS); how to tell it works (`## Seeded from` plus the Checks lines each PR's `## Verification` records). The Shipping guide and `change-flows.md` link here instead of repeating it.
3. **`templates/AGENTS.md` reworked:**
   - a `## Checks` slot that setup fills from the seed file;
   - one marked **shared-only block**: branch naming and never commit to `main`; decision 13's six-line flow and size table, each step doable by hand, skill names only in brackets; "the Checks below apply to everyone"; a pointer to the PR template's `## Verification`;
   - inside it, a nested marked **Working rules** block (05), kept only when the owner opts in;
   - the `preset` line and the long pipeline removed from `## Workflow`, which keeps branch, commits and the Checks pointer. The flow table and `change-flows.md` are Routing's.
4. **`## Seeded from`** in the settings template, replacing `preset:`: `audience`, `stakes`, `seeded: <date>`, `seed_version: <hash>`. `platform` and `agents` stay ordinary settings under "Who and how" (0010's amendment, migration 0003, [0020](../../../docs/adr/0020-one-home-per-fact.md)).
5. **Placeholders are `{{...}}` only** in every seeded template, so a scan never confuses one with text that must stay.
6. **A PR template per platform** with a `## Verification` section, seeded only for `audience=shared`: `templates/.github/pull_request_template.md` and `templates/.azuredevops/pull_request_template.md`. Personal repos skip it: `/open-pr` writes the section.

**Slice 2, the wiring.**
1. **`distribute --target project`:** `--preset` becomes `--stakes` and `--audience`, plus `--working-rules yes|no` and `--deploy yes|no`. `files.txt` conditions become `stakes=<s>`, `audience=<a>` and `platform=<p>`; the PLAN, phases and ADR template rows are no longer seeded (state files are created when a change flow first needs them, 07 point 7). When it writes a seeded `AGENTS.md` fresh, it fills the seeded parts in sh: pastes the seed's Checks block (plus `deploy: on` when asked), keeps or deletes the shared-only and Working-rules blocks and their markers, and fills `## Seeded from`. Every run prints the files it seeded. Every other preset reader follows: `Install-Workflow.ps1` parameters, `home-kit-sweep` watching `seeds/` instead of `presets/`, the settings README's wording.
2. **`doc-check placeholders <file>...`:** prints each `{{...}}` left, exits non-zero on any.
3. **`/setup-workflow` asks one questionnaire**, numbered, each with a default, asked once before anything is written: audience (`personal`), stakes (`everyday`), platform (`github`), agents (any number, default `claude`), Working rules (only when `shared`; `no`), deploys? (`no`), and for `everyday` and `production` per detected stack (.NET, JS/TS only) lint rules as errors (`yes`, applying the snippet from `seeds/README.md`). The answers go to `distribute` as parameters. It ends with a `## Verification` row running `doc-check placeholders` on the seeded files.
4. **`/refit-workflow` asks the profile:**
   - no `## Seeded from` (a v1 project): the full list during `/align-audit`'s grill, defaults from the old preset (`full`, `lite`, `fast-lane`: `personal`, `everyday`; `team`: `shared`), never filled silently; the answers go in `refit.md`'s header;
   - `## Seeded from` present: one question, "has the profile changed?" (default no); yes asks the full list and offers 07 point 9's line diff.

   It ends with the same placeholder row.
5. **Migration `0010-preset-to-seed`:** reads the answers from `refit.md`'s header, writes `## Seeded from`, removes `preset:` (and adds it to the retired settings list), and offers the seed's Checks lines as a diff: existing lines are never overwritten (37 point 2). Its Check: no `preset:` line and a complete `## Seeded from`.
6. **"Protect `main`"** section in `SETUP.md`: branch protection for `everyday` and `production`, required reviewers by path for shared repos; GitHub and Azure steps. `seeds/README.md` links to it.
7. **This repo refitted off `lite`** with the new flow, then `presets/` deleted. `presets/` stays readable at tag `v1.0`.

## User stories

1. As the owner, I want to answer one short list with good defaults at setup, so that a new project is primed without me knowing the toolbox's internals.
2. As the owner, I want how much rides on a project to choose its starting Checks, so that a spike isn't slowed by production rules and production isn't left loose.
3. As the owner, I want the Checks lines pasted as plain lines I own, so that I can tighten or loosen them later like any other rule.
4. As the owner, I want every repo, spike included, to carry all four Checks lines, so that promoting a project is a line diff.
5. As the owner, I want `## Seeded from` to record the starting point, so that refit knows where the project began and drift shows how the harness evolved.
6. As the owner, I want a v1 project to be asked the profile at refit with defaults from its old preset, so that nothing is guessed.
7. As the owner, I want my existing Checks lines kept and the seed's offered as a diff, so that refit never undoes my choices.
8. As the owner, I want refit to ask only "has the profile changed?" on a seeded project, so that routine refits stay short.
9. As the owner, I want setup and refit to fail on any placeholder left, so that I never ship a half-filled file.
10. As the owner, I want one guide that lists every Checks setting and how to switch it on, so that I don't hunt across skills.
11. As the owner, I want lint rules as errors offered per detected stack, so that agents' mistakes are caught by tools, not reviews.
12. As the owner, I want a guide section on protecting `main` per platform, so that the hooks' rule also holds on the server.
13. As a teammate with no home and no toolbox, I want a shared repo's `AGENTS.md` to describe the flow in plain steps, so that I can follow it by hand.
14. As a teammate, I want a PR template with a `## Verification` section, so that I record the checks I ran the same way the agent does.
15. As the owner of a personal repo, I want no shared-only text in its `AGENTS.md`, so that the file holds only what applies.
16. As the agent setting up a project, I want the seeded parts of `AGENTS.md` written by a script, so that I can't paste the wrong block.
17. As a toolbox maintainer, I want seed files as plain templates, so that each file's history is refit's merge base.
18. As a toolbox maintainer, I want no skill or hook to read the profile, so that behaviour stays in lines a project can see and edit.
19. As a toolbox maintainer, I want `presets/` gone after one real refit, so that no reader of the old word survives.

## Decisions

1. **Two slices, one spec** (Q1): content first, wiring second; tickets grouped by slice.
2. **No beta copies** (Q2). `seeds/` is a new folder with nothing to lay over, and P4-c changed refit in place. The trial is the two real runs, judged by 0017's reverse-if; `presets/` is deleted only after this repo's refit passes. Revises 37 point 10; recorded as an amendment to 0017.
3. **Conditions are `stakes=`, `audience=`, `platform=`** (Q3). PLAN, phases and the ADR template are no longer seeded.
4. **The profile questions sit inside the one refit flow** (Q4): the full list for a v1 project during the audit's grill, else one "changed?" question.
5. **Working rules are an opt-in block nested in the shared-only block** (Q5), asked only for shared repos. Personal repos get them from home.
6. **Seeds trims the template's flow text, Routing adds the flow table** (Q6).
7. **Two real runs** (Q7): this repo's refit off `lite` is slice 2's last ticket; the next new project set up the v2 way gates tag `v2.0`, not this spec.
8. **"Sandbox of allowed programs" stays parked** (Q8) in `notes/ideas.md`; home's `machines/` covers the per-machine part.
9. **`distribute` writes the seeded parts of `AGENTS.md` in sh** (Q9, 0027); at refit, migration 0010 offers the Checks diff instead.
10. **`## Seeded from` holds audience, stakes, date and seed version only** (Q10).
11. **Seed files carry a marked literal Checks block** (Q11); `production`'s screenshot rule is a trailing comment, not a new value.
12. **Placeholders are `{{...}}` only; `doc-check placeholders` scans the files a run seeded** (Q12). Narrows 37 point 8; recorded as an amendment to 0017.
13. **PR templates per platform for shared repos only** (Q13).
14. **`deploy: on` from the deploy question; lint snippets only for .NET and JS/TS** (Q14).
15. **"Protect `main`" in `SETUP.md`** (Q15).
16. **Already-refitted projects get migration 0010 at their next refit** (Q16); none is run in this spec.

## Tickets

One file per ticket in `03-tickets/` (`/to-tickets`). Tickets 01 to 03 have no blockers and can run in parallel.

| # | Slice | Ticket | Depends on |
|---|---|---|---|
| 01 | 1 | `seeds/spike.md`, `everyday.md`, `production.md` (marked Checks block, "Also seeds"); `seeds/README.md` (settings, deploy, lint snippets, how to tell it works); Shipping guide and `change-flows.md` link to it | - |
| 02 | 1 | Templates: `AGENTS.md` (Checks slot, shared-only block, nested Working rules, `preset` and pipeline removed), `## Seeded from` in the settings template, `{{...}}` placeholders everywhere, the two PR templates | - |
| 03 | 2 | `doc-check placeholders`: README, `test.sh` cases | - |
| 04 | 2 | `distribute`: `--stakes`, `--audience`, `--working-rules`, `--deploy`; `files.txt` conditions; PLAN, phases and ADR rows unseeded; `AGENTS.md` filled in sh; seeded-files list printed; `Install-Workflow.ps1`, `home-kit-sweep`, settings README | 01, 02 |
| 05 | 2 | Migration `0010-preset-to-seed` (reads `refit.md`'s header, writes `## Seeded from`, retires `preset`, Checks diff offered) with its Check and `refit` fixture cases | 01, 02 |
| 06 | 2 | Skills and guide: `/setup-workflow` questionnaire and placeholder row; `/refit-workflow` profile questions and placeholder row; `SETUP.md` "Protect `main`"; word budgets kept | 03, 04, 05 |
| 07 | 2 | Real run: refit this repo off `lite`, then delete `presets/` (`ready-for-human`) | 01-06 |

## Testing decisions

- **Seams.** The existing ones: each shared script folder's fixture `test.sh`, run from outside on fixture repos. No new seams.
- **Good tests check behaviour, not internals:** what a command prints and its exit code, the files it writes, whether a migration's Check passes. Not the wording of prose.
- **Which suites:**
  - `distribute`: each stakes and audience combination writes the right Checks block and keeps or drops the shared-only and Working-rules blocks with no markers left; `deploy yes` adds `deploy: on`; `.githooks/` only for `everyday` and `production`; PR templates only for `shared`, per platform; PLAN, phases and ADR not seeded; the seeded-files list matches what was written; an unknown `--stakes` value fails.
  - `doc-check`: `placeholders` finds `{{...}}` and ignores `<base>`.
  - `refit`: 0010's Check on a v1 fixture (pending) and after it ran (passes); existing Checks lines untouched.
  - `home-kit-sweep`: the seed count watches `seeds/`.
- **Prior art:** `skills/distribute/test.sh`, `skills/doc-check/test.sh`, `skills/refit/test.sh`, `skills/home-kit-sweep/test.sh`, `tools/lint-skills`.
- **Skills** (`/setup-workflow`, `/refit-workflow`) are checked by lint and the real run, not by fixtures.

## Check

Check: `sh skills/distribute/test.sh`, `sh skills/doc-check/test.sh`, `sh skills/refit/test.sh`, `sh skills/home-kit-sweep/test.sh` and `sh tools/lint-skills` pass; the install smoke test (`Install-Workflow.ps1 -DryRun` into an empty temp folder, now with `-Stakes everyday -Audience personal -Platform azure`) prints `copy:` lines and no PLAN or phases row; `grep -rn "preset" skills tools templates` finds nothing but history and migration 0010. Then this repo's refit off `lite` opens one pull request with: migration 0010's commit, `## Seeded from` filled (`personal`, `everyday`), the Checks lines unchanged or changed only by an approved diff row, `doc-check placeholders` clean on the seeded files, and `presets/` deleted.

## Done when

- [ ] The Check above passes and its output is in the PRs.
- [ ] This repo's refit pull request is open for the owner.
- [ ] Roadmap row Seeds marked done as P4-d; ADR 0017 carries the amendment for decisions 2 and 12.
- [ ] `notes/ideas.md` holds "Sandbox of allowed programs" as parked.

## Not doing

- The next new project's v2 setup (gates tag `v2.0`, not this spec).
- Running migration 0010 on Fitness-App or the second primed project (their next refit).
- The flow table in `AGENTS.md` and `docs/agents/change-flows.md` (Routing).
- A team seed, Azure extras beyond the PR template (roadmap "Not doing").
- Code checks seeded per stack, architecture tests, a comment guideline (09's ratchet).
- "Sandbox of allowed programs" (parked).
