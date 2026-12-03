---
name: refit-workflow
description: "[wf] Merge the Workflow toolbox into a repo that already has its own workflow, without bloat: analyse what exists against the toolbox, write a targeted grill brief for /grill-with-docs, then apply the decisions. Also used to update a primed repo when the toolbox has changed."
disable-model-invocation: true
tier: global
needs: installed with tools/Install-GlobalSkills.ps1 (writes workflow-repo.txt next to this file)
---

The Workflow repo path (W) is in `workflow-repo.txt` next to this SKILL.md (or `workflow_repo` in the project's `docs/agents/workflow-settings.md`). Work folder: `.scratch/workflow-refit/`.

The project's instructions live in `AGENTS.md`. `CLAUDE.md` is the single line `@AGENTS.md` (Claude Code imports it; other agents read `AGENTS.md` directly). Decision 0006.

**Part 1: analyse and brief** (run until step 4, then stop).

1. **Since when?** If `docs/agents/workflow-settings.md` has `workflow_version`, list toolbox changes since then: `git -C W log --oneline <version>..HEAD` and the matching `W\CHANGELOG.md` lines.
2. **Analyse** with one subagent if your agent has them (wide read; only its table comes back), otherwise inline, keeping only the table. The analysis compares the repo's CLAUDE.md and AGENTS.md rules, `.claude/skills/*`, `docs/` state files, `docs/agents/*`, CI and PR scripts against `W\skills\`, `W\templates\`, `W\presets\<preset>.md` and `W\platforms\<platform>.md`, and return one row per item: `item | repo version (path:lines) | toolbox version (path) | label | one-line note`. Labels: **same**, **duplicate** (overlap; merge), **conflicting** (disagree; pick one), **missing** (toolbox has it, repo does not), **repo-only** (project-specific; keep). `docs/agents/*` written by `setup-matt-pocock-skills` count as same or duplicate, never missing. Write it to `.scratch/workflow-refit/analysis.md`.
3. **Grill brief:** write `.scratch/workflow-refit/grill-brief.md`:
   - **Goal:** adopt the toolbox where it helps, with no bloat: every addition replaces something or is needed; all instructions end up in `AGENTS.md`, under ~120 lines; one source per rule.
   - **Instruction file:** if the repo has only `CLAUDE.md`, it moves to `AGENTS.md` (no decision needed). If it has both, every rule in `CLAUDE.md` that is not already in `AGENTS.md` is a row: merge it into `AGENTS.md`, or drop it.
   - **Decide only these rows:** each duplicate, conflicting and missing row, numbered, with both versions quoted (a few lines each) and your recommended outcome.
   - **Allowed outcomes per row:** refit (merge into one), replace (toolbox wins), trim (delete the duplicate), add, leave (repo wins).
   - **Out of scope:** same and repo-only rows; product code.
   - **ADRs:** only for choices that are hard to reverse, surprising, and a real trade-off.
   - **Output:** a decisions table at the bottom of this file (`row | outcome | note`).
4. **Hand over.** Print the row counts per label and this exact line for the owner to type:
   `/grill-with-docs Refit the workflow: work through .scratch/workflow-refit/grill-brief.md row by row and record each outcome in its decisions table.`
   Stop here.

**Part 2: apply** (run `/refit-workflow` again once the decisions table is filled).

5. **Branch** `chore/workflow-refit`. Instruction file first: if only `CLAUDE.md` exists, `git mv CLAUDE.md AGENTS.md` and commit that alone (`chore(workflow): move CLAUDE.md to AGENTS.md`), so git records a rename and history follows; if both exist, merge `CLAUDE.md` into `AGENTS.md` per the decisions table. Then write `CLAUDE.md` as the single line `@AGENTS.md` (UTF-8, no BOM) in the next commit. Apply each remaining decision group as one commit (`chore(workflow): <group>`): copy missing items with `W\tools\Install-Workflow.ps1` (it never overwrites; it seeds missing `.githooks/` files, stages them executable and sets `core.hooksPath .githooks` unless that is already set), merge or trim the rest by hand. Delete copies of retired toolbox skills (`.claude/skills/ship`, renamed `open-pr` on 2026-11-25), since a stale `ship` copy lets Claude Code's built-in `/ship` run instead. Set `workflow_version` to `git -C W rev-parse --short HEAD`.
6. **No-bloat check:** `AGENTS.md` under ~120 lines; `CLAUDE.md` is only `@AGENTS.md`; no rule stated in two places; no skill duplicated under two names; no retired toolbox skill left (`ship`). Report the line counts before and after.
7. Show the diff summary, then offer `/open-pr`. Do not push without a yes. Move `.scratch/workflow-refit/` to `.scratch/archive/` after the PR is merged.

## Verification

Run before reporting done; fix a failure, don't report past it.

| Check | Pass condition |
|---|---|
| Part 1 files | `.scratch/workflow-refit/analysis.md` and `.scratch/workflow-refit/grill-brief.md` exist |
| Part 1 stop | the row counts per label and the exact `/grill-with-docs` line were printed, and nothing else was changed |
| Instruction files | part 2 only: `CLAUDE.md` is the single line `@AGENTS.md` and `AGENTS.md` is under ~120 lines |
| Version | part 2 only: `workflow_version` equals `git -C W rev-parse --short HEAD` |
| Retired skills | part 2 only: no `.claude/skills/ship` copy is left |
| Line counts | part 2 only: the `AGENTS.md` line counts before and after were reported |
