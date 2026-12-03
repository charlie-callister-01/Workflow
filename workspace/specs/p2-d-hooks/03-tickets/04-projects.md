# 04 Projects

Status: in review (Fitness-App #37, knowledge #1, one private app #69; Fitness-App ruleset on)
Blocked by: ticket 01
Spec: [P2-d Hooks](../spec.md), decisions 6 and 8
Repo: every other repo in home's `## Other repos`

## What

- Per repo, a `chore/githooks` branch: `.githooks/` copied from `templates/.githooks/` and staged executable (`git add --chmod=+x .githooks/*`; Git for Windows otherwise adds them as 100644 and Linux or macOS clones skip them), `core.hooksPath` set in the local clone, and for a public repo `private_terms_check: on` in its `workflow-settings.md` (a repo without that file runs on the defaults). One fast-track PR per repo; the owner merges.
- Fitness-App (public): P2-c's main ruleset applied by the main session with `gh api` after the owner's yes.

## Check

In each repo, a commit on `main` in a scratch clone with the hooks on is refused with the fix named, and a feature-branch commit passes; `gh api repos/<owner>/Fitness-App/rulesets` lists the main ruleset.
