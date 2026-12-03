# P1-i Checks and verified PRs

Status: live
Notes: agreed 2026-12-02 (grilling, three rounds; seams confirmed by the owner); live 2026-12-02 (PRs #78, #79; pass judged as P1-j and P1-k land). Tickets: `03-tickets/` 01 to 06 (01 to 03 share one code PR).
Roadmap: [P1-i](../../../roadmap.md). From decision tickets [31 Verification](../../maps/toolbox-roadmap/decisions/31-verification.md) ([0014](../../../../docs/adr/0014-verified-means-run-and-shown.md)) and [15 Ship and after](../../maps/toolbox-roadmap/decisions/15-after-implementation.md); review candidate 3, one settings module ([research](../../../research/2026-12-01-architecture-candidates-vs-decisions.md)); PR practice and CI cost ([research](../../../research/2026-12-02-pr-practices.md)). Builds on P1-g's [repo-facts](../../../../skills/repo-facts/README.md) and P1-h's [session-facts](../../../../skills/session-facts/README.md).

## Problem Statement

The owner opens every PR through `/open-pr`, but nothing in the PR shows that the change was checked: the agent's word is the only evidence, and the `Check:` line P1-h put in the session note is never run. Every PR also gets the same ceremony: two table rows in a notes file go through the full `/pr` template (Summary, Evidence, Merge Danger), while a small code fix gets an HTML explainer it doesn't need. Settings are scattered: `repo-facts` has its own parser for `workflow-settings.md`, defaults live in skill prose, and the `## Checks` lines decision 0014 promised don't exist in any repo yet, so nothing can say which rules a PR met. Finally, nothing says when a PR should be opened at all, so a session can open several small docs PRs that one session branch would carry.

## Solution

Every repo gets a `## Checks` section of plain `stage.knob[.flow]: value` lines, and one **settings module** resolves any setting from three places in order: the Checks lines, `workflow-settings.md`, then one toolbox **defaults file**. It also prints the settings in force and where each came from, and its README explains what it reads, what calls it and how to change each value.

`/open-pr` picks one of four **PR tracks** from what changed and prints which and why:

| track | when | body | extras |
|---|---|---|---|
| **fast** | docs-only, no decision files | title, 1 to 3 lines, changed files; no `/pr` | none |
| **notes** | docs-only, touches decision files (ADRs, specs, research) | Summary and a why line | none |
| **code-fast** | code, and small (small-change route, or under the line threshold) | `/pr` body | `## Verification`, self review; no explainer |
| **detail** | other code | `/pr` body | `## Verification`, `/pocock-code-review`, explainer |

For both code tracks, `/open-pr` takes the `Check:` line from the session note (or from the ticket or spec it points to), **runs** a runnable check itself in the project, and pastes the command and the tail of its real output into a `## Verification` section, followed by the settings in force. A manual check is written as its steps and result, marked `manual`. A code PR without evidence is refused.

When to open a PR is written down: one session branch carries the session's docs and notes to one PR at the end (decision 15); a separate PR only for code, a second repo, or a merge the owner wants mid-session; and a session branch merges by the end of its session or within 2 days, never carrying unmerged into a third session.

## User Stories

1. As the owner, I want every code PR to carry a `## Verification` section with the command that was run and its real output, so that I can trust the change works without rerunning it.
2. As the owner, I want `/open-pr` to run the check itself rather than paste text the agent wrote, so that the evidence can't be invented.
3. As the owner, I want `/open-pr` to refuse a code PR that has no check, so that "it works" is never accepted as evidence.
4. As the owner, I want a manual or smoke check written as its steps and expected result and marked `manual`, so that I can tell a run check from a described one.
5. As the owner, I want the settings in force listed in each code PR's `## Verification`, so that every PR records the rules it met.
6. As the owner, I want docs-only PRs to have no `## Verification` section, so that notes changes stay light (decision 31 point 2).
7. As the owner, I want `/open-pr` to read the `Check:` line through `session-facts`, so that the check written at define is the one that is run.
8. As the owner, I want a `Check:` line that points to a ticket or spec to be followed to that file's check, so that spec work isn't checked twice in two places.
9. As the owner, I want `/open-pr` to ask me for a `Check:` line when there is no note and no line, so that I'm never surprised by a refusal at the last step.
10. As the owner, I want a docs-only PR without decision files to get a fast body (title, a few lines, changed files), so that a two-row table change costs almost nothing.
11. As the owner, I want a docs PR that touches ADRs, specs or research to get a short notes body with a why line, so that decisions keep their reason in the PR record.
12. As the owner, I want a small code change to get a code-fast PR without an HTML explainer, so that small fixes aren't slowed by ceremony.
13. As the owner, I want larger code changes to keep the full detail track (explainer, code review, `/pr` body), so that risky work still gets the full treatment.
14. As the owner, I want `/open-pr` to print the track it picked and why, so that the choice is observable and I can disagree.
15. As the owner, I want to force a track with a setting, so that I can override the rules for one repo or one PR.
16. As the agent, I want to escalate a PR to the detail track when I see risk, so that the path rules never make a risky change look small.
17. As the owner, I want the code-fast line threshold to be a setting (default 100), so that I can tune it as I learn what "small" means.
18. As the owner, I want the decision-file paths for the notes track to be a setting, so that each repo can name where its decisions live.
19. As the owner, I want the track choice made by a script I can test, so that it doesn't drift with the agent's reading of prose.
20. As the owner, I want every repo to carry a `## Checks` section in `AGENTS.md`, or one pointer line to `docs/agents/checks.md` once it passes about six lines, so that each repo's rules are in one readable place.
21. As the owner, I want the Workflow repo seeded with the `everyday` Checks (`verify.check_line: required`, `verify.evidence: required`, `review: code-review`, `review.small-change: self`, `autonomy: normal`), so that the toolbox holds itself to its own rules.
22. As the owner, I want one settings module that resolves a setting from the Checks lines, then `workflow-settings.md`, then the defaults file, so that there is one answer to "what is this setting here".
23. As the owner, I want the most specific Checks line to win (`review.small-change` over `review`), so that per-flow exceptions work as decision 31 point 6 says.
24. As the owner, I want to see where each resolved value came from, so that I can find the file to change.
25. As the owner, I want one defaults file in the toolbox instead of defaults in skill prose, so that a default is changed in one place (decision 0020).
26. As the owner, I want the defaults file readable by hand in the same `- key: value` form, so that I can read it without running a script and P2-a can generate `CUSTOMISING.md` from it.
27. As the owner, I want a README for the settings module saying what it reads, what it connects to, what calls it and how to change each value, so that settings are observable and configurable.
28. As a teammate in a shared repo without the toolbox, I want the Checks lines to stay plain text I can read, so that the module is an aid, never the only way to read the rules.
29. As the maintainer, I want `repo-facts` to read settings through the settings module, so that there is only one settings parser.
30. As the maintainer, I want `repo-facts`' existing tests to keep passing after that move, so that the session skills don't regress.
31. As the owner, I want `/open-pr` to say plainly when a PR should be opened (one session branch, separate PRs only for code, a second repo or a wanted mid-session merge), so that sessions stop opening many small docs PRs.
32. As the owner, I want a session branch to merge by the end of its session or within 2 days, so that branches stay short-lived as the trunk-based sources advise.
33. As the owner, I want the CI patterns for docs-only changes (job-level `if:` for required checks, `paths-ignore` otherwise) documented in the platform files, so that private repos don't spend Actions minutes on notes, when each repo is next worked on.
34. As the owner, I want the slice judged by every code PR in the phase carrying a `## Verification` with a check that was run, so that the pass condition needs no markers.

## Implementation Decisions

- **Settings module** (a shared script folder, decision 0024: one POSIX `sh` body, README, fixture test, no `SKILL.md`). Interface:
  - `get <repo> <key> [flow]`: the resolved value, or empty with exit 0 when unset everywhere. With a flow, `key.flow` is tried before `key`.
  - `in-force <repo>`: every resolved Checks setting and `pr.*` setting, one `key: value` line each, for the PR's `## Verification`.
  - `--source` (with either command): adds the file each value came from (`checks`, `settings`, `defaults`).
  - Exit codes follow the other modules: 0 done, 1 not a repo, 2 usage error.
- **Order of sources:** the Checks lines, then `workflow-settings.md`, then the defaults file. Within the Checks lines, the most specific line wins.
- **Checks lines** are read from `## Checks` in the repo's `AGENTS.md`; when that section is one pointer line to `docs/agents/checks.md`, from that file. Line form `stage.knob[.flow]: value`, as bullets or plain lines.
- **Line parsing** keeps `repo-facts`' current rules, moved, not changed: `- key: value`; a value in backticks is taken as written, otherwise a trailing `# comment` is dropped; an unfilled template value (`<...>`) counts as unset.
- **The defaults file** lives in the settings module's folder, in the same `- key: value` form, grouped by section, each line with a short reason. It starts with the four seeded Checks settings at their `everyday` values and the `pr.*` settings below. No `ship.*` settings in this slice.
- **`pr.*` settings:** `pr.track` (unset; `fast`, `notes`, `code-fast` or `detail` forces the track); `pr.track.notes_paths` (default: the ADR, spec and research folders); `pr.fast_code_max_lines` (100, Google's figure; provisional).
- **`repo-facts`** drops its own parser and calls the settings module for every setting it reads (`platform`, `main_branch`, `code_pattern`, `pr_command`, `pr_list_command`). Its output does not change. Added in review: when the settings module is missing it stops with exit 1 (an install fault, not "every setting unset"), except `default-branch`, which reads no setting.
- **`repo-facts <path> track [--small]`**, a new read-only command: compares the branch with `origin/<main_branch>` and prints `track: <fast|notes|code-fast|detail>` and `why: <reason>`. Rules in order: `pr.track` set wins; any file matching `code_pattern` makes it code, which is `code-fast` when `--small` is passed or the diff is under `pr.fast_code_max_lines` added plus removed lines, else `detail`; docs-only touching `pr.track.notes_paths` is `notes`; else `fast`. Added in review: `track: none` when nothing changed against `origin/<main_branch>` (`/open-pr` stops), and `track: ?` with the reason when it can't decide (no `origin/<main_branch>`, an invalid `pr.track`, `code_pattern` regex or threshold; `/open-pr` says why and asks); an unset `code_pattern` counts every change as docs and says so.
- **`/open-pr`** changes:
  - It calls `track`, passing `--small` when the session note's `Check:` holds the check itself rather than a path to a ticket or spec, and prints the track and why. The agent may escalate to `detail` on risk and says why.
  - **fast:** no `/pr` run; the title, 1 to 3 lines and the changed files.
  - **notes:** a Summary and one why line.
  - **code-fast:** the `/pr` body plus `## Verification`; review is `self`; no explainer.
  - **detail:** as today (code review, explainer, `/pr` body) plus `## Verification`.
  - **`## Verification`** (code tracks only): the `Check:` line from `session-facts` (followed to the ticket or spec when it is a path). A runnable check is run in the project path and the command plus about the last 20 lines of output are pasted; a manual check is its steps and result, marked `manual`. Then `settings in-force`. With no `Check:` line anywhere, ask the owner; when `verify.evidence` is `required` and there is no evidence, refuse.
  - **When to open a PR:** stated in the skill (decision 15 point 1 plus the 2-day cap).
  - **Review cadence:** review runs once per PR, chosen by its track (`detail`: `/pocock-code-review`; `code-fast`: self; `fast` and `notes`: none); never per ticket, so tickets sharing a PR share one review.
  - Defaults it states in prose today move to the defaults file; the skill points to it.
- **`/start-session`**: any default it states in prose moves to the defaults file. Other skills follow as they are touched.
- **Workflow's own Checks:** an inline `## Checks` in this repo's `AGENTS.md` with the `everyday` seeds and a link to the settings module's README. Home is not changed.
- **Platform files:** the GitHub and Azure files gain the docs-only CI patterns from the research note (always-run workflow with job-level `if:` for required checks, plus `concurrency` with `cancel-in-progress`; `paths-ignore` where no check is required; Azure path filters on build validation). Documentation only.
- **Guides and glossary:** "Working from home" gains the tracks and the `## Verification` section; `GLOSSARY.md` gains **PR track** and **settings in force**; `CHANGELOG.md` gets a line per change.

## Testing Decisions

- A good test drives the module through its command line against throwaway repos and checks printed lines and exit codes only, never internal functions or variable names. Each module's mutation check (break one rule, see a test fail) is done once when built, as in P1-h.
- **Settings module** (new fixture test): most-specific-wins with and without a flow; Checks inline and behind the pointer line; each source winning over the next; backticks and trailing comments; template values as unset; a key unset everywhere; `in-force` listing; `--source` naming each file; not a repo; usage errors.
- **`repo-facts`** (existing fixture test plus new cases): every existing check passes unchanged after the move to the settings module; `track` gives each of the four tracks, the forced track, `--small`, the threshold at its edge, docs-only with and without notes paths, and a branch with no changes.
- **`session-facts`**: no change; its existing `check:` line is the seam `/open-pr` reads.
- **`/open-pr`'s prose** (running the check, pasting evidence, refusing) has no script seam. It is proved by the slice's last PR being opened with the new `/open-pr` and carrying a real `## Verification`.
- Prior art: `repo-facts`' and `session-facts`' `test.sh` (throwaway repos with a bare remote in a temp folder, one `ok` or `FAIL` line per check).
- **The slice's check:** both fixture tests pass, and the last P1-i PR carries a `## Verification` with a run check. **Pass condition** (roadmap): every code PR in P1 from here on carries a `## Verification` with a check that was run; recorded in the bundle record.

## Out of Scope

- `ship.*` settings, Show/Ask merge advice, `pr-facts`, `ci-watch`, `sync-main` and auto-merge: P3 Shipping.
- Applying the CI patterns to any repo's workflows: each repo gets them when next worked on, as its own change. Workflow's gitleaks keeps running on every PR, docs included.
- Home's own `## Checks`: at the switch-over (P1-j) or when the owner asks.
- Seeding Checks into new projects (setup, refit, stakes seeds): P4.
- The off-by-default settings (`plan.review`, `adr`, `high_risk`, `gate.pre_push`, `deploy`): documented later, switched on by the ratchet (09).
- Generating `CUSTOMISING.md` from the defaults file: P2-a.
- Measuring the tracks' token saving: no gate; P2-b's markers will show it.
- Moving defaults out of skills other than `/open-pr` and `/start-session`.

## Further Notes

- The tracks and the code-fast threshold are provisional and expected to be tuned; the guide says so.
- PR #77 (two rows of the P1-h table) is an example of what the rule on when to open a PR prevents: under it, those rows ride on the session branch.
- A shared repo's teammates read the Checks lines by hand; the settings module must never become the only way to read them.
