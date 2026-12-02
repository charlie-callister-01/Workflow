# Workflow

My toolbox for software development with AI agents: skills, project templates, presets for different ways of working, and my research and notes on how to work better. One repo I improve over time, and copy into every project I work on.

It started as the workflow of one real project (`examples/poreader/`) and is built around [Matt Pocock's skills](https://github.com/mattpocock/skills). Nothing here is final.

## Where to start

| I want to... | Read |
|---|---|
| See where the toolbox is up to | [Where I'm up to](#where-im-up-to) below |
| Put the workflow into a new or existing project | [SETUP.md](SETUP.md) (about 15 minutes, mostly one command) |
| Use it day to day inside a project | [USING.md](USING.md) |
| Improve the toolbox itself (research, ideas, new skills) | [DEVELOPING.md](DEVELOPING.md) |
| Change a setting or knob | [CUSTOMISING.md](CUSTOMISING.md) |
| See what changed and why | [CHANGELOG.md](CHANGELOG.md), [docs/adr/](docs/adr/) |

## Where I'm up to

_Last updated 2026-12-02._

### v1: tagged

Presets `full`, `fast-lane`, `lite`; platforms `github` and `azure`; `/setup-workflow` primes a project in one command, `/refit-workflow` merges into a repo that already has a workflow. Tagged `v1.0`; projects primed from it keep working. Summary: [notes/v1.md](notes/v1.md).

### v2: planned, building starts

What `skills/`, `templates/`, `presets/` and `platforms/` hold now is v1 plus the v2 changes promoted so far:

- **`AGENTS.md` is the instruction file** and `CLAUDE.md` is one line, `@AGENTS.md`, so every agent reads the same rules (decision 0006; trialled on the beta track).

The rest is planned in [workspace/roadmap.md](workspace/roadmap.md), decided through a wayfinder map of 44 decision tickets (archived in `workspace/archive/maps/toolbox-roadmap/`, decisions in [docs/adr/](docs/adr/)):

- **P1, move to home:** all development moves to a private home repo; the first module goes live slice by slice (skills copied from home, a session project, session notes, Checks and verified PRs, idea capture).
- **P2** module kit and evidence, **P3** session loop, **P4** setting up projects (tag `v2.0`), **P5** evolution.
- How the pieces fit: [guides/systems-map.md](guides/systems-map.md). Vocabulary: [GLOSSARY.md](GLOSSARY.md).

Sessions now start in home (P1-j Home C switch-over, 2026-12-02). Next: P1-k Home D, ideas (P1-a to P1-j are live: [bundle record](notes/trials/p1-move-to-home.md), [Working from home](guides/working-from-home.md)).

## The pipeline at a glance

A project's work flows like this. How much of it you use depends on the **preset**.

```
/start-session            where are we? (branch, open PRs, next step from the session note)
  /grill-with-docs        think: questions until we agree; glossary + ADRs
  /to-spec, /to-tickets   plan: one spec, small tickets in .scratch/
  /implement              build: ticket by ticket, test first
  /code-review            check: standards + spec
  /open-pr                PR: body, explainer for code, platform PR command
/save-session             (any time) save the note, safe to /clear
/end-session              fold the note into one LOG line
/day-log                  (optional) end-of-day note in the vault
```

| Preset | For |
|---|---|
| `full` | multi-week projects with phases; context must survive many sessions |
| `fast-lane` | docs, config and small fixes inside a `full` project |
| `lite` | small personal projects and spikes |
| `team` | later |

| Platform | For |
|---|---|
| `github` | personal projects: `gh`, GitHub Actions, light process |
| `azure` | work projects: Azure DevOps PRs, pipelines, Boards |

Preset and platform are chosen separately. Details: `presets/`, `platforms/`.

## Skills

**My skills** (in `skills/`):

| Skill | Tier | What it does |
|---|---|---|
| `start-session` | core | One session-facts call (branch, open PRs, session note), propose the next step |
| `save-session` | core | Save the session note and LOG line, commit, push, "safe to clear" |
| `end-session` | core | Fold the session note into the LOG line when the PR is open or merged, else save |
| `open-pr` | core | The one way to open a PR: rebase first, body, explainer for code, platform PR command |
| `idea` | core | Capture an idea into the home repo's inbox without using the session's context |
| `pr-explainer` | optional | HTML explainer of a branch as an Artifact |
| `thermo-nuclear-code-quality-review` | optional | Very strict maintainability review at the end of a phase |
| `day-log` | optional | End-of-day note in an Obsidian vault |
| `vault-note` | optional | A lesson or decision summary in an Obsidian vault |
| `setup-workflow` | global | Prime a repo: detect the stack, ask once, copy skills and templates, fill in settings |
| `refit-workflow` | global | Merge the toolbox into a repo that already has a workflow, or update a primed repo |

Core and optional skills are **copied into each project**. Global skills are **installed once per machine** into `~/.claude/skills/`.

**Matt Pocock's skills** (installed as a plugin, never copied; see SETUP.md): `grilling`, `grill-with-docs`, `to-spec`, `to-tickets`, `implement`, `tdd`, `code-review`, `pr`, `wayfinder`, `research`, `prototype`, `diagnosing-bugs`, `domain-modeling`.

## Repo layout

```
README.md          this page
SETUP.md           put the workflow into a project
USING.md           use it day to day in a project
DEVELOPING.md      improve the toolbox itself
CUSTOMISING.md     every setting and knob
CHANGELOG.md       one line per change, newest first
GLOSSARY.md        the toolbox's own terms (decision ticket, work ticket, repo profile, change flow, ...)
skills/            my skills, the one source (sessions use home's copies)
templates/         AGENTS.md (+ one-line CLAUDE.md), docs/ state files, docs/agents/* for projects
presets/           full, fast-lane, lite, team (later)
platforms/         github, azure
tools/             install scripts and PR helpers
beta/              full copies of files on trial (see notes/trials.md)
examples/          poreader: the project this came from
notes/             ideas, trials, v1, the workflow guide
guides/            module guides and the systems map
workspace/         agent workspace: the roadmap, research, maps and specs, archive
docs/              this repo's own workflow files (LOG, agent settings, repo map) and ADRs (docs/adr/)```
