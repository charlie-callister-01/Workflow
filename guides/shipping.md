# Shipping

Getting a session's work from a branch to a merged PR with the least waiting and the least chat: six modules, each on its own switch. Module row: [systems map](systems-map.md#3-modules). Spec: [P3-d](../workspace/archive/specs/p3-d-shipping-3/spec.md) (decision 16); the module list is [decision 15.12](../workspace/archive/maps/toolbox-roadmap/decisions/15-after-implementation.md).

## What it is

| Module | Pieces | Does |
|---|---|---|
| Session branch | `/open-pr` step 1, [ADR 0015](../docs/adr/0015-one-pr-per-session.md) | One branch carries the session's docs and notes to one PR; rebased on `main` before it opens |
| Docs fast path | `repo-facts track`, `skills/repo-facts/` | Picks the track (`fast`, `notes`, `code-fast`, `detail`) from the diff, so docs PRs skip code-PR work |
| Show / Ask | `/open-pr`, `ship.mode` | Show: short body, no review, owner merges (or auto-merge). Ask: review, explainer recommendation, wait for the owner |
| ci-watch | `skills/ci-watch/` ([README](../skills/ci-watch/README.md)) | Waits for a PR's checks; `/open-pr` fixes a red run up to `ship.ci_tries` times |
| sync-main | `skills/sync-main/` ([README](../skills/sync-main/README.md)) | After a merge: back to `main`, pull, delete the branch |
| Cross-repo PRs | home's session project ([decision 36](../workspace/archive/maps/toolbox-roadmap/decisions/36-working-from-home.md)) | A session in home opens a PR in another repo by that repo's path, on its own branch |

The PR mechanics (body, explainer file, `pr-create`, CI watch, fixes) run in a subagent when the agent can start one, on the `ship.helper` tier; the main session keeps the track and anything that needs the owner.

## Why

Docs PRs used to wait and cost like code PRs, nothing checked that a code change worked before the body was written, and the whole PR run filled the chat that grills and decisions need. Each module can be switched off on its own. Decisions: [P3-d spec](../workspace/archive/specs/p3-d-shipping-3/spec.md), [P3-c](../workspace/archive/specs/p3-c-shipping-2/spec.md), [P3-b](../workspace/archive/specs/p3-b-shipping-1/spec.md).

## How to use it

1. **Agent:** works on a `feature/`, `chore/` or `fix/` branch, never `main`.
2. **Owner:** `/open-pr`. The agent rebases, picks the track, and on `code-fast` and `detail` writes the three-question check (`Works:`, `Matches plan:`, `Simple:`) before the body. A `no`, a conflict or a missing `Check:` line stops and asks you.
3. **Agent (subagent where possible):** opens the PR, watches CI in the background, fixes a red run up to `ship.ci_tries`, writes the `CI:` and `Ship:` lines, and reports the link, merge type and `CI:` line.
4. **Owner:** merges (Ask), or leaves it to auto-merge (Show with `ship.automerge.docs: on`, after `CI: pass`; fast and notes tracks only, never a code PR). With `ci.skip_docs` on, a docs PR reads `CI: skipped (docs, ci.skip_docs)`, so auto-merge never fires for it: merge it yourself, or set `ci.skip_docs` off if you want auto-merge on docs PRs.
5. **Either:** `/start-session` or `/save-session` runs sync-main after the merge. For another repo, start the session in home and name that repo; its rules win over home's.

## How to configure it

Set per project in `docs/agents/workflow-settings.md` or `## Checks`; defaults in [`skills/settings/defaults.md`](../skills/settings/defaults.md), listed in [CUSTOMISING.md](../CUSTOMISING.md). The Checks settings (`verify.*`, `review`, `autonomy` and the off-by-default ones) and what each stakes value seeds: [seeds/README.md](../seeds/README.md).

| Module | Settings |
|---|---|
| Session branch | `main_branch`; the 2-day rule is in `/open-pr` text, not a setting |
| Docs fast path | `pr.track` (force a track), `pr.track.notes_paths`, `code_pattern`, `pr.fast_code_max_lines` (300), `pr.test_paths`, `ci.skip_docs` (skip CI jobs for docs-only changes) |
| Show / Ask | `ship.mode` (`auto`, `show`, `ask`), `ship.automerge.docs` (`off`), `pr.explainer` (`ask`), `review`, `review.small-change`, `ship.helper` (`standard`; `light` is a trial) |
| ci-watch | `ship.ci_watch` (`auto`), `ship.ci_tries` (3), `ship.ci_timeout` (20 min), `ship.ci_grace` (90 s), `ci_command` |
| sync-main | `pr_state_command`, `main_branch` |
| Cross-repo PRs | home's `## Other repos` table; no setting |

`ship.helper` names a tier, not a model. The mapping is one file per agent; for Claude Code it is [`templates/agents/claude/tiers.md`](../templates/agents/claude/tiers.md): `standard` is Sonnet, `light` is Haiku.

## How to tell it's working

Every PR's `## Verification` carries `Ship: <show|ask> (<mode>, track <track>) · automerge <on|off> · ci_watch <value> · ci_tries <n> · helper <tier>` and a `CI:` line. `sh skills/settings/settings.sh <repo> in-force --source` shows the settings as resolved. The stage-3 trial (decision 15.9) reads these lines.

| Module | Visible trace and check | Evaluation (what the trial counts) |
|---|---|---|
| Session branch | one session branch, one PR; `git -C <path> log origin/main..` shows its commits | PRs per session (aim: 1); branches older than 2 days unmerged |
| Docs fast path | `sh skills/repo-facts/repo-facts.sh <path> track` prints the track and, on `detail`, `explainer: yes\|no (<why>)` | docs PRs on `fast` or `notes`; code PRs landing on `detail` vs `code-fast`; a PR re-tracked by hand |
| Show / Ask | the `Ship:` line; a Show body has no review or explainer offer | Show share of PRs; owner changes after a Show merge; Ask PRs where the three-question check said `no` |
| ci-watch | the `CI:` line (`pass`, `fail`, `pending (timed out ...)`, `none`) | tries per PR; `gave up` count; light vs standard `ship.helper` on tries and `gave up` |
| sync-main | `sh skills/sync-main/sync-main.sh <path>` prints `switched`/`pulled`/`deleted` lines; no stale merged branches in `git branch` | merged branches left behind; `refused:` lines |
| Cross-repo PRs | the PR's repo and branch match the named project, not home | PRs opened in the wrong repo; hand steps still needed (a mechanism is not built; decision 15.7) |

Bundle record: [P3 session loop](../notes/trials/p3-session-loop.md).
