# Session note: chore/p3-lanes-2026-12-08

## Scope and decisions
- P3 lanes from home on 2026-12-08, beside the P3-c platform-depth session (now merged as #142).
- Merged today: #139 P3-e/P3-h (9 review fixes), #140 P3-f/P3-j decisions, #141 marker-reader `wall_min`/`active_min`; home #22 (ticket 06, main-commit 4.2 -> 3.0 s) and home #23 (P3-f status, no network by default).
- P3-g grilled: start_context first, tokens second, time columns; `lint-skills` word-budget ratchet (`tools/skill-budgets.txt`, min(800, recorded), only drops, warnings only, CI never rewrites); end-session trimmed to 793; lesson question asks which step wasn't needed; trim pass at every phase close. Baseline: median start_context 55.5k -> 51.4k. Global listing/MCP tools out of scope.

## Status and next
- In flight: P3-g PR from feature/p3-g-budget-ratchet (worktree ../Workflow-p3g); fix/branch-commit-speed (../Workflow-bc-speed, policy.sh sourced once, --mutations run pending, then PR).
- Waiting for owner: start home `markers` migration lane (old tsv header -> wall_min, active_min) and P3-f toolbox lane with P3-j stacked on it.
- Do not run home `scripts/copy-skills` until the markers migration lands.
Next: home markers migration, then P3-f toolbox PR with P3-j on top; then trim open-pr, idea, setup-workflow, thermo review under 800.

## Files and tree
- Home leftovers: ../.pr-body-p3a06.md (owner to delete), home-p3f/.pr-body.md; home main clone has uncommitted scripts/idea and idea-test.sh edits on chore/ideas-2026-12-07-2 that will conflict with main.

## Checks run
Check: workspace/specs/p3-f-j-decisions.md (P3-f decision 7, P3-j) and `sh tools/lint-skills` budget warnings only for idea, open-pr, setup-workflow, thermo-nuclear-code-quality-review

## Open questions
- Full idea-test.sh rerun after home #22/#23 still pending (agent running).
