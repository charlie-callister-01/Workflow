# 0009: remove retired settings

## What and why

A setting the toolbox has retired no longer does anything, and reading it is an error. The list of retired settings (with the reason for each) lives in the settings defaults; this migration reads it from there, so it stays right when a setting is retired later (a new retirement then makes this Check fail again, and a project runs these steps again).

## Steps

1. Run `sh "$SETTINGS_SH" . retired` from the project root (`$SETTINGS_SH` is the path `refit.sh` gives every Check; outside refit use `skills/settings/settings.sh` in the toolbox). It prints one `<key>: <reason>` line for each retired setting the project still has. None: nothing to do.
2. For each line, find the key in `docs/agents/workflow-settings.md` (or the `## Checks` section of `AGENTS.md`). Where the reason says "replaced by <new>" and the old value matters, ask the owner whether to carry it to the new setting, then write it there. Where the reason says `gone: ...`, just remove the line.
3. Delete the retired key's line.
4. Docs: for each key removed, run `sh "$DOC_CHECK" names <key>` and reword or delete each live-doc line it lists. Re-run `retired` until it prints nothing.

`preset` is the one retired key this migration leaves alone: [0010](0010-preset-to-seed.md) moves it into `## Seeded from` (and its Check ignores a `preset:` line until 0010 has run), so a v1 project is not stuck on 0009 first.

Check: `o=$(sh "$SETTINGS_SH" . retired) || exit 2; test -z "$(printf '%s\n' "$o" | grep -v '^preset:')"`

## Rollback

`git revert` this migration's commit. The Check is safe to re-run.
