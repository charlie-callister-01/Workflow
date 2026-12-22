# Developing the toolbox

How to improve this repo: where research, ideas and learning go, how a change gets made, and how it reaches projects. For using the workflow inside a project, see [USING.md](USING.md).

## The loop

The toolbox is never finished. Everything moves round the same loop:

```
idea  ->  research  ->  decide  ->  change  ->  try on a project  ->  keep, tune or drop
 ^                                                                          |
 +--------------------------------------------------------------------------+
```

1. **Idea:** a line in [notes/ideas.md](notes/ideas.md). That file is the inbox; anything goes.
2. **Research** (if needed): a note in [workspace/research/](workspace/research/), one file per topic, `YYYY-MM-DD <topic>.md`. `/mattpocock-skills:research` writes these.
3. **Decide:** grill it (`/mattpocock-skills:grilling`). A real trade-off gets a short note in [docs/adr/](docs/adr/).
4. **Change:** edit the skill, template, preset or platform on a branch, add a line to [CHANGELOG.md](CHANGELOG.md), `/open-pr`.
5. **Try it** on a real project. Keep it, tune it, or strike it through in `ideas.md` with why.

Bigger or foggy questions go through a **wayfinder map** instead of one grill: see below.

## Pace and release tracks

Slow and tested, so the workflow never gets overwhelming. Agreed 2026-11-22; the mechanics are being decided in roadmap decision ticket 17, so parts of this aren't built yet.

- **Trials index:** every trial is one line in [notes/trials.md](notes/trials.md), linking its own file (made from `notes/trials/_template.md`): module, markers with baseline and target, review by, verdict (keep, tune, drop). Trials start at P5; until then modules go live under a bundle record. It is there to see what is in flight and to prompt notes, not to cap how many.
- **Two tracks:**
  - **Production:** everything on `main` outside `beta/`, tagged per release (`v1.0`, `v1.1`, ...). What projects get by default.
  - **Beta:** the `beta/` folder mirrors the repo and holds **full copies** of anything on trial (`beta/skills/open-pr/SKILL.md` next to `skills/open-pr/SKILL.md`), so wording changes are visible with a diff. A trial project installs production with `beta/` laid on top.
- **Promote:** move the beta copy over production, tag a release, `CHANGELOG.md` line, verdict "keep". **Drop:** move the beta copy to `notes/archive/`, verdict "drop" with why.
- **Switching a project mid-way:** only the files the beta changes are replaced; the project's own work (specs, code, LOG) is untouched. Going back to production restores those files. A beta change that **creates or moves project files** must write its rollback in `trials.md` first, or it doesn't go on trial mid-project.
- **Labels:** my skills' descriptions start `[wf]`, so they stand out in the `/` menu. Installed copies will be stamped `[wf v1.0]` or `[wf v1.1 beta]`.

## Where things go

| I have... | It goes in |
|---|---|
| A thought, plan or "should try X" | `notes/ideas.md` |
| Findings about a tool, method, article or another person's skills | `workspace/research/YYYY-MM-DD-<topic>.md` |
| Notes on a book | `workspace/research/` for now; a learning section is being decided (roadmap ticket 08) |
| A decision with a real trade-off | `docs/adr/NNNN-<slug>.md` |
| A change that shipped | one line in `CHANGELOG.md` |
| A big, foggy question | a wayfinder map in `workspace/maps/map-<effort>/` (its decision tickets in `decisions/`) |
| A new skill | `skills/<name>/SKILL.md` (see "Writing a new skill" below) |

## Where it's up to: the roadmap

The plan for v2 is [workspace/roadmap.md](workspace/roadmap.md): five phases, each a set of module slices with a route, a status and a finish condition. How the systems fit together: [guides/systems-map.md](guides/systems-map.md). The wayfinder map that produced it is archived in `workspace/archive/maps/toolbox-roadmap/`.

Read only the active phase's section of the roadmap (and the row you need), not the whole file. To pick up the next slice, take the first `not started` row in the current phase and start it by its route (spec, map or small change). A roadmap refresh (reorder, add, remove, mark done) is a small change to that file.

It picks the first open ticket (or name one), works it with you, records the answer and updates the map. One ticket per session.

## Making a change

