# 0005: .scratch becomes workspace

## What and why

Planning files live in `workspace/` now (decision 43), not `.scratch/`. History should follow the files, so tracked files move with `git mv`. Docs and ignore rules that still name `.scratch` are dead, so they are fixed in the same pass.

## Steps

1. If there is no `.scratch/`, skip to step 4.
2. For each tracked file under `.scratch/`, `git mv` it to the same path under `workspace/` (`.scratch/archive/` becomes `workspace/archive/`). Create folders as needed. Where a target already exists, ask the owner.
3. Move untracked files with plain `mv`, then remove the empty `.scratch/`.
4. Ignore rules follow: change `.scratch` lines in `.gitignore` to the `workspace/` paths that were ignored (ask the owner when the whole `.scratch/` was ignored: which parts of `workspace/` should stay untracked). Update settings that mention `.scratch/` (for example `spec_folder:`) the same way.
5. Do the same for `.git/info/exclude` (it is local, so it is in no commit): rewrite each `.scratch` entry to the `workspace/` path. If an entry covers private data (notes, drafts, anything kept out of the repo on purpose), warn the owner and ask which `workspace/` paths stay excluded, rather than dropping the exclusion.
6. Docs: run `sh "$DOC_CHECK" names .scratch` from the project root (`$DOC_CHECK` is the path `refit.sh` gives every Check; outside refit use `skills/doc-check/doc-check.sh` in the toolbox). Each line it lists, in live docs (the LOG and `archive/` folders are skipped), names the old folder: change it to `workspace/`. Re-run until it prints nothing.

Check: `test ! -e .scratch && ! grep -qs '^/\?\.scratch' .gitignore && ! tr -d '\r' < docs/agents/workflow-settings.md 2>/dev/null | grep -q '\.scratch' && sh "$DOC_CHECK" names .scratch`

## Rollback

The reverse `git mv` of each file (or `git revert` of this migration's commit); put the `.git/info/exclude` entries back by hand. The Check is safe to re-run.
