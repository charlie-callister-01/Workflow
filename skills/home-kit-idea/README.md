# home-kit-idea

A shared script folder, not a skill: it has no `SKILL.md` ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). Part of the home kit, after [`home-kit-main-commit`](../home-kit-main-commit/README.md): `distribute --target home` installs it into a home's `.agents/skills` and the home keeps thin callers. It holds `idea.sh` (capture an idea into `inbox/<machine>.md` on the home's main) and `claude-idea.sh` (the Claude Code `UserPromptSubmit` hook that runs `/idea <text>` at zero model tokens).

**Why a new folder and not [`skills/idea/`](../idea/README.md):** that folder is the `/idea` skill (`SKILL.md`, `propose.md`, `place.sh`, the batch-routing side) and is installed into every repo that uses the skill; the kit is installed only into homes and moves with its own callers and fixture tests. Keeping them apart leaves the skill folder's contract (one skill, one placing script) unchanged.

Needs POSIX `sh`, `git`, `awk`, and these siblings beside this folder: `home-kit-main-commit` (with `branch-commit` and `settings`) and `repos-registry`.

## Usage

```text
sh idea.sh --home <home> [--transcript <path>] [<target>:] <text...>
sh idea.sh --home <home> --push | --count | --list | --clear <file> | --check <ideas file>...
sh claude-idea.sh --home <home>        # hook JSON on stdin
```

`--home <home>` must be the first argument: the home repo (its `inbox/`, `scripts/main-paths`, `docs/agents/workflow-settings.md` and the `AGENTS.md` repos registry). Everything after it is the old command line, unchanged; modes, output and exit codes are in the header of `idea.sh`. `idea.sh` commits through the sibling `main-commit.sh` directly. `claude-idea.sh` runs the sibling `idea.sh` and blocks the prompt with its output; a prompt that is not `/idea <text>` passes through. `IDEA_SCRIPT` replaces the idea body (tests only).

A home's callers find the installed folder (`.agents/skills/home-kit-idea/`) and run the body with their own path and `"$@"`.

## Test

```text
sh skills/home-kit-idea/test.sh              # idea.sh in throwaway clones plus bare remotes; ends with a mutation phase
IDEA_TEST_NO_MUTATIONS=1 sh skills/home-kit-idea/test.sh    # skip the slow mutation phase (CI runs it)
sh skills/home-kit-idea/claude-idea-test.sh  # the hook with the idea body stubbed
```

Fixtures use made-up repos and machines; nothing touches a real repo.
