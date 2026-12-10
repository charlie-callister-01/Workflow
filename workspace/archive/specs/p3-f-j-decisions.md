# P3-f and P3-j decisions (grill 2026-12-07)

Both slices are small changes (no spec folder). These are the owner's answers, kept here until each slice's PR applies them; the PRs move them into the roadmap rows and CHANGELOG, then delete this file.

## P3-f Bookends 2

1. **STATUS / HANDOFF:** retired in the toolbox only. The template `workflow-settings.md` and the presets drop `status_file` and `handoff_file`; `/end-session` step 4 goes. Projects keep their files until P4 Refit, whose roadmap row gains the migration from decision 39 point 10 (copy STATUS's "Next action" into a session note on the refit branch, delete STATUS and HANDOFF, drop the two settings). No executable migration in P3.
2. **`merge=union`:** already done (`templates/.gitattributes` and this repo carry `docs/LOG.md` and `CHANGELOG.md`). No build; the bundle record says so. Projects get it through P4 Refit.
3. **Home `status` script (in home):** `sh scripts/status [--fetch]` prints one table and writes a gitignored `STATUS.md`: repo, last LOG line, open PRs, next step (session note, else the LOG's `Next:`), ideas, live sessions. Local state by default; `--fetch` fetches first; a missing clone is a `-` row.
4. **Markers due (in home, not `session-facts`):** `scripts/markers --due` prints `markers: due (last sweep N days ago)` past 21 days.
5. **Inventory stale (candidate idea taken in):** `scripts/machine-inventory --due` prints `inventory: stale (N days)` past 30 days.
6. **Two PRs.** Home: the three scripts with tests. Toolbox: templates and presets, `/end-session` step 4 removed, `/start-session` with no argument shows `scripts/status`, and its step 3 prints the two `--due` lines (each only when the starting folder has the script). The toolbox PR waits for P3-e and the platform-depth pass to merge.
7. **Check.** Home: `status-test.sh`, `markers-test.sh`, `machine-inventory-test.sh` pass; a real `scripts/status` run shows every registry repo. Toolbox: `sh tools/lint-skills` passes; `/start-session` with no argument shows the table; a `markers` line appears when a fixture makes markers due.

## P3-j Agent-callable skills

Widens map 02's answer (archived): every toolbox skill except `idea`, `setup-workflow` and `refit-workflow` becomes agent-callable.

1. **Flag dropped in source** from `save-session`, `start-session`, `map-repo`, `end-session`, `day-log`, `vault-note`, `thermo-nuclear-code-quality-review`. `idea`, `setup-workflow` and `refit-workflow` stay user-only.
2. **Owner's ask:** `end-session`, `thermo-nuclear-code-quality-review`, `day-log` and `vault-note` get one body line in source: "Run this only when the owner asked for this step in this conversation." `end-session`'s "delete only after a yes" stays.
3. **Setting:** `skills.agent_callable: to-spec, to-tickets` in home's `workflow-settings.md` `## Checks` block (`stage.knob` form); toolbox default empty in `defaults.md`; `distribute --target home` reads it through `policy.sh get`. `global` ignores it; the P4 `project` target picks it up later.
4. **What `distribute` does:** in the installed copy only, removes `disable-model-invocation: true` and adds the owner's-ask line at the top of the body; the copy plan shows `unlock: <skill>`; a listed name not installed is a warning, not a failure. Toolbox and Pocock skills can be listed.
5. **Hand-back wording:** one sweep of toolbox `SKILL.md` files; where a skill sends the agent to a skill that stays user-only, it says "ask the owner to type `/x`" (e.g. `setup-workflow`'s `/refit-workflow` offer). No lint rule.
6. **P3-e follow-up:** `end-session`'s inline save (reading `save-session`'s `SKILL.md`) becomes a plain `/save-session` call.
7. **Order:** its own PR, after the platform-depth pass (settings types) and after P3-f's toolbox PR. No ADR (easy to reverse); the P3-j roadmap row and CHANGELOG record the widening.
