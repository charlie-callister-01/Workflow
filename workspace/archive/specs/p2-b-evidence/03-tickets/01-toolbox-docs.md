# 01 Toolbox docs

Status: open
Blocked by: -
Spec: [P2-b Evidence](../spec.md), decisions 1, 2 and 10 to 12

## What

- New ADR `docs/adr/0025-*.md`, which amends 0019: build first, trial from P5 (decision 1), and markers from a home sweep rather than `session-facts --end` (decision 2). 0019 gets an "Amended by 0025" line. A note goes in decision ticket 09 under point 3.
- `notes/trials/_template.md` (decision 10), absorbing and deleting `notes/trials/agent-trial-template.md`; repoint any links to it.
- `notes/trials.md` as an index; `notes/trials/agents-md-main-file.md` holding the moved row (decision 11).
- The P2 bundle record `notes/trials/p2-module-kit-and-evidence.md`, with the same shape as the P1 record and no lines yet.
- Roadmap edits (decision 12), plus moving the session-facts fetch entry from the P2-b row to a small change after P2-j. The matching scheduling line goes in `docs/REFACTOR.md`.
- `CHANGELOG.md` line; `GLOSSARY.md` entries Trial and Marker, if their wording says trials run now.

## Check

A relative-link check over every `.md` file finds no new broken links, and a read-through against decisions 1, 2 and 10 to 12 finds nothing missing (manual).
