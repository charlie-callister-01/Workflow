# Ideas

Backlog of future plans and things to try. Move to `CHANGELOG.md` (and `decisions/` if needed) once adopted; drops go to `## Dropped` with a reason (older ideas stay struck through).

## Inbox
Moved to the home repo's `inbox/` (P1-k, 2026-12-02): new ideas are captured there with `/idea`, and the idea batch (P2-i) files toolbox ideas back into this file.

## Direction
- [ ] **Find the best workflow for me**: research other ways of working and other people's workflows (findings in `research/`), try them as presets, keep what works. Everything here is a base to improve on.
- [x] **Toolbox roadmap**: done as `workspace/roadmap.md` (2026-12-01; map archived in `workspace/archive/maps/toolbox-roadmap/`). First research: [Addy Osmani agent-skills](../workspace/research/2026-11-22-addy-osmani-agent-skills.md), [Cursor pstack and team kit](../workspace/research/2026-11-22-cursor-pstack-and-team-kit.md), [ICM](../workspace/research/2026-11-22-interpretable-context-methodology.md), [survey of skill sets](../workspace/research/2026-11-22-survey-of-skill-sets-and-workflows.md), [The Pragmatic Programmer](../workspace/research/2026-11-22-the-pragmatic-programmer.md), [Domain-Driven Design](../workspace/research/2026-11-22-domain-driven-design.md), [Model choice per agent](../workspace/research/2026-11-22-model-choice-per-agent.md), [What can be measured](../workspace/research/2026-11-22-what-can-be-measured.md), [Agent harness engineering](../workspace/research/2026-11-23-agent-harness-engineering.md), [Addy Osmani agent-skills post](../workspace/research/2026-11-23-addy-osmani-agent-skills-post.md), [Home repo pattern](../workspace/research/2026-11-23-home-repo-pattern.md), [Flavio Copes on pstack](../workspace/research/2026-11-23-flavio-copes-on-pstack.md), [Owner notes on the three workflows](../workspace/research/2026-11-23-owner-notes-on-the-three-workflows.md), [Loops, sandboxes and session hooks](../workspace/research/2026-11-23-loops-sandboxes-and-session-hooks.md), [Verification and enforceable architecture](../workspace/research/2026-11-23-verification-and-enforceable-architecture.md).
- [x] **A GLOSSARY.md for this repo's own terms**: done as `GLOSSARY.md` (2026-11-22).
- [ ] ~~**Measure it**: tokens per session, PRs per week, time from spec to merge, to compare presets fairly.~~ Absorbed 2026-11-27 into roadmap ticket 09 (21, measuring the workflow, merged into it; markers from 20).

## Platforms
- [ ] **Azure team mode**: an `azure` option that integrates heavily with Boards for team work: script the Boards mirror (`az boards`), link PRs to work items, required reviewers by path or risk, environment approvals. Parked 2026-11-27 until a team project needs it: shared repos are now the `audience: shared` seed (07, 37), and required reviewers are a platform branch policy in the setup guide (37).
- [ ] ~~**GitHub personal mode**: a `github` option purely for personal projects: a `New-GhPr` wrapper like `New-AzurePr.ps1`, auto-merge docs-only PRs after CI.~~ Absorbed 2026-11-27 into roadmap ticket 15: docs-only PRs are Show with a short body (no auto-merge; Ship rejected), and the `pr-facts`, `ci-watch` and `sync-main` scripts replace the wrapper.
- [ ] ~~**Risk levels**: process that varies by the type and risk of a change (how much review, explainer, wait, approvals). Draft tables are in `platforms/*.md`.~~ Absorbed 2026-11-27 into roadmap ticket 31: the `high_risk` Checks setting; removing the drafts from `platforms/*.md` is a roadmap item.

