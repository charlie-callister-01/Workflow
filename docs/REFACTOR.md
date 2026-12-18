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

- **Where:** `beta/README.md`, `docs/adr/README.md`, `notes/README.md`, `workspace/research/README.md`.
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

## P2 architecture review (2026-12-04)

`/improve-codebase-architecture` over the shared script folders. Candidates 1 and 2 are scheduled as roadmap P3-a, 5 in P3-c (fixed by P3-c platform depth; nothing of it is left to file), 3 and 4 in P4 Refit and migrations; only the unscheduled one is filed here.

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

### Medium: lint-skills misses a session-project paragraph missing from the first skill

- **Where:** `tools/lint-skills` lines 122-128; `tools/lint-skills-test.sh` 65-67.
- **Problem:** an empty paragraph in `save-session` makes `end-session` the baseline, so the missing one is never reported; if all three lose it the check passes.
- **Why it matters:** the check that keeps the copies equal does not catch deletion.
- **Fix:** report a missing paragraph as its own problem, with a test case. (Moot once P4 deletes the fallback prose.)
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

## P3 phase close review (2026-12-11)

`/code-review max` over the P3 diff (`0c5a51a..637b9fe`: scripts, hooks, tests and the skill steps that drive them), the phase-close review from map 04. Cut short at the owner's request after the finder pass: eight finder agents over six angles plus the main reviewer's own fixture runs, with no verify pass and no sweep. **Evidence** says whether a fixture run reproduced the finding or it comes from reading the code. The findings become P4 `fix/` tickets; nothing blocks the P3 close.

### High: log-lines moves a repo's main branch and worktree before the opt-in check refuses

- **Where:** `skills/branch-commit/branch-commit.sh` line 361 (`sync_branch`, before `check_queue` at line 368); caller `skills/end-session/log-lines.sh` line 62.
- **Problem:** On a repo that has not opted in to LOG lines on `main`, `/end-session` prints "skipped" but has already fast-forwarded the local `main` and rewritten the worktree that has it checked out. branch-commit's writer loop syncs the ref and worktree (`update-ref`, `read-tree -m -u`) before `check_queue` refuses, and log-lines uses that refusal as its opt-in test.
- **Fix:** run `check_queue` before `sync_branch` moves anything, and have log-lines read the `docs/LOG.md append` opt-in itself before calling branch-commit.
- **Status:** done, PR #180 (P4-a ticket 07).
- **Evidence:** Reproduced in a fixture by the main reviewer: no `docs/LOG.md append` entry, local `main` behind `origin` and checked out; log-lines printed "skipped" (exit 3), yet `main` moved to origin's tip and a tracked file changed in the worktree. With a conflicting local edit the ref moved, the worktree did not, the index held a staged revert, and the warning was swallowed (log-lines shows branch-commit's stderr only on success).
- **Size:** S

### High: auto-merge never turns on for Azure DevOps PRs

- **Status:** done in PR #176 (adapter fixed; `tools/fakes/az` is strict, the az half of the fakes finding; the `gh` half is done too: `tools/fakes/gh` is strict, PR #181, P4-a ticket 13).
- **Where:** `skills/platform/platform.sh` line 235 (`azure_pr_automerge`); `skills/platform/test.sh` line 262.
- **Problem:** Every Azure `pr_automerge` call fails, so a docs PR with `ship.automerge.docs` on is never merged automatically. The adapter passes `--merge-strategy`, which `az repos pr update` does not have; the test asserts that flag and `tools/fakes/az` accepts any flag, so the suite stays green.
- **Fix:** use `--auto-complete true --squash true` for squash and `--squash false` for merge, and refuse `rebase`, which the CLI cannot set.
- **Evidence:** Not run against a real az. Two finders confirmed it from the `az repos pr update` reference and the azure-devops extension 1.0.12 source (no merge-strategy argument): az exits 2 with "unrecognized arguments: --merge-strategy Squash" and platform prints `? (az repos pr update failed ...)`.
- **Size:** S

### High: sweep's PRs column is "?" for every repo on Windows

