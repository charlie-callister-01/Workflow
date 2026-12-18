# 0007: add private_terms_file

## What and why

With `private_terms_check: on` and no `private_terms_file`, the pre-push check has no deny-list and does nothing (it only warns, P4-a ticket 06). The line makes the check real. A project that does not have the check on needs nothing.

## Steps

1. If `docs/agents/workflow-settings.md` has no `- private_terms_check: on` line, or already has a `- private_terms_file:` line, nothing to do.
2. Find the terms file: look for a `private-terms.txt` in the project, then in a sibling `../home/`. Add `- private_terms_file: <path>` (relative to the repo root) next to the `private_terms_check:` line.
3. If no terms file is found, ask the owner for its path, or whether to turn the check off (`- private_terms_check: off`).

Check: `! tr -d '\r' < docs/agents/workflow-settings.md 2>/dev/null | grep -q '^- private_terms_check: *on\( \|$\)' || grep -q '^- private_terms_file:' docs/agents/workflow-settings.md`

## Rollback

`git revert` this migration's commit.
