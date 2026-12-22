# align-audit checklist

Read by `/align-audit` (see `SKILL.md`). Each line starts with `run:` or `review:`, names its area, and may end with `unless: <key>=<value>` (skipped when `settings.sh get <key>` equals the value). `run:` lines are run by the main session; `review:` lines go to the review subagent. Paths in a command are relative to the project root; `W` is the toolbox clone. A new kind of finding becomes a new line here, and so does a `keep` that turns up in a second project (with its own `unless:`, a toolbox PR).

## Areas

The fixed vocabulary for the `area` column: `state`, `specs`, `tickets`, `settings`, `agents-md`, `names`, `toolbox-paths`, `links`, `layout`, `other` (the free pass).

## Toolbox-only paths

A project doc or template naming one of these instead of its setting (`plan_file`, `phase_file`, `ideas_file`) is a finding:

- `workspace/roadmap.md`
- `notes/trials/`
- `notes/ideas.md`
- `guides/`
- `tools/`

## Lines

- review: area `state`: the same state (plan, ideas, log, status) in two places that disagree, or in a place the toolbox templates don't put it, is a finding. Copies the templates make by design (the PLAN table and a phase file's `Status:`; a phase's Specs list and its tickets' status lines) are findings only when they disagree.
- review: area `specs`: every spec has a `Status:` line.
- review: area `tickets`: every ticket has a `## Check` heading or a `Check:` line; report how many use each form, and only a ticket with neither is a finding.
- run: area `settings`: `sh W/skills/settings/settings.sh . retired` prints nothing; each line is a finding.
- review: area `agents-md`: `AGENTS.md` matches the template in structure only (the template's H1 and section headings, and the settings pointer); prose differences are not findings, and neither is a missing `## Checks` block (the template has none).
- run: area `names`: `sh W/skills/doc-check/doc-check.sh names <term>...` for each retired name (the keys `settings.sh retired` lists and the names the `W/migrations/` files retire) prints nothing. A hit inside a path into an `archive/` folder (a pointer to an archived file) is history, not a finding; so is a hit in a file listed `owned` in `docs/agents/.distribute-manifest` (the toolbox's copy, which names retired keys on purpose).
- review: area `toolbox-paths`: no live doc or template names a toolbox-only path from the list above as a toolbox location (for example `tools/gh-pr.md`); a project folder of the same name (the project's own `tools/`) is not a finding.
- review: area `tickets`: a ticket still `ready-for-agent` (or another open label) after its PR merged, and a finished folder (all tickets done) not moved to `archive/`, are findings. Build tickets in an archived folder need no `Check:` line (not a finding).
- review: area `specs`: a spec deleted from git instead of moved to `archive/` is a finding (`git log --diff-filter=D -- '*spec.md'`).
- review: area `settings`: a machine-specific path (a user folder, a drive letter) in `docs/agents/workflow-settings.md`, or a setting that repeats its built-in default, is a finding.
- review: area `other`: facts or open items living only in a file about to be removed (a refit record, a stale note) are a finding until copied to a kept doc; a run-once third-party skill tracked in the repo is a finding.
- review: area `state`: a live doc outside the plan and phase files with its own "next step" or "current state" line that the plan or phase files contradict is a finding.
- run: area `links`: `sh W/skills/doc-check/doc-check.sh links` prints nothing. A broken link in a generated source file is not a finding to fix by hand (the edit is lost at the next pull); a link the owner kept (`align.keep`) is silent.
- review: area `layout`: the project follows the phase layout (the plan in `plan_file` plus phase files under `phase_file`, as migration 0008 sets up; specs in `workspace/pNN-<slug>/`), unless: layout=own
