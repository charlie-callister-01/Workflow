# Bundle record: P1 Move to home

The single record for P1's slices, which go live one at a time and in order, with no trial gate ([roadmap](../../workspace/roadmap.md#p1-move-to-home), [decision 0023](../../docs/adr/0023-roadmap-home-first.md)). Each slice gets one line: what changed, the check that showed it works, and any problem. A slice that breaks is reverted.

## Slices

- **P1-a Baseline and marker reader** (2026-12-01). Changed: `skills/marker-reader/marker-reader.sh` turns one transcript into one row of markers (columns in its [README](../../skills/marker-reader/README.md)). Check: on transcript `23c25e86`, the reader's calls, four token sums and turns (66; 164 / 113,280 / 7,660,794 / 51,000; 13) matched an independent PowerShell `ConvertFrom-Json` parse exactly. On this session, `start_calls` = 4 matched the four calls `/start-session` made. Review fixes: a transcript with no calls gives `n/a`, not zeros; `/start-session` counts only as the first prompt. After a grilling: `start_context` added as P1-h Session note's pass marker. Problem: none. `/clear` is not counted as a turn, which doesn't matter for comparisons.

- **P1-b Guide template and home setup** (2026-12-01). Changed: `guides/guide-template.md` (five headings), the first guide `guides/working-from-home.md`, and "Set up a home repo" in `SETUP.md` (prompt based on AI Hero's four steps, loading decision ticket 42's context pack). Check: every relative link in the three files resolves to a file in the repo; the prompt names no repo, person or machine path; the context pack path in the prompt exists. Problem: none; the prompt itself is first run in P1-c Home A.

- **P1-c Home A, home and knowledge** (2026-12-01). Changed: ran the `SETUP.md` prompt; private home and knowledge repos created locally as siblings of the toolbox, each with one first commit on `main` and no remote (the owner pushes). Home: `AGENTS.md` with the `## Other repos` table (name, relative path, clone URL, kind, what it is), `docs/coding-standards.md` (general rules only, a starting point that grows from real failures), `docs/LOG.md`, `docs/agents/workflow-settings.md` (preset `lite`), `workspace/CONTEXT.md`. Knowledge: the same priming plus `## For knowledge` copied as its starting checklist (removed here in P1-k). Check: a fresh headless agent started in home found every repo in the table and read each one's `AGENTS.md` or `CLAUDE.md`. Problems: one legacy work repo has no instruction file, so the agent only confirmed its folder; `notes/upstream.md` is in 42's context pack but doesn't exist yet (P1-e needs it); the `## Other repos` parser is deferred to home's first `/to-spec`, as the slice is routed `in home`.

- **P1-c follow-up: repos registry interface** (2026-12-01). Changed: `skills/repos-registry/README.md`, the interface (table format, `list` and `status` columns, default-branch, version and behind rules, exit codes, test cases) in the toolbox, so P1-g Session project can build the script without a link to home (one-way links, 36 point 2); the roadmap's P1-g row now carries it. Replaces the "no toolbox slice" verdict of candidate 8, Repos registry in home, in the [architecture review](../../workspace/research/2026-12-01-architecture-candidates-vs-decisions.md) (the note stays as dated history). The README is the one home of the interface; the home repo's notes point to it. Check: the README names no repo, person or machine path (only `<owner>` and `my-app` placeholders); a Spec review compared it line by line with the agreed interface and its gaps were fixed (header content checked, one stderr line per problem, mutation check). Problem: none.

- **P1-c follow-up: upstream register** (2026-12-01). Changed: `notes/upstream.md`, the register from decision ticket 05 point 3, which P1-c found missing from 42's context pack. Pocock's skills are pinned to the commit the plugin is installed from (`49dd158`, read from Claude Code's plugin record and confirmed on GitHub as 46 commits past `v1.3.1`), not to a tag, so P1-e's clone gives every agent what Claude Code runs today. The other four sources carry the versions their research notes read. Check: every link in the file resolves; the file names no private person, machine path or private repo (only public authors). Problem: none.

- **P1-d Privacy checks** (2026-12-01). Changed: `.githooks/pre-push` checks each new commit's message and added lines (file paths included) against `../home/private-terms.txt` as plain text ignoring case (`$PRIVATE_TERMS` overrides the path for tests); `.github/workflows/gitleaks.yml` runs gitleaks on PRs, pushes to `main` and manual runs; `core.hooksPath` set in this clone, with the one-off step in `AGENTS.md`, `DEVELOPING.md` and the guide. Check: in a throwaway repo, eight cases behaved as intended: a new branch with hits in a message bullet and an added line was refused with both listed; a clean commit, a clean update on a known remote tip, a branch deletion, a missing file, a comments-only file and a removed line were allowed; an unknown remote tip fell back to the commits no remote has. Home's real list (18 terms) found nothing in this repo's whole history. gitleaks passed on this slice's PR. Problem: none.

## Baseline

Method: run the reader on the 5 most recent **finished** sessions in this repo whose first prompt was `/start-session` (a `/clear` before it is fine). The command below skips the newest transcript (the session running it) and rows with no `/start-session` or no calls. Claude Opus 5.5, CLI 2.1.332, preset `lite`, from 2026-11-26 to 2026-12-01. P1-h Session note is judged with the same reader, on the same columns, against the median.

```
sh skills/marker-reader/marker-reader.sh $(ls -t ~/.claude/projects/<repo-slug>/*.jsonl | tail -n +2) | awk -F'\t' '$14 != "-" && $14 != "n/a"' | head -5
```

| session | date | turns | calls | tokens | peak_context | start_calls | start_tokens | start_context | subagents | sub_tokens |
|---|---|---|---|---|---|---|---|---|---|---|
| 8924f143 | 2026-12-01 | 17 | 136 | 25,766,334 | 274,431 | 6 | 359,041 | 68,401 | 5 | 5,121,745 |
| c95bc951 | 2026-11-27 | 9 | 40 | 4,419,712 | 155,828 | 5 | 296,531 | 63,355 | 0 | 0 |
| c5c7fec0 | 2026-11-27 | 39 | 102 | 14,573,298 | 219,441 | 5 | 295,472 | 63,012 | 1 | 272,296 |
| 23c25e86 | 2026-11-27 | 13 | 66 | 7,825,238 | 168,474 | 5 | 292,512 | 61,311 | 2 | 1,337,320 |
| c8c004ef | 2026-11-26 | 22 | 84 | 12,079,932 | 199,861 | 4 | 246,542 | 67,183 | 2 | 876,205 |
| **median** | | 17 | 84 | 12,079,932 | 199,861 | 5 | 295,472 | **63,355** | 2 | 876,205 |

## How P1-h Session note is judged

Decided in a grilling on 2026-12-01:

- **Pass marker: `start_context`**, the context left when `/start-session` ends (the size of its last call). This is what every later call in the session carries. Pass: median below **63,355** over the sessions judged, on the same model. `start_tokens` (295,472) is recorded beside it but not gated on, because it is mostly cache re-reads.
- **Subagents** started during `/start-session` are not counted; it starts none today. Add a column only if a P1-h design makes it start some.
- **No cost weighting.** The four raw token parts are kept; a price-weighted number goes stale when prices change.
- **No plan usage %.** It is per account and only reachable through a status line script; parked in `notes/ideas.md` for P2-b Evidence.
- **No hooks.** Transcripts (subagents included) are written by Claude Code anyway; markers are read at `/end-session` through `session-facts --end` (P2-b Evidence), within the 30 days before cleanup.
