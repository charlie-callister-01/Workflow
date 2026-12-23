---
name: setup-workflow
description: "[wf] Prime the current repo for the Workflow toolbox: detect the stack, ask the profile (audience, stakes, platform) in one numbered list, copy the toolbox files, fill settings and AGENTS.md on a chore/workflow-setup branch. Offers /refit-workflow."
disable-model-invocation: true
tier: global
needs: installed with tools/Install-GlobalSkills.ps1 (writes workflow-repo.txt next to this file)
---

The Workflow repo path (W) is in `workflow-repo.txt` next to this SKILL.md. If it is missing, ask for the path once.
Replaces Matt Pocock's `setup-matt-pocock-skills` (the templates write the same `docs/agents/*` files); do not run both.
Instructions live in `AGENTS.md` alone: no `CLAUDE.md` is written (decision 0006, revised).

1. **Explore** (read only, no subagent):
   - `git status -sb`, `git remote -v`, default branch (`git symbolic-ref refs/remotes/origin/HEAD`, else `main`). Stop if the tree is dirty.
   - Stack and commands: `*.sln*`/`*.csproj` -> `dotnet test` / `dotnet format`; `package.json` scripts -> `npm test` / lint; `pyproject.toml` -> `pytest` / `ruff`; etc. Source folders for `code_pattern`.
   - CI: `azure-pipelines.yml` or `.github/workflows/`. Platform guess: Azure remote or pipeline -> `azure`; else `github`.
   - Existing workflow: `CLAUDE.md`/`AGENTS.md`, `.claude/skills/*`, `docs/agents/*`, `.scratch/` or `workspace/`, PR scripts. Note what exists.
2. **Ask the questionnaire once**: the numbered list in `questions.md` next to this file, each question with its default so "yes" accepts all. Wait for the answers; nothing is written before them.
3. **Branch:** `git checkout -b chore/workflow-setup`.
4. **Copy:** `sh "W/skills/distribute/distribute.sh" --toolbox W --target project --to . --stakes <s> --audience <a> --platform <pl> --working-rules <yes|no> --deploy <yes|no>` (`--dry-run` shows the plan). Owned files (`.githooks/`, `platform.md`, tools) are replaced (in a repo with its own hooks it prints `conflict:` and does not write: merge by hand), seeded files copied only when missing and printed as `seeded: <file>`; no skill is copied in. Keep its `skip:` list, `seeded:` list and `workflow_version:` line.
5. **Fill in** (only files the script copied this run; never rewrite a skipped file):
   - `docs/agents/workflow-settings.md`: replace each `{{...}}` placeholder from the answers; the platform's `pr_command`/`pr_list_command` from `docs/agents/platform.md`; `agents:`, `workflow_version:` and `workflow_repo: W` under "Who and how". Delete the lines that do not apply to the platform (`github` drops the `azure_*` lines; no vault leaves only an empty `vault_folder:`).
   - `AGENTS.md`: replace its `{{...}}` placeholders from what you explored; delete lines that do not apply. Keep it under ~120 lines.
   - Lint rules answered yes: apply the snippets as `questions.md` says.
   - Not `spike`: `docs/LOG.md` first line, and tell the owner to protect `main` ("Protect `main`" in `W\SETUP.md`).
   - `AGENTS.md` **skipped because `CLAUDE.md` exists**: edit neither file (step 8).
   - `AGENTS.md` **skipped because it existed**: do not edit it; propose a short `## Workflow` section (pointer to `docs/agents/workflow-settings.md`, `/open-pr` as the only PR route) and add it only after a yes.
6. **Placeholders:** `sh W/skills/doc-check/doc-check.sh placeholders <the seeded: files>`; fill each finding, re-run until it prints nothing.
7. **Show** `git status` and the diff summary; commit after a yes: `chore: set up the workflow (<stakes>, <platform>)`. Offer `/open-pr`; do not push without a yes.
8. **Existing workflow?** If step 1 found one, or step 4 skipped `AGENTS.md` for `CLAUDE.md` or anything beyond `AGENTS.md`, list what was skipped and ask the owner to type `/refit-workflow` to merge.
9. **Pocock's skills check** once: if no skill named `grilling` (or ending in `:grilling`) is among your skills, tell the owner his skills reach every agent through the home repo's `copy-skills` (see `W\skills\distribute\README.md`); run it and start a new session. Do not run `setup-matt-pocock-skills`.
10. **What to build (new projects, not `spike`).** Ask: "Is the way from idea to a plan clear?" (`W\docs\adr\0005-wayfinder-for-foggy-starts.md`).
    - **No, foggy:** print for the owner to type (only the user can start wayfinder): `/wayfinder Destination: docs/PLAN.md with phases, Phase 1 sliced into a Specs list in docs/phases/P-01.md, and the first ADRs and GLOSSARY terms. Idea: <one line from the owner>`
    - **Yes:** print `/grill-with-docs Write docs/PLAN.md and slice Phase 1 into a Specs list. Idea: <one line>`.

## Verification

Fix a failure, don't report past it.

| Check | Pass condition |
|---|---|
| Branch | `chore/workflow-setup` |
| Questionnaire | asked once, before any write; each answer reached its flag or setting |
| Install run | `distribute` ran with the flags; `skip:`, `seeded:` and `workflow_version:` kept |
| Placeholders | `doc-check placeholders` on the `seeded:` files prints nothing |
| Instruction files | `AGENTS.md` under ~120 lines (when copied this run); no `CLAUDE.md` written |
| Commit | after a yes: `chore: set up the workflow (<stakes>, <platform>)`; nothing pushed |
| Refit offer | anything skipped for an existing workflow: owner asked to type `/refit-workflow` |
