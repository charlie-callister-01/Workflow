# marker-reader

A shared script folder, not a skill: it has no `SKILL.md`, and other skills call it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It turns one Claude Code session transcript into one row of markers. P1-a Baseline uses it for the baseline, P2-b Evidence calls it from `session-facts --end`, and P1-h Session note's check is judged with it.

```sh
sh skills/marker-reader/marker-reader.sh --header ~/.claude/projects/<repo-slug>/<session>.jsonl [...]
```

Fixture test: `sh skills/marker-reader/test.sh`.

It needs only POSIX `sh` and `awk`, both of which come with Git for Windows. It reads files and never writes them. Claude Code keeps transcripts for 30 days (`cleanupPeriodDays`), so read them before they are deleted.

## Columns (tab-separated)

| Column | Meaning |
|---|---|
| `session` | transcript file name without `.jsonl` |
| `date` | date of the first line (UTC) |
| `cli` | Claude Code version |
| `model` | first model the main thread used |
| `turns` | prompts the owner typed, including slash commands (distinct `promptId` on user lines with `origin.kind = human`) |
| `calls` | API calls on the main thread (assistant lines counted once per `message.id`, since one call's content blocks repeat the same usage) |
| `input`, `cache_write`, `cache_read`, `output` | summed `message.usage` over those calls |
| `tokens` | the four added together |
| `peak_context` | largest single-call context (`input + cache_write + cache_read`) |
| `start_calls`, `start_tokens` | calls and tokens from `/start-session` until the owner types again, when it is the first prompt (a `/clear` before it is fine); `-` otherwise. Subagents started in this window are not counted |
| `start_context` | context left when that window ends (`input + cache_write + cache_read` of its last call): what every later call carries. P1-h Session note's pass marker |
| `subagents`, `sub_tokens` | number of `subagents/agent-*.jsonl` files and their summed tokens |
| `wall_min` | minutes from the first to the last message timestamp (whole minutes); `n/a` with no timestamps |
| `active_min` | sum of the gaps between consecutive messages shorter than 5 minutes, in whole minutes: idle waits are left out, so it is closer to time worked than `wall_min`; `n/a` with no timestamps |

Most of `tokens` is `cache_read`: every call re-reads the whole context from cache. That makes it a measure of how much context the session carried, not what it cost, because cache reads are billed far lower than fresh input. Compare like with like (same model and CLI version) and keep the four parts.

Not measured: plan usage % (per account; only a status line script can log it) and cost (no price weighting, so numbers don't go stale). No hooks: Claude Code writes the transcripts, subagents included, and the reader runs at `/end-session` (through `session-facts --end`). It adds nothing to the session's context: on a 3 MB transcript with 4 MB of subagents it takes about 0.3 s and prints one line.

A transcript with no API calls (empty, or from another agent's format) gives `n/a` in every marker column, never zeros. Other agents have no transcript in this format, so their row is `n/a` (decision tickets [21 Measuring the workflow](../../workspace/archive/maps/toolbox-roadmap/decisions/21-measuring-the-workflow.md) and [09 Evolution loop](../../workspace/archive/maps/toolbox-roadmap/decisions/09-evolution-loop.md), point 3).
