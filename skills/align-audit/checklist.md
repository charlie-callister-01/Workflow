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

- review: area `state`: each piece of state lives in one place (plan, ideas, log, status); the same state written in two or three places is a finding.
- review: area `specs`: every spec has a `Status:` line.
- review: area `tickets`: every ticket has a `## Check`.
- run: area `settings`: `sh W/skills/settings/settings.sh . retired` prints nothing; each line is a finding.
- review: area `agents-md`: `AGENTS.md` matches the template in structure only (the template's section headings, the `## Checks` block and the settings pointer); prose differences are not findings.
- run: area `names`: `sh W/skills/doc-check/doc-check.sh names <term>...` for each retired name (the keys `settings.sh retired` lists and the names the `W/migrations/` files retire) prints nothing.
- review: area `toolbox-paths`: no live doc or template names a toolbox-only path from the list above.
- run: area `links`: `sh W/skills/doc-check/doc-check.sh links` prints nothing.
- review: area `layout`: the project follows the phase layout (the plan in `plan_file` plus phase files under `phase_file`, as migration 0008 sets up; specs in `workspace/pNN-<slug>/`), unless: layout=own
