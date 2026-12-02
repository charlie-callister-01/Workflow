# 06 Check and close

Status: ready-for-agent
Blocked by: 04, 05
Spec: [P1-i Checks and verified PRs](../spec.md), Testing Decisions

## What

`sh scripts/copy-skills` run in home after the code PR merges. The ticket 04 PR, the first opened with the new `/open-pr` (after the tickets 01 to 03 PR merges and `copy-skills` runs), and carries a real `## Verification` with a check that was run. The bundle record (`notes/trials/p1-move-to-home.md`) gets the P1-i line (what changed, the check, any problem); the roadmap's P1-i row becomes `live`; `workspace/CONTEXT.md` is updated. The pass condition (every code PR in P1 from here carries `## Verification` with a check that was run) is judged as P1-j and P1-k land.

## Acceptance criteria

- [ ] The PR link with its `## Verification` is in the bundle record line.
- [ ] Roadmap and CONTEXT updated; the spec's Notes line records `live`.

## Check

The ticket 04 PR's body has a `## Verification` section whose output came from a command `/open-pr` ran.
