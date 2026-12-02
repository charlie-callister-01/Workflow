# Session note: feature/p1-i-checks

## Scope and decisions
- P1-i Checks and verified PRs: this branch holds the docs (research, spec, tickets, ideas); code went in #78 (tickets 01-03) and #79 (ticket 04). Spec: `workspace/specs/p1-i-checks-and-verified-prs/spec.md`.
- Four PR tracks (fast, notes, code-fast, detail) picked by `repo-facts track`; review once per PR by track; thermo-nuclear once at P1 finish.
- Ticket 04's own PR (#79) is the live proof, not the 01-03 PR: `open-pr-beta` finds production's `repo-facts`, so it could only run after #78 merged.
- Thermo-nuclear stays vendored for now; Cursor's MIT notice to add in a `fix/` PR; upstream-as-list idea in `notes/ideas.md`.

## Status and next
- Done: tickets 01-04 built; #78 merged (squashed), `copy-skills` run; #79 open (merge commit). `open-pr-beta` still installed in home.
Next: ticket 05 (CI patterns in platform files, guide, glossary, CHANGELOG) on this branch; after #79 merges, `sh scripts/copy-skills` in home and ticket 06 (bundle record line, roadmap `live`), then one notes PR for this branch.

## Files and tree
- Worktrees in the session scratchpad: `wt-checks` (this branch), `wt-openpr` (#79's branch); remove both once merged. The main clone is on `main`.

## Checks run
Check: workspace/specs/p1-i-checks-and-verified-prs/03-tickets/05-docs-ci-guide-glossary.md

## Open questions
- Code PRs are merge commits per the platform file; #78 was squashed. Intended?
