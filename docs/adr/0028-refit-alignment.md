# Refit alignment: one audit skill, kept choices as settings, no refit track, one flow

Status: **accepted** (2026-12-21), P4-c grill. Builds on [0012](0012-refit-updates-with-migrations.md) and [0027](0027-refit-mechanics-in-sh-no-start-session-line.md). Spec: [P4-c](../../workspace/specs/p4-c-refit-alignment/spec.md), decisions 3, 5, 10 and 11.

Context: the first real refit worked, but the owner had to steer it past the skill. Nothing checked that the project matched the toolbox, so an audit found about 25 issues after every skill check passed. Kept choices were written down nowhere, and the pull request landed on the detail track because of file moves and toolbox-owned copies. See the [findings](../../workspace/research/2026-12-21-fitness-app-refit-findings.md).

**Four decisions:**

- **Audit (3).** `/align-audit` is a global skill with one mode: it lists the open differences against one record, `refit.md` (rows with no decision, plus rows decided "align" that still differ). Its review subagent keeps the default model. Fixes are made in the main session. Ticket: [05](../../workspace/specs/p4-c-refit-alignment/03-tickets/05-align-audit.md).
- **Kept choices (5).** A choice that must outlast the refit is a setting in `workflow-settings.md`. `refit.sh` does not change: a migration is pending only when its Check fails, so a migration the owner may decline reads its setting in its Check.
- **No refit track (10).** Files in the `distribute` manifest (read from the merge base) and same-side pure renames leave the code count for every pull request, so a refit lands on a light track by itself. The `notes_paths` default becomes `workspace/`. Ticket: [04](../../workspace/specs/p4-c-refit-alignment/03-tickets/04-code-count-manifest-and-renames.md).
- **One flow (11).** `refit-workflow` is one flow with one switch, `--base <workflow_version>`, on branch `chore/workflow-refit`; the merge path is folded in. Ticket: [07](../../workspace/specs/p4-c-refit-alignment/03-tickets/07-refit-workflow-one-flow.md).

**Easier:** a refit ends with a check that the project matches the toolbox. Declined migrations stay declined and later runs do not re-ask. Refit and archive PRs need no special handling. There is one refit path to learn and document.

**Costs:** the manifest and rename rule changes the code count for all PRs, not only refits. A kept choice needs a setting, and a migration author must write the Check to read it. The audit subagent costs more tokens on the default model.

**Rejected:** a refit track or a branch-name rule (a special case that every PR would carry); a two-mode audit (one mode covers both first and later runs); separate `decisions.md` and `analysis.md` files (the single record holds both).

Reverse it if: the audit keeps missing differences a human finds, or a legitimate code change is hidden by the manifest rule.
