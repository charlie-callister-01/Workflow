# Customising

Every setting the toolbox reads, with its default. How to work in a project is in [USING.md](USING.md).

Where a setting lives, in the order the [settings module](skills/settings/README.md) reads them (the first one that has a value wins):

1. The `## Checks` section of the project's `AGENTS.md` (the Check-style keys below).
2. The project's `docs/agents/workflow-settings.md`.
3. The toolbox's [`skills/settings/defaults.md`](skills/settings/defaults.md).

`sh skills/settings/settings.sh <repo> in-force --source` prints the Checks and PR settings as resolved, with where each came from. Change a setting for one project in that project; change a default only in the toolbox.

What a setting may be set to is its kind, the bracket that starts its comment in [`defaults.md`](skills/settings/defaults.md); this page does not repeat kinds. The settings module refuses a value that breaks its kind when it is read (exit 2, `bad setting: ...`).

**In defaults.md** says whether a default is held in `skills/settings/defaults.md` (yes) or only here and in the setup template (no). Moving the "no" keys into the defaults file, and then generating this page from it, is on [docs/REFACTOR.md](docs/REFACTOR.md). Until then a test keeps the page in step: `sh skills/settings/test.sh` fails when a key in `defaults.md` is missing from the first column below.

Three layers, from cheapest to most work: settings (this page), preset and platform (below), then skills and templates ([DEVELOPING.md](DEVELOPING.md)).

## 1. Settings

The Guide column links the module's guide where one is written, otherwise the decision or ADR that fixes the setting.

### Who and how

| Setting | Default | In defaults.md | Used by | What it changes | Guide |
|---|---|---|---|---|---|
| `owner` | (required) | no | all | who approves; who the skills wait for | [0009](docs/adr/0009-toolbox-home-and-knowledge-repos.md) |
| `preset` | `full` | no | setup-workflow, refit-workflow | which files a new project starts with; no session skill reads it, and seeds replace it (P4) | [0017](docs/adr/0017-seed-files-per-stakes.md) |
| `platform` | `github` | no | open-pr, repo-facts, start/end-session | PR and CI commands, text rules; `github` or `azure` | [0010](docs/adr/0010-repo-profile-is-a-seed.md) |
| `workflow_version` | set by setup/refit | no | refit-workflow | the toolbox commit the project last took; refit shows changes since | [0012](docs/adr/0012-refit-updates-with-migrations.md) |
| `workflow_repo` | set by setup | no | refit-workflow | where the Workflow repo is on this machine | [0012](docs/adr/0012-refit-updates-with-migrations.md) |

### Repo

| Setting | Default | In defaults.md | Used by | What it changes | Guide |
|---|---|---|---|---|---|
| `main_branch` | `main` | no | all | the protected branch | [0010](docs/adr/0010-repo-profile-is-a-seed.md) |
| `branch_prefixes` | `feature/ fix/ chore/ throwaway/ research/` | no | end-session sweep | naming, and what gets tagged before delete | [0015](docs/adr/0015-one-pr-per-session.md) |
| `commit_format` | `type(scope): message` (older projects: `... (phase N)`) | no | open-pr | PR titles and commits | [0015](docs/adr/0015-one-pr-per-session.md) |
| `test_command` | (required) | no | end-session, pr-explainer | how tests run | [0014](docs/adr/0014-verified-means-run-and-shown.md) |
| `format_command` | (optional) | no | AGENTS.md | formatting gate | [0014](docs/adr/0014-verified-means-run-and-shown.md) |
| `code_pattern` | `src/ tests/ tools/` plus build files | no | open-pr, `New-AzurePr.ps1` | what counts as code: explainer, review, merge type; `New-AzurePr.ps1` resolves it through `.githooks/policy.sh` like every other setting (`-CodePattern` on the script overrides it for one run; the old `-SettingsFile` is ignored with a warning) | [0014](docs/adr/0014-verified-means-run-and-shown.md) |
| `main_paths_file` | (unset: no exceptions) | yes | `.githooks/pre-commit`, `.githooks/pre-push` | a file of allowed paths (one per line, `#` comments, relative to the repo root) that may change on the guarded branch (`origin/HEAD`, else the `main_branch` setting if that branch exists, else `main`, else `master`; with none found the hooks refuse and the session writers refuse): a folder (`inbox/`), an exact file (`docs/LOG.md`) or `<path> append` (append-only: only added lines may land, and it wins over a folder entry that also holds the file); everything else there is refused at commit and at push, merge commits included | P2-d Hooks (roadmap) |
| `private_terms_check` | `off` | yes | `.githooks/pre-push` | `on`: refuse a push whose new commits mention a term in `$PRIVATE_TERMS`, else in the file `private_terms_file` names (no file, no check); leave off in a private repo, where the deny-list would refuse almost every push | P2-d Hooks (roadmap) |
| `private_terms_file` | (unset: no private-terms check) | yes | `.githooks/pre-push` | the deny-list file for `private_terms_check`, one plain term per line, plus `include <path>` lines that add another file's terms (relative to the including file's folder; one level only; a missing file is skipped with a stderr note); a relative `private_terms_file` path is from the repo root (for example `../home/private-terms.txt`); `$PRIVATE_TERMS` overrides it for one push; no default, so teammates, CI and machines without the file are unaffected | P3-a Refactor highs 2 (roadmap) |

