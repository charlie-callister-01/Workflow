# /pr-explainer on detail PRs

Type: grilling
Style: nail
Status: resolved
Blocked by: -

## Question

`/pr-explainer` was skipped on `detail` PRs #106, #108, #109 and home #18. Keep skipping it for script and test changes, run it always, or make it a setting? Whatever is decided goes into `/open-pr`'s track table.

From the P2 session note's open questions (2026-12-04).

## Answer

Grilled 2026-12-07 (owner's answers).

1. **A setting**, `pr.explainer: ask | always | off`, default `ask`.
2. **`ask`**: on a `detail` PR, `/open-pr` prints one line, `explainer recommended: yes|no, because <why>` (yes when the PR changes behaviour in `code_pattern` paths; no for test-only or docs changes), and runs `/pr-explainer` only when the owner says yes. The owner can ask for one on any track.
3. **Low overhead** is a condition: the recommendation is one line worked out from the changed paths, and the only cost is a yes or no.

Goes into `/open-pr`'s track table. Carried by roadmap row P3-d.
