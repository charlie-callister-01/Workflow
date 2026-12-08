# Systems map

How the toolbox's systems fit together in **v2**, the target the [roadmap](../workspace/roadmap.md) builds towards. Most of it is not built yet: the module table says which phase brings each piece. Where files live: [repo map](../docs/agents/repo-map.md) and [decision 0022](../docs/adr/0022-agent-workspace-replaces-scratch.md).

## 1. Repos and what flows between them

Four kinds of repo. Every session starts in **home**; the toolbox is where the workflow is developed; projects carry only what they use; knowledge holds learning.

```mermaid
flowchart LR
  TB["Toolbox (public)<br/>skills, templates, seeds,<br/>migrations, guides, scripts"]
  PC["Matt Pocock's skills<br/>(pinned clone)"]
  H["Home (private)<br/>AGENTS.md + Other repos,<br/>scripts, inbox/, markers/,<br/>reviews/, .agents/skills"]
  P["Project repos<br/>AGENTS.md, Checks,<br/>docs/, workspace/, .githooks/"]
  K["Knowledge (private)<br/>learning, research, lessons"]
  GH["Platform<br/>GitHub / Azure DevOps:<br/>PRs, CI"]

  TB -- "copy-skills" --> H
  PC -- "copy-skills" --> H
  H -- "session project:<br/>skills act on its path" --> P
  TB -- "setup / refit:<br/>seeds, templates, migrations" --> P
  P -- "/idea: inbox line" --> H
  P -- "session-facts --end:<br/>markers row" --> H
  H -- "weekly review:<br/>accepted proposals as ideas" --> TB
  P -- "/open-pr" --> GH
  TB -- "/open-pr" --> GH
  P -- "day-log, vault-note,<br/>knowledge export" --> K
  K -. "research.ask_knowledge" .-> P
```

## 2. One session: skills and scripts

A session from start to finish. Each stage writes a plain file; scripts do the repeatable steps and print short summaries. Bold boxes come in P1.

```mermaid
flowchart TD
  S["<b>/start-session &lt;repo&gt;</b><br/>session-facts: branch, PRs, LOG tail,<br/>session note; idea count from P2-i"]:::p0
  F{"Flow table in AGENTS.md<br/>start project / new feature / small feature /<br/>small change / bug fix / spike"}
  D["define<br/>grilling, wayfinder map, <b>Check: line</b>"]
  PL["plan<br/>to-spec, to-tickets<br/>(planning folders 01-03)"]
  B["build<br/>implement, tdd"]
  V["verify<br/>run the Check line, show output"]
  R["review<br/>code-review: standards + spec"]
  O["<b>/open-pr</b>: <b>## Verification</b>, <b>tune</b><br/>later: pr-facts, Show or Ask, ci-watch"]:::p0
  M["merged by the owner<br/>sync-main"]
  SV["<b>/save-session</b><br/>session note updated,<br/>safe to clear"]:::p0
  E["<b>/end-session</b><br/>save first, LOG line,<br/>per-repo LOG lines, lesson question"]:::p0
  I["<b>/idea</b> any time<br/>idea script to home inbox/"]:::p0

  S --> F --> D --> PL --> B --> V --> R --> O --> M --> E
  F -- "small change, docs" --> V
  B -. "mid-session" .-> SV
  S -. "any time" .-> I

  classDef p0 stroke-width:3px
```

Not shown: setup and refit (once per project), the weekly review in home (minimal in P2, full in P5), `copy-skills` (home, when the toolbox changes).

## 3. Modules

Each module is adopted, switched off or removed on its own. **Depends on** names only other modules; nothing relies on a module silently. Every module also needs **Guides** (its guide, from the [guide template](guide-template.md)) and, from P2, **Evidence** (its trial file); that is not repeated per row.

