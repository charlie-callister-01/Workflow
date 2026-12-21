# NNNN: <what it does, a few words>

## What and why

One short paragraph: what changed in the toolbox and why a project needs this step.

## Steps

1. The first step, in the project root (use `git mv` for renames).
2. The next step. Ask the owner where a judgment call is needed.

3. If the migration renames or retires something: run `sh "$DOC_CHECK" names <old name>...` and fix each live-doc line it lists (the Check below calls it too).

Check: `test ! -e path/that/should/be/gone && sh "$DOC_CHECK" names <old name>`

## Rollback

How to undo the steps (for example `git revert` of this migration's commit, or the reverse `git mv`).

<!-- Rules for the author (delete this block in a copy):
- A migration may be tightened later. Its Check must stay safe to re-run on a project that already passed it, and a new number is for a new change only.
- A migration that renames or retires something calls `doc-check names` with the old names in its Check, so no live doc keeps pointing at them. `refit.sh` sets `$DOC_CHECK` and `$SETTINGS_SH` for every Check.
- A migration the owner may decline has a setting, and its Check passes when the setting says so. -->