## Presets and setup
- [ ] ~~**Team preset**: fill in `presets/team.md` when a second person joins a project.~~ Dropped 2026-11-27: 37 has no team seed and `presets/` retires; a shared repo gets the shared-only block and a branch policy.
- [ ] **Shared-ticketing setups**: future setup variants that lean on shared ticketing (GitHub Issues, Azure Boards as the tracker) instead of local markdown. Ties to 41's optional platform routes (GitHub issues, DevOps work items).
- [ ] ~~**My own Matt Pocock setup**: a skill that runs `setup-matt-pocock-skills` with my selections pre-chosen (issue tracker, labels, domain layout), offering e.g. GitHub Issues via his GitHub template. For now `setup-workflow` replaces it.~~ Dropped 2026-11-27: setup's one questionnaire with defaults (37) covers it.
- [x] **Install script**: done as `tools/Install-Workflow.ps1` + `/setup-workflow` (2026-11-22).
- [ ] **Test `refit-workflow` on a real existing repo**: PoReader first, in its own session.
- [ ] ~~**Update flow**: use `workflow_version` so `refit-workflow` can pull toolbox changes into primed repos.~~ Absorbed 2026-11-27 into roadmap ticket 23 (refit's update path and migrations).
- [ ] ~~**Package as a plugin**: so skills update in one place instead of being copied.~~ Dropped 2026-11-24: decision 0009 (no plugin; home copies skills in, agent-agnostic).

## For home
Moved to the home repo's ideas file (P1-k, 2026-12-02).

## For knowledge
Already in the knowledge repo's ideas file, its starting checklist (P1-k, 2026-12-02).

## Skills
- [ ] ~~**Tune `/open-pr`** (idea 2026-11-27 · Workflow): the owner likes it but wants to adjust it; waiting on their details. Lands with the shipping modules (roadmap 15).~~ Absorbed 2026-12-02 into P1-i: four PR tracks (fast, notes, code-fast, detail) and the rule on when to open a PR ([spec](../workspace/archive/specs/p1-i-checks-and-verified-prs/spec.md)).
- [ ] **Upstream sources as a list** (idea 2026-12-02 · Workflow): `distribute` takes one upstream clone today (Pocock's, `--pocock`, pinned in `notes/upstream.md`). Make it a list of upstream sources, each with its pin and rename rules, and take thermo-nuclear from `cursor/plugins` (`cursor-team-kit/`, MIT) as the second instead of vendoring it. Decide then where the local edits go (runs once per phase, `refactor_backlog`, the file-size limit): a short wrapper skill or settings. Not P1; P2 or Shipping. Meanwhile the vendored copy gets Cursor's MIT notice (a `fix/` PR after P1-i's code PR).
- [ ] ~~**Skill chaining**: how Matt Pocock's skills link together. The model can call any skill through the Skill tool unless it has `disable-model-invocation: true`; his user-only "entry" skills (wayfinder, grill-with-docs, to-spec, to-tickets, implement) compose model-callable "building blocks" (grilling, domain-modeling, research, prototype, tdd, code-review, pr). Ideas: let `/refit-workflow` run grilling + domain-modeling itself instead of handing over a line; decide which of my skills should be entry points vs building blocks.~~ Absorbed 2026-11-27 into roadmap ticket 34: the flow table tracks owner-only and chainable skills.
- [ ] ~~**Customise wayfinder starts**: per-project destinations and ticket types for the project-start map (decision 0005); keep or drop after the first try.~~ Absorbed 2026-11-27 into roadmap ticket 14: each map names its own destination and is chosen by 34's signal table in any repo (decision 0021 supersedes 0005).
- [ ] ~~**`-Force` re-sync** for `Install-Workflow.ps1`: refresh copied skills from the toolbox (needed where a repo carries copies, e.g. the Workflow repo itself). Absorbed 2026-11-24: skills come from home's copy script (35); project files update through refit's update path and migrations (roadmap 23).~~
- [ ] **Weekly roll-up** for `day-log` (`Logs/YYYY-Wnn.md`).
- [ ] **A strict review of written work** (idea 2026-11-25 · Workflow; build after roadmap 31 and 34): a new optional skill with thermo-nuclear's ambition, not focused on programming, for plans, specs, maps, decision tickets, `AGENTS.md`, skills, templates, docs and research: one source per rule, no duplication or contradiction, no bloat, every task has a check, one-way links, vague prose called out, restructuring moves. A light mode is the docs-only consistency pass (issue #16, 15). Complements the architecture review on plans (34): two fresh contexts, two angles. `thermo-nuclear-code-quality-review` stays as it is.

## Log
One line per idea the batch moves: `YYYY-MM-DD · <idea> · inbox -> <file>[#heading] · <why>[ · changed]`. Undo is reverting the batch commit.

## Dropped
Dropped ideas, never deleted: `- <idea> (idea YYYY-MM-DD · <project>) · <reason>`.
