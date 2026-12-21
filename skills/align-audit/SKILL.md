---
name: align-audit
description: "[wf] Audit where this project differs from the Workflow toolbox: runs the checklist, keeps workspace/refit/refit.md, prints open differences, then grills. Use around a refit or between refits. Option: --no-fix."
disable-model-invocation: true
tier: global
needs: doc-check and settings, run from the toolbox clone named in workflow-repo.txt (installed with tools/Install-GlobalSkills.ps1)
---

The toolbox path (W) is in `workflow-repo.txt` next to this SKILL.md. Run `git -C W fetch origin` first. The toolbox side is `origin/main`, never W's working tree; the header's "to" version is that commit. Scripts: `W/skills/doc-check/doc-check.sh`, `W/skills/settings/settings.sh`. The rules (lines, areas, toolbox-only paths) are in `checklist.md` next to this file.

## Record

`workspace/refit/refit.md`: a header (`from` and `to` `workflow_version`, date, "align fully?") and one table:

`# | area | difference | project (path) | toolbox (path) | recommend | decision | setting | commit`

- Same area and paths is the same row, so reruns never duplicate. Numbers are append-only: never renumber or delete.
- `recommend` is `align`, `keep` or `merge` (take the toolbox's, carry over the project's addition), with a short reason in `difference`. `decision` is empty, `align`, `keep` or `merge`. An empty path cell is `-`.
- `keep`: `commit` is `-`, `setting` is `<key>: <value>` or `-`. `align` and `merge`: `commit` is the short hash of the change; a decided row with no commit is open.
- Open means no decision, or decided `align` or `merge` and still differing. `keep` rows are silenced, as are rows matching an `align.keep` entry (`<area>:<project path>`).
- Write the live file only (fresh when none exists); archiving is not this skill's job.

## Audit

1. Read the checklist. Skip a line whose `unless: <key>=<value>` matches `settings.sh get`.
2. Run the `run:` lines yourself.
3. Give a review subagent (default model, read-only) the `review:` lines and a free pass, area `other`. It returns rows with `recommend`; you apply the row-matching rule and write the file.
4. Print the open differences. None open: print `align-audit: no open differences (<n> kept)`, still write the record, stop. Never commit the audit.

## Hand-over

A short explainer, then a grill in rounds through `grilling`.

1. First question: "align fully?" Yes: every undecided row recommended `align` becomes `align` unasked, and the grill covers `keep` and `merge` rows plus any the owner picks. No: grill every row.
2. On each `keep`, ask "should this last?" Yes means a `setting`; without one the row returns at the next audit, on purpose.
3. Agreed fixes go in one commit, `chore(workflow): alignment fixes`, then fill each row's `commit`. Never on `main`: there, offer `chore/workflow-align` first.

`--no-fix` stops after the grill: decisions recorded, no fixes, no commit.

## Verification

- Toolbox read from `origin/main` after a fetch.
- A rerun adds no duplicate row and keeps numbers.
- `keep` and `align.keep` rows are not listed.
- No commit unless fixes were agreed; never on `main`.