### State files

Where state lives.

| Setting | Default | In defaults.md | Used by | What it changes | Guide |
|---|---|---|---|---|---|
| `log_file` | `docs/LOG.md` | yes | session-facts, end-session | the session LOG, one line per session | [Session bookends](guides/session-bookends.md) |
| `ideas_file` | `workspace/ideas.md` | yes | idea (batch) | the ideas file the inbox batch files backlog ideas into, with its `## Log` and `## Dropped` sections; a missing file is created | P2-i Idea batch (roadmap) |
| `plan_file` | `docs/PLAN.md` | no | end-session | the plan (`full`, `fast-lane`) | [0018](docs/adr/0018-session-note-per-branch.md) |
| `phase_file` | `docs/phases/P-NN.md` | no | end-session | each phase's Specs list (`full`, `fast-lane`) | [0018](docs/adr/0018-session-note-per-branch.md) |
| `spec_folder` | `workspace/pNN-<slug>/` | no | to-spec, implement | where a spec and its tickets live (`full`, `fast-lane`) | [0022](docs/adr/0022-agent-workspace-replaces-scratch.md) |
| `refactor_backlog` | `docs/REFACTOR.md` | no | thermo review | the one refactor backlog (`full`, `fast-lane`) | [0022](docs/adr/0022-agent-workspace-replaces-scratch.md) |
| `explainer_dir` | `docs/explainers/` | no | open-pr, pr-explainer | where explainer pages are committed | [0022](docs/adr/0022-agent-workspace-replaces-scratch.md) |

### Platform

