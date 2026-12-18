# 0005: .scratch becomes workspace

## What and why

Planning files live in `workspace/` now (decision 43), not `.scratch/`. History should follow the files, so tracked files move with `git mv`.

## Steps

1. If there is no `.scratch/`, nothing to do beyond step 4.
2. For each tracked file under `.scratch/`, `git mv` it to the same path under `workspace/` (`.scratch/archive/` becomes `workspace/archive/`). Create folders as needed. Where a target already exists, ask the owner.
3. Move untracked files with plain `mv`, then remove the empty `.scratch/`.
4. Ignore rules follow: change `.scratch` lines in `.gitignore` to the `workspace/` paths that were ignored (ask the owner when the whole `.scratch/` was ignored: which parts of `workspace/` should stay untracked). Update settings that mention `.scratch/` (for example `spec_folder:`) the same way.

Check: `test ! -e .scratch && ! grep -qs '^/\?\.scratch' .gitignore && ! tr -d '\r' < docs/agents/workflow-settings.md 2>/dev/null | grep -q '\.scratch'`

## Rollback

The reverse `git mv` of each file (or `git revert` of this migration's commit).
