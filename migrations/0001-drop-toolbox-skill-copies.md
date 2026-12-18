# 0001: drop toolbox skill copies

## What and why

Before v2 the toolbox copied its skills into each project's `.claude/skills/`. Now the agent harness gets them from the toolbox install, so a project copy only goes stale (Fitness-App still has a retired `ship`). A copy is a skill folder whose name matches a toolbox skill (retired names included) or whose `SKILL.md` description carries the `[wf` stamp. Project-only skills stay.

## Steps

1. List the folders in `.claude/skills/`. For each one, decide: it is a toolbox copy if its name is one of `ship`, `day-log`, `end-session`, `idea`, `map-repo`, `open-pr`, `pr-explainer`, `refit-workflow`, `save-session`, `setup-workflow`, `start-session`, `thermo-nuclear-code-quality-review`, `vault-note`, or its `SKILL.md` has a `description:` line containing `[wf`.
2. `git rm -r` each toolbox copy. Leave every other skill folder alone.
3. If a folder looks like a toolbox copy that someone edited, ask the owner before removing it.

Check: `! (for d in .claude/skills/*/; do n=$(basename "$d"); case " ship day-log end-session idea map-repo open-pr pr-explainer refit-workflow save-session setup-workflow start-session thermo-nuclear-code-quality-review vault-note " in *" $n "*) exit 0;; esac; grep -qs '^description:.*\[wf' "${d}SKILL.md" && exit 0; done; exit 1)`

## Rollback

`git revert` this migration's commit.
