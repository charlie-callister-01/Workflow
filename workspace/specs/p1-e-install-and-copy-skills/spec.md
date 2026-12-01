# P1-e Install and copy-skills

Status: done 2026-12-01 (live; the other-machines `test.sh` check is shelved, see the bundle record)
Roadmap: [P1-e](../../roadmap.md). From decision tickets [06](../../archive/maps/toolbox-roadmap/decisions/06-multi-agent-projects.md), [17](../../archive/maps/toolbox-roadmap/decisions/17-release-tracks.md), [34](../../archive/maps/toolbox-roadmap/decisions/34-meta-skill-router.md), [36](../../archive/maps/toolbox-roadmap/decisions/36-working-from-home.md), [42](../../archive/maps/toolbox-roadmap/decisions/42-setting-up-home.md); [decision 0024](../../../docs/adr/0024-one-sh-body-shared-script-folders.md); architecture review candidate 4 ([research](../../research/2026-12-01-architecture-candidates-vs-decisions.md)). Supersedes ticket 01 of the archived [architecture-deepening spec](../../archive/specs/architecture-deepening/issues/01-skill-copy-by-tier.md).

## Why

Skills reach agents today through Claude Code only: this repo's `.claude/skills/` copies, `Install-GlobalSkills.ps1` into `~/.claude/skills`, and Pocock's skills as a Claude Code plugin. P1 moves sessions to home, and the workflow is agent-neutral (06). This slice builds the **distribution module**: one script that copies skills from a fixed ref into an agent-neutral folder, for every agent, with one version of Pocock's skills.

## What it is

A shared script folder `skills/distribute/` (0024): `distribute.sh` (one POSIX `sh` body), `test.sh`, `README.md`, no `SKILL.md`. One **plan-then-apply core**: it works out the copy plan, prints it, and applies it unless `--dry-run`. A **policy per target** decides what it may overwrite.

```text
distribute.sh --target home   --to <home>  [--beta <branch>] [--dry-run]
distribute.sh --target global --to <dir>   [--beta <branch>] [--dry-run]
```

Callers stay thin: home's `scripts/copy-skills` (built in home) and `tools/Install-GlobalSkills.ps1` (rewritten here as a one-line launcher of `--target global`). `Install-Workflow.ps1` and refit join in P4 with a `project` policy.

## Decisions

1. **Targets.**
   - `home`: a real copy in `<home>/.agents/skills`, and `<home>/.claude/skills` as a junction to it (42, 06 point 6). Takes toolbox skills with `tier: core` or `optional`, the shared script folders (no `SKILL.md`), and Pocock's skills. Sessions opened directly in a project get none of these; handed on to P4.
   - `global`: `~/.claude/skills` by default. Takes toolbox skills with `tier: global` (`setup-workflow`, `refit-workflow`) and keeps writing `workflow-repo.txt` into each, as `Install-GlobalSkills.ps1` does today.
   - Selection is by the `tier:` frontmatter, never a hard-coded list.
2. **Policy.** Both P1-e targets use `rebuild`: copy everything selected, replace what the manifest lists, remove manifest entries whose source is gone. The policy is a named parameter; P4 adds `project` (never overwrite, three-way merge).
3. **Plan and manifest** (two names, review candidate 4).
   - **Copy plan**: the lines a run would make, printed as `copy: <folder> (<source>)`, `replace: ...`, `remove: ...`, `skip: ... (<reason>)`, then a summary line. `--dry-run` prints it and stops.
   - **Manifest**: 17's record of what was installed, a plain text file `.distribute-manifest` in each target, one line per folder: `<folder> <source> <ref>`. The core only replaces or removes folders the manifest lists; anything else in the target (a skill installed by hand) is left alone, and a name clash with one is a `skip`. One exception, agreed in review: in the `global` target, a folder holding `workflow-repo.txt` was installed by the old `Install-GlobalSkills.ps1` and is adopted (`replace: ... adopted`), so the first run doesn't skip the existing installs for good.
