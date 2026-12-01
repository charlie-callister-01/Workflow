# Architecture candidates against the decisions already made

Question: the architecture review of the v2 phase plan (2026-12-01) proposed eight deepening candidates. How does each one compare with the decisions already made (ADRs 0001 to 0023 and decision tickets 01 to 44), the owner's principles and the roadmap slices, and which can be adopted as they are?

Sources:
- The architecture review report (HTML, 2026-12-01, not in the repo).
- `docs/adr/0001` to `0023`.
- `workspace/archive/maps/toolbox-roadmap/decisions/01` to `44` (Answer, Decisions, Picks and Handed on sections; 05, 06, 07, 09, 10, 13, 14, 15, 17, 22, 23, 30, 31, 34, 35, 36, 37, 39, 40, 41, 42, 43, 44 read in full).
- `GLOSSARY.md`, `workspace/roadmap.md`, `guides/systems-map.md`, `AGENTS.md`.
- `skills/open-pr/SKILL.md`, `docs/agents/workflow-settings.md`, `docs/agents/platform.md`, `platforms/azure.md`, `tools/gh-pr.md`, `tools/New-AzurePr.ps1`, `tools/Install-Workflow.ps1`, `tools/Install-GlobalSkills.ps1`.

## Summary

All eight candidates fit the decided direction (script first, one home per fact, agent-neutral plain files) and none reverses an ADR. Five can be adopted with small changes (3, 4, 5, 7, 8). Three need the owner first:
- **6, shells:** one body per script in POSIX `sh`, or keep `sh` plus `ps1` pairs? This also decides what language candidates 1, 4 and 5 are written in.
- **2, platform:** what does a script read at run time to pick its platform adapter, given that 0010 says no day-to-day skill reads the profile?
- **1, repo facts:** where does a script that several skills share live, given that 30 point 8 puts skill scripts in each skill's own folder?

Suggested order: decide 6, then 5 in P1-a, 4 in the P1-e spec, 8 as a note for P1-c, 1 and 2 in the P1-g and P1-h specs, then 3 and 7 in P1-i, with P1-i after P1-h. The review gets the source of the `sh` plus `ps1` rule wrong. That rule comes from tickets 42 and 15, not from ADR 0015.

## Candidates

### 1. One repo-facts module

