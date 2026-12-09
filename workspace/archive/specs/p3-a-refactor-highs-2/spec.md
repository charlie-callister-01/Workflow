# P3-a Refactor highs 2

Status: agreed 2026-12-04 (grilling, three rounds, 14 questions; `/codebase-design` check the same day)
Roadmap: P3-a. From: architecture review 2026-12-04 (candidates 1, 2), [`docs/REFACTOR.md`](../../../../docs/REFACTOR.md), [map ticket 05](../../maps/p3-decisions/decisions/05-log-lines-every-repo.md#answer).

## Why

Settings and the guarded branch are each worked out in several places, and the answers differ:
- `settings.sh` and `parse.awk` are the resolver. `repo-facts` and `repos-registry` use them.
- The two hooks each carry their own `sed` reader, which handles backticks and comments differently, plus their own allow-list matching.
- `New-AzurePr.ps1` reads `workflow-settings.md` its own way.
- The guarded branch:
  - `repo-facts`: `origin/HEAD`, else `main`, else `master`.
  - The hooks: `origin/HEAD`, else the `main_branch` setting, else `main`.
  - `session-facts`: uses `repo-facts`' answer, but when that fails it sets `main=-` and its main guard switches off.

P3-b to P3-f read settings and branch facts, so they need one answer first. Ticket 05 also needs a way to commit a LOG line to another repo without checking that repo out.

## What it is

Two modules, each with one interface and its own `test.sh`:

1. **Policy module**: the settings reader and the branch policy, in **one installable body**, `skills/settings/policy.sh`, over `parse.awk`. A caller can either source it or run it as a command. Its interface is three operations:
   - `get <key>`: a setting, with the same resolution as `settings.sh get`. `settings.sh` keeps `in-force` and `--source` and reads through the same body.
   - `guarded-branch`: the branch to guard, or a refusal (decision 4).
   - `check --staged | <old> <new>`: whether a change may land on the guarded branch. It prints nothing when allowed, and one refusal line per path otherwise. The allow-list forms (folder, exact file, append-only) and merge handling live entirely behind this operation.

   Every caller uses the same body. `repo-facts` and `session-facts` use the skills copy. The hooks, `New-AzurePr.ps1` and anything else that runs inside a project use the installed copy in `.githooks/` (`policy.sh` plus `parse.awk`), because a project has no skills folder.
2. **`skills/branch-commit/`** (new): commits one file change to a named branch's ref without touching any working tree, with compare-and-swap, then pushes. It is generalised from home's `scripts/main-commit` and has the same modes: `append`, `replace`, `remove`, `push`, `sync`. Before it commits to the guarded branch, it runs `policy.sh check` on the new commit, so it never creates a commit the pre-push hook would refuse.

## Decisions

1. **One spec, two modules.** Tickets go in dependency order: one per policy operation (`get`, `guarded-branch`, `check`), then branch-commit, then rollout. Settings reading and branch policy are one body, not two modules, because the hooks need both and a second body would recreate the copied code this slice removes (decided at the design check).
2. **Projects get an installed copy of the policy module.** The installer copies `policy.sh` and `parse.awk` into the project's `.githooks/`. A toolbox test fails when either copy differs from `skills/settings/`. Why: the hooks and `New-AzurePr.ps1` are committed in each project and run in other people's clones of shared repos, which have no toolbox or home skills folder.
3. **Finding the guarded branch:** `origin/HEAD`, else the `main_branch` setting, else `main`, else `master`. This one rule is used everywhere. The setting is a fallback for clones without `origin/HEAD`. `repo-facts`' "git wins" note stays for when the setting and git disagree.
4. **No main branch found:**
   - Writers refuse: `session-facts save` and `fold`, `branch-commit`, the hooks.
   - Readers print `-`.

   This fixes REFACTOR's "session-facts' main guard is off" Low.
5. **The `main_paths_file` allow-list** has three entry forms:
   - a folder prefix (as now);
   - an exact file path;
   - an entry marked append-only (form decided in its ticket, e.g. a trailing ` append`). Only added lines may reach the guarded branch.

   `check` reads merges with `--cc`. This fixes REFACTOR's "pre-push skips merge commits" Low.
6. **LOG lines straight to `main`:** a repo opts in to `docs/LOG.md` on `main` with an append-only entry. The toolbox default is off. Workflow and home turn it on in this slice. In Workflow these pushes rely on the owner's admin bypass of the PR ruleset. Until a repo opts in, ticket 05's branch-and-PR path applies.
7. **`branch-commit` replaces `main-commit`'s body.** Home's `scripts/main-commit` becomes a thin caller of it, in a follow-up home PR. Home's `inbox/`, `markers/` and `machines/` behaviour is unchanged.
8. **`New-AzurePr.ps1`** runs inside projects, so it calls the installed `sh .githooks/policy.sh get code_pattern` through `sh` (Git for Windows has it). There is no PowerShell port of the parser.
9. **`private_terms_file` setting:** it replaces pre-push's `../home/private-terms.txt` default and has no default of its own. Workflow sets it to `../home/private-terms.txt`. `map-repo`'s `../home` default stays (a later Low).
10. **Tests go through the interfaces.** `skills/settings/test.sh` covers `get`, `guarded-branch` and `check`, and `branch-commit` gets its own `test.sh`. `githooks-test.sh` keeps its cases and adds three: a merge commit, an exact-file entry, and an append-only entry.
11. **Rollout:** Workflow and home get the new hooks in this slice (home by hand, in its own PR). Other projects keep their current hooks until P4 Refit, which keep working on their own.

## Tickets

| # | Ticket | Depends on |
|---|---|---|
| 01 | Policy module, `get`: `policy.sh` over `parse.awk` (sourced or run), `settings.sh` reading through it, the installed copy in `.githooks/` and its drift test; both hooks and `New-AzurePr.ps1` use `get` (refusal messages unchanged); the `private_terms_file` setting | - |
| 02 | Policy module, `guarded-branch`: decisions 3 and 4, used by the hooks, `repo-facts` and `session-facts` | 01 |
| 03 | Policy module, `check`: the allow-list forms (decision 5) and `--cc` behind one operation; both hooks call it instead of their own matching; the three new `githooks-test.sh` cases | 02 |
| 04 | `skills/branch-commit/`: `main-commit`'s modes on any branch, calling `policy.sh check` before a commit to the guarded branch; `test.sh` ported from `main-commit-test.sh` | 03 |
| 05 | Rollout in Workflow: installed `policy.sh` and `parse.awk`, `docs/LOG.md append` in `main_paths_file`, `private_terms_file` set; the real run (see Check); CHANGELOG, bundle record, roadmap row | 01-04 |
| 06 | Home follow-up (home PR): new hooks and installed policy copy, `main-commit` as a caller of `branch-commit`, `docs/LOG.md append` opt-in | 05 |

## Check

Check: `for f in settings repo-facts repos-registry session-facts branch-commit distribute map-repo; do sh skills/$f/test.sh; done`, `sh tools/githooks-test.sh` and `sh tools/lint-skills` all pass. Then the real run in Workflow:
1. `branch-commit append docs/LOG.md "<line>"` onto `main` prints `pushed`.
2. A local commit on `main` that rewrites an existing line of `docs/LOG.md` is refused by pre-push.
3. That commit is then dropped.

## Done when

- [x] No settings reader, branch rule or allow-list matching exists outside `policy.sh` (skills copy or installed copy). A grep for `sed -n "s/^- ` and `main_paths_file` in the hooks and for `workflow-settings` in `New-AzurePr.ps1` finds none.
- [ ] The hooks, `repo-facts` and `session-facts` name the same guarded branch for one fixture repo set up four ways: with `origin/HEAD`, with the setting only, with `main` only, and with nothing (refuse).
- [x] The Check above passes and its output is in the PR (#155); real run 2026-12-09: `branch-commit append` printed `pushed` (931f64d), a LOG-line rewrite on `main` refused by pre-commit; pre-push's refusal covered by `githooks-test.sh` only.
- [x] REFACTOR's hooks-copy, pre-push-merge and session-facts-main-guard Lows are marked fixed (entries removed, ticket 05).

## Not doing

- Distributing the new hooks to other projects (P4 Refit).
- The `map-repo` `../home` default.
- Complete platform adapters (P3-c).
- The per-repo LOG lines in `/end-session` (P3-e, which calls `branch-commit`).