1. In home, `/start-session Workflow`, then a branch: `feature/<name>`, `fix/<name>` or `chore/<name>`. Once per clone, turn on the repo's git hooks (main guard and privacy check): `git config core.hooksPath .githooks` ([Working from home](guides/working-from-home.md#how-to-configure-it)).
2. Edit in `skills/`, `templates/`, `presets/`, `platforms/` or `tools/`. `skills/` is the only copy of the skills in this repo; sessions use home's copies.
3. Add a `CHANGELOG.md` line; a decision note if it was a real trade-off.
4. Refresh what's installed:
   - Changed `setup-workflow` or `refit-workflow`: once the PR is merged, `powershell -File tools/Install-GlobalSkills.ps1` (it installs from `origin/main`; add `-DryRun` to see the copy plan first)
   - Changed `skills/distribute/`: `sh skills/distribute/test.sh`
   - Changed `skills/repo-facts/`: `sh skills/repo-facts/test.sh`
   - Changed `skills/platform/`: `sh skills/platform/test.sh` (and `sh skills/repo-facts/test.sh` and `sh skills/sync-main/test.sh`, which call it)
   - Changed `skills/session-facts/`: `sh skills/session-facts/test.sh`
   - Changed `skills/settings/` or `CUSTOMISING.md`: `sh skills/settings/test.sh` (CI runs it on PRs that touch either)
   - Changed `skills/repos-registry/`: `sh skills/repos-registry/test.sh`
   - Changed `skills/map-repo/`: `sh skills/map-repo/test.sh`
   - Changed `skills/sync-main/`: `sh skills/sync-main/test.sh`
   - Changed `templates/.githooks/` or `tools/githooks-test.sh`: `sh tools/githooks-test.sh` (CI runs it via `lint-skills.yml`)
   - Changed `tools/test-lib.sh`: every `skills/*/test.sh` and `sh tools/lint-skills-test.sh` (CI runs only the lint, settings and githooks tests; the rest are by hand)
   - Evidence rule: run only the suites for folders the diff touches plus their callers (platform -> repo-facts, sync-main; settings or policy -> its callers), plain suites only, side by side if you like; no local `--mutations` run (slow on Windows Git Bash: 57 min against CI's few minutes), CI's run is the mutation evidence; no rerun after a rebase whose conflicts were docs-only (the PR says so). CI (`fixture-tests.yml`) runs every suite with mutations on PRs touching `skills/**`, `beta/skills/**`, `tools/**` or `templates/.githooks/**`.
   - Changed any `SKILL.md` or `tools/lint-skills`: `sh tools/lint-skills` and `sh tools/lint-skills-test.sh` (CI runs both on PRs that touch `skills/**`, `beta/skills/**` or the lint)
   - Skill length: `tools/skill-budgets.txt` holds one `<skill-folder> <words>` line per skill; `lint-skills` warns over min(800, recorded) and lowers a line itself when a skill shrinks (commit the lowered file). Raising a ceiling means editing the file by hand, and the PR gives the reason.
   - Changed any skill in `skills/`: once the PR is merged, `sh scripts/copy-skills` in home (it copies from `origin/main`; add `--dry-run` to see the copy plan first)
   - Changed the install script: dry run into an empty temp folder with `-DryRun`.
5. `/open-pr`. Merge with **squash** for notes and docs, **merge commit** for `skills/`, `tools/`, `templates/`.
6. `/end-session`.

## How changes reach projects

Each project records the toolbox commit it was set up from (`workflow_version` in its `docs/agents/workflow-settings.md`). `/refit-workflow` is one flow for every project, primed or not: branch `chore/workflow-refit`, `/align-audit --no-fix`, the pending [migrations](migrations/README.md) (one commit each), `distribute` (with `--base` only when `workflow_version` exists: owned files replaced, changed seeded templates three-way merged), `/align-audit` again, and `workflow_version` last.

**Authoring rule.** A change that moves, renames or deletes a seeded file, or retires a setting, ships its migration (`migrations/NNNN-<slug>.md`, from `0000-template.md`) in the same PR; a change to an owned file needs none, since a refit replaces owned files.

## Writing a new skill

- One folder per skill in `skills/<name>/SKILL.md`, with frontmatter `name`, `description`, `tier` (core/optional), and `needs` if it depends on anything.
- Read `docs/agents/workflow-settings.md` first; refer to settings by name instead of hard-coding paths or org names. A new setting gets a row in [CUSTOMISING.md](CUSTOMISING.md) (and a line in `skills/settings/defaults.md` if it has a toolbox default; `sh skills/settings/test.sh` fails when a defaults key has no row).
- `disable-model-invocation: true` only for skills the agent must never start itself (`idea`, `setup-workflow`, `refit-workflow`). Every other skill is agent-callable; one that does something the owner must ask for (`end-session`, `day-log`, `vault-note`, thermo) opens its body with "Run this only when the owner asked for this step in this conversation." Where a skill points at a user-only skill, it says "ask the owner to type `/x`".
- Keep it short: numbered steps, facts from git/the platform, never from memory.
- Log the change in `CHANGELOG.md`; if it changes how you work, add a note in `docs/adr/`.

## Rules for this repo

- Personal repo on GitHub: never add employer, customer or personal details.
- PowerShell scripts must run on 5.1 and read and write UTF-8 explicitly.
- Keep skills short: numbered steps, settings by name, facts from git and the platform.
- `main` is protected by a repository ruleset (pull request required, no force-push, no deletion, no required checks; the repo admin role bypasses). The settings are in `tools/main-ruleset.json`; to recreate: `gh api repos/charlie-callister-01/Workflow/rulesets --method POST --input tools/main-ruleset.json` (check `gh api repos/charlie-callister-01/Workflow/rulesets` first so it is not duplicated).
