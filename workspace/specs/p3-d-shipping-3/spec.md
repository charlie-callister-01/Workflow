# P3-d Shipping 3

Status: agreed 2026-12-07 (grilling, three rounds, 15 questions)
Roadmap: P3-d. From: [decision 15](../../archive/maps/toolbox-roadmap/decisions/15-after-implementation.md#answer) points 2, 3, 9 and 12; [decision 05](../../archive/maps/toolbox-roadmap/decisions/05-what-to-adopt.md#answer) point 7 (the three-question check); [map 07](../../archive/maps/p3-decisions/decisions/07-pr-explainer-on-detail.md#answer) (`pr.explainer`); the idea "repo-facts track misjudged a script branch". Depends on P3-c and its [platform depth](../p3-c-platform-depth/spec.md) pass being merged, and follows that spec's "What it means for P3-d".

## Why

P3-c made `/open-pr` watch CI, but every PR still gets the same treatment after it opens. Docs PRs wait like code PRs. `code-fast` costs nearly as much as `detail`, and with a 100-line threshold almost every ticket lands on `detail` anyway. Nothing checks that a code change works, matches its plan and is simple before the body is written. The explainer runs on every `detail` PR whether it teaches anything or not. And the whole PR run (body, explainer, CI watch, fixes) fills the main chat that grills and decisions need.

## What it is

1. **Show and Ask:** `ship.mode` picks what `/open-pr` does after opening. Show PRs can auto-merge after CI passes, when the owner turns that on.
2. **A cheaper `code-fast`** and a 300-line threshold.
3. **The three-question check** on code tracks, as three lines in `## Verification`.
4. **An explainer recommendation** from `repo-facts`, under `pr.explainer`.
5. **`/open-pr` runs its PR mechanics in a subagent**, on the `ship.helper` tier, agent-agnostic.
6. **A `Ship:` line** that records the settings in force.
7. **The Shipping guide**, `guides/shipping.md`.

## Decisions

### Show and Ask

1. **`ship.mode: [auto|show|ask]`**, default `auto`: show for the `fast` and `notes` tracks, ask for `code-fast` and `detail`. `show` or `ask` forces one for every PR in the repo. Ship (straight to `main`) stays rejected (decision 15.2).
2. **Show:** a short body, no review step, no explainer offer. The owner merges when they like, or auto-merge does (decision 4).
3. **Ask:** the `review` setting's pass, the explainer recommendation (decision 9), and a wait for the owner.
4. **Auto-merge for Show.** With `ship.automerge.docs: [on|off]` at `on` (default `off`), and only after the `CI:` line reads pass, `/open-pr` calls the platform operation `pr_automerge <pr> squash`.
   - github: `gh pr merge --auto --squash`.
   - azure: auto-complete with squash.
   - It has a `pr_automerge_command` override.
   - It is one dispatch-table entry with an answer check (platform depth decisions 1, 5).

   The method follows the platform's merge-type rule: Show PRs are docs, so squash. With the setting off, "the owner merges" holds unchanged.

### Tracks

5. **`code-fast` is cheaper than `detail`:** the three-question check and a self review. The body is `## Summary` and `## Evidence` only (no Merge Danger), there is no explainer offer, and CI is watched as usual. `detail` is unchanged: two-axis review, the explainer recommendation, the full `/pr` body. The agent may still escalate to `detail` on risk, never down.
6. **`pr.fast_code_max_lines` goes from 100 to 300**, so a ticket-sized change stays on `code-fast`.
7. **The track idea closes by test:** a `repo-facts` fixture where a branch of extensionless `sh` scripts under `code_pattern` is judged code. The misjudgement came from a missing `code_pattern` at the time, which home has since fixed. If the test passes, the idea is closed with no code change.

### The three-question check

8. **First step on `code-fast` and `detail`**, before the body. It writes three lines into `## Verification`:
   - `Works: <the evidence command> → <result>`
   - `Matches plan: <source> → yes | no (<what differs>)`
   - `Simple: yes | no (<what could go>)`

   "Matches plan" compares against the ticket row or spec the `Check:` line points to (its Touch / Not doing scope, where it has one). When the `Check:` line holds the check itself, it compares against the session note's "Scope and decisions". With neither, it writes `Matches plan: n/a (no plan)`, which does not stop. Any `no` stops and asks the owner, as a failed check does. `fast` and `notes` skip it (decision 05.7).

### The explainer

9. **`repo-facts track` prints `explainer: yes|no (<why>)`** on the `detail` track: `yes` when `code_pattern` paths change outside test files, `no` for test-only or docs changes. `/open-pr` copies the line. `pr.explainer: [ask|always|off]`, default `ask` (map 07):
   - `ask` runs `/pr-explainer` on the owner's yes;
   - `always` runs it;
   - `off` never offers it.

   The owner can ask for one on any track.
10. **`pr.test_paths: [text]`** decides which changed paths are test-only. Its default is `test.sh *-test.sh *_test.* *.test.* tests/`, which a project can tune.

### The subagent

11. **The skill text stays agent-agnostic:** "If your agent can start subagents, run steps 5-10 in one, on the `ship.helper` tier; otherwise run them inline." The skill never names a vendor's model or tool.
    - **The main session keeps:** the track, anything that needs the owner (a `no` on the three-question check, a rebase conflict, a missing `Check:` line) and publishing the explainer page when the subagent cannot.
    - **The subagent does:** the body, the explainer file, `pr-create`, the CI watch in the background, fixes for red runs up to `ship.ci_tries`, the `CI:` and `Ship:` lines, and `pr_edit`.
    - **It reports only:** the link, the merge type, the `CI:` line, and anything it stopped on.
12. **`ship.helper: [light|standard]`**, default `standard`. The tier words map to real models in one file per agent: for Claude Code, `agents/claude/` in home and its toolbox template, where `standard` is Sonnet and `light` is Haiku. Another agent adds its own mapping. `light` is something to try and measure, not the default, because fixing a red run is code work and a weak fix costs a CI try.

### The trace

13. **One `Ship:` line** in `## Verification`, on every track: `Ship: <show|ask> (<mode>, track <track>) · automerge <on|off> · ci_watch <value> · ci_tries <n> · helper <tier>`. With the `CI:` line, it is the evidence decision 15's stage-3 trial reads (decision 15.9). The trial also compares tries per PR and `gave up` counts between helper tiers.

### Settings and shape

14. **New settings declare their kind** in `defaults.md` (platform depth decision 12):
    - `ship.mode: auto  # [auto|show|ask]`
    - `ship.automerge.docs: off  # [on|off]`
    - `ship.helper: standard  # [light|standard]`
    - `pr.explainer: ask  # [ask|always|off]`
    - `pr.test_paths: ...  # [text]`

    `pr.fast_code_max_lines` changes its default to 300. `/open-pr` reads them through `settings.sh get` and does no checking of its own.
15. **Tests go through overrides** (platform depth decision 9). Only `skills/platform/test.sh` gains fake-CLI cases for `pr_automerge`.
16. **The Shipping guide** is `guides/shipping.md`, written from `guides/guide-template.md`. It covers six modules: session branch, docs fast path, Show/Ask, ci-watch, sync-main, cross-repo PRs. For each it gives the settings, how to tell it is working, and its evaluation (decision 15.12). `USING.md` and `guides/systems-map.md` link to it rather than repeat it.
17. **One branch, one PR:** `feature/p3-d-shipping-3`, one commit per ticket, merge commit. Tickets 01 and 02 can run in parallel lanes.

## Tickets

| # | Ticket | Depends on |
|---|---|---|
| 01 | `repo-facts`: the cheaper `code-fast` threshold (decision 6), the `explainer:` line and `pr.test_paths` (9, 10), the script-branch fixture test (7); the new settings typed in `defaults.md` and its copies (14); tests through overrides | platform depth merged |
| 02 | Platform `pr_automerge` operation and `pr_automerge_command` override: table entry, answer check, github and azure adapters, tests in `skills/platform/test.sh` only (4, 15) | platform depth merged |
| 03 | `/open-pr`: Show/Ask via `ship.mode` (1-3), auto-merge after a passing `CI:` line (4), the cheaper `code-fast` body (5), the three-question check (8), `pr.explainer` (9), the subagent handoff with `ship.helper` (11, 12), the `Ship:` line (13) | 01, 02 |
| 04 | `guides/shipping.md` (16); the `agents/claude` tier mapping (12) in the toolbox template (home's copy follows in a home PR); CHANGELOG; links from USING and the systems map; roadmap row | 03 |

## Check

Check: `sh skills/repo-facts/test.sh`, `sh skills/platform/test.sh`, `sh skills/settings/test.sh`, `sh skills/ci-watch/test.sh`, `sh tools/githooks-test.sh` and `sh tools/lint-skills` pass. Then the real run in Workflow:
1. A docs PR shows `Ship: show (auto, track fast)` or `(…, track notes)` and `CI: skipped (docs, ci.skip_docs)`, and has no review or explainer step.
2. A code-fast PR shows the three `Works:`, `Matches plan:`, `Simple:` lines, a Summary and Evidence body with no Merge Danger, and no explainer.
3. A detail PR shows `explainer recommended: yes|no, because …`.
4. Each of those PRs was opened by a subagent, and the main chat holds only its report.

## Done when

- `ship.mode`, `ship.automerge.docs`, `ship.helper`, `pr.explainer` and `pr.test_paths` are in `defaults.md` with kinds, and `pr.fast_code_max_lines` is 300.
- `/open-pr` names no vendor model and no `gh` or `az` command.
- `pr_automerge` is one platform-table entry.
- `guides/shipping.md` exists, and USING and the systems map link to it.
- The track idea is closed by its fixture test.
- The Check passes, with its output in the PR's `## Verification`.

## Out of scope

- A cross-repo PR mechanism (decision 15.7: home already does it by hand).
- The docs consistency pass (waits on decision 34's review skill).
- Ship straight to `main`.
- Auto-merge for code PRs.
- REST fallbacks, `ps1` ports.
