# P2-d Hooks

Status: agreed 2026-12-03 (grilling, two rounds, 10 questions)
Roadmap: [P2-d](../../../roadmap.md). Builds decision ticket [30 Hooks](../../../archive/maps/toolbox-roadmap/decisions/30-hooks.md) points 2 and 6 and [42 Setting up home](../../../archive/maps/toolbox-roadmap/decisions/42-setting-up-home.md) point 5, from home's P1-k `pre-commit` and this repo's P1-d private-terms `pre-push`.

## Why

The rule "never commit to `main`" is prose in every project except home. GitHub's free plan has no rulesets or branch protection on private repos, so for those a git hook is the only guard, and it fires for every agent, person and starting folder (30 point 4). The two hooks that exist (home's main guard, this repo's private-terms check) are hand-made per repo and can't reach a new project.

## What it is

- **Toolbox:** `templates/.githooks/` (`pre-commit`, `pre-push`), two settings, a fixture test, the installer copying them, and a `hooks: off` line in the facts scripts.
- **Rollout:** this repo, home and the three projects move onto the template now; Fitness-App also gets the main ruleset.

## Decisions

1. **The template.** `templates/.githooks/pre-commit` refuses a commit on the guarded branch; `templates/.githooks/pre-push` refuses a push to it, then runs the private-terms check. POSIX `sh`, small; each refusal names the fix ("make a `feature/`, `fix/` or `chore/` branch first"). A detached HEAD is not checked. `--no-verify` gets no new rule (30 point 10).
2. **The guarded branch.** `origin/HEAD` (git's own answer, as `/open-pr` uses), else `main_branch` from `docs/agents/workflow-settings.md`, else `main`. Offline and fast; one branch.
3. **The `main` allow-list.** Setting `main_paths_file`: a file of folder prefixes (one per line, `#` comments) that may change on the guarded branch. Default empty: no exceptions. `pre-commit` passes when every staged path is under a listed folder; `pre-push` passes a push to the guarded branch only when every pushed commit touches only listed folders. Home sets `scripts/main-paths`, so its `main-commit` pushes keep working.
4. **The private-terms check.** Setting `private_terms_check`, default `off`: in a private repo the deny-list would refuse almost every push (the repo's own name is on it). Workflow and Fitness-App set `on`. The deny-list is `$PRIVATE_TERMS`, else `../home/private-terms.txt`; no file, no check (teammates, CI). Same matching as today's `.githooks/pre-push`: each new commit's message and added lines, plain text, ignoring case.
5. **Reading settings.** Projects carry no `settings` script, so the hooks read `workflow-settings.md` with `sed`, as home's hook does today; missing file or key means the default. Both keys get a row in `skills/settings/defaults.md` and `CUSTOMISING.md`.
6. **Reaching projects (interim until P4 Refit).** `tools/Install-Workflow.ps1` copies `templates/.githooks/` and runs `git config core.hooksPath .githooks`; `/setup-workflow` and `/refit-workflow` say so. Every setup seeds them: stakes profiles (37) aren't built, and a `spike` project may delete `.githooks/` until they are. The three existing projects get the hooks now on their own branches (ticket 4); P4's refit takes over updates.
7. **Spotting hooks that are off.** `core.hooksPath` doesn't travel with a clone. `repo-facts` (so `session-facts` too) prints `hooks: off` when the repo has `.githooks/` and `core.hooksPath` isn't `.githooks`, and nothing otherwise; `/start-session` reports it and offers `git -C <path> config core.hooksPath .githooks`.
8. **Platform rules first (30 point 1).** Fitness-App is public: P2-c's main ruleset (PR required, admin bypass) is applied to it. The private repos can't have one on the free plan; the hooks are their only guard, and this spec records that.
9. **Tests.** `tools/githooks-test.sh`, on `tools/test-lib.sh`, builds a throwaway repo and bare remote and covers: commit on the guarded branch refused, on a feature branch passes; allow-listed paths pass on it, a mixed commit fails; push to it refused, an allow-listed-only push passes; a private-terms hit with the check on (refused) and off (passes); no deny-list file passes; detached HEAD passes; guarded branch taken from `origin/HEAD` over the setting. Mutation-checked. Added to the CI paths filter (`templates/.githooks/**`). Home's `scripts/pre-commit-test.sh` is retired when home moves onto the template.
10. **Release.** No trial (decision 0025): a line in the P2 bundle record, roadmap row `live`. Rollback per repo: unset `core.hooksPath` and delete `.githooks/`.

## Tickets

One file each in [`03-tickets/`](03-tickets), each with its own Sonnet implementer, branch and PR. Implementers don't edit shared backlog files (`docs/REFACTOR.md`); the main session does that after merge.

1. **Toolbox hooks** (Workflow): decisions 1 to 6, 9. After `chore/test-lib` merges.
2. **Hooks-off line** (Workflow): decision 7. After `chore/test-lib` merges; parallel with 1.
3. **Home onto the template** (home): decisions 3 and 9 (home's side). Blocked by 1.
4. **Projects** (every other repo in home's `## Other repos`: Fitness-App, the knowledge repo, one private app): decisions 6 and 8. Blocked by 1; parallel with 3.

## Done when

- [x] Tickets 1 and 2 merged; `githooks-test.sh`, `repo-facts` and `session-facts` tests pass, mutation-checked; `lint-skills` passes.
- [x] Tickets 3 and 4 merged; every repo in home's `## Other repos`, and home, has `.githooks/` from the template with `core.hooksPath` set on this machine.
- [x] Check: in a scratch clone of one private project, a commit on `main` is refused with the fix named; in home, `sh scripts/idea 'test'`-style `main-commit` still pushes; `/start-session` on a clone with the hooks unset shows `hooks: off`.
- [x] Fitness-App's main ruleset is on (`gh api repos/<owner>/Fitness-App/rulesets`).
- [x] P2 bundle record line; roadmap row P2-d `live`.

## Not doing

- Agent hooks (30 point 9: only through the ratchet).
- Stakes-based seeding (waits for 37).
- Refit's update path for hooks (P4).
- Branch protection on private repos (needs a paid plan).
- The `.md` allow-list and other dropped candidates (30 point 3).
