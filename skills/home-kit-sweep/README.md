# home-kit-sweep

A shared script folder, not a skill: it has no `SKILL.md` ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). Part of the home kit, after [`home-kit-idea`](../home-kit-idea/README.md): `distribute --target home` installs it into a home's `.agents/skills` and the home keeps a thin caller. It holds `sweep.sh`: one read-only table over every repo in the registry: clone state, branch, dirty files, behind/ahead of origin, open PRs and how far each repo's seed is behind the toolbox. It never changes a repo; the only network use is `git fetch` and the PR count.

Needs POSIX `sh`, `git`, `awk`, and these siblings beside this folder: \`repos-registry\` and \`repo-facts\`.

## Usage

```text
sh sweep.sh --home <home> [--no-fetch]
```

`--home <home>` must be the first argument: the home repo (its `AGENTS.md` repos registry, `docs/agents/workflow-settings.md`). Everything after it is the old command line, unchanged; options, output and exit codes are in the header of `sweep.sh`. The siblings are found beside this folder, never from the home. A home's caller finds the installed folder (`.agents/skills/home-kit-sweep/`) and runs the body with its own path and `"$@"`.

## Test

```text
sh skills/home-kit-sweep/test.sh    # sweep.sh in throwaway repos; ends with a mutation phase
```

Fixtures use made-up repos and machines; nothing touches a real repo.
