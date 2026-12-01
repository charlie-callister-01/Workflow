# Bundle record: P1 Move to home

The single record for P1's slices, which go live one at a time and in order, with no trial gate ([roadmap](../../workspace/roadmap.md#p1-move-to-home), [decision 0023](../../docs/adr/0023-roadmap-home-first.md)). Each slice gets one line: what changed, the check that showed it works, and any problem. A slice that breaks is reverted.

## Slices

- **P1-a Baseline and marker reader** (2026-12-01). Changed: `skills/marker-reader/marker-reader.sh` turns one transcript into one row of markers (columns in its [README](../../skills/marker-reader/README.md)). Check: on transcript `23c25e86`, the reader's calls, four token sums and turns (66; 164 / 113,280 / 7,660,794 / 51,000; 13) matched an independent PowerShell `ConvertFrom-Json` parse exactly. On this session, `start_calls` = 4 matched the four calls `/start-session` made. Problem: none. The `/clear` before a session is not counted as a turn, which doesn't matter for comparisons.

## Baseline

Method: run the reader on the 5 most recent **finished** sessions in this repo that began with `/start-session`. Claude Opus 5.5, CLI 2.1.332, preset `lite`, from 2026-11-26 to 2026-12-01. P1-h is judged with the same reader, on the same columns, against the median.

```
sh skills/marker-reader/marker-reader.sh --header $(ls -t ~/.claude/projects/<repo-slug>/*.jsonl)
```

| session | date | turns | calls | tokens | peak_context | start_calls | start_tokens | subagents | sub_tokens |
|---|---|---|---|---|---|---|---|---|---|
| 8924f143 | 2026-12-01 | 17 | 136 | 25,766,334 | 274,431 | 6 | 359,041 | 5 | 5,121,745 |
| c95bc951 | 2026-11-27 | 9 | 40 | 4,419,712 | 155,828 | 5 | 296,531 | 0 | 0 |
| c5c7fec0 | 2026-11-27 | 39 | 102 | 14,573,298 | 219,441 | 5 | 295,472 | 1 | 272,296 |
| 23c25e86 | 2026-11-27 | 13 | 66 | 7,825,238 | 168,474 | 5 | 292,512 | 2 | 1,337,320 |
| c8c004ef | 2026-11-26 | 22 | 84 | 12,079,932 | 199,861 | 4 | 246,542 | 2 | 876,205 |
| **median** | | 17 | 84 | 12,079,932 | 199,861 | **5** | **295,472** | 2 | 876,205 |

P1-h's pass condition ("`/start-session` uses fewer tokens than P1-a's baseline") is read as: median `start_tokens` below **295,472** over the sessions judged, on the same model.
