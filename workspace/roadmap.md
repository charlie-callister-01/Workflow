# Roadmap

v1, 2026-12-01; refreshed 2026-12-03 at the end of P1 and 2026-12-04 at the end of P2. This is how the toolbox gets from v1 (tag `v1.0`, [notes/v1.md](../notes/v1.md)) to v2. It is the destination of the toolbox roadmap map, archived at [archive/maps/toolbox-roadmap/](archive/maps/toolbox-roadmap/map.md). Each decision is held in its ticket and its ADR, and this page only links to them ([decision 0023](../docs/adr/0023-roadmap-home-first.md) for the choices made here). How the systems fit together: [guides/systems-map.md](../guides/systems-map.md). Where things live: [docs/agents/repo-map.md](../docs/agents/repo-map.md) (generated) and [decision 0022](../docs/adr/0022-agent-workspace-replaces-scratch.md).

This is a living document. A **roadmap refresh** (reorder, add, remove, mark done) is a small change made here, and one is due at the end of every phase to re-cut the scope of the phases after it from how fast the slices actually ran. A question that can't be listed yet gets a new map ([decision 0021](../docs/adr/0021-maps-close-into-a-destination.md)).

## Standing principles

The owner's must-haves, used across the workflow. They are guidance, not a checklist every task must tick.

