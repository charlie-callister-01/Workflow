# PR practices: frequency, size, tiers and CI cost

## Summary

- **Size and frequency.** The primary sources agree: make changes small, integrate them often, and review them fast. Google suggests about 100 lines per change and treats 1,000 as usually too large. DORA says a batch that takes over a week is too big. Trunk-based material keeps branches to hours, or a couple of days at most. None of them asks for *more PRs* as a goal. They ask for short-lived, small integrations. For a solo developer with an agent, the PR buys a CI run, a record and an owner-controlled merge. It is not a second reviewer.
- **Tiers already exist in practice.** Ship/Show/Ask is the established way to classify changes. GitHub supports one template per PR type (a `PULL_REQUEST_TEMPLATE/` folder, chosen with `?template=` or `gh pr create --template`), and labels can be set at creation. A fast / notes / detail scheme maps onto these without new machinery.
- **Docs-only PRs and CI.** `paths-ignore` on a *required* check leaves the PR stuck at "Pending". GitHub's documented answers are "don't require skippable workflows" or skip at **job** level with `if:`, because a skipped job reports Success. `[skip ci]` has the same Pending problem. Private-repo Actions allowances are now money, not minutes: Free $12/month, Pro $18/month, which is about 2,000 and 3,000 Linux minutes. Windows costs about 1.7 times Linux and macOS about 10 times. Public repos are free on standard runners.
- **Azure Pipelines.** Path filters work on CI triggers and on build-validation branch policies. A policy with a path filter applies only when matching files change. The free Microsoft-hosted tier for private projects gives 1 job, 60 minutes per run and 1,800 minutes per month, once billing is linked.
- **Agent cost of PR ceremony.** I found no credible source that measures the token cost of generating PR bodies. The cost guidance from the agent tooling points at context size, not output length, as the main driver.

## Question

How often, and how big, should PRs be in a one-developer-plus-agent workflow? How do real teams tier PRs (docs vs. code, Ship/Show/Ask, templates, labels), and how could a fast / notes / detail scheme work? How do we avoid spending CI minutes on docs-only changes, on GitHub Actions and Azure Pipelines? Is there evidence on the token cost of PR ceremony?

Context: decision 15 already set one branch per session for docs and notes, separate PRs only for code, a second repo or a wanted mid-session merge, docs = Show and code = Ask, and a docs-only fast path.

## Sources

All checked 2026-12-02.