4. **Source is a fixed ref, never the working tree** (36 point 9). `git fetch origin`, then `git archive origin/main -- skills beta/skills` into a temp folder; plan from that.
5. **Beta** (17, revised by 09). Every `beta/skills/<x>` on the ref installs as `<x>-beta`: folder and `name:` renamed, description stamped `[wf <git describe> beta]`. `--beta <branch>` also installs that branch's changed skills as `-beta`, reading `origin/<branch>`, and **never removes**. No option switches production to another ref. Deferred to P2-b (trial-file format): the warning when a beta copy's production base has moved (17 point 8) and the warning when a beta skill names a production skill that also has a beta copy (17 point 2).
6. **Pocock's skills.**
   - Read from a sibling clone `../mattpocock-skills` with `git -C <clone> archive <pin>`; no checkout, the clone's state doesn't matter. Missing clone: print the clone command and stop.
   - The pin is read from `notes/upstream.md`, which gains one machine-readable marker line (`<!-- pin: mattpocock-skills <sha> -->`); the table stays the human view of the same fact.
   - The set is the `skills` list in his `.claude-plugin/plugin.json` at the pin (27 skills at `49dd158`), minus `setup-matt-pocock-skills` (`/setup-workflow` replaces it, 06 point 7).
   - **Built-in name clashes**: `code-review` and `research` install as `pocock-code-review` and `pocock-research`: folder, `name:`, and every `/code-review` and `/research` reference in his copied text (`implement`, `implement-spec` and `ask-matt` call them). The rename table lives in `README.md`.
7. **Junction.** Every `home` run deletes and recreates `<home>/.claude/skills` (`cmd //c mklink /J` on Windows, `ln -s` elsewhere; `mklink /J` from Git's `sh` was tried 2026-12-01 and needs no admin). If `.claude/skills` is a real folder with files, stop and say so.
8. **Lint.** A check step that refuses a skill failing `lint-skills`; skipped while `lint-skills` doesn't exist (P2-c turns it on).
9. **Agent-neutral skill bodies** (06 point 2, 34 point 5): every `SKILL.md` in `skills/` uses plain words ("ask the owner", "start a subagent if your agent has them, otherwise do it inline"), never a vendor's tool names. Pocock's skills are called by bare name (`/grilling`), or `/pocock-code-review`, `/pocock-research`.
10. **The plugin.** Stays installed at user level until P1-j, so sessions started in this repo keep it. Home turns it off with `enabledPlugins` set to `false` in `home/.claude/settings.json`, so home sessions list each of his skills once (from the copies). First check that a project setting can turn off a user-level plugin; if not, uninstall at P1-j and accept duplicates in home until then. Uninstalled at P1-j.
11. **This repo's `.claude/skills/` copies** stay until P1-f.

## Tickets (one PR each, merge commit)

1. **Core.** `skills/distribute/` (`distribute.sh`, `test.sh`, `README.md`), the pin marker in `notes/upstream.md`, `Install-GlobalSkills.ps1` as a launcher. Glossary: Copy plan, Manifest (wording shown to the owner first). Check: `sh skills/distribute/test.sh` passes; a `--dry-run --target home` into a temp folder prints the expected plan.
2. **Agent-neutral wording** in every `skills/*/SKILL.md` (decision 9, without the name change). Check: no vendor tool name left (`grep` list in the PR).
3. **Bare names**: `/mattpocock-skills:x` becomes `/x`, and `pocock-code-review`, `pocock-research`. Lands just before the switch-over, since sessions here still use the plugin's names. Check: no `mattpocock-skills:` left in `skills/`.

**Switch-over, in home** (home's own branch and PR): `scripts/copy-skills` as a thin caller, `.gitignore` for `.agents/skills` and `.claude/skills`, `enabledPlugins` off, then run it.

## Done when

- [ ] `test.sh` covers: copy, remove when the source is gone, no remove with `--beta`, clash `skip`, beta rename and stamp, Pocock rename and reference rewrite, junction recreated, real-folder refusal.
- [ ] A new session started in home invokes a junctioned skill (`/start-session`) and lists each skill once.
- [ ] `test.sh` passes on every machine the owner uses (the `sh` body check from 0024), recorded without machine names.
- [ ] `Install-GlobalSkills.ps1` installs through the core, and a second run prints only `replace:` lines.
- [ ] A line in the [bundle record](../../../notes/trials/p1-move-to-home.md); `CHANGELOG.md` lines; "Working from home" guide updated; roadmap status `live`.

## Not doing

- `Install-Workflow.ps1` and refit as callers, and the `project` policy (P4).
- Removing this repo's `.claude/skills/` copies (P1-f), or other projects' copies (P4).
- The beta drift and partner warnings (P2-b); `lint-skills` itself (P2-c).
- Skill folders for agents that won't follow the junction (none known; copy into that folder if one turns up).

## Handed on

- **P4**: sessions opened directly in a project have no toolbox skills once its copies go; decide user-level folders or a per-project install then.
- **P1-j**: uninstall the plugin.