- **Where:** `skills/home-kit-sweep/sweep.sh` line 74; root cause `skills/platform/platform.sh` line 55 (the same `pwd` in `skills/ci-watch/ci-watch.sh` line 21).
- **Problem:** On Windows the sweep table shows "?" in the PRs column for every repo. sweep exports `MSYS_NO_PATHCONV=1` (line 10) and calls `repo-facts prs` without unsetting it, and platform.sh normalises the repo path with `pwd` (`/c/...`), which native git.exe cannot open once path conversion is off.
- **Fix:** normalise with `pwd -W 2>/dev/null || pwd` in platform.sh and ci-watch.sh, and unset `MSYS_NO_PATHCONV` for the call at sweep.sh line 74 as status.sh line 174 does.
- **Evidence:** Reproduced by five finders: `MSYS_NO_PATHCONV=1 sh skills/repo-facts/repo-facts.sh C:/.../proj prs` printed `prs: ? (settings: not a git repo: /c/Users/.../proj)`; without the variable, `prs: 1`. Anyone who exports the variable globally hits this in every platform and ci-watch call. sweep's test stubs repo-facts, so CI never runs this path.
- **Size:** XS

### High: a push that can never succeed is reported as "retries next time" forever

- **Where:** `skills/branch-commit/branch-commit.sh` line 291 (`push_and_report`).
- **Problem:** When a pre-push hook or the remote refuses a branch-commit push, the user sees "queued: push failed, retries next time" with exit 0 on every run, and the queued commits never leave the machine. git push's stderr goes to a temp file that is never shown, so a permanent refusal (a private term, the main guard) looks like a network blip.
- **Fix:** print the first lines of the push error, and exit non-zero when a hook or the remote refused (anything but a connection failure).
- **Status:** done, PR #186 (P4-a ticket 08; the new fixture cases failed before the fix)
- **Evidence:** Reproduced by two finders: a LOG line containing a private term, written with branch-commit to a repo whose pre-push runs the private-terms check; every later run printed the "queued" line with exit 0 and the queue stayed stuck.
- **Size:** S

### High: in a new repo the hooks refuse the first commit on any branch but main

- **Where:** `templates/.githooks/pre-commit` line 18 and `templates/.githooks/pre-push` line 32 (`policy_guarded_branch`); hits `skills/setup-workflow/SKILL.md` steps 3 to 6.
- **Problem:** `/setup-workflow` on a brand-new repo cannot commit: step 3 branches to `chore/workflow-setup`, step 4 seeds the hooks, and step 6's commit is refused with "no main branch found". With no commits there is no origin/HEAD and no existing `main_branch`, `main` or `master` (an unborn HEAD counts only when it is one of those); the hooks before P3 allowed this commit.
- **Fix:** when the repo has no commits yet, guard the `main_branch` setting (or `main`) instead of refusing; keep the tested refusal for a repo with history and no main branch.
- **Evidence:** Reproduced by a finder and the main reviewer: `git init`, `git checkout -b feature/x`, hooks on, `git commit` gives `pre-commit: refusing to commit: no main branch found.` The same happens after cloning an empty remote and branching before the first commit.
- **Size:** S
- **Status:** done, PR #187 (P4-a ticket 03; `policy_guarded_branch` guards the `main_branch` setting, else `main`, when the repo has no refs at all; the new fixture cases failed before the fix; `skills/setup-workflow/SKILL.md` steps 3 to 6 need no change).

### High: an `include` on the terms file's last line is skipped when it has no final newline

- **Where:** `templates/.githooks/pre-push` line 50 (the same in `.githooks/pre-push`).
- **Problem:** A private term from an included terms file is pushed with no refusal when the `include` line is the last line of the terms file and has no final newline. The include loop reads sed's output with `while IFS= read -r inc`, which drops an unterminated last line.
- **Fix:** `while IFS= read -r inc || [ -n "$inc" ]; do`, and the same guard on any other line loop over the terms file.
- **Evidence:** Reproduced by a finder: a terms file ending in `include other-terms.txt` with no newline (as Notepad saves it) and a commit adding a term from `other-terms.txt`; pre-push let it through.
- **Size:** XS
- **Fixed:** done, PR #177 (branch fix/p4a-04-terms-include-no-newline; remove this entry when it merges)

### Medium: renaming a file away from a private name is refused

