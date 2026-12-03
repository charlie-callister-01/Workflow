# Repo map (generated approximation)

Generated 2026-12-01 by an agent scan, not by `/map-repo`; replaced when `/map-repo` exists (roadmap P2). Target layouts for home and projects: decision 0022 (`docs/adr/0022-agent-workspace-replaces-scratch.md`).

Layers follow roadmap decision 43, point 7: 0 `AGENTS.md`; 1 settings, LOG tail, workspace routing, active map, session note; 2 stage skill or stage contract; 3 `docs/agents/*.md`, `GLOSSARY.md`, `docs/adr/` (when listed); 4 working files and code (when named). "Read or written by" comes from grepping `skills/*/SKILL.md`, `.claude/skills/*/SKILL.md` and `docs/agents/*.md` for the path; Pocock skills are those named in `docs/agents/*.md`.

| Folder | What it holds | Layer | Read or written by |
|---|---|---|---|
| root files | `AGENTS.md`, `CLAUDE.md` (points at AGENTS), `GLOSSARY.md`, `CHANGELOG.md`, `README.md`, guide files (`SETUP.md`, `USING.md`, `DEVELOPING.md`, `CUSTOMISING.md`), `.gitattributes`, `.gitignore` | 0 (`AGENTS.md`); 3 (`GLOSSARY.md`); rest toolbox-only | start-session (README, lite); setup-workflow, refit-workflow (AGENTS.md, CHANGELOG.md); pr-explainer, domain-modeling via grill-with-docs (GLOSSARY.md) |
| `.claude/skills/` | Removed in P1-f Home B: sessions use home's skill copies | - | - |
| `.claude/worktrees/` | Empty; agent worktrees land here | not loaded | - |
| `beta/` | Trial copies laid over production; only `README.md` now, nothing on trial | toolbox-only | - (`docs/agents/workflow-settings.md` mentions it) |
| `docs/` | `LOG.md` plus the folders below | 1 (`LOG.md` tail) | end-session (writes `log_file`); setup-workflow |
| `docs/adr/` | ADRs `0001`-`0022` and `README.md` | 3 | end-session (writes ADRs); domain-modeling, grill-with-docs (read, create) |
| `docs/agents/` | `workflow-settings.md`, `issue-tracker.md`, `domain.md`, `platform.md`, `triage-labels.md`, this file | 1 (`workflow-settings.md`); 3 (rest) | every core skill reads `workflow-settings.md`; end-session reads `platform.md`; wayfinder reads `issue-tracker.md`; setup-matt-pocock-skills writes |
| `examples/poreader/` | One example project `README.md` | toolbox-only | - |
| `notes/` | `ideas.md`, `trials.md`, `v1.md`, `README.md`, `workflow-guide.md` | toolbox-only | - (no skill names the path) |
| `notes/research/` | Empty folder left after research moved | toolbox-only | - |
| `notes/trials/` | `_template.md`, `agents-md-main-file.md`, bundle records | toolbox-only | - |
| `platforms/` | `github.md`, `azure.md` | toolbox-only | refit-workflow, setup-workflow |
| `presets/` | `lite.md`, `full.md`, `team.md`, `fast-lane.md` | toolbox-only | refit-workflow, setup-workflow |
| `skills/` | Toolbox skills, one folder each with `SKILL.md`: day-log, end-session, open-pr, pr-explainer, refit-workflow, save-session, setup-workflow, start-session, thermo-nuclear-code-quality-review, vault-note; plus shared script folders with no `SKILL.md` (decision 0024): `distribute`, `marker-reader`, `repo-facts`, `repos-registry`, `session-facts` | toolbox-only (2 once installed) | setup-workflow, refit-workflow (copy into projects) |
| `templates/` | `AGENTS.md`, `CLAUDE.md` and `docs/` seeds for projects | toolbox-only | setup-workflow, refit-workflow |
| `templates/docs/` | `HANDOFF.md`, `LOG.md`, `PLAN.md`, `STATUS.md`; `adr/0000-template.md`; `agents/` (four settings files); `phases/P-NN.md` | toolbox-only | setup-workflow, refit-workflow |
| `tools/` | `Install-Workflow.ps1`, `Install-GlobalSkills.ps1`, `Export-StandaloneHtml.ps1`, `New-AzurePr.ps1`, `gh-pr.md` | toolbox-only | setup-workflow, refit-workflow, pr-explainer; `platform.md`, `workflow-settings.md` |
| `workspace/` | Agent workspace (43, point 1); no `CONTEXT.md` or `roadmap.md` yet | 1 (`CONTEXT.md` when it exists) | - (no skill names `workspace/` yet) |
| `workspace/research/` | 18 dated research notes `YYYY-MM-DD-slug.md` and `README.md` | 4 | - |
| `workspace/archive/` | Closed maps and specs, moved whole | not loaded | - |
| `workspace/archive/maps/toolbox-roadmap/` | This roadmap map: `map.md` and `decisions/01-44` (moves here from `.scratch/` in this PR) | not loaded | - (wayfinder still looks in `.scratch/map-*`; start-session reads maps through `session-facts`, in `workspace/maps/`) |
| `workspace/archive/specs/architecture-deepening/` | `spec.md` and `issues/01-05` | not loaded | - |