- Google eng-practices, [Small CLs](https://google.github.io/eng-practices/review/developer/small-cls.html) and [Speed of code reviews](https://google.github.io/eng-practices/review/reviewer/speed.html)
- DORA, [Working in small batches](https://dora.dev/capabilities/working-in-small-batches/) and [Trunk-based development](https://dora.dev/capabilities/trunk-based-development/)
- [trunkbaseddevelopment.com: short-lived feature branches](https://trunkbaseddevelopment.com/short-lived-feature-branches/)
- Rouan Wilsenach, [Ship / Show / Ask](https://martinfowler.com/articles/ship-show-ask.html) (martinfowler.com, 2021-09-08)
- Martin Fowler, [Patterns for Managing Source Code Branches](https://martinfowler.com/articles/branching-patterns.html)
- GitHub docs:
  - [Creating a pull request template](https://docs.github.com/en/communities/using-templates-to-encourage-useful-issues-and-pull-requests/creating-a-pull-request-template-for-your-repository)
  - [Query parameters for PRs](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/proposing-changes-to-your-work-with-pull-requests/using-query-parameters-to-create-a-pull-request)
  - [About pull requests (drafts)](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/proposing-changes-to-your-work-with-pull-requests/about-pull-requests)
  - [About protected branches](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches)
  - [`gh pr create`](https://cli.github.com/manual/gh_pr_create)
- GitHub Actions docs:
  - [Workflow syntax (`paths`, `concurrency`)](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax)
  - [Troubleshooting required status checks](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/collaborating-on-repositories-with-code-quality-features/troubleshooting-required-status-checks)
  - [Skipping workflow runs](https://docs.github.com/en/actions/managing-workflow-runs-and-deployments/managing-workflow-runs/skipping-workflow-runs)
  - [Control jobs with conditions](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-jobs-with-conditions)
  - [Events that trigger workflows](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows)
- GitHub billing: [Actions billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions) and [GitHub's plans](https://docs.github.com/en/get-started/learning-about-github/githubs-plans)
- Azure DevOps docs:
  - [Azure Repos Git triggers](https://learn.microsoft.com/en-us/azure/devops/pipelines/repos/azure-repos-git?view=azure-devops) (updated 2026-08-07)
  - [Branch policies](https://learn.microsoft.com/en-us/azure/devops/repos/git/branch-policies?view=azure-devops) (updated 2026-11-09)
  - [Parallel jobs](https://learn.microsoft.com/en-us/azure/devops/pipelines/licensing/concurrent-jobs?view=azure-devops) (updated 2026-11-03)
- Claude Code docs, [Manage costs effectively](https://code.claude.com/docs/en/costs)

## What I learned

### 1. How often, how big, and when a PR is needed at all

**Size.**
- Google: "100 lines is usually a reasonable size for a CL, and 1000 lines is usually too large." File spread counts too: 200 lines in one file can be fine, but not across 50 files. "When in doubt, write CLs that are smaller than you think you need to write." Deleting files and trusted automated refactors are exceptions. ([Small CLs](https://google.github.io/eng-practices/review/developer/small-cls.html))
- Why small: faster, more thorough review, fewer hidden bugs, easier rollback, and less wasted work if the change is rejected. (same page)

**Batching.**
- DORA: "working in small batches predicts software delivery performance". "Any batch of code that takes longer than a week to complete and check is too big".
- DORA also says small batches "amplif[y] the positive impact of AI adoption" and are "a critical countermeasure" to the instability that AI adoption can bring. A pitfall it names is regrouping small batches before test or release. ([DORA small batches](https://dora.dev/capabilities/working-in-small-batches/))

**Branch life.**
- DORA: "three or fewer active branches". Branches "typically last no more than a few hours", and developers merge to trunk "at least once a day". ([DORA TBD](https://dora.dev/capabilities/trunk-based-development/))
- trunkbaseddevelopment.com: a short-lived branch "should only last a couple of days", and "time spent waiting for review counts". One developer per branch. One developer plus their agents count as one unit. ([TBD short-lived branches](https://trunkbaseddevelopment.com/short-lived-feature-branches/))

**Review latency.**
- Google: "One business day is the maximum time it should take to respond to a code review request". "Most complaints about the code review process are actually resolved by making the process faster." ([Speed](https://google.github.io/eng-practices/review/reviewer/speed.html))
- Fowler: pre-integration review "always introduces some latency into the integration process". High-trust teams can use post-commit review instead. ([Branching patterns](https://martinfowler.com/articles/branching-patterns.html))

**PR per change vs. batching.**
- None of these sources treats the PR as the unit to maximise. The unit is a small, integrated change.
- A session branch with several small commits, merged once, fits DORA and trunk-based guidance if it lives hours to a day or so. Leaving it open across several sessions does not fit.
- Opening many tiny PRs a day adds review and merge latency. For one merger (the owner), that queue is the main cost. This is my inference from the latency points above.

**When a solo developer needs a PR.** Ship/Show/Ask names three cases:
- Ship: commit to mainline, no PR. Fits docs and established patterns.
- Show: open a PR and merge it without waiting.
- Ask: open a PR and wait for feedback.

It adds that "Engineers should be able to merge their own pull requests". Approval rules often signal a trust problem. ([Ship/Show/Ask](https://martinfowler.com/articles/ship-show-ask.html))

The documented things that only a PR gives you:
- **CI on the change before merge.** Required status checks gate merges ([protected branches](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches)).
- **A durable, linkable record** of the review conversation.
- **A merge gate** the agent cannot pass. Here that gate is policy: the agent never merges.

So the triggers that make a PR needed are:
- code, which wants CI and Ask-level attention;
- risk, such as migrations, security, deploy config or cross-repo effects;
- deployment, where a merge to `main` deploys;
- wanting CI;
- wanting a record or a merge point that other work depends on.

Docs or notes with none of these triggers only need to reach `main` eventually. They can ride the session branch. (Synthesis.)

### 2. Tiering PRs

**What exists in practice.**
- **Ship/Show/Ask** is a classification for each change, on a spectrum from "Always Ship" to "Always Ask". ([Ship/Show/Ask](https://martinfowler.com/articles/ship-show-ask.html))
- **Multiple PR templates.** Put them in `.github/PULL_REQUEST_TEMPLATE/` (or in the repo root or `docs/`). Pick one with the `template` query parameter. The web UI shows no chooser. Templates must be on the default branch. ([templates](https://docs.github.com/en/communities/using-templates-to-encourage-useful-issues-and-pull-requests/creating-a-pull-request-template-for-your-repository), [query params](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/proposing-changes-to-your-work-with-pull-requests/using-query-parameters-to-create-a-pull-request))
- **From the CLI.** `gh pr create --template <file>`, or `--body-file`. `--label` sets labels and `--draft` opens a draft. ([gh pr create](https://cli.github.com/manual/gh_pr_create))
- **Labels.** They can be set at creation (`labels=` query parameter, `--label`). Workflows can branch on them, which makes a label a cheap machine-readable track marker.
- **Drafts.** They "cannot be merged, and code owners are not automatically requested to review them" ([about PRs](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/proposing-changes-to-your-work-with-pull-requests/about-pull-requests)).
- **Risk-based review.** Google sets a stricter bar for large or unsplittable changes: agree with reviewers in advance and expect a longer review ([Small CLs](https://google.github.io/eng-practices/review/developer/small-cls.html)).

**How the three tracks could map.** This is a sketch, not a decision.

| Track | Ship/Show/Ask | Typical content | Body | CI | Merge |
|---|---|---|---|---|---|
| fast | Ship-like Show | a typo, a two-row table addition, a link fix | 1 to 3 lines, no template | none (path-skipped at job level) | squash, owner merges when convenient |
| notes | Show | session notes, research, plans, roadmap, a session's docs batch | short template: what changed and why, files list | none, or a docs lint | squash, end of session |
| detail | Ask | code, CI config, scripts, cross-repo or risky changes | full template plus an explainer | full CI required | merge commit, after review |

Variants and trade-offs:
- **A. Fast folds into notes.** Fast becomes "commit on the session branch, no PR of its own". This is closest to decision 15 and trunk-based practice, and it means one PR to merge instead of several. The cost is that a fast fix waits for the end of the session to reach `main`.
- **B. Fast as its own Ship-like PR.** Use this when the fix must land now, for example when another repo or session reads it. It is quick to land, but it adds to the owner's merge queue, which is the latency cost Google and DORA warn about.
- **C. Track chosen by path.** Docs-only diffs become notes (or fast, if under N lines). Any code path becomes detail. This is mechanical and checkable by a script or CI, but it needs a path list for each repo.
- **D. Track chosen by risk.** Use the trigger list in section 1. It is more judgement and less mechanical. A small code change can still be detail.
- **E. Mark the track with a label plus a template**, for example `track:fast|notes|detail`. CI and the owner can filter on it, but that is three templates to maintain. If fast has no template, there are two.

### 3. Not wasting CI on docs-only changes

**GitHub Actions**
- **`paths` / `paths-ignore`.** You cannot use both for the same event; use `paths` with `!` negation instead. A workflow is skipped when all changed files match `paths-ignore`. ([workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax))
- **Diff limits.** If the diff exceeds 3,000 files and the matching files are not in the first 3,000, the workflow does not run. It always runs when a push has more than 1,000 commits or diff generation times out. (same page)
- **The required-check trap.** When path, branch or commit-message filtering skips a workflow, its checks "stay in a 'Pending' state and block merging". GitHub's documented fix is "Avoid requiring workflows that can be skipped." ([troubleshooting required checks](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/collaborating-on-repositories-with-code-quality-features/troubleshooting-required-status-checks))
- **The documented workaround: skip at job level.** "A job that is skipped will report its status as 'Success'. It will not prevent a pull request from merging, even if it is a required check." ([conditions](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-jobs-with-conditions)) Required checks accept `successful`, `skipped` or `neutral` ([protected branches](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches)).
  - Pattern: the workflow always triggers. A cheap first job runs `git diff --name-only` against the base branch, or uses a third-party paths-filter action, and outputs `code=true|false`. Build and test jobs `needs:` it with `if: needs.changes.outputs.code == 'true'`. Jobs that need a skipped job are skipped as well (workflow syntax, `needs`).
  - Cost: one short job per docs PR instead of zero.
  - Keep job names unique across workflows, or required checks become ambiguous (protected branches page).
- **`[skip ci]`** (also `[ci skip]`, `[no ci]`, `[skip actions]`, `[actions skip]`, or a `skip-checks: true` trailer):
  - It applies to `push` and `pull_request` only. For `pull_request` it must be in the HEAD commit.
  - Skipped required checks stay Pending. To unblock, push a commit without the marker. ([skipping runs](https://docs.github.com/en/actions/managing-workflow-runs-and-deployments/managing-workflow-runs/skipping-workflow-runs))
  - So it suits repos *without* required checks.
- **Concurrency.** `concurrency: { group: ..., cancel-in-progress: true }` cancels superseded runs in the same group, such as earlier pushes to the same PR ([workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax)). This is useful when an agent pushes several fix-up commits in a row.
- **Draft PRs.** `pull_request` runs by default on `opened`, `synchronize` and `reopened`, and the docs do not exclude drafts. `ready_for_review` and `converted_to_draft` are separate activity types ([events](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows)). Skipping drafts takes a job `if:` on `github.event.pull_request.draft`. The events page gives no example of this; it is an inference from the event payload.

**GitHub Actions billing** (checked 2026-12-02)
- Included compute is now a dollar amount, "not a fixed number of minutes":

  | Plan | Included compute | Artifact storage |
  |---|---|---|
  | Free (personal or org) | $12/month | 500 MB |
  | Pro | $18/month | 1 GB |
  | Team | $18/month | 2 GB |
  | Enterprise Cloud | $300/month | 50 GB |

  ([Actions billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions), [plans](https://docs.github.com/en/get-started/learning-about-github/githubs-plans))
- Per-minute rates:
  - Linux 2-core: $0.006
  - Linux 1-core: $0.002
  - Windows 2-core: $0.010
  - macOS: $0.062
- Derived (my arithmetic, not a doc figure):
  - Free covers about 2,000 Linux 2-core minutes, about 1,200 Windows or about 190 macOS.
  - Pro covers about 3,000 Linux, 1,800 Windows or 290 macOS.
  - The effective multipliers are about 1.7 for Windows and about 10 for macOS, relative to Linux 2-core. The page publishes rates, not multipliers.
- **Public repos.** Standard hosted runners are free and do not use the allowance. Larger runners are billed. (Actions billing)
- **Not verified this session:** whether branch protection or rulesets with required checks are available on *private* repos under the Free personal plan. The protected-branches page fetched did not state it. Check this before relying on required checks in a private repo.

**Azure Pipelines**
- **CI trigger path filters.** `trigger: paths: include/exclude`, with wildcards supported. With no filter, the root is implicitly included. ([Azure Repos Git triggers](https://learn.microsoft.com/en-us/azure/devops/pipelines/repos/azure-repos-git?view=azure-devops))
- **PR validation is a branch policy** (Build validation), and it can be Required or Optional. Its optional **Path filter** means "the policy applies only to files that match the filter". A docs-only PR then does not need the build, which avoids GitHub's Pending trap. ([branch policies](https://learn.microsoft.com/en-us/azure/devops/repos/git/branch-policies?view=azure-devops))
- **`[skip ci]`** and its variants (`[skip azp]`, and others) skip push-triggered CI. Build-validation policy pipelines still run on the merge commit regardless, and CI on the target runs after merge. ([triggers](https://learn.microsoft.com/en-us/azure/devops/pipelines/repos/azure-repos-git?view=azure-devops))
- **Free tier for private projects** (Microsoft-hosted): 1 parallel job, 60 minutes per run, 1,800 minutes per month. You enable it by linking an Azure subscription through billing setup. Self-hosted: 1 free parallel job with no time limit. Public projects are retired; existing ones convert to private in 2027. ([parallel jobs](https://learn.microsoft.com/en-us/azure/devops/pipelines/licensing/concurrent-jobs?view=azure-devops))

### 4. Cost of PR ceremony for AI agents

- I found **no credible primary source** that measures the token or usage cost of an agent writing PR bodies. A search turned up studies on the *description quality* of agent PRs and on the token cost of agent *code review*, but nothing on PR-body generation cost. I did not rely on them.
- The owner's agent tooling says:
  - Cost "scales with context size". Extended thinking tokens are billed as output.
  - Instructions moved from always-loaded files into on-demand skills save tokens.
  - Subagents keep verbose work out of the main context.
  - Enterprise average: about $13 per active day.

  ([Claude Code costs](https://code.claude.com/docs/en/costs))
- Inference: a short PR body is cheap to *write*. The ceremony cost is in what the step loads, such as a PR-writing skill, a long template, diff reading, or an explainer subagent, plus the extra turns. That cost repeats for each PR. Fewer PRs per session and lighter tracks cut it. The size of the saving is unmeasured.

## Options for the toolbox

1. **Keep decision 15 as is**, and define fast as "a commit on the session branch, no PR of its own". Then there are two PR shapes: notes (Show, short body) and detail (Ask, full template plus explainer).
2. **Adopt all three tracks as PR shapes.** fast = a PR with a 1 to 3 line body and no template, notes = a short template, detail = the full template. Use fast only when a change must reach `main` before the session ends.
3. **Choose the track mechanically by path** (docs-only = notes/fast, anything else = detail), with the agent allowed to escalate to detail on the risk triggers. A per-repo path list lives in `workflow-settings.md`.
4. **Choose the track by the trigger list** (code, risk, deploy, wants CI, wants a record): no trigger means no PR of its own.
5. **Mark tracks with a `track:*` label** at creation (`gh pr create --label`), plus templates in `.github/PULL_REQUEST_TEMPLATE/` for notes and detail only.
6. **CI pattern for repos with required checks:** an always-triggered workflow with a changed-files job, then job-level `if:` (skipped counts as Success). Never put `paths-ignore` on a required workflow. Add `concurrency` with `cancel-in-progress` on PR workflows.
7. **CI pattern for repos without required checks:** `paths-ignore` for docs folders is enough. Allow `[skip ci]` in docs-only commits.
8. **Cap batching:** a session branch merges by the end of the session, or within one to two days, following the trunk-based limit. It never carries over unmerged into a third session.
9. **Measure before optimising the agent cost:** record `/usage` session cost for a few PR-heavy sessions and a few single-PR sessions before deciding whether PR ceremony is worth trimming further.