- **Where:** `templates/.githooks/pre-push` line 88 (the same in `.githooks/pre-push`).
- **Problem:** Moving a file out of a private-named path is refused, though the hook's header (lines 15-16) says a rename is checked by its new path. `git show` detects the rename and prints `diff --git a/<old path> b/<new path>`, and the grep matches the old name on that line.
- **Fix:** add `--no-renames` to that `git show` (the old path is then a delete, which `--diff-filter=d` skips).
- **Status:** done, PR #183 (P4-a ticket 05).
- **Evidence:** Reproduced by the main reviewer and two finders: `git mv <private-dir>/a.txt public/a.txt`, commit, push; pre-push refused, quoting the `diff --git` line. `tools/githooks-test.sh` only covers renaming to a private name.
- **Size:** XS

### Medium: `idea --check` rejects place.sh's own Log rows when the idea contains " -> "

- **Where:** `skills/home-kit-idea/idea.sh` line 149.
- **Problem:** A routed idea whose text contains " -> " is reported as a malformed Log row, so that batch's inbox lines cannot be cleared. The check splits each Log row at the first " -> ", which then falls inside the idea text rather than before the file name.
- **Fix:** anchor the split on the " · <file> -> " shape place.sh writes.
- **Evidence:** Reproduced by two finders: an idea "rename x -> y" routed by place.sh, then `idea --check` on the ideas file flagged its Log row.
- **Size:** XS

### Medium: `idea --check` reports "no origin" for lines it should accept

- **Where:** `skills/home-kit-idea/idea.sh` line 165.
- **Problem:** `idea --check` fails older inbox lines with "no origin" when they merely contain an idea's text. It decides which lines an idea came from with a substring test (`index(text[j], idea)`), so a short idea matches every line that includes it.
- **Fix:** compare the exact text place.sh writes instead of a substring.
- **Evidence:** Reproduced by a finder with two ideas where one text contains the other.
- **Size:** XS

### Medium: a numeric setting with a leading zero passes and then breaks ci-watch

- **Where:** `skills/settings/settings.sh` line 90; used at `skills/ci-watch/ci-watch.sh` line 71.
- **Problem:** `ship.ci_timeout: 08` is accepted, then ci-watch dies with an arithmetic error, and `010` waits 8 minutes instead of 10. The `[n]` check rejects only non-digits and values of ten or more characters, and `$(( timeout_min * 60 ))` reads a leading zero as octal.
- **Fix:** also reject a leading zero in the `[n]` check (`0?*`).
- **Evidence:** Reproduced by a finder under dash and bash; two more finders flagged it from the code.
- **Size:** XS

### Medium: New-AzurePr.ps1 fails from plain PowerShell with a misleading message

- **Where:** `tools/New-AzurePr.ps1` line 49.
- **Problem:** Run from PowerShell (its own example, and the `-DryRun` use in `platforms/azure.md`), the script stops with "No code_pattern setting". It now reads `code_pattern` by running `sh policy.sh`, and a default Git for Windows install puts only `Git\cmd`, which has no `sh.exe`, on PATH; a project whose older `.githooks` lacks `policy.sh` fails the same way.
- **Fix:** find `sh.exe` from git's install folder (`Git\cmd\git.exe` -> `Git\bin\sh.exe`) or keep the old in-script reader as a fallback, and say which step failed.
- **Evidence:** Reproduced by a finder: with PATH set to the Windows folders plus `Git\cmd`, `-DryRun` printed "sh : The term 'sh' is not recognized" then "No code_pattern setting in <top> (or pass -CodePattern)", exit 1; with Git Bash's PATH it worked.
- **Size:** S

### Medium: the private-terms check is silently off where the old `../home` default was relied on

- **Where:** `templates/.githooks/pre-push` line 44; `guides/working-from-home.md` line 54.
- **Problem:** A repo with `private_terms_check: on` and no `private_terms_file` line now pushes with no check and no message. P3 dropped the `../home` default (the P2 phase review entry above), and an empty result means "no file: no check", so repos that relied on the default lost the check when their hooks were re-seeded.
- **Fix:** when the check is on and no file resolves, print a one-line warning on stderr, and have refit add the `private_terms_file` line.
- **Evidence:** Not reproduced; from reading the code (two finders and the main reviewer). At least one of the owner's project repos has the check on and no file line.
- **Size:** XS
- **Status:** done, PR #182 (P4-a ticket 06; the hook warns, the new fixture cases failed before the fix; the refit half is P4-b)

