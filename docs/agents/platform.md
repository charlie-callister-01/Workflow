# Platform: github

For: personal projects. Light on process; GitHub is the code, PR and CI home.

Copy this file into the project as `docs/agents/platform.md`.

## Settings for `workflow-settings.md`

- pr_command: `gh pr create --base <base> --title "<title>" --body-file <file>` (see `tools/gh-pr.md`)
- pr_list_command: `gh pr list --state open --json number,title,headRefName --jq '.[] | [.number,.title,.headRefName] | @tsv'`
- CI: `.github/workflows/*.yml`; add `.github/` to `code_pattern`.
- Merge type: squash for docs-only, merge commit for code. GitHub sets the merge method when the PR is merged, not when it is opened: choose it in the merge button (or `gh pr merge --squash|--merge`).
- Text: GitHub keeps Unicode, so no ASCII rule.

## Optional extras
- Branch protection on `main`: require the CI check; self-approval is fine solo.
- `gh pr merge --auto --squash` for docs-only PRs once CI passes.
- GitHub Projects as a one-way mirror of phases and specs (only if you want a board).
