# Setup

How to put this workflow into a project. About 15 minutes.

## 1. Once per machine

0. **Clone this repo** to any folder: `gh repo clone charlie-callister-01/Workflow <folder>`. Projects never get a clone of it: the skills copy files into a project from this local clone, so `git pull` here before every `/setup-workflow` or `/refit-workflow`. If you move the clone, re-run step 5.
1. **Claude Code**, signed in.
2. **Matt Pocock's skills plugin.** In Claude Code: `/plugin install mattpocock-skills@claude-plugins-official`, then restart. If that marketplace is missing: `/plugin marketplace add mattpocock/skills`, then `/plugin install mattpocock-skills@mattpocock`. Skills are then called as `/mattpocock-skills:<name>`.
3. **Platform CLI.**
   - GitHub: `winget install GitHub.cli`, then `gh auth login`.
   - Azure DevOps: `winget install -e --id Microsoft.AzureCLI`, then `az login` and `az extension add --name azure-devops`. Open a new terminal afterwards so `az` is on PATH.
4. **Optional, for `pr-explainer`:** the Claude Code Artifact tool (claude.ai account) and the `artifact-design` / `artifact-diagramming` skills.
5. **Global skills:** from this repo, `powershell -File tools/Install-GlobalSkills.ps1`. Installs `/setup-workflow` and `/refit-workflow` from `origin/main` into `~/.claude/skills/` and records where this repo is. Needs Git for Windows (it runs Git's `sh`). Re-run when a change to either skill has been merged.
6. **Optional, for skills on every project:** copy any other skill you always want into `~/.claude/skills/` instead of each project.

> Don't run `/mattpocock-skills:setup-matt-pocock-skills` on a primed repo: `/setup-workflow` already writes the `docs/agents/*` files his skills read. Re-run his only to switch issue tracker.

## 2. Per project

**Quick way:** open Claude Code in the project and run `/setup-workflow`. It does the steps below for you, and offers `/refit-workflow` if the repo already has its own workflow. The manual steps are kept for reference.

1. **Pick a preset and a platform** (`presets/`, `platforms/`). Unsure: `lite` + `github` for personal, `full` + `azure` for work.
2. **Copy the skills** you want into the project's `.claude/skills/`:
   - always: `start-session`, `save-session`, `end-session`, `open-pr`
   - optional: `pr-explainer`, `thermo-nuclear-code-quality-review`, `day-log`, `vault-note`
3. **Copy the templates:**
   - `templates/AGENTS.md` -> project root; fill in the `<...>` parts. Keep it under ~120 lines.
   - `templates/docs/agents/*` -> `docs/agents/`.
   - `platforms/<platform>.md` -> `docs/agents/platform.md`.
   - Preset `full`: `templates/docs/LOG.md`, `PLAN.md`, `phases/P-NN.md`, `adr/0000-template.md` -> `docs/`.
   - Preset `lite`: only `LOG.md`.
4. **Fill in `docs/agents/workflow-settings.md`**: owner, preset, platform, test and format commands, `code_pattern`, PR commands. Leave `vault_folder` empty unless you use an Obsidian vault.
5. **Platform tools:** `azure` -> copy `tools/New-AzurePr.ps1` into the project's `tools/`. `pr-explainer` with a vault -> also copy `tools/Export-StandaloneHtml.ps1`.
6. **Coding standards:** add a short `CODING_STANDARDS.md` (the code-review skill reads it).
7. **Protect `main`:** see [Protect `main`](#protect-main) below (`everyday` and `production`).
8. Commit on a `chore/workflow-setup` branch and open the first PR with `/open-pr`. That tests the whole chain.

## Protect `main`

For `everyday` and `production` projects (a `spike` skips this). The local hooks stop an agent pushing to `main`; branch protection stops everyone else, and CI that fails cannot be merged past.

**GitHub** (Settings, Branches, add a branch protection rule for `main`; or Rulesets):
1. Require a pull request before merging.
2. Require status checks to pass, and pick your CI job.
3. Block force pushes and deletion (on by default for a rule).
4. Shared repos: add a `CODEOWNERS` file and tick "Require review from Code Owners", so each path has its reviewers (for example `/docs/ @owner`, `/src/billing/ @billing-team`).

**Azure DevOps** (Repos, Branches, `main`, Branch policies):
1. Require a minimum number of reviewers (`production`: at least one besides the author).
2. Add a build validation policy for the pipeline (required).
3. Shared repos: add "Automatically included reviewers" per path (for example `/docs` or `/src/billing`), required.
4. Under Branch security, deny "Force push" and "Remove others' locks" for everyone.

Check it: push a branch with a failing check and a small change, open a PR, and confirm the merge button stays off until CI passes and the reviewers approve.

## 3. Check it works

- `/start-session` reports the branch, open PRs and the next step in under 10 lines.
- `/open-pr` on a docs-only change opens a PR and says "squash".
- `/end-session` writes a LOG line.

## 4. Set up a home repo (optional)

A **home repo** is one private repo you start every session from. Its `AGENTS.md` points at all your other repos. A private **knowledge repo** sits beside it for notes and learning. Why and how it works: [guides/working-from-home.md](guides/working-from-home.md). There's no skill for this, because home is built once. A new machine clones home and runs its `copy-skills` script.

Open your agent in the folder that holds your repos (the parent folder, not a repo) and paste this prompt. Fill in the two `<...>` paths first.

```text
Help me set up a private home repo and a private knowledge repo as siblings of my other repos.

Context pack: in the Workflow toolbox at <path to the toolbox clone>, read the Answer and
"Context pack" sections of workspace/archive/maps/toolbox-roadmap/decisions/42-setting-up-home.md,
then the files its context pack lists. They settle the layout, the build order and what stays
private. Follow them; don't re-decide them. Build only stage A of the build order unless I name
another stage.

1. Inventory the repos. List every git repo under <folder that holds my repos>: path, remote,
   public or private, date of the last commit. Read only.
2. Inventory the shared material. List every skill, AGENTS.md or CLAUDE.md, agent settings file
   and shared doc (coding standards first). Sort each one into shared, duplicate (keep the newest),
   repo-specific or installed. Never open .env files or anything else that holds secrets.
3. Agree the plan. Show both inventories and the plan as tables, ask me questions in rounds with
   your recommendation for each, and change nothing until I approve.
4. Apply it. Create home and knowledge locally, primed like any project, and put each change to an
   existing repo on a new local branch. Don't push: I review and push.
```

The four steps follow AI Hero's [home repo pattern](https://www.aihero.dev/the-home-repo-pattern), reworded. The toolbox's own choices (two repos, stage by stage, private terms) come from the context pack.

## Agent memory habits (optional)

Habits worth saving in Claude Code's memory on a new machine (they are general, not project facts):
- Archive, don't delete: move files to an archive folder; delete only when asked.
- PowerShell 5.1: read and write text as UTF-8 explicitly; `Get-Content -Raw` mangles non-ASCII.
- Azure PR text is ASCII only.
- Verify before claiming: check git and the platform for what a branch or PR holds; STATUS can be wrong.
- Stay inside the project: never change platform items or settings the workflow did not create.
