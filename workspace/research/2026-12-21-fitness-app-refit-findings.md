# 2026-12-21 Fitness-App refit findings

**Summary.** The first real `/refit-workflow` run (P4-b ticket 08, update path, `61d2625` to `80c0453`) worked, but it went well past the skill. The owner wanted full alignment, while the skill offers a light merge. Nothing checked alignment at the end: an Opus audit found about 25 issues after every skill check had passed. The decisions were recorded nowhere. The migrations fixed settings but left the old names in the docs. Fix these before the next refit, which would hit the same gaps.

**Question.** What must change in `refit-workflow`, `refit`, `distribute` and the migrations before the next refit?

**Sources.** Owner notes during the run, and the Fitness-App refit session's own retro (2026-12-21).

## What I learned, by theme

### 1. Alignment intent: stricter recommendations, still options (owner)
- The update path assumes the project keeps its own layout. The owner picked the toolbox version on every conflict and asked for the plan to be restructured. Splitting the build plan into phases and moving 18 specs was improvised, because no migration or skill step covers it. The agent's recommendations leaned "keep the project's way" and were overridden nearly every time.
- Change: the update path opens with a review before anything is asked or changed (owner, 2026-12-21). A review subagent compares the project with the toolbox: layout, plan and specs, `AGENTS.md` and rules, settings, CI, owned files and migrations. It writes one row per difference (`workspace/refit/analysis.md`). The owner then gets a short explainer of what the differences would actually be. Then comes the grill, in rounds, where the owner picks what to keep, row by row, and the answers go into the decisions table (theme 4). The owner chooses with the real differences in front of them, not in the abstract.
- Change: inside that grill, one question sets the default: "align fully with the toolbox, or keep project conventions?" On "align", the toolbox way becomes the recommended answer for every row. The owner still chooses per row and can keep anything.
- This makes the update path's first part look like the merge path's (analyse, brief, grill), and theme 2's comparison becomes part of the same review.
- Change: add a layout-adoption migration (plan file to `PLAN.md` plus phases; specs folder to `workspace/pNN-<slug>/`). A project not on the phase layout then shows it as pending.
- Change: always show the project's `AGENTS.md` against the current template, even when the merge base says nothing changed. The template's flow had moved on (Normal change, Check bullet, end of phase, `/open-pr`), but "exists" meant it was skipped unseen.

### 2. Compare the project's rules with the toolbox's, then grill (owner)
- Part of theme 1's opening review. A comparison of the project's coding practices and rules (`AGENTS.md`, coding standards, CI, PR rules) side by side with the toolbox's, one row per difference. The owner grills through it, as the merge path already does with `analysis.md`, the brief and `/grill-with-docs`.
- Run it in U2 as rounds: a short explainer first, then questions in batches. This format (home's grill rule) made the 15 decisions quick; single questions are slower.

### 3. Alignment audit after the refit (owner, retro 2)
- No skill step checks that the project now matches the toolbox. The Opus audit the owner asked for found:
  - the same state written in two or three places;
  - specs with no `Status:` line;
  - tickets with no `## Check`;
  - a retired setting still present;
  - `AGENTS.md` drifting from the template.
- Change: an alignment-audit step after U4, run by a review subagent against templates, presets and skills. It works like a code review: no duplicate information, every rule in one place, everything in line with the current rules. Findings go to the owner as a grill. Possibly a skill of its own, so a project can run it between refits too.

### 4. Record the decisions (retro 3)
- The merge path writes `analysis.md` and a decisions table; the update path writes nothing. The 4 conflict answers and the 15 grill answers exist only in that conversation.
- Change: the update path writes `workspace/refit/decisions.md` (question, answer, commit) and archives it after the merge.

### 5. Version last, really last (retro 4)
- The audit commit landed after `set workflow_version`. Reordering hit a conflict because the two edited lines sit next to each other. A reorder script deleted its backup branch before checking the result; the work was recovered from the commit IDs.
- Change: U5 runs only after every follow-up commit, audit fixes included. Or the version commit may be redone at the end. Never delete a backup ref before verifying.

### 6. Script gaps (retro 5, smaller points)
- The `distribute` dry run only prints "N conflict(s)" and writes nothing, so U2 cannot show the hunks. They were rebuilt with `git merge-file`, and the first try conflicted on every line: the project files use CRLF and the toolbox's don't. Change: the dry run writes merge previews to a temp folder and prints the conflict hunks, normalising line endings first.
- Shell edits left files with mixed line endings. Change: the skill tells the agent to keep each file's existing line endings.
- The U1 log listed 587 commits. Change: show the CHANGELOG lines and the commit count only.
- The skill says "the project's `docs/agents/...`" but was run from home. Change: resolve the session project the way `start-session` and `open-pr` do.

### 7. Migration gaps (retro 6 to 9)
- After 0004 and 0005, `.scratch`, STATUS and HANDOFF were still mentioned in `AGENTS.md`, the issue-tracker doc, the build plan, the specs and a ticket. Their Checks look only at settings and `.gitignore`. Change: each migration that renames or retires something gets a step to search the live docs for the old names, and its Check includes that search.
- 0004 copies STATUS's "Next action" word for word: no `Next:` line, so `/start-session` cannot read it, and the text was stale (its PR was already merged). Change: write the note in the session-note shape, with one `Next:` line taken from git or the platform.
- 0005 ignores `.git/info/exclude`. A project can keep private legacy data out of git that way, and the moved paths no longer match on other machines. Change: rewrite exclude entries and warn about private data.
- `workflow_track` was retired, but no migration removes it. Change: one migration for retired settings that reads its list from the settings defaults. Related: `workflow_repo` holds one machine's path inside a shared file, so it belongs in an untracked local file.

### 8. PR and CI (retro)
- `repo-facts` put the refit PR on the detail track (1456 lines, "code"), mostly file moves plus toolbox-owned copies. That triggered the explainer and the full review. Change: leave files listed in the distribute manifest out of the code count, and give refit PRs their own track.
- A docs-only PR ran the project's full .NET build, so an unrelated advisory blocked it. Change: the CI template honours `ci.skip_docs` (a path filter keyed on `code_pattern`). This is P4's "CI skip-docs template" slice, so seed it at refit too.
- The PR's CI watch stopped after 1 try instead of 3. Check the retry count in `ci.md` and `ci-watch`.

### Already in the home inbox
- The `briefs.md` template names toolbox-only paths.
- `platform.md` has a dead relative link.
- `notes_paths` and `defaults.md` still say `workspace/specs/`.

## What I might change

A follow-up slice before the next refit (P4-b2 "Refit alignment", or new P4-b tickets 10 and up):
1. An opening review (differences, explainer, grill on what to keep), with the "align fully?" default inside it.
2. The rules comparison, as part of that review.
3. Alignment-audit subagent and grill.
4. `decisions.md`.
5. Version-last rule.
6. Dry-run hunks.
7. Doc-search steps in the migrations, plus migrations for layout adoption and retired settings.
8. A refit PR track.

The CI retry check and the three inbox bugs can go through the small-change lane.
