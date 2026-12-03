# 03 Home onto the template

Status: not started
Blocked by: ticket 01
Spec: [P2-d Hooks](../spec.md), decisions 3 and 9
Repo: home

## What

- Home's `.githooks/` becomes a copy of the toolbox's `templates/.githooks/` (`pre-commit` and `pre-push`); its `docs/agents/workflow-settings.md` sets `main_paths_file: scripts/main-paths` and leaves `private_terms_check` off.
- `scripts/pre-commit-test.sh` is retired (the toolbox's `tools/githooks-test.sh` covers the hooks); home's `AGENTS.md` repo map updated.
- Home worktrees branched before this merges carry the old settings file, and the hook reads `main_paths_file` from the checked-out tree: rebase or remove them, or `/idea` from them is refused.

## Check

`sh scripts/main-commit-test.sh` and `sh scripts/idea-test.sh` pass; in a scratch clone of home with the hooks on, a commit on `main` outside `inbox/`, `markers/` and `machines/` is refused, one under `inbox/` commits, and a `main-commit append` push goes through the new `pre-push`.
