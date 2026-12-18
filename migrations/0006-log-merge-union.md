# 0006: LOG.md merges by union

## What and why

Two branches that each add a LOG line conflict on the same top lines. Git's built-in union driver keeps both, so `.gitattributes` needs `docs/LOG.md merge=union`.

## Steps

1. If `.gitattributes` does not exist, create it.
2. Add the line `docs/LOG.md merge=union` when it is missing.

Check: `[ -f .gitattributes ] && tr -d '\r' < .gitattributes | grep -qxF 'docs/LOG.md merge=union'`

## Rollback

`git revert` this migration's commit.