| | |
|---|---|
| Supports | 39 point 2 and 0018 (one `session-facts` call, "no files opened to infer state"); 30 point 8 (script first); 15 point 6 (`sync-main` run by `/start-session` when the PR has merged: the same "merged?" fact); 15 point 10 (short summaries); 0020 (one home per fact: "has this PR merged?" answered once); 39 point 5 (status page built from files, nothing written twice). |
| Conflicts | **36 point 3**: the fallback is "use the session project already named in the conversation; otherwise the current folder ...; otherwise ask". A script cannot see the conversation, so only the folder and argument steps can move inside the module. The model still owns the first step and "ask". This is a real limit, not wording. **30 point 8**: "Skill scripts live in the skill's folder (`skills/<skill>/scripts/`)". A module shared by `start-session`, `save-session`, `end-session` and `open-pr` has no single skill folder, so this is a real design gap. **0018** "one `session-facts` script (about 10 lines)": 39 point 2 means about 10 lines of output, and a deep module keeps that. This is only a wording point. |
| Principles | Script first, one home per fact: supports. Shared repos: teammates have no toolbox scripts (34 point 12), so each skill body keeps its plain-command fallback (39 point 2). One-way links (35 point 6): home's `status` may call the toolbox's module, but the module must never call home. |
| Slices | P1-h builds it as the repo-facts module (P1-g's resolution folds in). P3 Shipping's `pr-facts` and `sync-main` detection become views, so they shrink, not merge away. Home `status` (P3 Session bookends, home stage) and P2-h's agenda call it. Adds nothing and reorders nothing. |
| Verdict | **Needs a decision**: where does a script shared by several skills live? Options: (a) in `start-session/scripts/`, with the other skills calling it there (cross-skill dependency, so the copy script must always install it); (b) a small non-user-invocable skill folder, e.g. `repo-facts/`, that only holds scripts; (c) a toolbox `tools/` script that `copy-skills` also copies. Then adopt, with the conversation fallback left to the model. |

### 2. Platform seam with two adapters

| | |
|---|---|
| Supports | 0001 (one platform home; squash for docs, merge commit for code); 15 point 8 ("try `gh pr ...` first and fall back to `gh api` REST"); 0015's trade-off already assumes "two platforms"; 0009 and 35 point 4 (no project carries toolbox copies: `New-AzurePr.ps1` is copied into project `tools/` today and would move into a skill folder); 37 point 4 (no Azure extras beyond what is needed). The variation is real: Azure sets squash at PR creation (`--squash`) and needs ASCII text, GitHub sets the merge type at merge time (`platforms/*.md`). |
| Conflicts | **0010 / 07 point 2**: "No day-to-day skill or hook reads it [the profile]"; platform is a profile value. A runtime `platform:` key that picks the adapter makes a day-to-day script read a profile value. This is a real conflict unless the key is a concrete setting that is not part of the profile, or the platform is detected from the git remote URL. **07 point 2** names `pr_command` as the model of a concrete, owner-editable line: "Every behaviour sits in a line the owner can see and edit". Removing `pr_command` moves that behaviour into toolbox code. Keep it as an optional override. **13 / 0016**: none. |
| Principles | Agent-neutral and no plugins: supports (plain CLIs behind a script). Projects carry nothing they don't use: supports (the copied `platform.md` shrinks). The settings item of the guide/settings/trace/evaluation principle: the adapter's choice must still show in a file or PR line. |
| Slices | P1-g/P1-h (the PR list and merged check inside repo facts) take the adapter first. P1-i's `/open-pr` tune uses its "open PR". P3 Shipping's `ci-watch` and `sync-main` get both platforms without extra work. P2-f (Risk levels removed from `platforms/*.md`) shrinks the same files. Adds nothing. |
| Verdict | **Needs a decision**: should the adapter be chosen by (a) a concrete `platform:` setting outside `## Seeded from` (0010 amended to say so), or (b) detection from the remote URL (no setting)? And is `pr_command` kept as an override? Recommended: (a) plus the override, because a setting the owner can see fits 0010's reasoning. |

### 3. One settings module

| | |
|---|---|
| Supports | 0020 (one home per fact: defaults are held in `/open-pr` and its guide (15 point 9), in `seeds/README.md` (37 point 6) and in skill prose); 31 point 6 (most-specific-wins, written once); 34 point 12 (the `flow` script, "the observable resolved view", is this resolver for routing cells); 31 point 14, 15 point 9 and 34 point 10 (the PR lists settings in force: generated once instead of three times); 09 point 8 (seed drift reads the same answer). The regex in `New-AzurePr.ps1` `Get-CodePattern` is the only parser today. |
| Conflicts | **15 point 9**: "defaults live in `/open-pr` and its guide". It would become: defaults live in one defaults file the module reads, and the guide links to it. This is wording only. **10 point 4**: `CUSTOMISING.md` is "a pointer list from every setting to its guide". Generating it is a small revision of P2-a's method, not its goal. **0014**: Checks stay in `AGENTS.md` or `docs/agents/checks.md`, as the review says; no move. **37 point 3 / 34 point 12**: shared-repo teammates read the lines by hand, so the files stay the source and must stay readable. The module is an aid and never the only way to read them. |
| Principles | Plain files: keep. Settings in plain files (module principle): supports. Home keys (09 point 14) live in home: the module must read home's file without the toolbox naming home (35 point 6). |
| Slices | Starts in P1-i (Checks lines and the settings-in-force list need resolution), grows in P2-a (`CUSTOMISING.md`) and P3 Shipping (`ship.*`), and P4 Routing's `flow` script becomes a caller instead of a second resolver. Moves a little work from P2-a into P1-i. |
| Verdict | **Adopt with changes**: files remain the single source and stay readable by hand; one defaults file replaces defaults in skill prose (15 point 9 and 37 point 6 point to it); fold 34's `flow` script into it. |

### 4. One distribution module

| | |
|---|---|
| Supports | 17 points 1 and 3 (one installed-files manifest and cleanup for `copy-skills` and `Install-GlobalSkills.ps1`); 36 point 9 (copy from a fixed ref); 06 point 6 (junction rules); 37 point 1 (literal seed lines "let the install script copy them without an agent reading a table"); 23 point 11 ("script for the mechanics, skill for the talk": list, three-way merge, report); 0012. The current output (`copied:`, `skipped:`, `would copy:`) is already a plan format. |
| Conflicts | **42 point 1** puts `copy-skills` in home's `scripts/`. A shared module lives in the toolbox, and home's script becomes a thin caller. This is wording, and the links stay one-way. **Overwrite rules really differ**: projects own their files after setup (07, 23 point 2: never overwrite, three-way merge), while home's skill folders are gitignored copies (06 point 6: rebuilt every run). The module needs a policy per target, not one rule. **Terminology**: "manifest" already means 17 point 1's record of installed files; the review uses it for the source list. Use two names. |
| Principles | Projects carry nothing they don't use: supports (seed file lists drive what lands). Build in stages: the module must not force P4's seeds into P1. |
| Slices | P1-e grows: the plan/apply core plus `copy-skills` and `Install-GlobalSkills.ps1` as callers. `Install-Workflow.ps1` and refit's copy step join in P4 (Refit and migrations, Seeds), when presets go. P2-d's `core.hooksPath` is git config, not a copy, so it stays outside. No reorder. |
| Verdict | **Adopt with changes**: build the core in P1-e with home-facing callers only; project-facing callers in P4; a policy per target; rename to avoid the clash with 17's "manifest". |

### 5. One marker reader

| | |
|---|---|
| Supports | 0019 and 09 point 3 (one markers row from `session-facts --end`); 0023 and 44 point 4 (baseline from transcripts first); 20 (per-call `usage` in the session JSONL, deleted after 30 days); 09 point 2 (pass condition with a baseline); script first (30 point 8). |
| Conflicts | **P1-a's route** is "small change" and its wording is "read from the transcripts". A kept script is still small, so the route can stay. This is only wording. **21 (From 35)**: "The transcript source is Claude-only", and 09 point 3 gives other agents an `n/a` row. The reader is agent-specific behind a neutral row format, which is acceptable under 06 point 1 (per-agent extras no skill depends on). No ADR conflict. |
| Principles | Agent-agnostic: an agent-specific reader with a neutral output and `n/a` for others. Evaluation part of the module principle: supports (baseline and trial share one method). |
| Slices | P1-a builds the reader and keeps it; P2-b calls it from `session-facts --end`; P2-h and P5's ranking read its rows. Moves a small piece of P2-b into P1-a. Note: the roadmap's P2-b says "P1-h and P1-i judged against P1-a", but P1-i's pass condition ("every code PR ... carries a `## Verification` section") needs no markers. Only P1-h's does. |
| Verdict | **Adopt with changes**: P1-a writes the reader as a kept script that takes a transcript and gives one row, in the shell decided under candidate 6, and records the method in the bundle record. |

### 6. One body per skill script

| | |
|---|---|
| Where the rule comes from | **Not from an ADR.** `sh` plus `ps1` is decided in tickets: 42 point 1 (home `scripts/`: "sh + ps1"), 15 point 8 ("POSIX `sh` plus `ps1` (30, 42)"), 39 point 2 (`session-facts`), 41 point 1 (`idea`), 09 points 11 and 12 (`weekly-review`, `lint-skills`), 34 point 12 (`flow`). ADR 0015 only records the cost ("three more things to keep working on two platforms and two shells"). ADRs 0013, 0018 and 0019 say nothing about shells. **30 point 11 says the opposite**: "POSIX `sh` for git hooks; PowerShell 5.1 for home's agent hooks and the toolbox's other scripts", yet 15 point 8 cites 30 for `sh` plus `ps1`. `AGENTS.md`'s "scripts must run on 5.1" is this repo's rule for its own `tools/`. |
| Supports | 30 point 6 (git runs hooks with its own `sh` on every OS, "so a teammate's Mac works too"); 15's cloud sessions (Linux, no PowerShell 5.1); 0009 agent-neutral. |
| Conflicts | Revises the ticket lines above (all wording-level edits in archived tickets, recorded by a new ADR) and the trade-off sentence of 0015. A real choice: `sh` runs on Windows only through Git for Windows, whose `sh` is not on PowerShell's path by default; PowerShell 5.1 does not run on Linux or macOS. This was not checked here. |
| Principles | Agent-agnostic and plain scripts: either way. Script first: halves the upkeep of about eight scripts. |
| Slices | Changes no slice list, but sets the language for P1-a (reader), P1-e (`copy-skills`), P1-h (`session-facts`), P1-k (`idea`), P2-c (`lint-skills`), P2-h and P3. It must be decided before P1-a. |
| Verdict | **Needs a decision**: "Is every new skill and home script one POSIX `sh` body (run through Git's `sh` on Windows, with at most a one-line `ps1` launcher), with existing `tools/*.ps1` left as they are until rewritten? Or do the `sh` plus `ps1` pairs stay, with one shared fixture test?" Record it as an ADR that settles 30 point 11 against 15 point 8. |

### 7. Session note as the define-to-ship hand-off

| | |
|---|---|
| Supports | 0018 and 39 point 1 (the note already has a "Checks run" heading and survives `/clear`); 0014 (`/open-pr` refuses a code PR without evidence: a fixed place to look makes the refusal checkable); 31 point 1 (for a small change the Check line lives only "in the chat"). |
| Conflicts | **39 point 1**: "Facts git or the platform hold are read, never copied in", and 0020's one home per fact. Copying a Check line that already sits in a committed work ticket or spec into the note duplicates it. So the note should hold the Check line itself only for a small change (where the chat is its only home) and a path to the ticket or spec otherwise. **31 point 1** ("in the work ticket, the spec or the chat") stays; the note adds a pointer or a home for the chat case. Wording, not a reversal. |
| Principles | Visible trace: supports. One home per fact: needs the pointer rule above. |
| Slices | P1-i depends on P1-h (today both depend only on P1-g). P1-i's grilling settles `/open-pr` reading the note; P1-h's note format gains a `Check:` line or pointer under "Checks run". |
| Verdict | **Adopt with changes**: pointer for ticket and spec, the line itself for small changes; order P1-h before P1-i. |

### 8. Repos registry in home

| | |
|---|---|
| Supports | 36 point 2 (one `## Other repos` table with a fixed format, documented generically by the toolbox); 42 point 1; 23 point 6 (sweep); 09 points 8 and 9 (seed drift, migration retirement); 39 point 5 (status); 41 point 2 (batch routes each idea to its repo). |
| Conflicts | None. The review's "seed version" field must be read from each repo's `## Seeded from` at run time, not stored in the table (0020; 23 point 5 makes the project file the home of the version). |
| Principles | Personal vs shared and private material: the parser is generic and the table's contents stay in home (42 point 5). One-way links: `/start-session`'s repo list (36 point 2) already reads home's table through the generic format, so a toolbox-side parser is allowed. |
| Slices | No toolbox slice. A note for home's spec at P1-c (and P2-e upkeep). If candidate 1 resolves the session project from the repo list, it uses this parser. |
| Verdict | **Adopt as is**, as a note for home's spec, with the version computed, not stored. |

## Decisions to revise

| Decision | Current wording | Proposed change | Candidate |
|---|---|---|---|
| 30 point 8 | "Skill scripts live in the skill's folder (`skills/<skill>/scripts/`)" | Add where a script shared by several skills lives (owner's choice, see candidate 1). | 1 |
| 36 point 3 | Fallback: conversation, then current folder, then ask | Unchanged rule; note that the folder step runs inside the repo-facts script and the rest stays with the model. Wording. | 1 |
| 0018 | "one `session-facts` script (about 10 lines)" | "about 10 lines of output". Wording. | 1 |
| 0010 / 07 point 2 | "No day-to-day skill or hook reads it [the profile]"; skills read concrete settings such as `pr_command` | Platform adapter chosen by a concrete setting kept outside `## Seeded from` (or by the remote URL); `pr_command` kept as an optional override. Real. | 2 |
| 15 point 9 | "defaults live in `/open-pr` and its guide" | Defaults live in one defaults file; the guide links to it. Wording. | 3 |
| 37 point 6 | `seeds/README.md` documents every Checks setting | Documents them by linking to the defaults file. Wording. | 3 |
| 10 point 4 | `CUSTOMISING.md` "a pointer list from every setting to its guide" | Generated from the defaults file. Small. | 3 |
| 34 point 12 | A separate `flow` script prints the resolved flow section | A caller of the settings module. Small. | 3 |
| 42 point 1 | home `scripts/`: copy-skills | Home's `copy-skills` is a thin caller of the toolbox's distribution module. Wording. | 4 |
| 17 point 1 | "a manifest of what it installed" | Keep the word for this record; name the source list differently. Wording. | 4 |
| Roadmap P1-a | "read from the transcripts ... into the bundle record" | "by a kept transcript-to-row reader, reused by P2-b". Wording. | 5 |
| Roadmap P2-b | "P1-h and P1-i judged against P1-a" | Only P1-h is judged against P1-a; P1-i's pass needs no markers. Wording. | 5 |
| 15 point 8, 39 point 2, 41 point 1, 42 point 1, 09 points 11 and 12, 34 point 12 | "POSIX `sh` plus `ps1`" | One body per script (if the owner chooses that). Real. | 6 |
| 30 point 11 | "PowerShell 5.1 for home's agent hooks and the toolbox's other scripts" | Settled one way by the same ADR. Real (it already contradicts 15 point 8). | 6 |
| 0015 trade-off | "two platforms and two shells" | "two platforms" if one body is chosen. Wording. | 6 |
| 31 point 1 | Check line "in the work ticket ..., the spec ... or the chat" | Plus: the session note holds the line for small changes and a pointer otherwise. Small. | 7 |
| Roadmap P1-i | Depends on P1-g | Depends on P1-h. Reorder. | 7 |

## Errors in the review

1. **Candidate 6's source.** It says the change "touches ADR 0015's accepted trade-off ... and the repo rule that scripts run on PowerShell 5.1". ADR 0015 records the cost but decides nothing about shells. The `sh` plus `ps1` rule is decided in tickets 42 point 1 and 15 point 8 and repeated in 39, 41, 09 and 34. The "repo rule" in `AGENTS.md` covers only this repo's `tools/`. Its remark that 30 point 11 "reads differently" is right, and in fact 15 point 8 cites 30 for the opposite of what 30 says.
2. **Candidate 2 misses ADR 0010.** It lists 0001 and 0015 as touched, but making skills choose an adapter from `platform:` runs into 0010's "no day-to-day skill reads the profile", and dropping `pr_command` runs into 07 point 2's model of concrete lines.
3. **Candidate 1 overreaches on 36.** It puts "36's fallback rules" inside the module, but the first fallback is the conversation, which a script cannot read.
4. **Candidate 4's "manifest".** It says P1-e "keeps the manifest as if-branches on presets". The roadmap's "manifest cleanup (17)" is 17 point 1's record of installed files, not the preset if-branches in `Install-Workflow.ps1`. P1-e as written does not mention presets.
5. **Candidate 5's framing of P1-i.** P1-i's pass condition is a count of PRs with `## Verification`, not a marker comparison. The roadmap's P2-b line has the same slip.
6. **Candidate 6's "a shell every target machine has".** This is unverified: Git for Windows ships `sh`, but it is not on PowerShell's default path, and the review does not say how a Windows agent would start it.
7. Checked and correct: `New-AzurePr.ps1` repeats the branch, clean, pushed and code-or-docs checks; `tools/gh-pr.md` says "Later: a ... wrapper"; `Get-CodePattern` reads the settings by regex; ADR 0014 keeps Checks in `AGENTS.md` (or `docs/agents/checks.md`, 31 point 5).
