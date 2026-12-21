# home-kit-status

A shared script folder, not a skill: it has no `SKILL.md` ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). Part of the home kit, after [`home-kit-idea`](../home-kit-idea/README.md): `distribute --target home` installs it into a home's `.agents/skills` and the home keeps a thin caller. It holds `status.sh`: one read-only table over every repo in the registry: the branch read, last LOG line, open PRs, next step, ideas in the inbox and live sessions (the LOG line and next step come from the newest branch, by commit date, that holds a session note, else `main_branch`); printed and written to the home's gitignored `STATUS.md` (or the `--out` file). Fast by default (no network); `--fetch` fetches, looks PRs up and refreshes the cache; `--strict` (for an unattended run) makes a clone it cannot read, a failed fetch or a failed PR lookup exit 3, and prints due lines after the table: `status: due (clone <short>)` for a repo with no clone, `status: due (add workflow settings to <short>)` for a lookup that failed for want of a settings file.

Needs POSIX `sh`, `git`, `awk`, and these siblings beside this folder: \`repos-registry\` and \`repo-facts\`; the home keeps its own \`scripts/idea\` (called for the idea counts).

## Usage

```text
sh status.sh --home <home> [--fetch] [--strict] [--out <file>]
```

`--home <home>` must be the first argument: the home repo (its `AGENTS.md` repos registry, `docs/agents/workflow-settings.md`, the \`STATUS.md\` (unless `--out`) and \`.status-prs\` it writes, the \`scripts/idea\` it counts ideas with). Then the options above, in any order; options, output and exit codes are in the header of `status.sh`. The siblings are found beside this folder, never from the home. A home's caller finds the installed folder (`.agents/skills/home-kit-status/`) and runs the body with its own path and `"$@"`.

## Test

```text
sh skills/home-kit-status/test.sh    # status.sh in throwaway repos; ends with a mutation phase
```

Fixtures use made-up repos and machines; nothing touches a real repo.
