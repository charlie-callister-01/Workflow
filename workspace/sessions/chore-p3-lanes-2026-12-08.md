# Session note: chore/p3-lanes-2026-12-08

## Scope and decisions
- P3 lanes from home on 2026-12-08: P3-g, P3-f, P3-j, branch-commit speed, skill trims; decisions in workspace/specs/p3-f-j-decisions.md.
- Merged today: #143 P3-g ratchet, #145 branch-commit speed (8.5-9.7 s -> ~6.5 s), #146 P3-f, #147 P3-j, #148 setup-workflow trim (838->794), #149 distribute reads policy.sh from the extracted toolbox (copy-skills unlock was silently skipped), #150 idea trim (brief to propose.md, 1054->787); home #23, #24 (markers migration), #26 (skills.agent_callable: to-spec, to-tickets).
- Owner: STATUS/HANDOFF toolbox leftovers go to the P4 Refit row; thermo's three vendored bullets restored (budget raised by hand to 2017); local evidence is plain suites only, CI's --mutations run is the mutation evidence.
- Opus trim review: open-pr cannot reach 800 safely (lint-pinned paragraph, step numbers, CI: strings); ~1120 in place or ~955 with ci.md, both need a per-skill lint exception. Owner: leave for now (idea in home inbox).

## Status and next
- All lanes merged; home copy-skills run at cab6129 (unlock: to-spec, to-tickets confirmed).
Next: pick the next P3 row (P3-a, P3-g, P3-i in progress; P3-d not started); open-pr lint exception when the owner takes the inbox idea.

## Files and tree
- Spare worktrees, detached on main: ../Workflow-p3f, -bc-speed, -p3j, -trim, -idea, -unlock, -p3g; ../home-agent-callable (merged). Remove when no longer wanted.

## Checks run
Check: `sh tools/lint-skills` on main warns only for open-pr and thermo-nuclear-code-quality-review; home `.agents/skills/to-spec/SKILL.md` has no disable-model-invocation.

## Open questions
- open-pr: lint exception with ci.md split, or in-place trim (parked).
