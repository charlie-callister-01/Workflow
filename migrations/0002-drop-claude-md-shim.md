# 0002: drop the CLAUDE.md shim

## What and why

`AGENTS.md` is the one instruction file for every agent. Before v2 a `CLAUDE.md` containing only `@AGENTS.md` pointed Claude at it; the harness now does that itself, so the shim is dead weight.

## Steps

1. If there is no `CLAUDE.md`, nothing to do.
2. If `CLAUDE.md` holds only `@AGENTS.md` (ignoring blank lines and CRs), `git rm CLAUDE.md`.
3. If it holds anything else, ask the owner how to merge it: usually move the extra text into `AGENTS.md` (or `git mv CLAUDE.md AGENTS.md` when the project has no `AGENTS.md`), then `git rm CLAUDE.md`. Do not drop content without the owner's answer.

Check: `test ! -e CLAUDE.md`

## Rollback

`git revert` this migration's commit.
