# 02 Home commit helper and hook

Status: reuse (2026-12-03): P2-e Home upkeep builds it to this interface, in home's PR from `feature/p2-e-upkeep`. This ticket is done when that PR merges and its tests below pass; P2-b builds nothing here.
Blocked by: P2-e's home PR
Spec: [P2-b Evidence](../spec.md), decision 7
Repo: home

## What

- `scripts/main-commit` with `append`, `replace` and `push`, built from `scripts/idea`'s plumbing (decision 7). Output `pushed`, `queued: <reason>` or `unchanged`; exit 0 or 1.
- `scripts/main-paths`: `inbox/`, `markers/`, `machines/`. The helper refuses other paths.
- `.githooks/pre-commit` reads `scripts/main-paths`.
- `scripts/idea` calls `main-commit append`, and `idea --push` calls `main-commit push`. Its command line and output don't change.
- Home's `AGENTS.md` repo map lines for the new scripts.

## Check

`sh scripts/main-commit-test.sh` (new: append, replace, unchanged, a path outside the list refused, diverged `main`, parallel runs, a worktree with `main` checked out, a failed push queued then pushed), `sh scripts/idea-test.sh` and `sh scripts/pre-commit-test.sh` all pass. Mutation-checked on the compare-and-swap, the path list, and `unchanged`.
