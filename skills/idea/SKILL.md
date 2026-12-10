---
name: idea
description: "[wf] Capture an idea into the home repo's inbox without using the session's context, or with no text route the whole inbox in one approved batch. Optional argument: the idea text."
disable-model-invocation: true
tier: core
needs: the home repo's scripts/idea
---

- With text: run `sh scripts/idea '<text>'` (from the start folder, the home repo), passing the text as one single-quoted argument with any `'` written as `'\''`. Reply with only the script's output line.
- With no text: the batch, below.
- If the script is missing, say the home repo has no idea script and stop.

## Batch (no text)

1. **Propose.** Start one fresh-context subagent on the `light` tier (Haiku in Claude Code). Give it [propose.md](propose.md) (beside this skill) and nothing else; it returns only the table `# · idea (short) · repo · place · action`. ⚠ marks a row that creates a decision ticket or changes an open ticket's question; `keep` (ageing) and `flag` (a decision ticket a later decision answers) rows are shown, never applied or written to the TSV.
2. **Answer.** Show the table. The owner answers `yes` (all rows) or edits by number: `3 drop: <reason>`, `5 hold`, `7 -> backlog`. A ⚠ row applies only on `N yes`. Mark an edited row `changed`; a held row stays in the inbox.
3. **Apply.** Write every approved, not-held row to a TSV (outside the repos) and run `sh <toolbox>/skills/idea/place.sh <table.tsv>`. Eight columns, none empty (`-` for none): `idea` (the idea's *text* verbatim, not the whole inbox line; for a `from` = `file` row, the existing line's text), `repo` (folder), `place` (`backlog`, `ticket-note`, `fog`, `drop`, `merge`), `target` (topic heading, ticket file, map file or the line to merge into), `origin` (`YYYY-MM-DD · <project>`, several `;`-joined for a merge), `reason`, `changed` (`changed` or `-`), `from` (`inbox` for an inbox line; `file` for a line already in the ideas file, only with `drop` or `merge`: the script moves or folds that line instead of adding one). The script writes the lines and creates a missing ideas file or `## Log` / `## Dropped` section; formats: [README.md](README.md). Non-zero exit means nothing was written: fix the table and rerun. A row for a **new decision ticket** is refused (exit 3): write that ticket file yourself, with its origin, and no TSV row.
4. **Log** is written by `place.sh` for every row, merges and drops included: `YYYY-MM-DD · <idea> · inbox -> <path>[#<heading>] · <why>[ · changed]` (`<path> -> <path>[#<heading>]` for a `from` = `file` row). Hand-write a `## Log` line only for a decision ticket you wrote.
5. **Commit** one commit per repo: the session project's on the session branch; any other repo on a pushed `chore/ideas-YYYY-MM-DD` branch with a `fast`-track PR (`/open-pr`). Never `main`.
6. **Check, then clear.** `sh scripts/idea --check <each ideas file changed>` must exit 0 (fix and recommit on a failure). Only then write the routed inbox lines (`from` = `inbox` rows, dropped and merged included, not held or file-sourced ones) to a file in the `--list` format and run `sh scripts/idea --clear <file>`.
7. **Tier trial.** Report how many rows the owner changed. Over about a third across the first three batches: the batch moves up to Sonnet (a line in the P2 bundle record).

## Verification

Run before reporting done; fix a failure.

| Check | Pass condition |
|---|---|
| Subagent | one `light`-tier subagent got only propose.md, returned only the table |
| Answer | no ⚠ row applied without `N yes`; held rows not cleared |
| Outdated | the subagent loaded each ideas file's open `[ ]` lines and the open decision tickets; outdated lines came as `drop` or `merge` rows marked "outdated"; no decision ticket closed |
| Apply | `place.sh` exited 0 (a refused decision-ticket row written by hand) |
| Log | every placed, merged and dropped line has a `## Log` line and an origin |
| Commits | one per repo; none on `main`; other repos: pushed `chore/ideas-` branch and `fast` PR |
| Check | `idea --check` exited 0 on every changed ideas file before `idea --clear` |
| Clear | `idea --clear` ran once, after the commits; the inbox holds only held lines |
