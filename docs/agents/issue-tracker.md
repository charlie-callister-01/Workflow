# Issue tracker: Local Markdown

Specs, maps and tickets live as markdown files in the agent workspace, `workspace/` (decision 0022). Markdown is the source of truth because the skills read it. Any board (Azure Boards, GitHub Projects) is a one-way mirror, if used at all (see `docs/agents/platform.md`). This repo moved to `workspace/` first; projects keep `.scratch/` until the workspace module reaches them (roadmap P4).

## Conventions

- One spec per directory: `workspace/specs/<NN-slug>/`, numbered from `01` in the order specs start.
- The spec is `workspace/specs/<NN-slug>/spec.md`. The roadmap (`workspace/roadmap.md`) names the slice it belongs to.
- Implementation tickets are one file each at `workspace/specs/<NN-slug>/03-tickets/<NN>-<slug>.md`, numbered from `01`, never a single combined file.
- Triage state is a `Status:` line near the top of each spec or ticket holding **exactly one** label from `triage-labels.md` (or `resolved`). Any detail goes on its own `Notes:` line underneath, never inside the Status line.
- Comments and history append to the bottom of the file under `## Comments`.
- Durable outcomes go to `docs/adr/` (decisions) and `docs/LOG.md`; research notes to `workspace/research/YYYY-MM-DD-<slug>.md`.
- When a spec's last work ticket merges, move its folder whole to `workspace/archive/specs/` with `git mv` (move, never delete).

## When a skill says "publish to the issue tracker"

Create a new file under `workspace/specs/<NN-slug>/` (create the directory if needed).

## When a skill says "fetch the relevant ticket"

Read the file at the referenced path. The user will normally pass the path or the ticket number. Archived work is under `workspace/archive/`.

## Wayfinding operations

Used by `/wayfinder` for foggy efforts. Its tickets are **decision tickets** (questions to decide), never **work tickets** (slices of a spec to build): they live apart. The map is `workspace/maps/<effort>/map.md`; each decision ticket is `workspace/maps/<effort>/decisions/NN-<slug>.md` with a `Type:` line (`research`/`prototype`/`grilling`/`task`), for grilling a `Style:` line (`rounds`/`nail`/`interview`/`doubt`, default `rounds`), a `Status:` line (`open`/`claimed`/`resolved`) and a `Blocked by: NN, NN` line. Frontier = open, unblocked, unclaimed files; if the map's Notes have an Order line, pick by it, otherwise first number wins. Claim by setting `Status: claimed` before work; resolve by appending an `## Answer` section, setting `Status: resolved`, and adding a pointer to the map's Decisions-so-far. Research runs inside the session and goes to `workspace/research/`; no `research/` branches.

Closing (decision 0021): a map closes when its frontier and fog are both empty. Its last decision ticket writes the destination; the map gets `Status: closed` and a closing line in Decisions so far; the closing PR moves the whole folder with `git mv` to `workspace/archive/maps/<effort>/`.
