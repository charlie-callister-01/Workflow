# Refactor backlog

The one refactor backlog. Phase-end `/thermo-nuclear-code-quality-review` adds entries; the next phase schedules them. One entry per finding, ordered by severity within each review. Remove an entry when its fix is merged (the PR is the record).

Entry shape: `### <severity>: <title>`, then Where, Problem, Why it matters, Fix (the smallest one), Size (S/M/L).

## P1 Move to home (review 2026-12-02)

Three of the twelve findings were fixed with the backlog's first PR (the two `note:` lines, the hard-coded LOG and note paths, `main_branch` as two sources of truth). Scheduling: the settings parser and the unneeded fetches with P2-b Evidence; the platform adapters before P3's `pr-facts`, `sync-main` and `ci-watch`; the shared test harness with P2-c Toolbox CI; the rest when their module next changes.

### High: repos-registry keeps a second settings parser

- **Where:** `skills/repos-registry/repos-registry.sh`, `kv()`; `skills/settings/settings.sh`, `parse()`.
- **Problem:** `kv()` re-implements the `- key: value` line rules (backticked values, `# comment` stripping, `<placeholder>` as unset). Its own comment says it "mirrors repo-facts' setting() parsing until the P1-i settings resolver replaces both"; P1-i shipped and the copy stayed. The copies have already drifted (`^[-*] +` against `^[-*][ \t]+`; key matched by prefix against a key regex; `kv` can scope to a `## ` section, `parse` can't).
- **Why it matters:** the settings module was built to be the one reader of settings lines (decision 0020, one home per fact). A change to the line format now has to be made twice, and a mismatch shows up only as a wrong `version` or `track` column in `status`.
- **Fix:** move the line rule into one awk file in the settings folder (e.g. `skills/settings/parse.awk`, with an optional section variable) used by `settings.sh parse()` and by `repos-registry kv()`. repos-registry still feeds it text from `git show <ref>:<file>` (it reads other repos at a ref, which `settings get` can't). Delete the stale comment.
- **Size:** M

### High: platform adapters are case statements spread over three functions

- **Where:** `skills/repo-facts/repo-facts.sh`, `prs()`, `pr_state()`, `pr_create()`, `list_with()`.
- **Problem:** each function has its own `case "$platform" in github) ... azure) ...` with its own sign-in check (`gh auth status` / `az account show`, written four times), and `pr_state()` re-implements `list_with()`'s capture-format-or-report-first-error block inline. The adapters exist only as scattered branches.
- **Why it matters:** P3 Shipping adds `pr-facts`, `sync-main` and `ci-watch` through these same adapters (roadmap P3). Each one adds another two-way case and another sign-in check, so the file grows branch by branch.
- **Fix:** one function per adapter operation, chosen once: `resolve_platform` also checks sign-in and sets `$why`; then `github_open_prs`, `github_branch_prs`, `github_create` and the `azure_` twins hold only the CLI call. `prs`/`pr_state` become one shared `run_listing <label> <formatter> <adapter fn>` (generalising `list_with`), with no `case` left outside the adapter selection.
- **Size:** M

### Medium: session-facts fetches and lists PRs when it only needs the branch

- **Where:** `skills/session-facts/session-facts.sh`, `write_facts()` and `read_facts()`; `skills/open-pr/SKILL.md` steps 1 and 2.
- **Problem:** `save` and `fold` call `repo-facts summary` (a `git fetch`, a sign-in check and two platform PR listings) just to learn `branch` and `main_branch`. `/open-pr` fetches in step 1, then runs a full `session-facts` read in step 2 (a second fetch plus the same platform calls) only to get the `check:` line.
- **Why it matters:** every save, fold and PR pays for network calls whose output is thrown away, and a slow or failed platform call delays a write that does not need it. Repeated work in the orchestration, not just slowness.
- **Fix:** in `write_facts`, take the branch from `git symbolic-ref --short -q HEAD` and the main branch from `repo-facts <path> default-branch` (no fetch, no platform). Let `session-facts` pass `--no-fetch` through to repo-facts, and have `/open-pr` step 2 use it.
- **Size:** S

### Medium: distribute's target policy is scattered through one 200-line `main()`

- **Where:** `skills/distribute/distribute.sh`, `main()` and `wanted()`, `stage_toolbox()`.
- **Problem:** home and global differ in five things (where skills go, which tiers and script folders are taken, Pocock or not, the junction, `workflow-repo.txt` and the legacy "adopted" rule). These are tested as `[ "$target" = home|global ]` in eight places across the eight numbered steps. `stage_toolbox` also reads the global `$version` (which step 3 saves, overwrites and restores around the call) and uses its third argument both as a filter and as the "this is a beta branch" flag.
- **Why it matters:** the roadmap's design was "one plan-then-apply core with a policy per target", and P4 adds a project target (Install-Workflow, refit). With the policy written as scattered branches, a third target touches every step.
- **Fix:** right after argument parsing, set the policy once as plain variables (`skills_dir`, `take_pocock`, `take_script_folders`, `make_junction`, `stamp_repo_file`, `adopt_legacy`) in one `case "$target"`. The steps then read the variables, not the target name. Pass the version and a `beta`/`main` mode to `stage_toolbox` as explicit arguments. Split `main()` along its numbered steps (stage, plan, apply, junction) while doing it.
- **Size:** M

### Low: the session-project paragraph is copied into three skills

- **Where:** `skills/save-session/SKILL.md`, `skills/end-session/SKILL.md`, `skills/open-pr/SKILL.md` (opening paragraph); `skills/start-session/SKILL.md` step 0 (a variant).
- **Problem:** "the repo named in the conversation; else the current folder if it has `docs/agents/workflow-settings.md`; else ask. Never guess... first line `Session project: ...`... `git -C <path>`", plus the "script folder next to this skill's folder" sentence, is restated word for word.
- **Why it matters:** one rule in three copies. A change (for example, resolving a `short` from the registry, as `/start-session` already does) has to be made three times and will drift.
- **Fix:** keep one wording, the same in each skill (it must stay inline: the model applies it before reading anything). Check all three against one line in the session-facts README when any one changes. Don't add a shared file the skills must load.
- **Size:** S

### Low: repos-registry filters `--only` twice

- **Where:** `skills/repos-registry/repos-registry.sh`, the output section.
- **Problem:** one awk pass checks that the name or short exists, then the output loop lowercases every row's name and short with `tr` and filters again.
- **Why it matters:** two places hold the same match rule (case-insensitive name or short, `-` as no short), and the loop runs two `tr` subshells per row.
- **Fix:** one awk pass writes the matching rows to `$tmp/rows` (or fails with the "no repo named" message when there are none); the loop prints whatever is left.
- **Size:** S

### Low: settings module has repeated work and a special case

- **Where:** `skills/settings/settings.sh` (`in-force`, argument parsing); `skills/repo-facts/repo-facts.sh` `setting()`.
- **Problem:** `in-force` parses `defaults.md` a second time though `$all` already holds it, and pulls in settings-file keys only when they match `^pr\.`, a rule that is not in the README. Arguments go through `eval "p$n=\$a"`. repo-facts spawns `settings.sh` once per key (`track` up to four times), and each spawn re-runs `git rev-parse` and re-parses all three files.
- **Why it matters:** the `pr.` rule is hidden policy in a shared module. The `eval` is the only one in the scripts.
- **Fix:** take the defaults keys from `$all` (`$1 == "defaults"`); write the `pr.` rule in the README or turn it into a list in `defaults.md`; replace the `eval` with `set --` positional handling. Leave the per-key spawning until it is measured as slow.
- **Size:** S

### Low: the five test.sh files each carry their own harness

- **Where:** `skills/distribute/test.sh`, `repo-facts/test.sh`, `repos-registry/test.sh`, `session-facts/test.sh`, `settings/test.sh`.
- **Problem:** `ok`, `bad`, `check`, `git_`, `run`, `rc` and `has` are redefined in each file, and they have drifted (`has` is `grep -qx` in one, `-qxF` in another; `settings/test.sh` uses its own `expect` style; only some `check`s print out/err on failure).
- **Why it matters:** fixes to the harness (for example, printing stderr on failure) reach one module's tests and not the others.
- **Fix:** one `tools/test-lib.sh` (tests only run in the toolbox, so it need not be installed) sourced by each `test.sh`; move `settings/test.sh` onto it.
- **Size:** S

### Low: Install-Workflow's `core` list duplicates the `tier: core` frontmatter

- **Where:** `tools/Install-Workflow.ps1`, the `core` expansion.
- **Problem:** the core skill names are hard-coded (P1 added `save-session` and `idea` by hand), while distribute reads `tier: core` from each `SKILL.md`. The list also leaves out the script folders the core skills now call (`session-facts`, `repo-facts`, `settings`), so a project install runs the skills on their fallback paths.
- **Why it matters:** two lists of core skills, and the next core skill or script folder will be missed again.
- **Fix:** when P4 Refit moves Install-Workflow onto the distribution module, select by `tier: core` plus the script folders those skills need. Until then, add a comment pointing at the frontmatter as the source.
- **Size:** S (the real fix lands with P4 Refit)
