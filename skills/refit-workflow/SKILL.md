---
name: refit-workflow
description: "[wf] Bring a repo to the current Workflow toolbox. A primed repo (has workflow_version) is updated: migrations, owned files, template merges. A repo with its own workflow is merged without bloat: analyse, grill brief, apply decisions."
disable-model-invocation: true
tier: global
needs: installed with tools/Install-GlobalSkills.ps1 (writes workflow-repo.txt next to this file)
---

The Workflow repo path (W) is in `workflow-repo.txt` next to this SKILL.md (or `workflow_repo` in the project's `docs/agents/workflow-settings.md`). Work folder: `workspace/refit/`. First `git -C W fetch origin` (scripts read its `origin/main`).

**Which path?** `workflow_version` in `docs/agents/workflow-settings.md` and a toolbox workflow: **update path**. Otherwise (none, or a foreign workflow): **merge path**.

## Update path

U1. **Show.** Print `git -C W log --oneline <workflow_version>..origin/main`, its `W\CHANGELOG.md` lines and both outputs:
   - `sh W/skills/refit/refit.sh pending --toolbox W .`
   - `sh W/skills/distribute/distribute.sh --toolbox W --target project --to . --preset <p> --platform <p> --base <workflow_version> --dry-run`.

   An `error:` line or refusal stops the run. A `warning:` line from `--base` does not: a `workflow_version` that is no ancestor of `origin/main` falls back to the merge base, an unknown one to the fixed old file table (nothing is merged, only `retired:` rows show); tell the owner. A `conflict:` line on an owned file means the project already had its own file at that path in a project not yet primed: it is not written, so merge it by hand per the owner's answer.
U2. **Ask.** Read each pending migration in `W/migrations/`. Put its questions and each `conflict:` line to the owner. Nothing is changed before the answers.
U3. **Branch** `chore/workflow-update`. Per pending migration, oldest first: carry out its Steps, run `refit.sh check <NNNN> --toolbox W .`, fix until it exits 0, then commit alone (`chore(workflow): migration <NNNN> <slug>`).
U4. **Owned files and templates.** Run the distribute command again without `--dry-run`. Copy each `merge-clean:` file from `workspace/refit/update/<file>` over the project's; resolve each `conflict:` file per the owner's answer; a `retired:` row is a migration's job; a workflow-settings merge keeps exactly one `agents:` line (the template has it after `platform:`; migration 0003 adds that same line, never a second). Delete `workspace/refit/update/`; commit all as one (`chore(workflow): update owned files and templates`).
U5. **Version last.** Set `workflow_version` to the sha distribute printed; commit it alone (`chore(workflow): set workflow_version`).
U6. Print the branch's `git log --oneline` and a fresh `refit.sh pending` (empty), then offer `/open-pr`. No push without a yes.

## Merge path

**Part 1: analyse and brief**.

1. **Analyse** with one subagent if your agent has them. Compare the repo's instruction files, `.claude/skills/*`, `docs/`, CI and PR scripts against `W\skills\`, `W\templates\`, `W\presets\<preset>.md` and `W\platforms\<platform>.md`. One row per item: `item | repo version (path:lines) | toolbox version (path) | label | note`. Labels: **same**, **duplicate** (merge), **conflicting** (pick one), **missing** (toolbox only), **repo-only** (keep). Write `workspace/refit/analysis.md`.
2. **Grill brief** `workspace/refit/grill-brief.md`:
   - **Goal:** adopt the toolbox where it helps, no bloat: every addition replaces something or is needed; all instructions in `AGENTS.md`, under ~120 lines; one source per rule.
   - **Instruction file:** only `CLAUDE.md`: it moves to `AGENTS.md`, no decision. Both: each `CLAUDE.md` rule not in `AGENTS.md` is a row.
   - **Rows:** each duplicate, conflicting and missing item, numbered, both versions quoted, your recommendation. Outcomes: refit, replace (toolbox wins), trim, add, leave (repo wins). Same and repo-only rows, and product code, are out of scope.
   - **Output:** a decisions table at the bottom (`row | outcome | note`).
3. **Hand over.** Print the row counts per label and this exact line for the owner to type, then stop:
   `/grill-with-docs Refit the workflow: work through workspace/refit/grill-brief.md row by row and record each outcome in its decisions table.`

**Part 2: apply** (once the table is filled).

4. **Branch** `chore/workflow-refit`. Instruction file first: only `CLAUDE.md`: `git mv CLAUDE.md AGENTS.md` committed alone (`chore(workflow): move CLAUDE.md to AGENTS.md`); both: merge per the table. Each other decision group is one commit (`chore(workflow): <group>`): copy missing items with `W\tools\Install-Workflow.ps1` (an owned file the project already has at the same path, in a project not yet primed, comes back as `conflict:` and is not written: merge it by hand), merge or trim the rest by hand. Then carry out `refit.sh pending` as U3 does (the migrations retire stale copies such as `ship`) and set `workflow_version` to the sha `distribute --target project` prints.
5. **No-bloat check:** `AGENTS.md` under ~120 lines (report before and after); no rule stated twice; no skill under two names; `refit.sh pending` empty.
6. Show the diff summary, then offer `/open-pr`. No push without a yes. After the merge, move `workspace/refit/` to `workspace/archive/refit/`.

## Verification

Fix failures before reporting done.

| Check | Pass condition |
|---|---|
| Update: show | both U1 outputs printed, every question asked |
| Update: migrations | one commit per migration, oldest first; `refit.sh pending` prints nothing |
| Update: files | one commit for owned files and merges; no conflict markers; `workspace/refit/update/` gone |
| Update: version | `workflow_version` equals the distribute sha, set in the last commit |
| Merge: part 1 | `analysis.md` and `grill-brief.md` exist; row counts and the exact `/grill-with-docs` line printed; nothing else changed |
| Merge: part 2 | `AGENTS.md` under ~120 lines, counts reported, `refit.sh pending` empty, `workflow_version` set |
