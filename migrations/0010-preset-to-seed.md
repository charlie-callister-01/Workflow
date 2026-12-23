# 0010: preset to seed

## What and why

A v1 project was primed by a **preset** (`full`, `lite`, `fast-lane`, `team`) and records it as a `preset:` line. The toolbox now primes by seed: `## Seeded from` in `docs/agents/workflow-settings.md` records who the project is for (`audience`), how much rides on it (`stakes`), the date and the toolbox commit the seed came from. This migration writes that section, removes the `preset:` line and offers the seed's Checks lines. The `preset` key is on the retired list in the settings defaults, so migration 0009's rule covers any later copy.

## Steps

1. No `docs/agents/workflow-settings.md` yet: leave this migration pending. Once `distribute` has seeded the file (with its own `## Seeded from`), re-check; it may already pass.
2. Read the owner's answers from the header of `workspace/refit/refit.md` (`audience:` and `stakes:`; asked by `/refit-workflow` during the audit's grill, never guessed). Defaults from the old preset, for the question only: `full`, `lite`, `fast-lane` give `personal` and `everyday`; `team` gives `shared` and `everyday`. Answers missing from the header: ask the owner now and record them there.
3. In the settings file add a `## Seeded from` section with four lines: `audience:` (`personal` or `shared`), `stakes:` (`spike`, `everyday` or `production`), `seeded:` (today's date) and `seed_version:` (the toolbox commit the refit is checked against: `git -C <toolbox> rev-parse --short origin/main`). Copy the section's shape from the toolbox's `templates/docs/agents/workflow-settings.md`. Then delete the `preset:` line (and the `preset:` line's copy in the `## Checks` of `AGENTS.md`, if any).
4. Checks lines, offered as a diff, never applied unasked. Print the seed's lines whose key the project does not have (`W` is the toolbox, `<stakes>` the answer from step 2):

   `sed -n '/<!-- seed:checks -->/,/<!-- \/seed:checks -->/p' W/seeds/<stakes>.md | grep '^- ' | awk 'NR==FNR { split($0, a, ":"); have[a[1]] = 1; next } { split($0, a, ":"); if (!(a[1] in have)) print }' AGENTS.md -`

   Show the owner each missing line and add the ones they accept under `## Checks`, at the end of the section. A line the project already has is never changed, even when its value differs from the seed's: that is the owner's choice. Every other line of `AGENTS.md` stays as it was.
5. Docs: run `sh "$DOC_CHECK" names preset` from the project root (`$DOC_CHECK` is the path `refit.sh` gives every Check). List each line to the owner and reword or delete it with them (a `## Workflow (preset: ...)` heading, a README line about presets). Re-run until it prints nothing.

Check: `f=docs/agents/workflow-settings.md; test -f "$f" && sh "$DOC_CHECK" names preset >/dev/null && tr -d '\r' < "$f" | awk '/^- preset:/ { bad = 1 } /^## / { s = ($0 == "## Seeded from") } s && /^- [a-z_]+:/ { k = $2; sub(/:$/, "", k); v = $0; sub(/^- [a-z_]+: */, "", v); sub(/ *#.*$/, "", v); val[k] = v } END { exit !(!bad && val["audience"] ~ /^(personal|shared)$/ && val["stakes"] ~ /^(spike|everyday|production)$/ && val["seeded"] != "" && val["seed_version"] != "" && index(val["seeded"] val["seed_version"], "{{") == 0) }'`

## Rollback

`git revert` this migration's commit. The Check is safe to re-run.