1. **Verify everything.** Every task gets a goal and a way to check it, and the check is run and its output shown (pstack / fstack, [0014](../docs/adr/0014-verified-means-run-and-shown.md)). Say what we're NOT doing; loops need a finish condition and a decision log; keep dismissed findings with their reasons; prototype rather than ask when running something would settle it.
2. **Skills are processes with a hard exit** (Osmani): scope discipline, touch only what was asked; every `AGENTS.md` line traces to a real failure (~60 lines); rules that must hold go in checks, not prose; prune configuration by experiment; doubt-driven review for high-stakes decisions.
3. **Pocock is the base**: grilling with a recommendation per question, maps for foggy work, one vocabulary in `GLOSSARY.md`, spec then tickets then test-first build, fresh-context subagents, `retro` as the ratchet's review.
4. **Context in layers, a file from every stage** (ICM): read down from `AGENTS.md` and stop when you have enough; load only what the stage lists; every stage leaves a plain, reviewable file; one home per fact, one-way links, audit tables before saving.
5. **Complementary reviewers and doubt-driven design**: review from more than one fresh context, each with its own angle; before a plan or decision is accepted, a separate context tries to disprove it.
6. **Build in slices, as modules.** Each system is a module, adopted, switched off or removed on its own, with its dependencies stated ([systems map](../guides/systems-map.md)). Every module comes with **a guide** (what, why, how to use and configure it, how to tell it is working), **settings** in plain files, **a visible trace** (a file, a PR section, a LOG line or a commit) and **an evaluation** (a trial file with a pass condition from P5, [0019](../docs/adr/0019-trials-per-module-weekly-review.md), [0025](../docs/adr/0025-build-first-trial-from-p5-markers-from-a-sweep.md); before that, a line in the phase's bundle record).

## How to read this page

- **Plan levels** ([0020](../docs/adr/0020-one-home-per-fact.md)): Roadmap > Phase (`P1`) > Slice (`P1-a`) > Map or Spec > Planning folder > Ticket. Refer to a slice by name, number inside: "P1-h Session note".
- **A slice is one piece of a module that goes live on its own.** The module carries the guide and settings; from P5 a trial carries the evaluation, and before that the phase's bundle record carries one line per slice ([0025](../docs/adr/0025-build-first-trial-from-p5-markers-from-a-sweep.md)).
- **Route** (by the flow table's signal table, [0016](../docs/adr/0016-flow-table-not-router.md)): `spec` (new feature or small feature flow), `map` (decisions can't be listed yet), `small change`, or `in home` (built in the home repo, which has its own plan).
- **Trials start at P5.** They are sized by kind and counted in sessions (revises 17's one-week default): **quick** (a script, a wording or setting tweak) runs hours to a day, judged over about 3 sessions; **module** (a new skill or script set) about 10 sessions, typically one to two weeks; **whole workflow** (P4's v2 project setup) months, judged over one project's real life cycle. Each trial file sets its own review-by.
- **At most two module or whole-workflow trials live at once**, one per module, never two that share markers or files; quick trials run beside them if they touch other files. Toolbox-facing trials run in this repo first; project-facing ones (seeds, workspace, routing) in one real personal project, "the trial project".
- **Depends on** gives slice order only; module dependencies live in the systems map.
- **Status**: `not started`, `in progress`, `live`, `trial`, `promoted`, `dropped`.
- **Candidate ideas** in a row or list are backlog ideas from `notes/ideas.md` (named by their bold title there), parked where they would most likely land. They are ideas, not decisions: none is in the slice's scope until its spec, grilling or the owner takes it in, and any may still be dropped.

## P1 Move to home

All development moves to the home repo ([0009](../docs/adr/0009-toolbox-home-and-knowledge-repos.md), [42](archive/maps/toolbox-roadmap/decisions/42-setting-up-home.md)). This phase is **the first module**: each slice goes live when built, without a trial gate, because it replaces how every session starts. Slices still go **one at a time, in order** (exception: P1-g goes before P1-f, so sessions keep their skills while this repo's copies are removed); each adds a line to the **bundle record** `notes/trials/p1-move-to-home.md` (what changed, the check that showed it works, any problem), and a slice that breaks is reverted. P1-h carries a pass condition judged against P1-a's baseline with the same marker reader, and P1-i one that needs no markers (a deliberate exception to 0019's gate). Scripts are one POSIX `sh` body each, and a script several skills share lives in its own skill folder ([0024](../docs/adr/0024-one-sh-body-shared-script-folders.md)); the module shapes come from an architecture review ([research](research/2026-12-01-architecture-candidates-vs-decisions.md)). Guide: "Working from home", started in P1-b and grown slice by slice.

| # | Slice | From | Depends on | Route | Status |
|---|---|---|---|---|---|
| P1-a | **Baseline and marker reader**: a kept `sh` script that turns one transcript into one row (tokens, turns); run on the last ~5 sessions (transcripts are kept 30 days) into the bundle record, with the method written down; P2-b reuses it | [20](archive/maps/toolbox-roadmap/decisions/20-what-can-be-measured.md), [research](research/2026-12-01-architecture-candidates-vs-decisions.md) | - | small change | live |
| P1-b | **Guide template and home setup**: guide template (five headings) in `guides/`; "Set up a home repo" in `SETUP.md` with 42's context pack | [10](archive/maps/toolbox-roadmap/decisions/10-artifact-organisation.md), 42 | - | small change | live |
| P1-c | **Home A, home and knowledge**: both created (knowledge empty, primed, with `## For knowledge`); home's spec has one parser for the `## Other repos` table (the repos registry), the version computed, not stored | 42 | P1-b | in home | live |
| P1-d | **Privacy checks**, before private material moves: gitleaks in this repo's CI; the private-terms pre-push check in this repo (reads `../home/private-terms.txt` when present) | 42, [30](archive/maps/toolbox-roadmap/decisions/30-hooks.md) | P1-c | small change | live |
| P1-e | **Install and copy-skills**: agent-neutral install scripts and `copy-skills`; `.agents/skills` plus junction, `AGENTS.md` only, clashes with built-in skill names fixed, skill bodies made agent-neutral; carries `<skill>-beta` copies and the manifest cleanup (17); `--beta <branch>` installs a branch's skill beside production as `<skill>-beta`; refuses a skill failing `lint-skills` once lint exists. Built as the **distribution module**: one plan-then-apply core (dry run first) with a policy per target; `copy-skills` and `Install-GlobalSkills.ps1` are its first callers, `Install-Workflow.ps1` and refit join in P4. Check: a junctioned skill invoked in a real session, and the `sh` body run on every machine | [06](archive/maps/toolbox-roadmap/decisions/06-multi-agent-projects.md), [34](archive/maps/toolbox-roadmap/decisions/34-meta-skill-router.md), [17](archive/maps/toolbox-roadmap/decisions/17-release-tracks.md), [36](archive/maps/toolbox-roadmap/decisions/36-working-from-home.md) | - | [spec](archive/specs/p1-e-install-and-copy-skills/spec.md) | live |
| P1-f | **Home B, skills from home**. In this repo only, the three `.claude/skills/` copies are removed and the "delete the copy and reinstall" rule in `AGENTS.md`, `DEVELOPING.md` and `README.md` is rewritten; `skills/` stays the source. Other projects keep their copies until P4 Refit and migrations | 42 | P1-c, P1-e, P1-g | in home, plus a small change here | live |
| P1-g | **Session project** in `/start-session`, `/open-pr`, `/end-session`, resolved by the **repo-facts module** (`skills/repo-facts/`: one deep module asking git and the platform, with the github and azure **platform adapters** chosen by the `platform:` setting, `pr_command` kept as an override); and the **repos registry** (`skills/repos-registry/`, built to the interface in its README, with its fixture test `test.sh`; P2-e reuses it); the fallback that reads the conversation stays with the model | 36, [0010](../docs/adr/0010-repo-profile-is-a-seed.md) | P1-e | [spec](archive/specs/p1-g-session-project/spec.md) | live |
| P1-h | **Session note**: the note, `session-facts` (the session-state module: the only reader and writer of the note and LOG line, a view over repo facts), `/save-session`, `/end-session` folding the note away, repo facts' PR state, `/open-pr` rebasing on `main` first (moved from P1-i), `merge=union` for the LOG; creates `workspace/sessions/` where it is missing; the note holds the `Check:` line for a small change, or a pointer to the spec or ticket that holds it. Pass: `/start-session` leaves less context (`start_context`) than a new baseline from home sessions | [39](archive/maps/toolbox-roadmap/decisions/39-session-bookends.md) | P1-g | [spec](archive/specs/p1-h-session-note/spec.md) | live |
| P1-i | **Checks and verified PRs**: `## Checks` section, `Check:` lines, `/open-pr`'s `## Verification` section (its `Check:` read from the session note), and the owner's `/open-pr` tune (details in the slice's grilling; its rebase-first step moved to P1-h). Starts the **settings module**: one resolver over `workflow-settings.md`, Checks lines and one defaults file (no defaults in skill prose), which writes the PR's settings-in-force list. Pass: every code PR in the phase carries a `## Verification` section with a check that was run | [31](archive/maps/toolbox-roadmap/decisions/31-verification.md), [15](archive/maps/toolbox-roadmap/decisions/15-after-implementation.md) | P1-h | [spec](archive/specs/p1-i-checks-and-verified-prs/spec.md) | live |
| P1-j | **Home C, switch-over**: one real session started in home runs `/start-session`, `/open-pr`, `/end-session` on another repo; this repo stops acting as home | 42 | P1-f to P1-i | in home | live |
| P1-k | **Home D, ideas** (capture only): `idea` script, `inbox/`, home's pre-commit hook (refuse `main` except `inbox/`), the `/idea` prompt hook; here, an `idea` skill (makes `/idea` a known command; the body is the fallback for agents with no hook) and a `short` column in the repos registry (idea targets, `/start-session <short>`); this repo's Inbox, `## For home` and `## For knowledge` move out | [41](archive/maps/toolbox-roadmap/decisions/41-idea-routing.md), 42 | P1-j | in home, plus a module change here | live |

**Finish:** a thermo-nuclear review over the whole phase diff (its skill: once per phase, not per PR), findings in the refactor backlog; the bundle record has a line for every slice from P1-a to P1-k, the switch-over session's LOG line is in another repo, and an idea captured in a project session is in home's `inbox/` on `origin`.
**Not doing:** seeds, the workspace in projects, trial gates, removing skill copies from other projects.
**Done 2026-12-03:** every finish condition holds, P1-h and P1-i passed ([bundle record](../notes/trials/p1-move-to-home.md)). Eleven slices took three days.

## P2 Module kit and evidence

The pieces every later module needs to be delivered and judged. P2 to P4 modules go live without a trial gate, one line per slice in the phase's bundle record ([0025](../docs/adr/0025-build-first-trial-from-p5-markers-from-a-sweep.md)); proper trials start at P5.

Order (P1 refresh, 2026-12-03): P2-j first, then P2-b, since P2-d and P2-g wait on it. The slices that depend on nothing in P2 (P2-a, P2-c, P2-e, P2-f, P2-i) go in any gap, as long as the two-live-trials limit holds. P1 and P2 have no trial gates, so the P2 refresh re-cuts the later phases from how fast the P1 and P2 slices actually went, using the bundle records.

| # | Slice | From | Depends on | Route | Status |
|---|---|---|---|---|---|
| P2-a | **Guides**: `USING.md` as the front door (all 21 modules, guide links), `CUSTOMISING.md` as the settings list with a drift test against the settings defaults file, `notes/workflow-guide.md` folded in and archived, the Session bookends and Guides guides | 10 | P1-b | small change | live |
| P2-b | **Evidence**: the trial template `notes/trials/_template.md`, `notes/trials.md` as an index, a P2 bundle record, and in home a markers sweep (`scripts/markers`, one row per home session into `markers/<machine>.tsv`, `flow: n/a` until Routing is live) through P1-a's marker reader, on a shared commit helper (`scripts/main-commit`, from P2-e); `session-facts` does not change | [09](archive/maps/toolbox-roadmap/decisions/09-evolution-loop.md), [0025](../docs/adr/0025-build-first-trial-from-p5-markers-from-a-sweep.md) | P1-h, P2-j | [spec](specs/p2-b-evidence/spec.md) | live |
| P2-c | **Toolbox CI and lint**: `tools/lint-skills` (Tier 1) in CI, `ci.skip_docs`; branch protection on `main` | 09, 30 | P1-d | small change | live |
| P2-d | **Hooks**: `templates/.githooks/` refusing `main`, made from home's P1-k hook and P1-d's private-terms check; `core.hooksPath` at setup and refit | 30, 42 | P2-b | [spec](specs/p2-d-hooks/spec.md) | live |
| P2-e | **Home E, upkeep**: sweep, machine inventory, permission starters; the `day-log` and `vault-note` re-point was split out on 2026-12-03 and is not done (a candidate idea under Later) | 42 | P1-c | in home | live |
| P2-f | **Verification tidy**: risk-level drafts removed from `platforms/*.md`; audit tables at the end of the toolbox's file-writing and shipping skills | 31 | P1-i | small change | live |
| P2-g | **Repo map**: `/map-repo` writes `docs/agents/repo-map.md` with a drift report, replacing the generated approximation | [43](archive/maps/toolbox-roadmap/decisions/43-directory-and-design.md) | P2-b | [spec](specs/p2-g-repo-map/spec.md) | live |
| P2-i | **Idea batch**: the rest of 41: `/idea` with no text routes the inbox (one table to approve), the `idea` script's `check` mode, `## Log` and `## Dropped` in each ideas file, `/start-session`'s `Ideas:` line and `--push` call; fog: prompt hooks for other agents | [41](archive/maps/toolbox-roadmap/decisions/41-idea-routing.md) | P1-k | [spec](specs/p2-i-idea-batch/spec.md) | live |
| P2-j | **Refactor highs**: the two High entries from P1's review in [`docs/REFACTOR.md`](../docs/REFACTOR.md): one settings line parser shared by `settings` and `repos-registry`, and the platform adapters in `repo-facts` as one function per operation chosen once; fixture tests unchanged in output | P1 review | P1 | small change | live |
| P2-k | **Session-facts fetch**: `session-facts` fetches and lists PRs when it only needs the branch (the refactor backlog entry, [`docs/REFACTOR.md`](../docs/REFACTOR.md)); fixture tests unchanged in output | P1 review | P2-j | small change | live |

**Finish:** the markers file has a row for every home session since P2-b went live, and the trial template exists.
**Not doing:** changes to what projects carry, apart from the hooks template.
**Done 2026-12-04:** both finish conditions hold (the markers sweep of 2026-12-04 added every finished home session, 32 rows in all; `notes/trials/_template.md` exists), and every slice has a line in the [bundle record](../notes/trials/p2-module-kit-and-evidence.md). Ten slices (P2-h dropped into P5) took two days, run in parallel lanes. Phase review: a bounded thermo-nuclear review over the P2 diff plus an architecture review, findings in [`docs/REFACTOR.md`](../docs/REFACTOR.md).

## P3 Session loop

The day-to-day loop, trialled in this repo first. Sliced at the P2 refresh (2026-12-04).

Pace: P1 ran 11 slices in three days, P2 ten in two, so P3's nine slices are sized for about three days of lanes. Decisions the slices wait on are tickets in the [P3 decisions map](maps/p3-decisions/map.md) ([0026](../docs/adr/0026-decision-backlog-is-a-map.md)). Order: P3-a first (Shipping and Bookends read settings and branch facts through it); P3-g, P3-h and P3-i in any gap; P3-e waits on P3-a (map ticket 05 is resolved).

| # | Slice | From | Depends on | Route | Status |
|---|---|---|---|---|---|
| P3-a | **Refactor highs 2**: one settings module every reader uses (hooks, `repos-registry`, `New-AzurePr.ps1`; a key read at a revision or the working tree, with defaults and Checks; the hooks get an installed copy of its parser) and one branch-policy module (the guarded branch and the `main_paths_file` allow-list, for the hooks, `repo-facts` and `session-facts`; settles the `main_branch` setting's role); a commit helper generalised from home's `main-commit` (compare-and-swap commit and push to a named branch, working tree untouched), and whether `docs/LOG.md` joins the main-paths allow-list ([map 05](maps/p3-decisions/decisions/05-log-lines-every-repo.md#answer)); fixture tests move to the modules' interfaces | architecture review 2026-12-04 (candidates 1, 2), [`docs/REFACTOR.md`](../docs/REFACTOR.md) | P2 | [spec](specs/p3-a-refactor-highs-2/spec.md) | in progress |
| P3-b | **Shipping 1**: `pr-facts` and `sync-main` as views over repo facts. *Candidate ideas, not decided:* "After-merge rebase of sibling PRs" and "open-pr resolves CHANGELOG and REFACTOR conflicts" | 15 | P3-a | spec (Shipping) | not started |
| P3-c | **Shipping 2**: `ci-watch` (off without CI) through the platform adapters, which become complete adapters (github, azure, override: every operation, `pr_state` included); `ship.*` defaults in the settings defaults file | 15, architecture review (candidate 5) | P3-b | spec (Shipping) | not started |
| P3-d | **Shipping 3**: Show for docs, Ask for code; the three-question check (05); Shipping guide. *Candidate idea, not decided:* "repo-facts track misjudged a script branch" (a bug; a `fix/` PR may take it sooner) | 15, 05 | P3-c | spec (Shipping) | not started |
| P3-e | **Bookends 1**: `/end-session` rework with the lesson question; a short LOG line in every other repo the session pushed to or opened a PR in, found from the `<repo> #n` PRs in the LOG words and confirmed by the owner, written through P3-a's commit helper, one result line per repo ([map 05](maps/p3-decisions/decisions/05-log-lines-every-repo.md#answer)); decided 2026-12-04: when the session is unsaved (no note, `missed_save: yes`, or commits newer than the note) `/end-session` runs the `session-facts save` step itself, says "saved first", then folds (from the idea "End-session runs save-session without a branch"; if map ticket 02 makes `/save-session` agent-callable, it calls the skill instead) | 39 | P3-a, map 05 | small change | not started |
| P3-f | **Bookends 2**: STATUS / HANDOFF migration; `docs/LOG.md merge=union`; home `status` script; a "markers due" line in `session-facts` when the last sweep is over 3 weeks old (transcripts are kept 30 days). *Candidate idea, not decided:* "Auto-run machine-inventory when stale" (an "inventory stale" line beside "markers due") | 39, P2-b bundle line | P3-e | small change | not started |
| P3-g | **Token trimming** (ratchet task under Evidence): session skills trimmed and the six descriptions `lint-skills` warns about cut to about two lines; sessions read only the active roadmap rows; measured with P2-b's markers | [20](archive/maps/toolbox-roadmap/decisions/20-what-can-be-measured.md), 34, `notes/ideas.md` | - | small change | not started |
| P3-h | **Lane rules**: one brief template for implementer and reviewer subagents: split a brief with more than about two pieces, Windows shell rules (one foreground run, no sleep-polling, no cosmetic fixes after green), the Write tool for file content instead of heredocs, a time bound for reviewers, implementers keep the roadmap row current; map tickets 01 and 03 may add to it. *Candidate idea, not decided:* implementers never edit shared backlog files (the second half of "After-merge rebase of sibling PRs") | `notes/ideas.md` (five ratchet ideas, 2026-12-03) | - | small change | not started |
| P3-i | **Batch helper**: the idea batch applies an approved table without a hand-written inserter, and an outdated-ideas check flags lines already covered by later work or retired | P2-i bundle line, map 08, 0026 | map 08 | small change | not started |

**Finish:** the last 10 LOG lines in this repo and home come from sessions on the v2 loop.
**Not doing:** project setup changes.

## P4 Setting up projects

What a project carries, trialled in the trial project. Built in this order. Ends with tag `v2.0`.

| Module | Slices | From | Notes |
|---|---|---|---|
| Refit and migrations | 1 | [23](archive/maps/toolbox-roadmap/decisions/23-update-workflow.md), 17 | `Install-Workflow.ps1` and refit's copy step join the distribution module; update path, migration files; the v2 migration for older projects: project skill copies and bare `CLAUDE.md` shims removed (06), `.scratch/` moved, `.gitattributes merge=union` added (39). From the 2026-12-04 architecture review (candidates 3, 4): one plan-then-apply distribution module with a policy per target (home, global, project), `Install-Workflow.ps1` a launcher like `Install-GlobalSkills.ps1`; installs take every script folder a skill calls, so the session skills' fallback prose is deleted. *Candidate idea, not decided:* "Upstream sources as a list" (`distribute` taking several pinned upstreams) |
| Seeds | 2 | [37](archive/maps/toolbox-roadmap/decisions/37-seed-files.md), [07](archive/maps/toolbox-roadmap/decisions/07-repo-profile.md) | `beta/seeds/`, one setup questionnaire, the placeholder scan at the end of setup and refit; Working rules in the `AGENTS.md` template (05); then `presets/` deleted by migration. *Candidate idea, not decided:* "Sandbox of allowed programs" (per-machine or per-project tool list set at setup; home's `machines/` covers part of it) |
| Routing | 3 | 34, [13](archive/maps/toolbox-roadmap/decisions/13-change-flows.md), [14](archive/maps/toolbox-roadmap/decisions/14-after-wayfinder.md) | flow table in `AGENTS.md`, `docs/agents/change-flows.md` with "who starts" per skill, `flow` script in home (a caller of the settings module), model tiers; Scope block at plan (05); the `plan.review: design-review` trial; wayfinder offered by the signal table; closing steps in the tracker doc; Flows and routing guide; model tiering by task (light models for narrow, well-specced work, the main model for planning and reviews; `notes/ideas.md`) |
| Workspace | 1 | 43, 10, [40](archive/maps/toolbox-roadmap/decisions/40-icm-findings.md) | `workspace/` with routing files and planning folders; the tracker doc template pointing Pocock's skills at it |
| CI skip-docs template | 1 | 09 | `paths` filter or "changes" job keyed on `code_pattern`, cancel-in-progress, Linux runners; `ci.skip_docs` at setup and refit |
| Remaining guides | 1 | 10 | a guide for every promoted module; the full toolbox docs refresh (v1 material archived, directory shape reworked; `notes/ideas.md`) |

**Finish:** the trial project was set up the v2 way and has run one full feature through it, and one older project has been refitted to v2 by its migration; tag `v2.0`.
**Not doing:** team seeds, Azure-specific extras beyond the CI template.

## P5 Evolution

Ships as v2.x, no new tag.

| Module | From | Notes |
|---|---|---|
| Full weekly review | 09 | `/weekly-review` (a home script prints the agenda: trials due, markers since the last review; writes `reviews/YYYY-Www.md` with keep / tune / drop verdicts), "weekly review due" line in `session-facts`, `retro` on the worst 1 in 5 transcripts, `retro now`, accepted proposals leaving as ideas. Takes in the dropped P2-h Minimal weekly review. *Candidate ideas, not decided:* "Plan usage % as a marker" and "Better triage for retro findings" |
| Monthly and triggers | 09 | seed drift, migration retirement, removal trials |
| Borrowed-skill trials | [05](archive/maps/toolbox-roadmap/decisions/05-what-to-adopt.md) | doubt-driven review, security, `/interrogate`, one at a time |
| Browser check | 31 | beta trial with playwright-cli for web projects |
| Strict review of written work | `notes/ideas.md` | optional skill for plans, specs, maps, skills and docs |
| Knowledge export | 10 | `research.ask_knowledge`, research pushed to the knowledge repo with a source stamp |
| Unattended runs and sandboxes | [29](archive/maps/toolbox-roadmap/decisions/29-owner-notes-three-workflows.md) | research first: where `/goal` and loops run (cloud, dev container, WSL2) |
| GitHub-issue route into home's inbox | 41 | optional platform route |
| Lane runner | `notes/ideas.md` (P2 refresh) | research first: a lighter main chat for parallel lanes (lanes report to a file or a lane-runner session), grilling in parallel with implementation, and the cause of background agents' "Invalid tool parameters" failures |

## Later

- **Pocock-based toolbox skills** writing into the workspace natively; its own decision, revisiting 05's "Pocock and built-ins win" (43).
- The optional `upstream.md` diff script (30).
- The session launcher (home's ideas file).
- *Candidate ideas, not decided:*
  - **Notes routing**: "Re-point day-log and vault-note" and "Route day-log and vault-note by a new-job test", with the "Weekly roll-up" for `day-log`; waits on the knowledge repo picking its drop folder.
  - "`study` skill" (from the knowledge map; may belong in the knowledge repo's plan instead).
  - "Azure team mode" (parked until a team project needs it; P4 leaves Azure extras out).
