# P4-c Refit alignment

Status: ready-for-agent
Notes: agreed 2026-12-21 (grilling, five rounds, Q1-Q27), revised the same day after a thermo-nuclear plan review (R1-R10, grilled as Q28-Q40).
Roadmap: P4 Refit alignment, after P4-b and before Seeds. From: the first real refit ([findings](../../research/2026-12-21-fitness-app-refit-findings.md)); P4-b ([spec](../p4-b-refit-migrations/spec.md)); [0012](../../../docs/adr/0012-refit-updates-with-migrations.md) as amended by [0027](../../../docs/adr/0027-refit-mechanics-in-sh-no-start-session-line.md).

## Why

P4-b's real run (Fitness-App, `61d2625` to `80c0453`, PR #38) worked, but the owner had to steer it well past the skill:
- The owner wanted full alignment with the toolbox; the update path offered a light merge, and its recommendations leaned "keep the project's way".
- The layout change (plan into phases, specs moved) was improvised.
- No step checked that the project matched the toolbox. An audit the owner asked for found about 25 issues after every skill check had passed.
- The decisions were written down nowhere.
- Migrations fixed settings but left the old names in the docs.
- The dry run could not show the conflicts.
- The pull request landed on the detail track because of file moves and toolbox-owned copies.

The next refit, of the second primed personal project, would hit every one of these. So would every later refit, now that Seeds and Routing will add migrations of their own.

## What it is

One refit flow for every project:

1. **Audit:** the rows go into a record, `refit.md`.
2. **Explainer and grill:** the owner decides each row, with "align fully?" as the default.
3. **Migrations:** one commit each.
4. **`distribute`:** owned files and template merges.
5. **Audit again**, then one commit of alignment fixes.
6. **`workflow_version`:** set in the last commit.
7. **`/open-pr`.**

Every rule lives in the tool that owns it, and the skill only orders the steps.

1. **`/align-audit`, one mode.** A new global skill. It compares a project with the toolbox (templates, presets, skills, settings defaults, migrations) and reports the **open differences**: rows with no recorded decision, plus rows decided "align" that still differ.
   - **First run:** the record is empty, so this is the opening review.
   - **Run after the refit:** kept rows are silenced. What remains is either new or a decision that was never carried out.
   - **Between refits:** it works on any project, with no flag.
   - **How it works:** a review subagent on its default model works through a **checklist** that grows with each refit, then does a free pass. The checklist starts from the Fitness-App findings:
     - each piece of state in one place;
     - every spec has a `Status:` line;
     - every ticket has a `## Check`;
     - no retired settings;
     - `AGENTS.md` matches the template;
     - no old names;
     - no toolbox-only paths;
     - links resolve.
   - **Then:** the owner is grilled on the findings. Agreed fixes go in one commit, and kept rows are recorded.
2. **One record, `workspace/refit/refit.md`.** One table with one row per difference: `# | area | difference | project (path) | toolbox (path) | recommend | decision | setting | commit`. A short header above it holds the run's facts (from and to version, date, the "align fully?" default).
   - **The audit** adds rows, matching an existing row by area and paths, and never adds a duplicate.
   - **The grill** fills `decision` (`align`, `keep` or `merge: <note>`).
   - **Each step** fills `commit`.
   - **After the merge**, the file moves to `workspace/archive/refit/<date>/`.

   It replaces `analysis.md`, `grill-brief.md` and the planned `decisions.md`.
3. **Kept choices are settings.** A choice that has to outlast the refit is written as a setting in `workflow-settings.md`, and the record's `setting` column names it. A migration the owner may decline reads its setting in its `Check:`. `refit.sh` does not change: a migration is pending only when its Check fails.
4. **`merge_one` in the shared `distribute` library.** One function: base, ours and theirs in; one output file out, clean or conflicted. It evens out line endings before `git merge-file`, and the result keeps the project file's own line endings, CRLF or LF.
   - **On a dry run**, the output goes to a temp folder and the conflict hunks are printed.
   - **On a real run**, the output goes to `workspace/refit/update/`.

   `distribute.sh` only chooses the folder.
5. **`doc-check`, a new shared script folder.** One definition of **live docs**: tracked markdown, excluding the LOG and archive folders.
   - `doc-check links [<path>]`: relative markdown links resolve.
   - `doc-check names <term>...`: lists live-doc lines that still mention a term.

   `refit.sh` exports the script's location to migration Checks.
