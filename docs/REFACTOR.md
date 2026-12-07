# Refactor backlog

The one refactor backlog. Phase-end `/thermo-nuclear-code-quality-review` adds entries; the next phase schedules them. One entry per finding, ordered by severity within each review. Remove an entry when its fix is merged (the PR is the record).

Entry shape: `### <severity>: <title>`, then Where, Problem, Why it matters, Fix (the smallest one), Size (S/M/L).

## P1 Move to home (review 2026-12-02)

Three of the twelve findings were fixed with the backlog's first PR (the two `note:` lines, the hard-coded LOG and note paths, `main_branch` as two sources of truth). Scheduling (P1 roadmap refresh, 2026-12-03): the two High entries were fixed in P2-j Refactor highs and removed; the unneeded fetches in P2-k (fixed and removed); the shared test harness with P2-c Toolbox CI; the rest when their module next changes.

### Medium: distribute's target policy is scattered through one 200-line `main()`

- **Where:** `skills/distribute/distribute.sh`, `main()` and `wanted()`, `stage_toolbox()`.
- **Problem:** home and global differ in five things (where skills go, which tiers and script folders are taken, Pocock or not, the junction, `workflow-repo.txt` and the legacy "adopted" rule). These are tested as `[ "$target" = home|global ]` in eight places across the eight numbered steps. `stage_toolbox` also reads the global `$version` (which step 3 saves, overwrites and restores around the call) and uses its third argument both as a filter and as the "this is a beta branch" flag.
- **Why it matters:** the roadmap's design was "one plan-then-apply core with a policy per target", and P4 adds a project target (Install-Workflow, refit). With the policy written as scattered branches, a third target touches every step.
- **Fix:** right after argument parsing, set the policy once as plain variables (`skills_dir`, `take_pocock`, `take_script_folders`, `make_junction`, `stamp_repo_file`, `adopt_legacy`) in one `case "$target"`. The steps then read the variables, not the target name. Pass the version and a `beta`/`main` mode to `stage_toolbox` as explicit arguments. Split `main()` along its numbered steps (stage, plan, apply, junction) while doing it.
- **Size:** M


### Low: Install-Workflow's `core` list duplicates the `tier: core` frontmatter

- **Where:** `tools/Install-Workflow.ps1`, the `core` expansion.
- **Problem:** the core skill names are hard-coded (P1 added `save-session` and `idea` by hand), while distribute reads `tier: core` from each `SKILL.md`. The list also leaves out the script folders the core skills now call (`session-facts`, `repo-facts`, `settings`), so a project install runs the skills on their fallback paths.
- **Why it matters:** two lists of core skills, and the next core skill or script folder will be missed again.
- **Fix:** when P4 Refit moves Install-Workflow onto the distribution module, select by `tier: core` plus the script folders those skills need. Until then, add a comment pointing at the frontmatter as the source.
- **Size:** S (the real fix lands with P4 Refit)

## P2-a Guides (2026-12-03)

### Low: the settings keys live in two places, so CUSTOMISING.md is hand-written

- **Where:** `docs/agents/workflow-settings.md` and `templates/docs/agents/workflow-settings.md` (about 30 keys); `skills/settings/defaults.md` (9 keys); `CUSTOMISING.md`.
- **Problem:** only the Checks, PR track and `log_file` keys have a toolbox default in the defaults file. Every other key's default is written in the setup template and again in the `CUSTOMISING.md` table. The page can only be kept in step by a test (`skills/settings/test.sh` checks that each defaults key has a row), not generated.
- **Why it matters:** a default changed in one place and not the other is silent for every key outside the defaults file.
- **Fix:** move the remaining `workflow-settings.md` keys and their defaults into `skills/settings/defaults.md` (a heading per group), let `setup-workflow` read them from there, then generate the `CUSTOMISING.md` table from the defaults file.
- **Size:** M

## P2 session lanes (2026-12-03)

### Low: distribute installs each skill's `test.sh`

- **Where:** `skills/distribute/distribute.sh` (copies each skill folder whole with `cp -R`).
- **Problem:** the fixture tests (`skills/*/test.sh`) are installed into home and global skill folders. Since `chore/test-lib` they source `../../tools/test-lib.sh`, which no install has, so an installed copy can't run.
- **Why it matters:** dead files in every install, and a reader of an installed skill folder may try to run one.
- **Fix:** distribute skips `test.sh` (and any other test-only file a folder names), with a fixture case.
- **Size:** S