## Drift

Against 43's layout (point 5) and naming rules (point 6).

- `presets/`: off the layout; deleted in P4.
- `notes/trials.md`: the trials index (one line per trial or bundle record).
- `notes/trials/_template.md`: a template, not a `<slug>.md` trial record.
- `notes/v1.md`: allowed by point 5; listed because it is a fixed name, not a slug.
- `notes/README.md`, `notes/workflow-guide.md`: not in 5's list for `notes/` (ideas, trials, v1).
- `notes/research/`: empty leftover after research moved to `workspace/research/`; delete.
- `examples/`: not in 5's toolbox-only list.
- `.claude/worktrees/`: empty tool folder; harmless, outside the layout.
- `workspace/CONTEXT.md`, `workspace/roadmap.md`: missing; point 1 expects both (10 writes `roadmap.md` in this PR).
- `seeds/`, `migrations/`: named in point 5, not created yet. `guides/` exists: the systems map, the guide template and the first guide.
- `workspace/archive/specs/architecture-deepening/`: older spec shape (`spec.md`, `issues/`), not `NN-slug` with `01-grill/`, `02-spec/`, `03-tickets/`; archived, so left as is.
- `workspace/research/README.md`, `docs/adr/README.md`, `notes/README.md`: UPPERCASE outside the root and `docs/LOG.md`.
- `templates/docs/HANDOFF.md`, `PLAN.md`, `STATUS.md`, `phases/P-NN.md`: UPPERCASE seeds; project state files, outside 6's rule as written.
- Root guide files (`SETUP.md`, `USING.md`, `DEVELOPING.md`, `CUSTOMISING.md`): allowed by point 2 for now; point 5's `guides/` may take them later.
- Stale paths in skills: `skills/refit-workflow`, `skills/setup-workflow` and `docs/agents/issue-tracker.md` still name `.scratch/`; `skills/setup-workflow` names `notes/decisions/0005-...`, now `docs/adr/0005-...`.

## Audit

| Check | Result |
|---|---|
| Every top-level folder covered | Yes: `.claude`, `beta`, `docs`, `examples`, `notes`, `platforms`, `presets`, `skills`, `templates`, `tools`, `workspace`, plus root files (`.scratch` treated as gone) |
| Skills grepped | 9 in `skills/`, 3 in `.claude/skills/`, 5 files in `docs/agents/`; Pocock skills named there: wayfinder, domain-modeling, grill-with-docs, setup-matt-pocock-skills |
| Drift listed | 15 items: expected ones (`presets/`, `notes/` extras, `examples/`), missing workspace files, naming exceptions, stale skill paths |
| Generated by `/map-repo` | No: agent approximation; layer and reader columns are best effort from path grep |