6. **Retired settings.** A `[retired]` kind in the settings defaults, with a reason (`replaced by ...`). `settings.sh <repo> retired` lists any present, and reading a retired key as a value is an error. `workflow_track` is the first one. There is also a new `layout` key: `[phases|own]`.
7. **Migrations.**
   - **0004 and 0005 tightened in place:**
     - their Checks call `doc-check names`;
     - 0004 writes its session note in `save-session`'s shape, with one `Next:` line taken from git or the platform;
     - 0005 rewrites `.git/info/exclude` entries and warns about private data.
   - **New 0008, phase layout:** the plan goes into `PLAN.md` plus phase files, specs into `workspace/pNN-<slug>/`. Its Check passes when `layout: own` is set or the layout exists. It asks the owner how to split the phases.
   - **New 0009, retired settings:** removes what `settings.sh retired` lists. Its Check passes when nothing is listed.
   - **Two new rules** in the migrations README and template:
     - a migration may be tightened later, its Check stays safe to re-run, and a new number is for a new change only;
     - a migration that renames or retires something calls `doc-check names` with the old names.
8. **The code count in `repo-facts`.** For every pull request, files listed in the `distribute` manifest and pure renames do not count as code. A refit pull request therefore lands on notes or fast by itself. There is no refit track and no branch-name rule. The `pr.track.notes_paths` default, and the hooks' defaults, change from `workspace/specs/` to `workspace/`.
9. **`refit-workflow`, one flow.** The merge path folds in. The only switch is `--base <workflow_version>` when the project has one.
   - **The branch** is `chore/workflow-refit`. Its first commit carries `refit.md` and a session note in `save-session`'s shape. Each stage's commit rewrites the note's `Next:` line, so home's status (#194) shows the refit's stage and never disagrees with git.
   - **The grill** goes through `grilling`: a short explainer first, then rounds. The skill says to run from home, where `grilling` is installed.
   - **Smaller fixes:**
     - the session project is resolved as `start-session` does;
     - the start shows the CHANGELOG lines and the commit count only;
     - every edited file keeps its own line endings.
   - **The skill holds:** the order of the steps, the tool for each, a one-line *why* per step and one verification table. It holds no rule another tool owns. It stays within the current word budget, and the budget is lowered to whatever it lands at.
10. **Template fixes** the audit would otherwise flag in every project:
    - `briefs.md` names toolbox-only paths (use the `plan_file`, `phase_file` and `ideas_file` wording);
    - `platform.md`'s relative link only works inside the toolbox (use an absolute URL or drop it).

## User stories

1. As the owner, I want every refit to open with a review of the actual differences, so that I choose what to keep with the real rows in front of me.
2. As the owner, I want a short explainer before the grill, so that I understand what the differences mean before I decide.
3. As the owner, I want one "align fully with the toolbox?" question to set the default recommendation, so that I don't override the agent on every row.
4. As the owner, I want to keep any single row my way even after choosing "align", so that alignment never forces a convention on me.
5. As the owner, I want the grill to run in rounds in the same session, so that I don't have to stop and retype a command halfway through.
6. As the owner, I want every decision written to one record with the commit that carried it out, so that the refit is reviewable after the conversation is gone.
7. As the owner, I want a "keep" that matters later stored as a setting, so that the next refit and other skills respect it without re-asking.
8. As the owner, I want a closing audit that finds leftovers and decisions that were never carried out, so that I don't have to ask for an audit myself.
9. As the owner, I want to run the audit on a project between refits, so that drift is caught without a full refit.
10. As the owner, I want the audit's checklist to grow with each refit, so that a mistake found once is checked every time.
11. As the owner, I want the dry run to show the actual conflict hunks, so that I can answer the conflicts before anything changes.
12. As the owner, I want merges to keep each file's line endings, so that a CRLF project doesn't conflict on every line or end up with mixed endings.
13. As the owner, I want migrations to fix the docs that mention an old name, not just the settings, so that no `.scratch`, STATUS or HANDOFF references survive a refit.
14. As the owner, I want 0004 to write a session note that `/start-session` can read, with a current `Next:` line, so that the carried-over next step isn't stale.
15. As the owner, I want 0005 to handle `.git/info/exclude`, so that private data stays out of git on every machine after the move.
16. As the owner, I want retired settings removed by one migration that reads a canonical list, so that a future retirement needs one line, not a new migration.
17. As the owner, I want a project not on the phase layout to show it as pending, unless I chose to keep my layout, so that layout adoption is a normal migration rather than improvised work.
18. As the owner, I want `workflow_version` set only after every other commit, so that the version never claims more than the branch holds.
19. As the owner, I want the refit branch's session note to track the stage, so that home's status table shows where an unfinished refit is and a cleared session can resume.
20. As the owner, I want a refit pull request to land on a light track, so that toolbox-owned copies and file moves don't trigger an explainer and a full code review.
21. As the owner, I want any pull request that only moves files to count as no code, so that archiving a phase is cheap to review.
22. As the owner, I want spec-only pull requests in `workspace/pNN-<slug>/` to land on the notes track, so that the notes default matches where specs now live.
23. As the agent running a refit, I want one flow whatever the project's state, with one switch, so that I can't follow the wrong path.
24. As the agent running a refit, I want the skill to name the tool for each step and say why it matters, so that I handle surprises without guessing.
25. As the agent writing a migration Check, I want `doc-check names` to know what live docs are, so that history in the LOG and archive never fails a Check.
26. As the agent auditing, I want `doc-check links` and `settings.sh retired` as plain commands, so that the mechanical checks are exact and the review pass covers the rest.
27. As a toolbox maintainer, I want each rule in exactly one tool, so that a toolbox change can't leave the skill's prose stale between rare refits.
28. As a toolbox maintainer, I want `distribute.sh` to stay under 500 lines, so that the merge mechanics stay in one testable function.
29. As a toolbox maintainer, I want the refit skill within its word budget, with the budget lowered after, so that it can't grow its copies back.
30. As a toolbox maintainer, I want Seeds and Routing migrations to inherit the tightening, doc-search and declinable-setting rules, so that later migrations are right first time.

## Decisions

1. **New slice P4-c**, not tickets added to P4-b (Q1). P4-b closes with ticket 08 resolved, and its findings are this slice's input.
2. **Every refit opens with a review, an explainer and a grill** (Q2, Q3, owner 2026-12-21). It is one flow, and the grill runs in the same session through `grilling`.
3. **`/align-audit` is a global skill with one mode** (Q4, Q15 to Q17, Q22, R2): open differences against the record. Its subagent keeps the default model, and fixes are made in the main session.
4. **One record, `refit.md`** (Q10, R5), filled in stages and archived after the merge.
5. **Kept choices that must last are settings, and `refit.sh` does not change** (Q7, R3). The rule for later migrations: a migration the owner may decline has a setting, and its Check reads it.
6. **`merge_one` in the shared library** (Q12, R8). `distribute.sh` stays under 500 lines.
7. **`doc-check` with `links` and `names`, one live-docs definition** (Q24, Q26, R6). Wiring it into project hooks or CI waits for the CI skip-docs template slice.
8. **A `[retired]` settings kind and `settings.sh retired`** (Q9, R7). `workflow_repo` moving to an untracked local file is out of scope and goes to the ideas list.
9. **Migrations may be tightened in place; a new number is for a new change** (Q8, R9).
10. **No refit track** (Q13, Q25, R4). Manifest files and pure renames are left out of the code count for every pull request, and the `notes_paths` default becomes `workspace/`.
11. **One refit flow, the merge path folded in** (Q35). The switch is `--base`, and the branch is `chore/workflow-refit`.
12. **The session note moves with each stage's commit** (Q27, R10). There are no separate note commits.
13. **The skill orders the steps and holds no copied rules** (Q14, Q38, R1). It stays within its current word budget, lowered after. The *why* line per step stays, because refits are rare and unfamiliar.
14. **The second refit target is the second primed personal project, not named here** (Q6, Q18). It waits for this slice and is its real-run ticket.

## Tickets

One file per ticket in `03-tickets/` (`/to-tickets`). Tickets 01 to 04 have no blockers and can run in parallel.

| # | Ticket | Depends on |
|---|---|---|
| 01 | `merge_one` in the shared `distribute` library: line endings evened out and restored; the dry run prints conflict hunks from temp previews; `distribute.sh` under 500 lines | - |
| 02 | `doc-check` script folder: `links`, `names`, one live-docs definition; README, `test.sh` | - |
| 03 | Settings: `[retired]` kind, `settings.sh retired`, reading a retired key is an error, `workflow_track` retired, `layout: [phases\|own]` | - |
| 04 | `repo-facts` code count: manifest files and pure renames excluded; `notes_paths` default and hooks defaults changed to `workspace/` | - |
| 05 | `/align-audit` (global): one mode, the `refit.md` format and row matching, the checklist seeded from the findings, grill and one fixes commit | 02, 03 |
| 06 | Migrations and templates: 0004 and 0005 tightened; tightening and doc-search rules in the README and template; 0008 phase layout (`layout`); 0009 retired settings; `refit.sh` exports the `doc-check` path; `briefs.md` and `platform.md` fixes | 02, 03 |
| 07 | `refit-workflow` as one flow: `chore/workflow-refit`, `refit.md` and the session note per stage, grill via `grilling`, smaller fixes, within its word budget (lowered after) | 01, 05, 06 |
| 08 | Real run: refit the second primed personal project (`ready-for-human`) | 01-07 |

## Testing decisions

- **Seams.** These are the existing ones: each shared script folder's fixture `test.sh`, run as `sh skills/<folder>/test.sh`, which tests the command line from outside on fixture repos. There are no new seams. `doc-check` gets its own folder and suite, like every script folder since 0024.
- **Good tests check behaviour, not internals:**
  - what a command prints and its exit code;
  - the files it writes;
  - whether a project's migration Check passes.

  They don't test internal functions or the exact wording of prose.
- **Which suites:**
  - `distribute`: `merge_one` through the dry run and real run, with CRLF against LF, clean and conflicting.
  - `doc-check`: links and names, with LOG and archive ignored.
  - `settings`: `retired` and the `layout` kind.
  - `repo-facts`: a pull request of moves and owned files lands on notes or fast, and a code change still lands on detail.
  - `refit`: the doc-check path reaches Checks; 0004, 0005, 0008 and 0009 Checks on fixture projects, including `layout: own`.
- **Prior art:**
  - `skills/distribute/test.sh` for fixture projects and `--base` merges;
  - `skills/refit/test.sh` for migration Checks;
  - `skills/repo-facts/test.sh` for track cases;
  - `skills/settings/test.sh` for kinds;
  - `tools/lint-skills` for skill budgets.
- **Skills** (`/align-audit`, `refit-workflow`) are checked by lint and by the real run, not by fixtures.

## Check

Check: `sh skills/distribute/test.sh`, `sh skills/doc-check/test.sh`, `sh skills/settings/test.sh`, `sh skills/repo-facts/test.sh`, `sh skills/refit/test.sh` and `sh tools/lint-skills` pass, with `refit-workflow` within its budget (the budget lowered to its new count); `wc -l < skills/distribute/distribute.sh` is under 500. `/align-audit` on Fitness-App finds no difference the owner did not settle in its first refit; anything it finds is fixed, either in a small Fitness-App pull request or as a checklist false alarm in the audit. Then the real run on the second primed personal project opens one pull request with:
- `refit.md`, with a decision on every row and a commit on every align row;
- one commit per migration;
- one alignment-fixes commit;
- `workflow_version` in the last commit;
- a light track (notes, fast or code-fast; ticket 09 made the code count code lines only);
- `refit.sh pending` empty;
- `doc-check links` clean apart from links the owner kept (`align.keep`).

The project's name appears nowhere in this repo.

## Done when

- [ ] The Check above passes and its output is in the PRs.
- [ ] The second project's refit pull request is open for the owner.
- [ ] Roadmap row P4-c marked done. A short ADR records decisions 3, 5, 10 and 11: the one-mode audit, kept choices as settings, the code count instead of a track, and one refit flow.
- [ ] `/align-audit`'s checklist holds the lines this run added.

## Not doing

- Wiring `doc-check` into project pre-commit or CI, seeding scheduled CI and `dependabot.yml`, and skip-docs CI (CI skip-docs template slice).
- `workflow_repo` as an untracked local file (ideas list).
- The CI-watch retry count (1 try instead of 3), the Playwright line in the machine inventory, and `platform.sh` resolving its own path (small-change lane).
- Preset to seed and deleting `presets/` (Seeds).
- Making `grilling` a global install. Refits run from home.
