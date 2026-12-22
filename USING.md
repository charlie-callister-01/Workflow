# Using the workflow

The front door. Set a project up with [SETUP.md](SETUP.md); every setting is listed in [CUSTOMISING.md](CUSTOMISING.md); how the pieces fit is in [guides/systems-map.md](guides/systems-map.md). The roadmap says what is built and what is next: [workspace/roadmap.md](workspace/roadmap.md).

## The modules

The 21 modules of the [systems map](guides/systems-map.md#3-modules), each with a guide in `guides/` where one is written. A `-` means the guide comes with the module's slice (see the roadmap).

| Module | What it does | Phase | Status | Guide |
|---|---|---|---|---|
| Home | home and knowledge repos, `## Other repos`, upkeep scripts | P1, P2 | live, upkeep in progress | - |
| Distribution | one plan-then-apply core behind `copy-skills` and the install scripts | P1 | live | - |
| Session project | session skills act on one chosen repo | P1 | live | - |
| Repo facts | what git and the platform know: branch, PRs, merged state, LOG tail | P1 | live | - |
| Platform adapters | the github and azure adapters, chosen by `platform:`; overrides for every platform call, answers checked, a refusal is one `? (<why>)` line | P1 | live | - |
| Settings | one resolver over settings, Checks lines and the defaults file; values are checked against their kind on read, and `settings.sh get` takes several keys | P1 | live | - |
| Session bookends | session note, `/save-session`, `/end-session`, `docs/LOG.md` | P1, P3 | live, rework in P3 | [session-bookends.md](guides/session-bookends.md) |
| Verification | `## Checks`, `Check:` lines, `## Verification` in PRs | P1, P2 | live | - |
| Ideas | `/idea`, `inbox/` in home | P1 | live, batch in P2 | - |
| Guides | `guides/`, this front door, the settings list | P1, P2, P4 | live | [guides.md](guides/guides.md) |
| Toolbox CI and lint | gitleaks, `lint-skills`, `ci.skip_docs`, branch protection | P1, P2 | live | - |
| Evidence | marker reader, trial files, weekly review | P1, P2 | in progress | - |
| Hooks | `.githooks/` refusing `main`, private-terms pre-push | P1, P2 | partly live | - |
| Repo map | `/map-repo` (optional): writes `docs/agents/repo-map.md`, the drift list and an audit table from `skills/map-repo/layout.tsv` | P2 | built, first runs pending | - |
| Shipping | `pr-facts`, `ci-watch`, `sync-main`, Show / Ask | P3 | in progress: `pr-facts` and `sync-main` live (P3-b), `/start-session` and `/save-session` clean up after a merge; `/open-pr` watches CI in the background (`ci: pending (timed out after <m>m, no checks registered)` when none registered), fixes a red check up to `ship.ci_tries` times and records a `CI:` line (P3-c) | [shipping.md](guides/shipping.md) |
| Refit and migrations | update path, migration files, v2 migration | P4 | not started | - |
| Seeds | profile questions, seed files, placeholder scan | P4 | not started | - |
| Routing | flow table, `flow` script, tiers, Scope block | P4 | not started | - |
| Workspace | `workspace/` with routing files and planning folders | P4 | not started (this repo moved first) | - |
| Evolution loop | weekly and monthly review, removal trials | P5 | not started | - |
| Knowledge export | research and lessons pushed to the knowledge repo | P5 | not started | - |

## What do I do when...

Skills in `mattpocock-skills:` are Matt Pocock's; the rest are this toolbox's. Where a clash with a built-in command exists, home installs two of his as `/pocock-code-review` and `/pocock-research`.

| Situation | Do this |
|---|---|
| Starting a session | `/start-session`: branch, open PRs, next step. See the [Session bookends guide](guides/session-bookends.md) |
| About to `/clear`, or stopping mid-way | `/save-session` |
| A change is ready for a PR | `/open-pr` (only ever this; it picks the track and rebases first) |
| The session is done | `/end-session`: saves first, then (once the branch has a PR) folds the note into one `docs/LOG.md` line, adds a line to each other repo the session opened PRs in, and asks one lesson question |
| I have an idea but it's vague | `/mattpocock-skills:grilling` until it's clear |
| I have an idea to park, not work on | `/idea <text>` (in home) |
| The way from idea to plan is really foggy | `/mattpocock-skills:wayfinder`: it charts a map of decisions first |
| Agree what to build in a project with domain docs | `/mattpocock-skills:grill-with-docs`: GLOSSARY and ADRs update as you go |
| Write the spec, then slice it | `/mattpocock-skills:to-spec`, then `/mattpocock-skills:to-tickets` |
| Build it | `/mattpocock-skills:implement` (one ticket at a time), `/mattpocock-skills:implement-spec` for three or more independent tickets, `/mattpocock-skills:tdd` when it has tests |
| Review before a code PR | `/mattpocock-skills:code-review` (standards and spec); `/open-pr` runs it where its track asks |
| Something is broken | `/mattpocock-skills:diagnosing-bugs` |
| I want to try a design quickly | `/mattpocock-skills:prototype` (throwaway) |
| I need facts from docs or the web | `/mattpocock-skills:research` (writes a note) |
| A phase is finished | the main chat runs `/code-review max` over the whole phase diff (merge-base of the phase's first PR to `main`) as the last step before the phase is marked done; findings become `fix/` tickets in the next phase, not a blocker |
| A code PR needs an explainer page | `/pr-explainer` (`/open-pr` calls it on the `detail` track) |
| Something is worth remembering, or end of the day | `/vault-note`, `/day-log` (if installed, and a vault folder is set) |
| The toolbox changed, or the project has its own workflow, and I want it aligned | `/refit-workflow` from home: one flow for every state (branch, audit and grill, migrations, owned files and template merges, alignment fixes, `workflow_version` last) |
| The project outgrew its preset | `/refit-workflow` and give the new preset (distribute does not ask: it uses `--preset`, else `full`/`github`) |
| I work in the project with more than one agent | Tag each LOG line with the agent: `## YYYY-MM-DD [antigravity]: ...`. Trying a new agent: copy `notes/trials/_template.md` from the Workflow repo |

## Rules that always hold

- Never commit to `main`. Branches are `feature/`, `fix/`, `chore/`.
- Open PRs only with `/open-pr`. It picks squash (docs) or merge commit (code).
- A PR description for Azure DevOps is plain ASCII: no emoji, curly quotes or special dashes.
- If STATUS and git disagree, trust git.
- Agents read only what they need: `AGENTS.md`, STATUS and the files HANDOFF lists, where the project has them. Everything else on demand.
- Archive, don't delete.

## What a primed project has

| File or folder | What it is | Preset |
|---|---|---|
| `AGENTS.md` | The rules agents follow in this project: commands, branch rules, `## Checks` | all |
| `docs/agents/workflow-settings.md` | Your answers from setup: preset, platform, owner, test command, PR commands | all |
| `docs/agents/*.md` | Where tickets live, triage labels, domain docs, platform rules (read by Matt Pocock's skills) | all |
| `docs/agents/briefs.md` | The brief templates for subagents (implementer, reviewer, ticket writer) | all |
| `docs/LOG.md` | One line per session | all |
| `workspace/sessions/<branch>.md` | The session note: written by `/save-session`, folded away by `/end-session` | all |
| `docs/PLAN.md`, `docs/phases/P-NN.md` | The plan and its phases | `full` |
| `workspace/` | Specs and tickets being worked on | `full` |
| `docs/adr/`, `GLOSSARY.md` | Decisions and domain terms, created as they come up | `full` |

Not sure which preset a project uses? Look at `preset:` in `docs/agents/workflow-settings.md`.

## Changing how a project works

- A setting (test command, vault folder, PR commands): edit `docs/agents/workflow-settings.md`, or a Checks line in `AGENTS.md`. Every setting and its default is in [CUSTOMISING.md](CUSTOMISING.md).
- A skill: change it in the Workflow repo, not in the project, then pull it in with `/refit-workflow`. Edits made only in a project are lost on the next refresh.