### Medium: `status --fetch` can move home's main branch and worktree

- **Where:** `skills/home-kit-status/status.sh` line 56.
- **Problem:** `status --fetch` can fast-forward home's local `main` and rewrite the worktree that has it checked out, breaking status's promise never to write to a repo. Line 56 passes `IDEA_NO_SYNC=$nosync`, which is empty under `--fetch`, so `idea --count` runs main-commit's sync.
- **Fix:** always pass `IDEA_NO_SYNC=1` (counting needs no sync).
- **Evidence:** Not reproduced; from reading the code (two finders).
- **Size:** XS
- **Fixed:** done, PR #179

### Medium: `review: code-review` now runs the built-in review, not the spec check

- **Where:** `skills/open-pr/SKILL.md` line 15; this repo's `review: code-review` Checks line.
- **Problem:** `detail` PRs lose the check against their spec. Step 4 runs the `review` setting's skill, and `code-review` now names Claude Code's built-in `/code-review` (a bug hunt) rather than `pocock-code-review` (standards and spec).
- **Fix:** make `pocock-code-review` the default and this repo's value, or name the skill in full in step 4.
- **Evidence:** Not reproduced; from reading the skill and the settings (one finder).
- **Size:** XS

### Medium: a merged PR's branch with new commits has no way forward

- **Where:** `skills/repo-facts/repo-facts.sh` line 117.
- **Problem:** After a PR is merged and its branch gets new commits, `/open-pr` says there is nothing to open and sync-main refuses. `pr_state` prints only `merged #<n>` and drops the PR's head sha, so callers cannot tell "merged, nothing new" from "merged plus new commits".
- **Fix:** print the sha (or compare it with HEAD and print a flag) and route the second case to a new PR.
- **Evidence:** Not reproduced; from reading the code (one finder).
- **Size:** S

### Medium: a cross-repo LOG line on an open PR branch is overwritten by that repo's next save

- **Where:** `skills/end-session/log-lines.sh` line 83.
- **Problem:** A line that `/end-session` adds to another repo's open PR branch is lost when that repo's own session saves later the same day. log-lines prepends it at the top of `docs/LOG.md`, and session-facts' save rule replaces the top same-day line for the branch.
- **Fix:** insert the line below the branch's own entry, or have the save rule replace only its own line.
- **Status:** done, PR #184 (P4-a ticket 10; the save rule skips another repo's line, so it replaces only its own entry; reproduced in the new end-session fixture cases, which failed before the fix).
- **Evidence:** Found by reading the code (one finder); since reproduced by the fixture cases in skills/end-session/test.sh (6b).
- **Size:** S

### Medium: in a home worktree, `h:` and `home:` ideas resolve to the wrong repo