| Setting | Default | In defaults.md | Used by | What it changes | Guide |
|---|---|---|---|---|---|
| `pr_command` | per platform (`platforms/*.md`) | no | open-pr | how a PR is opened; an override of the platform adapter | [0010](docs/adr/0010-repo-profile-is-a-seed.md) |
| `pr_list_command` | per platform (`platforms/*.md`) | no | open-pr, start/end-session, day-log | how open PRs are listed | [0010](docs/adr/0010-repo-profile-is-a-seed.md) |
| `pr_state_command` | none (the platform module's `gh` / `az` call) | no | repo-facts (`pr_state`), sync-main | how a branch's PR state is read; prints `<open\|merged\|closed\|none> #<n> <head-sha>`, the branch is in `$PR_BRANCH` | [0010](docs/adr/0010-repo-profile-is-a-seed.md) |
| `azure_org` | (azure only) | no | `New-AzurePr.ps1` | the Azure DevOps organisation URL | [0010](docs/adr/0010-repo-profile-is-a-seed.md) |
| `azure_project` | (azure only) | no | `New-AzurePr.ps1` | the Azure DevOps project | [0010](docs/adr/0010-repo-profile-is-a-seed.md) |
| `azure_repo` | (azure only) | no | `New-AzurePr.ps1` | the Azure DevOps repo, often the project name | [0010](docs/adr/0010-repo-profile-is-a-seed.md) |

### Checks (in `## Checks` of `AGENTS.md`)

One `stage.knob[.flow]: value` line each; a flow suffix (for example `review.small-change`) wins over the plain key for that flow.

| Setting | Default | In defaults.md | Used by | What it changes | Guide |
|---|---|---|---|---|---|
| `verify.check_line` | `required` | yes | open-pr, save-session | every change is defined with a `Check:` line | [0014](docs/adr/0014-verified-means-run-and-shown.md) |
| `verify.evidence` | `required` | yes | open-pr | a code PR carries the command that was run and its real output | [0014](docs/adr/0014-verified-means-run-and-shown.md) |
| `review` | `code-review` | yes | open-pr | code PRs get a review pass | [0014](docs/adr/0014-verified-means-run-and-shown.md) |
| `review.small-change` | `self` | yes | open-pr | a small change is reviewed by the author only | [0014](docs/adr/0014-verified-means-run-and-shown.md) |
| `autonomy` | `normal` | yes | all | how often the agent asks at decision points | [0014](docs/adr/0014-verified-means-run-and-shown.md) |
| `ci.skip_docs` | none yet (P4 sets it at setup and refit) | no | CI workflows | `on`: a docs-only change skips CI jobs (this repo sets `on`) | decision 09 |

### PR tracks

Read by `/open-pr` and `repo-facts track`.

| Setting | Default | In defaults.md | Used by | What it changes | Guide |
|---|---|---|---|---|---|
| `pr.track` | unset (chosen from the diff) | yes | open-pr, repo-facts | forces one track (the kind lists them) | [0015](docs/adr/0015-one-pr-per-session.md) |
| `pr.track.notes_paths` | `docs/adr/ workspace/` | yes | open-pr, repo-facts | path prefixes where a docs-only PR is the notes track | [0015](docs/adr/0015-one-pr-per-session.md) |
| `pr.fast_code_max_lines` | `300` (provisional) | yes | open-pr, repo-facts | a code diff under this many added plus removed code lines (files matching `code_pattern` only; renames detected; see skills/repo-facts/README.md) is `code-fast` | [0015](docs/adr/0015-one-pr-per-session.md) |
| `pr.explainer` | `ask` | yes | open-pr | `ask`: offer `/pr-explainer` on a detail PR when `repo-facts` says `explainer: yes`; `always` runs it; `off` never offers it | [P3-d spec](workspace/archive/specs/p3-d-shipping-3/spec.md) |
| `pr.test_paths` | `test.sh *-test.sh *_test.* *.test.* tests/` | yes | repo-facts | changed paths that count as tests only (name globs, or directories ending in `/`) | [P3-d spec](workspace/archive/specs/p3-d-shipping-3/spec.md) |

### Shipping

Read by `ci-watch` and `/open-pr` (the CI loop after a PR is opened).

| Setting | Default | In defaults.md | Used by | What it changes | Guide |
|---|---|---|---|---|---|
| `ship.ci_watch` | `auto` | yes | ci-watch, open-pr | `auto`: watch only when checks appear within `ship.ci_grace`; `on`: wait for checks until `ship.ci_timeout`; `off`: never watch | [P3-c spec](workspace/archive/specs/p3-c-shipping-2/spec.md) |
| `ship.ci_tries` | `3` | yes | open-pr | CI runs (one `ci-watch` each) before `/open-pr` gives up; green first time is 1 try, and it stops after this many red runs | [P3-c spec](workspace/archive/specs/p3-c-shipping-2/spec.md) |
| `ship.ci_timeout` | `20` (minutes) | yes | ci-watch | how long to wait for pending checks | [P3-c spec](workspace/archive/specs/p3-c-shipping-2/spec.md) |
| `ship.ci_grace` | `90` (seconds) | yes | ci-watch | how long `auto` waits for checks to appear | [P3-c spec](workspace/archive/specs/p3-c-shipping-2/spec.md) |
| `ship.mode` | `auto` | yes | open-pr | `auto`: Show for the fast and notes tracks, Ask for code-fast and detail; `show` or `ask` forces one for every PR | [P3-d spec](workspace/archive/specs/p3-d-shipping-3/spec.md) |
| `ship.automerge.docs` | `off` | yes | open-pr | `on`: a Show PR auto-merges (squash) once its `CI:` line reads pass (fast and notes tracks only); with `ci.skip_docs` on, docs PRs read `CI: skipped`, so it never fires for them: merge by hand or turn `ci.skip_docs` off | [P3-d spec](workspace/archive/specs/p3-d-shipping-3/spec.md) |
| `ship.helper` | `standard` | yes | open-pr | model tier of the subagent that runs the PR mechanics (`light` or `standard`); the agent maps tiers to models | [P3-d spec](workspace/archive/specs/p3-d-shipping-3/spec.md) |
| `skills.agent_callable` | unset | yes | distribute | comma-separated skill names; `distribute --target home` unlocks them in the installed copy (drops `disable-model-invocation: true`, adds the owner's-ask line); `global` ignores it | [P3-j decisions](workspace/archive/specs/p3-f-j-decisions.md) |
| `align.keep` | unset | yes | align-audit | comma-separated `<area>:<project path>` entries; `/align-audit` skips a matching difference as a kept one | [P4-c spec](workspace/specs/p4-c-refit-alignment/spec.md) |
| `layout` | `phases` | yes | refit audit, migrations | `phases`: the project keeps the toolbox phase layout; `own`: the owner keeps their own layout and the layout migration does not apply | [P4-c spec](workspace/specs/p4-c-refit-alignment/spec.md) |
| `workflow_track` | retired | yes | settings (`retired`) | no longer exists: template trials no longer use a track; `settings.sh <repo> retired` lists it when a project still has it, and `get` refuses it | [P4-c spec](workspace/specs/p4-c-refit-alignment/spec.md) |
| `ci_command` | per platform (`skills/platform/`) | no | ci-watch | how a PR's checks are read; an override of the platform's `ci_checks` (prints `pass`/`fail`/`pending` rows) | [P3-c spec](workspace/archive/specs/p3-c-shipping-2/spec.md) |
| `pr_edit_command` | per platform (`skills/platform/`) | no | open-pr | how a PR's body is replaced after CI; an override of the platform's `pr_edit`, run in the project folder; the PR number is in `$PR_NUMBER`, the body file's path in `$PR_FILE` | [P3-c spec](workspace/archive/specs/p3-c-shipping-2/spec.md) |

### Optional: Obsidian vault

| Setting | Default | In defaults.md | Used by | What it changes | Guide |
|---|---|---|---|---|---|
| `vault_folder` | empty = off | no | day-log, vault-note, pr-explainer | where vault notes go; empty switches the vault skills and the explainer copy off | [0020](docs/adr/0020-one-home-per-fact.md) |
| `vault_project_link` | (optional) | no | day-log, vault-note | Obsidian link to the project note | [0020](docs/adr/0020-one-home-per-fact.md) |
| `vault_workspace_note` | (optional) | no | day-log | the project's workspace note | [0020](docs/adr/0020-one-home-per-fact.md) |
| `vault_plan_note` | (optional) | no | day-log | the project's plan note | [0020](docs/adr/0020-one-home-per-fact.md) |

## 2. Presets and platforms

- A **preset** is a list of which steps to keep and drop (`presets/*.md`). Mix them: `full` for the project, `fast-lane` for small changes inside it.
- A **platform** is where PRs, CI and boards live (`platforms/*.md`).

## 3. Knobs inside the process

Numbers and rules you might tune per project or per person. They are written in prose, not as settings keys.

| Knob | Current | Where |
|---|---|---|
| Fast-lane limit | fixes under ~30 lines | AGENTS.md, presets |
| Size check | lines x ~12 tokens + ~20k; >160k suggest a fix spec, >200k make one | AGENTS.md |
| PR size | one PR per spec; split past ~400 lines | AGENTS.md |
| Implement mode | `implement` by default; `implement-spec` for 3+ independent tickets | AGENTS.md |
| File size | ~500 lines | coding standards, thermo review |
| Session note length | ~15 lines, five headings | save-session, end-session (`skills/session-facts/session-note.md`) |
| Merge type | squash for docs, normal merge for code | open-pr, platform |
| Boards mirror | phases + specs, one way, by hand | platforms/azure.md |
| Phase-end review | `/code-review max` -> `fix/` tickets, then one trim pass on the biggest skills (informed by the lesson lines on unneeded steps), budgets lowered in `tools/skill-budgets.txt` | end-session |
