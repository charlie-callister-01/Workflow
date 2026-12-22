# Workflow

Charlie's toolbox for a software development and AI workflow: Claude Code skills, project templates, presets, platforms, and notes on developing the workflow. Markdown plus a few PowerShell 5.1 scripts; no app code. Personal repo on GitHub: never add employer, customer or personal details.

## Start here
1. Start the session in the home repo with `/start-session Workflow`: one `session-facts` call fetches, checks the branch is current and gives the next step from the session note, the active map or the top LOG line. This repo keeps no skill copies; the session skills come from home. It is one project among others and no longer acts as home (P1-j).
2. What the toolbox is and where it's up to: `README.md`. Set up a project: `SETUP.md`. Use it in a project: `USING.md`. Develop the toolbox: `DEVELOPING.md`. Settings and knobs: `CUSTOMISING.md`. Future plans: `notes/ideas.md`; roadmap: `workspace/roadmap.md` (read only the active phase's section and the row you need, never the whole file; systems map: `guides/systems-map.md`).
3. Workflow settings: `docs/agents/workflow-settings.md` (preset `lite`, platform `github`).

## Repo map
- `skills/`: the toolbox's skills (core, optional, global), the one source. After a skill change is merged, run `sh scripts/copy-skills` in home to refresh the copies sessions use.
- `templates/`, `presets/`, `platforms/`, `tools/`: what `/setup-workflow` copies into projects (not `tools/test-lib.sh`, which only the toolbox tests use).
- `beta/`: full copies of files on trial, laid over production (`notes/trials.md`). Edit the beta copy, not production, while a trial runs.
- `notes/`: research, ideas, decisions for developing the workflow. `CHANGELOG.md`: one line per change.

## Commands
- No build. Fixture tests for the shared script folders: `sh skills/<folder>/test.sh` (branch-commit, ci-watch, distribute, doc-check, home-kit-job, home-kit-machine-inventory, home-kit-markers, home-kit-status, home-kit-sweep, idea, map-repo, platform, refit, repo-facts, repos-registry, session-facts, settings, sync-main). Evidence runs only the suites for folders the diff touches plus their callers (platform -> repo-facts, sync-main; settings or policy -> its callers), plain suites only (side by side is fine); CI's `--mutations` run is the mutation evidence; no rerun after a rebase whose conflicts were docs-only (the PR says so). CI (`fixture-tests.yml`) runs everything. Smoke test for the install script: `-DryRun` into an empty temp folder (see `workflow-settings.md`).
- Skill lint: `sh tools/lint-skills` (frontmatter, name = folder, description length, built-in clashes, beta folders match a `skills/<x>` and never end in `-beta`, word budgets from `tools/skill-budgets.txt` as warnings that ratchet down; `sh tools/lint-skills-test.sh` tests it). CI runs both when `skills/**` or `beta/skills/**` change.
- After a change to `skills/setup-workflow` or `skills/refit-workflow` is merged: `powershell -File tools/Install-GlobalSkills.ps1` (it installs from `origin/main`, never the working tree).
- Once per clone: `git config core.hooksPath .githooks`. The hooks come from `templates/.githooks/`: pre-commit and pre-push refuse work on `main` except what `main_paths_file` (`docs/agents/main-paths`: `docs/LOG.md append`, for `branch-commit` LOG lines) allows, and pre-push refuses commits that mention a term in `../home/private-terms.txt` (`private_terms_check: on`; no file: no check); gitleaks scans every PR in CI.
- PowerShell 5.1: read and write text as UTF-8 explicitly; scripts must run on 5.1 (no `&&`, `??`, ternaries).

## Workflow (preset: lite, see presets/lite.md)
- Branch `feature/<name>`, `chore/` or `fix/`; never commit to `main`. Commits: `type(scope): message`.
- A spec or ticket isn't finished until it has a `Check:` line, when `verify.check_line` is `required`. Subagent briefs: `docs/agents/briefs.md`.
- Change -> `/open-pr` (PR via `gh`) -> Charlie merges: squash for notes/docs, merge commit for `skills/`, `tools/`, `templates/`.
- Every change to the toolbox gets a `CHANGELOG.md` line; a real trade-off also gets `docs/adr/NNNN-*.md`.
- `/save-session` before a `/clear` (session note and LOG line, committed and pushed); `/end-session` folds the note into one line in `docs/LOG.md` once the branch has a PR.

## Checks
- verify.check_line: required
- verify.evidence: required
- review: code-review
- review.small-change: self
- autonomy: normal
- ci.skip_docs: on

These are this repo's rules, one `stage.knob[.flow]: value` line each; [`skills/settings/README.md`](skills/settings/README.md) says what they mean, and `sh skills/settings/settings.sh . in-force --source` prints them as resolved, with where each value came from.

## Agent skills
- Issue tracker: `docs/agents/issue-tracker.md`. Triage labels: `docs/agents/triage-labels.md`. Domain docs: `docs/agents/domain.md`. Platform: `docs/agents/platform.md`.
