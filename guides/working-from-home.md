# Working from home

Every session starts in one private **home repo** that points at all your other repos, instead of inside one project. This guide grows slice by slice through the roadmap's P1 Move to home; parts not built yet name the slice that brings them. Module rows: Home, Evidence and Session bookends in the [systems map](systems-map.md#3-modules).

## What it is

Three kinds of repo, siblings in one folder ([decision 0009](../docs/adr/0009-toolbox-home-and-knowledge-repos.md)):

| Repo | Visibility | Holds |
|---|---|---|
| Toolbox (this repo) | public | skills, templates, guides, scripts, decisions; nothing private |
| Home | private | `AGENTS.md` with the `## Other repos` table, shared docs (coding standards first), scripts, idea inbox, per-agent settings (from P1-c Home A) |
| Knowledge | private | notes and learning, replacing the Obsidian vault (from P1-c Home A) |

Built so far:

- **Marker reader** (P1-a Baseline): `skills/marker-reader/marker-reader.sh` turns one session transcript into one row of markers. Its [README](../skills/marker-reader/README.md) lists the columns.
- **Home setup prompt** (P1-b): "Set up a home repo" in [SETUP.md](../SETUP.md#4-set-up-a-home-repo-optional).
- **Home and knowledge repos** (P1-c Home A): created with that prompt, both private and primed like any project. Home's `AGENTS.md` holds the `## Other repos` table and home has shared coding standards; knowledge starts empty with its starting checklist. Skills still come from today's installs until P1-f.

## Why

Working across several repos from inside one of them means skills copied into every project and drifting apart, and no single place for ideas, settings and status across repos. Home is the one place an agent starts from and reads everything else through pointers ([AI Hero's home repo pattern](https://www.aihero.dev/the-home-repo-pattern), [research](../workspace/research/2026-11-23-home-repo-pattern.md), decision ticket [42 Setting up home](../workspace/archive/maps/toolbox-roadmap/decisions/42-setting-up-home.md)). Until P1-j Home C switch-over, this toolbox repo acts as home.

## How to use it

1. **Set up home and knowledge once** (P1-c Home A): run the prompt in [SETUP.md](../SETUP.md#4-set-up-a-home-repo-optional) from the folder that holds your repos. The agent inventories, shows a plan, and changes nothing until you approve it. You push.
2. **Start every session in home** (from P1-j Home C switch-over): `/start-session <repo>` picks the session project; the skills act on that repo's path.
3. **Measure a session** (any time): `sh skills/marker-reader/marker-reader.sh --header ~/.claude/projects/<repo-slug>/<session>.jsonl`. From P2-b Evidence, `/end-session` does this for you.

## How to configure it

None yet. Home's settings arrive with P1-c Home A (the `## Other repos` table) and P1-e onwards (skills copied from home).

## How to tell it's working

- Each P1 slice has a line in the bundle record, [notes/trials/p1-move-to-home.md](../notes/trials/p1-move-to-home.md), with the check that showed it works.
- P1 is done when the bundle record has a line for every slice from P1-a to P1-k, the switch-over session's LOG line is in another repo, and an idea captured in a project session is in home's `inbox/` on `origin` ([roadmap](../workspace/roadmap.md#p1-move-to-home)).
- P1-h Session note passes if `/start-session` leaves less context than the baseline (median `start_context` 63,355).
