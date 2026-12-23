---
name: refit-workflow
description: "[wf] Bring a repo to the current Workflow toolbox, one flow for every state: branch, audit and grill, migrations, owned files and template merges, alignment fixes, workflow_version last. Run from home."
disable-model-invocation: true
tier: global
needs: installed with tools/Install-GlobalSkills.ps1 (writes workflow-repo.txt next to this file); run from home, where `grilling` is installed
---

The toolbox path (W) is in `workflow-repo.txt` next to this SKILL.md. Run `git -C W fetch origin` first: every script reads `origin/main`. The record is `workspace/refit/refit.md` (`align-audit` owns its shape). The progress note is `workspace/sessions/chore-workflow-refit.md` in `save-session`'s shape. Commit messages are `chore(workflow): <what>`. Every edited file keeps its own line endings.

An `error:` line or refusal stops the run. Each step's commit also rewrites the note's line `Next: refit step <N>, <step name> (<tool>)` to the step after it. Nothing changes before the owner answers the question that step asks.

1. **Session project.** As `start-session` step 0 does (`repos-registry list --only <name>`; no argument and no registry: the current folder); every command after is `git -C <path>`. Show `W/CHANGELOG.md` lines since `workflow_version` (none set: all) and the commit count. *Why: the owner sees the size of the jump first.*
2. **Branch** `chore/workflow-refit`.
3. **`/align-audit --no-fix`** with `cd <path>` (it works on the current folder). It audits and grills into `refit.md`. Ask the profile in the grill, as `profile.md` next to this file says (old preset: `full`/`lite`/`fast-lane` -> `personal`, `everyday`; `team` -> `shared`, `everyday`). Commit `refit.md` and the note together. *Why: every decision is on record before anything changes.*
4. **Migrations.** `sh W/skills/refit/refit.sh pending --toolbox W <path>`; for each, oldest first: read `W/migrations/NNNN-*.md`, ask its questions now, carry out its Steps, `refit.sh check <NNNN> --toolbox W <path>` until it exits 0, commit alone (`migration <NNNN> <slug>`). One whose steps say to wait (0008, no settings file) stays pending: commit only its `refit.md` row and `Next:`.
5. **Owned files and templates.** `sh W/skills/distribute/distribute.sh --toolbox W --target project --to <path> --stakes <s> --audience <a> --platform <p> --working-rules <yes|no> --deploy <yes|no> [--base <workflow_version>] --dry-run`; the values from the settings file's `## Seeded from` and `platform:`, else `refit.md`'s header; `--base` only when `workflow_version` exists; tell the owner each `warning:`, no stop. Ask each `conflict:` with its hunks. Run again without `--dry-run`, apply each `merge-clean:` file from `workspace/refit/update/<file>` by hand, resolve each `conflict:` as answered, delete `workspace/refit/update/` (never committed). Then `sh W/skills/doc-check/doc-check.sh placeholders <the seeded: files>` until it prints nothing. Commit once.
6. **Waiting migrations, `/align-audit`.** Run `refit.sh pending` again; finish each waiting migration (its own commit, Check exits 0). Then `/align-audit` with `cd <path>`: its `alignment fixes` commit (none if nothing differs), then one small commit of `refit.md`'s commit cells and `Next: refit step 7`. *Why: the refit is judged against the list that opened it.*
7. **`workflow_version`.** Set it to the sha distribute printed; the last commit changes only that line (and `Next:`). If it is not `refit.md`'s "to" (a short sha is that sha's start), the toolbox moved: stop and rerun from step 3.
8. **Finish.** Print the branch's `git log --oneline` and `refit.sh pending` (empty), then offer `/open-pr`, given `refit.md`, the migration commits and `pending` before and after. No push without a yes.

## Verification

Fix failures.

| Check | Pass condition |
|---|---|
| Branch | `chore/workflow-refit`; first commit holds `refit.md` and the note |
| Note | `Next:` rewritten in each stage's commit |
| Migrations | one commit each, oldest first (a waiting one after step 5); `refit.sh pending` prints nothing |
| Files | one commit; no conflict markers; `workspace/refit/update/` gone |
| Placeholders | `doc-check placeholders` on the `seeded:` files prints nothing |
| Audit | `alignment fixes` commit (if any), then one `refit.md` cells and `Next:` commit |
| Version | last commit changes only `workflow_version` and `Next:`; equals `refit.md`'s "to" |
| Push | none made without a yes |

After the merge, in the same session, a fast-lane `chore/refit-archive` PR `git mv`s `workspace/refit/` to `workspace/archive/refit/<date>/`.
