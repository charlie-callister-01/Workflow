# 02 repo-facts PR state

Status: ready-for-agent
Blocked by: -
Spec: [P1-h Session note](../spec.md), decision 7

## What

`pr_state: open #<n> | merged #<n> | none` (or `? (<why>)`) for the current branch in `skills/repo-facts/repo-facts.sh`'s summary, from both adapters; README row.

## Check

`sh skills/repo-facts/test.sh` passes, with fake `gh` and `az` cases: open, merged, none, platform unavailable.
