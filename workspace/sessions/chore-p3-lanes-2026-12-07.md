# Session note: chore/p3-lanes-2026-12-07

## Scope and decisions
- P3 lanes from home. Earlier today: P3-a done, P3-b built, P3-c 01-03 merged (see LOG line).
- P3-c ticket 04 merged (#136) after a two-axis review and owner fix-up decisions: `ship.ci_tries` counts watches, new platform `pr_edit` op, distinct `CI: skipped (ship.ci_watch off)` and `CI: none (<why>)` lines. Its own PR showed `CI: pass after 1 tries, 2m` (P3-c real-run check 1 met).
- Architecture review over platform, ci-watch, sync-main, repo-facts, settings: four candidates, all taken into `workspace/specs/p3-c-platform-depth/spec.md` (agreed, 10 questions).
- P3-d grilled and specced: `workspace/specs/p3-d-shipping-3/spec.md` (agreed, 15 questions); roadmap rows P3-c and P3-d updated.
- PR mechanics (body, explainer, pr-create, CI watch, fixes) now go to a Sonnet subagent; P3-d writes this into `/open-pr` (agent-agnostic, `ship.helper` tier).

## Status and next
- Home skills refreshed from Workflow main (copy-skills after #136).
- This branch is behind main: rebase before its PR; `workspace/specs/p3-c-shipping-2/spec.md` will conflict (keep both: session notes 1-7 and #136's decision 7 lines and Ticket 04 notes).
- Still open from P3-c: check 2 (a docs PR shows `CI: skipped (docs, ci.skip_docs)`; this branch's PR can be it), roadmap rows P3-a, P3-b, P3-c done.
Next: start platform-depth ticket 01 on `fix/p3-c-platform-depth` from main (Sonnet implementer), and in parallel open this session branch's PR (docs, notes track) as P3-c's check 2.

## Files and tree
- Specs: `workspace/specs/p3-c-platform-depth/spec.md`, `workspace/specs/p3-d-shipping-3/spec.md`; `workspace/roadmap.md`.
- Worktrees `Workflow-p3a`, `Workflow-p3b`, `Workflow-p3c` (detached), `Workflow-p3b2` (holds merged `feature/p3-c-wiring`, free for sync).

## Checks run
Check: workspace/specs/p3-c-platform-depth/spec.md

## Open questions
- None open for the owner.