- **Where:** `skills/home-kit-idea/idea.sh` line 239.
- **Problem:** In a worktree of home, ideas aimed at `h:`, `home:` or the transcript go to the wrong place. Names resolve through a registry whose own row is named after the current folder, which in a worktree is the worktree folder.
- **Fix:** give home a fixed name in the registry rather than its folder name.
- **Evidence:** Partly reproduced by a finder (the registry row carries the worktree folder's name); the misrouting itself was not run.
- **Size:** S

### Medium: `/open-pr`'s rebase step reads a `main_branch:` line that `repo-facts pr` does not print

- **Where:** `skills/open-pr/SKILL.md` line 12 (`<main>` defined at line 7).
- **Problem:** On a repo whose default branch is not `main`, the agent has to guess the rebase base. Step 1 rebases onto `origin/<main>`, "the main_branch: line of the facts output", but `repo-facts pr` prints no such line; the old text pointed at `repo-facts default-branch`.
- **Fix:** print `main_branch: <main>` from `repo-facts pr` (its `pr()` already calls `default_branch`), or restore the pointer.
- **Evidence:** Reproduced by a finder: on a fixture whose default branch is `develop`, `repo-facts pr --no-fetch` printed no main_branch line while `default-branch` printed `develop`.
- **Size:** XS

### Medium: Azure users signed in with a PAT are told "az not signed in"

- **Where:** `skills/platform/platform.sh` line 192 (`azure_signed_in`).
- **Problem:** With only `az devops login` (or `AZURE_DEVOPS_EXT_PAT`), create, `pr_edit`, `ci_checks` and `pr_automerge` all refuse with "az not signed in", although `az repos` commands work. The check is `az account show`, which needs `az login`, and P3 put it in front of those operations.
- **Fix:** test with a DevOps call (for example `az repos pr list --top 1`), or drop the pre-check and report the CLI's own error.
- **Evidence:** Not reproduced; from reading the code (one finder, low confidence: it depends on how the user signs in).
- **Size:** XS

### Medium: ci-watch can report the previous push's checks

- **Where:** `skills/ci-watch/ci-watch.sh` line 69.
- **Problem:** Right after a fix is pushed, ci-watch can print the old head's result: an instant "ci: fail" that uses up a `ship.ci_tries` attempt, or an early "ci: pass" that can start docs auto-merge. The loop stops at the first poll that has checks and none pending, the first poll runs at once, and the rows carry no commit.
- **Fix:** before trusting the rows, check that the PR's head sha (`pr_state` has it) equals local HEAD, or wait `ship.ci_grace` before accepting a final state.
- **Evidence:** Not reproduced; from reading the code (one finder, low confidence: a timing window).
- **Size:** S

### Medium (pre-existing): with `color.ui=always` the private-terms check passes everything

- **Where:** `templates/.githooks/pre-push` line 88.
- **Problem:** A user with `color.ui=always` (or `color.diff=always`) can push private terms with no refusal. `git show` then colours its output, and the grep for lines starting with `+` or `diff --git` matches nothing.
- **Fix:** pass `--no-color` to `git show` (and to any git output the hooks parse).
- **Status:** done, PR #183 (P4-a ticket 05).
- **Evidence:** Reproduced by a finder. The same pipe was in the hooks before P3.
- **Size:** XS

### Medium (pre-existing): an ambiguous short ref name switches the main guard off

- **Where:** `skills/settings/policy.sh` line 92; `templates/.githooks/pre-commit` line 12.
- **Problem:** A local branch named `origin/main`, or a tag named `main`, makes the hooks guard the wrong name, so commits to `main` pass. `symbolic-ref --short` then returns `remotes/origin/main` or `heads/main` to stay unambiguous.
- **Fix:** read the full ref (`refs/remotes/origin/HEAD`, `refs/heads/...`) and strip the prefix in the script.
- **Evidence:** Reproduced by a finder. The same code was in the hooks before P3.
- **Size:** XS
- **Status:** done, PR #185 (P4-a ticket 01; the new fixture cases failed before the fix)

### Low (pre-existing): a merge can slip a disallowed path past the guard, and a forced rewind is not checked

- **Where:** `skills/settings/policy.sh` line 136 (`policy_check_lines`).
- **Problem:** A `-s ours` merge that reverts a path the allow-list does not cover passes the main guard, and a forced rewind of `main` is not checked at all. Merges are read with `diff-tree --cc`, which lists nothing for a path taken whole from one parent.
- **Fix:** check a merge on the guarded branch against its first parent as well, and refuse non-fast-forward pushes to that branch.
- **Evidence:** Reproduced by a finder. The hooks before P3 did not check merges at all.
- **Size:** S

### Low (pre-existing): the open PR list stops at 30

- **Where:** `skills/platform/platform.sh` line 156 (`github_open_prs`).
- **Problem:** With more than 30 open PRs, `prs:` shows 30 and log-lines cannot find an older PR. `gh pr list` returns 30 rows by default and no `--limit` is passed.
- **Fix:** pass `--limit 1000`.
- **Evidence:** Not reproduced (one finder). repo-facts made the same call before P3.
- **Size:** XS

### Low (pre-existing): the seeded Azure PR list covers every repo in the project

- **Where:** `platforms/azure.md` line 11.
- **Problem:** On Azure, the PR count includes the PRs of every repo in the project. The seeded `pr_list_command` passes `--organization` and `--project` but no `--repository`, and az detects the repo only when the organization is not given.
- **Fix:** add `--repository <repo>` to the seeded command.
- **Evidence:** Not reproduced; from the az devops extension's argument handling (one finder). Not changed by P3.
- **Size:** XS

### Low: LOG lines are refused for a `docs/LOG.md` with no final newline

- **Where:** `skills/branch-commit/branch-commit.sh` line 140 (`with_newline`, called at line 167).
- **Problem:** Every LOG line written to a `docs/LOG.md` that does not end in a newline is refused with "append only: a line was changed or removed". `with_newline` adds the newline, numstat then counts the old last line as removed, and the `docs/LOG.md append` rule refuses.
- **Fix:** leave the file's end alone for `prepend`, and let the append-only check accept an old last line that only gained its newline.
- **Evidence:** Reproduced in a fixture by the main reviewer (`prepend` refused, exit 1). The template and the owner's LOG files end in a newline, so it needs a hand-edited file.
- **Size:** XS

### Low: the same LOG line can land twice on main

- **Where:** `skills/end-session/log-lines.sh` line 62.
- **Problem:** After the PR merges, `main`'s LOG can hold the same line twice. log-lines writes the line to `main`, a same-day save amends the same text into the branch's LOG, and the union merge driver for `docs/LOG.md` keeps both.
- **Fix:** skip the `main` insertion when the PR branch already carries the line, or drop exact duplicates when saving.
- **Status:** done, PR pending (P4-a ticket 11; the save rule adds nothing when its exact line is already on main; reproduced in the new end-session fixture case 6c, which failed before the fix).
- **Evidence:** Reproduced at the git level by a finder.
- **Size:** S

### Low: distribute stops on a tree whose lint-skills predates `--tsv`

- **Where:** `skills/distribute/distribute.sh` line 165.
- **Problem:** Distributing from an older toolbox tree (an old beta branch) stops at the lint gate. distribute always passes `--tsv` to that tree's own `tools/lint-skills`, which exits 2 on the unknown flag.
- **Fix:** fall back to the plain mode, or skip the gate with a warning, when the tree's lint-skills has no `--tsv`.
- **Evidence:** Reproduced by a finder with the pre-`--tsv` lint-skills; two more finders flagged it.
- **Size:** XS

### Low: policy `check` allows a commit when git fails

- **Where:** `skills/settings/policy.sh` line 140.
- **Problem:** If git fails while the check lists a commit's paths, the commit is treated as allowed. The name list comes from a `git diff ... | tr` pipe, whose status is tr's.
- **Fix:** capture git's output and status first and refuse when git fails.
- **Evidence:** Reproduced by the main reviewer and a finder: `policy.sh . check HEAD <bad sha>` printed "fatal: bad object" and exited 0. The hooks pass valid ids, so it is latent there.
- **Size:** XS
- **Status:** done, PR #178

### Low: a setting read for one repo can return another repo's value

- **Where:** `skills/settings/policy.sh` line 75 (`policy_get`).
- **Problem:** In one shell, after a read for a second repo, `policy_get` for the first repo returns the second repo's value. The second read replaces `$policy_all` but leaves `policy_loaded_for` naming the first repo; every current caller uses one repo or a subshell, so it is latent.
- **Fix:** set `policy_loaded_for` wherever `policy_all` is replaced, or key the cache by repo.
- **Evidence:** Reproduced in a fixture by the main reviewer ("beta" returned instead of "alpha"); a finder saw it too.
- **Size:** XS

### Low: an exported `POLICY_DIR` leaks into the hooks

- **Where:** `skills/settings/policy.sh` line 27.
- **Problem:** With `POLICY_DIR` exported (for a test or another tool), git hooks run from that shell load another copy of the policy files. policy.sh takes `POLICY_DIR` from the environment whenever it is set.
- **Fix:** derive the folder from the script's own path, or honour the variable only under a test-only name.
- **Evidence:** Reproduced by a finder.
- **Size:** XS

### Low: `settings --flow` checks a flow value against the base key's kind

- **Where:** `skills/settings/settings.sh` line 123 (`get_checked`).
- **Problem:** A `.flow` value is validated with the base key's kind. `kind_of "$1"` is called with the base key even when the value came from `key.flow`.
- **Fix:** look up the flow key's kind first and fall back to the base key.
- **Evidence:** From reading the code (main reviewer); latent while every flow key shares its base key's kind.
- **Size:** XS

### Low: the idea hook blocks every prompt when `--home` is missing

- **Where:** `skills/home-kit-idea/claude-idea.sh` line 12.
- **Problem:** A UserPromptSubmit entry without `--home` blocks every prompt, not just `/idea` ones. The script exits 2 (Claude Code's "block" code) on a missing `--home` before it checks the prompt.
- **Fix:** check for `/idea` first and exit 0 for every other prompt.
- **Evidence:** From reading the code (main reviewer). Home's caller always passes `--home`.
- **Size:** XS

### Low: home-kit scripts parse settings by hand

- **Where:** `skills/home-kit-sweep/sweep.sh` line 35; also `skills/home-kit-main-commit/main-commit.sh` lines 38-43, `skills/home-kit-idea/idea.sh` line 38, `skills/home-kit-markers/markers.sh` line 39, `skills/home-kit-machine-inventory/machine-inventory.sh` line 39, `skills/home-kit-status/status.sh` lines 87-88.
- **Problem:** The home kit reads some settings differently from the settings module: sweep captures `<path` from the template's placeholder (its seed column shows "?"), the others keep backticks or CR, and main-commit drops a last line with no newline. Each script runs its own sed or read loop instead of `parse.awk`.
- **Fix:** read every key through `settings.sh get`.
- **Evidence:** From reading the code (main reviewer and two finders); home's files are LF and unquoted today, so only the placeholder case shows.
- **Size:** S

### Low: the idea hook leaves `\r`, `\b` and `\f` escapes in the captured text

- **Where:** `skills/home-kit-idea/claude-idea.sh` line 32 (`unescape`).
- **Problem:** A prompt with a carriage return (pasted Windows text) is captured with a literal `\r`. `unescape` handles only some JSON escapes and copies the rest as they are.
- **Fix:** handle `\r`, `\b`, `\f`, `\/` and `\uXXXX`, or use jq when present.
- **Evidence:** From reading the code (one finder).
- **Size:** XS

### Low: place.sh keys its snapshots on how a path is spelled

- **Where:** `skills/idea/place.sh` line 45 (`snap`).
- **Problem:** The same file named two ways (`./x` and `x`, `C:/` and `/c/`) is snapshotted twice, so a rollback can restore an already-changed copy. `snap` matches the path text with `grep -qxF`.
- **Fix:** normalise the path before using it as the key.
- **Evidence:** From reading the code (one finder).
- **Size:** XS

### Low: changelog duplicates and a missing line

- **Where:** `CHANGELOG.md` lines 72-77 and 81-82.
- **Problem:** The changelog repeats entries with conflicting word counts and has a stray "here).;", and PR #161 has no line though every change needs one. The duplicates look like union-merge leftovers.
- **Fix:** delete the duplicates, keep the counts the trim PRs recorded, fix the punctuation and add the #161 line.
- **Evidence:** From reading the file (one finder).
- **Size:** XS

### Low: CI never runs the idea hook's test, and the suite lists are stale

- **Where:** `.github/workflows/fixture-tests.yml` line 30; `AGENTS.md` line 17; `DEVELOPING.md` line 71.
- **Problem:** `skills/home-kit-idea/claude-idea-test.sh` never runs in CI, though AGENTS.md says CI runs everything: the workflow loops over `skills/*/test.sh` only. AGENTS.md's suite list misses end-session, home-kit-idea, home-kit-main-commit and marker-reader and its caller list misses platform -> ci-watch; DEVELOPING.md still says CI runs only the lint, settings and githooks suites.
- **Fix:** also run `skills/*/*-test.sh` (or fold the hook test into `test.sh`) and update both lists.
- **Evidence:** From reading the files (one finder).
- **Size:** XS

### Low: `explainer: ? ()` with an empty reason

- **Where:** `skills/repo-facts/repo-facts.sh` line 145.
- **Problem:** repo-facts can print `explainer: ? ()`, a refusal with no reason. The settings read's refusal text is not in `$tpaths` when it fails.
- **Fix:** carry the settings error into the message, or fall back to a fixed reason.
- **Evidence:** From reading the code (one finder).
- **Size:** XS

### Low: a `pr_command` override loses the merge type and can fail after the PR exists

- **Where:** `skills/platform/platform.sh` line 123 (`check_create`; `pick_create` at line 127).
- **Problem:** With a `pr_command` override, the "Merge type:" line is not passed on, and a command that prints nothing is refused although the PR was created. `check_create` requires a link or id on stdout.
- **Fix:** keep the Merge type line, and on empty output look the PR up by branch before refusing.
- **Evidence:** From reading the code (one finder).
- **Size:** S

### Low: `/open-pr` expects a PR link that the Azure adapter does not print

- **Where:** `skills/open-pr/body.md` line 37.
- **Problem:** On Azure without a `pr_command` override, the "printed a PR link" check fails, because create prints a bare PR id.
- **Fix:** print the PR URL from the Azure adapter, or accept an id.
- **Evidence:** From reading the code (one finder).
- **Size:** XS

### Low: one transient platform error ends a CI watch

- **Where:** `skills/ci-watch/ci-watch.sh` line 64.
- **Problem:** A single refused `ci_checks` call (an HTTP 502) ends a 20-minute watch with exit 3, which ci.md reports as "CI: none". The loop exits on the first refusal.
- **Fix:** retry a refusal a few times within the timeout.
- **Evidence:** From reading the code (one finder).
- **Size:** XS

### Low: gh's `cancel` bucket counts as pending

- **Where:** `skills/platform/platform.sh` line 101 (`norm_ci_checks`).
- **Problem:** A cancelled run reported with gh's bucket word `cancel` keeps ci-watch waiting until its timeout instead of reporting fail. The fail words include `fail` but not `cancel`.
- **Fix:** add `cancel` to the fail words.
- **Evidence:** From reading the code and `gh pr checks --help` (one finder).
- **Size:** XS

### Low: a refused settings read leaves a temp file behind

- **Where:** `skills/platform/platform.sh` lines 64-70.
- **Problem:** Each refused settings read leaves a `settings_err` temp file behind. `fail` exits before the `rm`.
- **Fix:** remove the file before `fail`, or use a trap.
- **Evidence:** From reading the code (one finder).
- **Size:** XS

### Low: log-lines ignores the `log_file` setting

- **Where:** `skills/end-session/log-lines.sh` line 44.
- **Problem:** In a repo whose `log_file` is not `docs/LOG.md`, the cross-repo line is skipped ("no docs/LOG.md") or written to the wrong file. The path is hard-coded, while session-facts reads `log_file`.
- **Fix:** read `log_file` through settings.
- **Evidence:** From reading the code (one finder).
- **Size:** XS

### Low: the gh sign-in check fails if any gh account has a problem

- **Where:** `skills/platform/platform.sh` line 155 (`github_signed_in`).
- **Problem:** A working github.com sign-in is reported as "gh not signed in" when any other account or host in gh's config has a problem. `gh auth status` exits 1 in that case.
- **Fix:** `gh auth status --hostname github.com --active`.
- **Evidence:** From gh's documented behaviour (one finder); not reproduced.
- **Size:** XS

### Low: two stale READMEs

- **Where:** `skills/repo-facts/README.md` line 68; `skills/idea/README.md` line 3.
- **Problem:** repo-facts' README says non-TSV `pr_list_command` lines are passed on as `pr: <line>`, but the platform check now refuses them, and the idea README links to a file that moved.
- **Fix:** update both.
- **Evidence:** From reading the files (two finders).
- **Size:** XS

### Low: marker-reader takes the first "timestamp" on a line

- **Where:** `skills/marker-reader/marker-reader.sh` line 36 (and line 100).
- **Problem:** A transcript line whose first `"timestamp"` belongs to a nested object gives the marker the wrong date. The awk matches the first `"timestamp":"` on the line.
- **Fix:** match the top-level field.
- **Evidence:** From reading the code (one finder).
- **Size:** XS