## P2-g first `/map-repo` run on the toolbox (2026-12-03)

15 drift items in `docs/agents/repo-map.md`, grouped.

### Low: index `README.md` files outside `skills/` break the naming rule

- **Where:** `beta/README.md`, `docs/adr/README.md`, `notes/README.md`, `workspace/research/README.md`, `examples/poreader/README.md`.
- **Problem:** decision 43 point 6 allows UPPERCASE only for well-known root files and `docs/LOG.md`; `map-repo` already exempts `skills/**/README.md`.
- **Fix:** either allow `README.md` as a folder index everywhere (a `map-repo` exemption plus a line in decision 43's successor ADR), or rename them. Allowing is the smaller change.
- **Size:** S

### Low: UPPERCASE seeds and names in `templates/docs/`, `docs/REFACTOR.md`, `notes/trials/_template.md`

- **Where:** `templates/docs/HANDOFF.md`, `PLAN.md`, `STATUS.md`, `templates/docs/phases/P-NN.md`; `docs/REFACTOR.md`; `notes/trials/_template.md`.
- **Problem:** the state-file seeds and `REFACTOR.md` are UPPERCASE by convention (like `LOG.md`); `_template.md` and `P-NN.md` are placeholders, not slugs.
- **Fix:** add these conventions to the exemptions (`docs/*.md` state files, `_template.md`, `P-NN.md`), or rename when P4 refit reworks the templates.
- **Size:** S

### Low: folders off the layout: `docs/explainers/`, `examples/`, `presets/`

- **Where:** `layout.tsv` (toolbox and project rows).
- **Problem:** `docs/explainers/` is `/pr-explainer`'s output folder in every project, but no layout row names it; `examples/` isn't in decision 43 point 5's list; `presets/` goes in P4.
- **Fix:** add a `docs/explainers` row (`all`, not loaded); move or drop `examples/`; leave `presets/` to P4.
- **Size:** S

Also seen on the run: `workspace/specs/p2-b-evidence/` is live and due for `workspace/archive/specs/`.

## P2-d Hooks review (2026-12-04)

From the standards review of home's move onto the template hooks (home #18), filed by the first idea batch.

### Low: the template hooks copy their settings and allow-list code

- **Where:** `templates/.githooks/pre-commit` and `templates/.githooks/pre-push`.
- **Problem:** both hooks carry the same `setting()` reader for `workflow-settings.md`, the same guarded-branch resolution (`origin/HEAD`, else `main_branch`, else `main`), the same `main_paths_file` load and prefix match, and the same refusal-message formatting. `pre-push` also runs two unrelated checks (guarded branch, private terms) in one ~100-line script.
- **Why it matters:** a change to the settings format or the guard rule must be made twice, the same way, and every project carries both copies.
- **Fix:** move the shared parts into one sourced helper next to the hooks (for example `.githooks/lib.sh`), copied with them by the installer; `githooks-test.sh` keeps covering both hooks unchanged.
- **Size:** S
- **Scheduled:** roadmap P3-a Refactor highs 2 (the architecture review found the hooks' rules also differ from `parse.awk` and `repo-facts`).
- **Fixed:** P3-a Refactor highs 2 (both hooks now source the policy module's `policy.sh`, `parse.awk` and `defaults.md`); remove this entry when the PR merges.

## P2 architecture review (2026-12-04)

`/improve-codebase-architecture` over the shared script folders. Candidates 1 and 2 are scheduled as roadmap P3-a, 5 in P3-c, 3 and 4 in P4 Refit and migrations; only the unscheduled one is filed here.

### Low: the map frontier lives in session-facts

- **Where:** `skills/session-facts/session-facts.sh` `maps()` (lines 115-137).
- **Problem:** working out a wayfinder map's frontier (Status, Blocked by) is not session state; it sits in session-facts only because `/start-session` reads its output.
- **Why it matters:** map tests ride on session fixtures, and session-facts' interface grows with every map rule.
- **Fix:** move the frontier into its own small module (or wayfinder's), with session-facts printing its line.
- **Size:** S

## P2 phase review (2026-12-04)

Bounded thermo-nuclear review over the P2 diff (`ef2e8f6..f4caad5`, sh scripts and tests). No High; nothing blocks P3.

### Medium: distribute's lint gate lets skills through when lint-skills fails

- **Where:** `skills/distribute/distribute.sh` `lint_tree` (lines 135-149).
- **Problem:** lint-skills' exit status and stderr are thrown away, and its human-readable lines are matched by a regex; a crash, exit 2 or a reworded message refuses nothing and the run exits 0.
- **Why it matters:** the refusal P1-e promised fails silently, and two tools now depend on lint's display text.
- **Fix:** a machine-readable lint mode (`--tsv`: `folder<TAB>message`); distribute treats any exit other than 0 or 1 as a failed source.
- **Size:** S
- **Fixed:** 2026-12-04 on branch fix/distribute-lint-gate (remove this entry when it merges)

### Medium: repo-facts adapters take their inputs through globals

- **Where:** `skills/repo-facts/repo-facts.sh` lines 104-113, 166, 183.
- **Problem:** `*_create` reads `$base $head $title $body` set by `pr_create`, `*_branch_prs` reads `$branch` set by `summary`; called as `"${platform}_create"`, so no call site greps.
- **Why it matters:** a third adapter (P3-c's override) must find the inputs by reading code.
- **Fix:** pass arguments explicitly, one comment line per adapter naming them. Fold into P3-c.
- **Size:** S

### Medium: lint-skills misses a session-project paragraph missing from the first skill

- **Where:** `tools/lint-skills` lines 122-128; `tools/lint-skills-test.sh` 65-67.
- **Problem:** an empty paragraph in `save-session` makes `end-session` the baseline, so the missing one is never reported; if all three lose it the check passes.
- **Why it matters:** the check that keeps the copies equal does not catch deletion.
- **Fix:** report a missing paragraph as its own problem, with a test case. (Moot once P4 deletes the fallback prose.)
- **Size:** XS

### Low: pre-push skips merge commits' own changes

- **Where:** `templates/.githooks/pre-push` line 71.
- **Problem:** `git diff-tree -r` without `-m`/`--cc` prints nothing for a merge, so edits made while resolving a merge on the guarded branch pass the allow-list.
- **Fix:** `--cc` (or `-m --first-parent`) and a merge case in `githooks-test.sh`. Fold into P3-a.
- **Fixed:** P3-a Refactor highs 2 (`policy_check` reads a merge with `--cc`; merge cases in `githooks-test.sh`); remove this entry when the PR merges.
- **Size:** XS

### Low: session-facts' main guard is off when the main branch can't be found

- **Where:** `skills/session-facts/session-facts.sh` line 245.
- **Problem:** `default-branch` failing sets `main=-`, so `save` and `fold` would commit on a `develop` default without `origin/HEAD`.
- **Fix:** die in `write_facts` when `default-branch` fails. Fold into P3-a's branch-policy module.
- **Fixed:** P3-a Refactor highs 2 (`write_facts` dies when `default-branch` finds no main branch); remove this entry when the PR merges.
- **Size:** XS

### Low: the toolbox hard-codes the owner's `../home` folder

- **Where:** `skills/map-repo/map-repo.sh` line 140; `templates/.githooks/pre-push` line 43.
- **Problem:** a project user with a sibling folder named `home` gets its skills or terms picked up silently.
- **Fix:** read the path from a setting or environment variable (`PRIVATE_TERMS`, `--skills` exist) and drop the default.
- **Size:** S

### Low: map-repo starts one awk per folder and renders twice

- **Where:** `skills/map-repo/map-repo.sh` lines 192-199, 247-290.
- **Problem:** a process per folder to join readers; `render()` overwrites a global and may run twice to keep the header stable.
- **Fix:** join readers in the existing awk; compare old and new with the header line removed, render once.
- **Size:** S

### Low: `hooks: off` compares paths as text

- **Where:** `skills/repo-facts/repo-facts.sh` line 270.
- **Problem:** `./.githooks`, `.githooks/` or an absolute path all report `hooks: off`.
- **Fix:** resolve both to full paths before comparing; add a test case.
- **Size:** XS
