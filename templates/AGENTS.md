# {{project_name}}

{{project_summary}}

## Start here
1. `/start-session`: one `session-facts` call (branch, open PRs, the session note's next step). Do not re-derive state from git. `/save-session` before a `/clear`.
2. Need the plan? `docs/PLAN.md`. Terms? `GLOSSARY.md`. A phase? Only `docs/phases/P-NN.md`.
3. Workflow settings: `docs/agents/workflow-settings.md` (seed, platform, commands, paths).

## Solution map
- `{{src_path}}`: {{src_description}}
- `{{tests_path}}`: mirror each src project.

## Commands (run from repo root)
- Build/test: `{{test_command}}`. Format: `{{format_command}}`.
- CI: `{{ci_file}}` on {{platform}}; PRs into `main` must pass it.
- Open PRs only with `/open-pr`.

## Workflow
- Branch `feature/name`, `chore/` or `fix/`; never commit to `main`. Commits: `type(scope): message`.
- The checks this project runs are under `## Checks` below.

<!-- Marker names, read and edited by `distribute`; keep each start and end pair intact.
     `shared-only` wraps the block for shared repos; personal repos have it deleted.
     `working-rules` sits inside it; kept only when the owner opts in. -->
<!-- shared-only:start -->
## Shared rules
- Branch `feature/name`, `chore/` or `fix/`; never commit to `main`; one PR per branch.
- The Checks below apply to everyone, agents and people. Record the ones you ran under `## Verification` in the PR (the PR template has the section).
- Pick a flow by size and say it in one line before starting; if the work grows, stop and move up, never down.

| Flow | Size | Steps (by hand; skill in brackets) |
|---|---|---|
| Start project | a new repo | set up the workflow [`/setup-workflow`], grill the idea [grill-with-docs], write the plan and first spec |
| New feature | several decisions, sessions or PRs | grill [grill-with-docs], write spec and tickets [to-spec, to-tickets], build ticket by ticket [implement], review [code-review], size check, ship [`/ship`] |
| Small feature | one or two decisions, one session, one PR | grill [grilling], write the spec [to-spec], build [implement], review [code-review], ship |
| Small change | no decision worth writing down, ~30 lines or 2 files | say what you touch and what you don't, change, review if code, ship |
| Bug fix | something that should work doesn't | reproduce [diagnosing-bugs], failing test, fix, review, ship |
| Spike | the output is knowledge, not merged code | question, research or prototype on `throwaway/`, write a note; only the note merges |

<!-- working-rules:start -->
### Working rules
1. Touch only what was asked.
2. Surface assumptions; stop and ask when requirements conflict.
3. Push back when something is wrong.
4. Prefer boring: code is a liability.
<!-- working-rules:end -->
<!-- shared-only:end -->

## Checks
{{checks}}

## Context discipline
- Don't read whole large files or build output. Grep first, read ranges.
- Delegate wide searches/reviews to subagents; keep only conclusions in the main thread.
- Keep this file under ~60 lines of your own text; put detail in `docs/`.

## Agent skills
- Issue tracker: `docs/agents/issue-tracker.md`. Triage labels: `docs/agents/triage-labels.md`. Domain docs: `docs/agents/domain.md`. Platform: `docs/agents/platform.md`.
