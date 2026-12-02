# 05 Docs: CI patterns, guide, glossary

Status: ready-for-agent
Blocked by: 04
Spec: [P1-i Checks and verified PRs](../spec.md), platform files and guides decisions

## What

The GitHub and Azure platform files gain the docs-only CI patterns from the [PR practices research](../../../research/2026-12-02-pr-practices.md): an always-run workflow with job-level `if:` for required checks, plus `concurrency` with `cancel-in-progress`; `paths-ignore` where no check is required; Azure path filters on build validation. Documentation only; applied to no repo. "Working from home" gains the four PR tracks and `## Verification`; `GLOSSARY.md` gains **PR track** and **settings in force**; `CHANGELOG.md` gets a line per change in this slice.

## Acceptance criteria

- [ ] Both platform files carry the patterns, with the "Pending" pitfall of a skipped required check stated.
- [ ] The guide and glossary match ticket 04's skill text.
- [ ] Every relative link added resolves; nothing private is named.

## Check

Every relative link in the changed files resolves to a file in the repo; the pre-push private-terms check passes.