| Module | What it does | Depends on | Phase | Decision |
|---|---|---|---|---|
| Home | home and knowledge repos, `## Other repos`, upkeep scripts | - | P1, P2 | [0009](../docs/adr/0009-toolbox-home-and-knowledge-repos.md) |
| Distribution | one plan-then-apply core (dry run first, a policy per target) behind `copy-skills`, the install scripts and refit; `.agents/skills`, `--beta <branch>` | Toolbox CI and lint (lint refusal built into distribute) | P1 | 06, 35 |
| Session project | session skills act on one chosen repo | Home, Distribution, Repo facts | P1 | 36 |
| Repo facts | one deep module (`skills/repo-facts/`) answering what git and the platform know: branch, PRs, merged state, LOG tail; `session-facts`, `pr-facts`, `sync-main` and home `status` are views over it | Platform adapters | P1 | [0024](../docs/adr/0024-one-sh-body-shared-script-folders.md) |
| Platform adapters | the github and azure adapters behind repo facts, sync-main, ci-watch and PR opening, chosen by the `platform:` setting; every operation is one table line with a `<op>_command` override (`ci_log_command` included), answers are checked, and the exit interface is 0 answer, 2 usage on stderr, 3 one `? (<why>)` line; no other skill names `gh` or `az` | Settings | P1 | [0010](../docs/adr/0010-repo-profile-is-a-seed.md) |
| Settings | one resolver over `workflow-settings.md`, Checks lines and one defaults file, whose keys declare a kind that is checked on read (exit 2 `bad setting:`); `get` takes several keys (`key: value` lines for more than one), `--flow <name>` names the flow; writes the PR's settings-in-force list | - | P1 | [0014](../docs/adr/0014-verified-means-run-and-shown.md) |
| Session bookends | session note, `session-facts`, `/save-session`, `/end-session` rework, home `status` | Session project, Repo facts (creates `workspace/sessions/` itself if Workspace is off) | P1, P3 | [0018](../docs/adr/0018-session-note-per-branch.md) |
| Verification | `## Checks` settings, `Check:` lines, `## Verification` in PRs, audit tables | Settings, Session bookends (`Check:` in the session note) | P1, P2 | [0014](../docs/adr/0014-verified-means-run-and-shown.md) |
| Ideas | `idea` script, `inbox/`, home's pre-commit exception, idea batch | Home | P1 | [0013](../docs/adr/0013-ideas-captured-into-home.md) |
| Guides | `guides/` template, `USING.md` front door, settings list | - | P1, P2, P4 | [0020](../docs/adr/0020-one-home-per-fact.md) |
| Toolbox CI and lint | gitleaks, `lint-skills`, `ci.skip_docs`, branch protection on this repo | - | P1, P2 | 09, 30 |
| Evidence | the marker reader (one transcript to one row, built in P1-a), trial files, markers row, minimal weekly review, token trimming as a ratchet task | Session bookends, Home (`flow` is `n/a` until Routing) | P1, P2 | [0019](../docs/adr/0019-trials-per-module-weekly-review.md) |
| Hooks | `.githooks/` refusing `main`, private-terms pre-push | Home (deny-list, optional) | P1, P2 | 30 |
| Repo map | `/map-repo`: generated repo map and drift report | Workspace (layout it checks against) | P2 | [0022](../docs/adr/0022-agent-workspace-replaces-scratch.md) |
| Shipping | `pr-facts` (`repo-facts <path> pr`, built) and `sync-main` (built; wired into `/start-session`, `/save-session`, `/open-pr` in P3-b), `ci-watch` (built; `/open-pr` watches CI after opening a PR, fixes up to `ship.ci_tries` and writes a `CI:` line), Show / Ask, three-question check | Repo facts, Platform adapters, Settings, Verification, Session project, Session bookends; `ci-watch` off without CI | P3 | [0015](../docs/adr/0015-one-pr-per-session.md); guide: [shipping.md](shipping.md) |
| Refit and migrations | update path, migration files, v2 migration | Distribution | P4 | [0012](../docs/adr/0012-refit-updates-with-migrations.md) |
| Seeds | profile questions, seed files, placeholder scan, Working rules | Refit and migrations, Verification, Hooks | P4 | [0017](../docs/adr/0017-seed-files-per-stakes.md) |
| Routing | flow table, `change-flows.md`, `flow` script, signal table, tiers, Scope block | Settings, Verification (Checks lines); Home (tiers stage only) | P4 | [0016](../docs/adr/0016-flow-table-not-router.md) |
| Workspace | `workspace/` with routing files and planning folders | Refit and migrations (`.scratch/` migration) | P4 | [0022](../docs/adr/0022-agent-workspace-replaces-scratch.md) |
| Evolution loop | full weekly review with `retro`, monthly review, removal trials | Evidence, Ideas | P5 | [0019](../docs/adr/0019-trials-per-module-weekly-review.md) |
| Knowledge export | research and lessons pushed to knowledge | Home | P5 | 0020 |

The Repo map's Workspace edge is met in this repo already (the toolbox moved first); in other repos `/map-repo` reports the missing workspace as drift.

## How to tell it is working

- An agent started in home finds every repo, and each agent lists every skill once.
- Every PR for code carries a `## Verification` section with a check that was run.
- Every module in use has a guide, its settings in a plain file, and a trial file or bundle record.
- The repo map's drift report is empty, or each item is explained.
