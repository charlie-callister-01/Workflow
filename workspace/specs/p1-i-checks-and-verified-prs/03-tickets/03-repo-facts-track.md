# 03 repo-facts track

Status: ready-for-agent
Blocked by: 02
Spec: [P1-i Checks and verified PRs](../spec.md), `track` decision

## What

A new read-only `repo-facts <path> track [--small]` command: it compares the branch with `origin/<main_branch>` and prints `track: <fast|notes|code-fast|detail>` and `why: <reason>`. Rules in order: `pr.track` set wins; any file matching `code_pattern` makes it code, which is `code-fast` with `--small` or when added plus removed lines are under `pr.fast_code_max_lines`, else `detail`; docs-only touching `pr.track.notes_paths` is `notes`; else `fast`. README section added.

## Acceptance criteria

- [ ] Each of the four tracks, a forced track, `--small`, the threshold at its edge (just under and at), docs-only with and without notes paths, and a branch with no changes each have a fixture check.
- [ ] Exit codes as for the other read commands.

## Check

`sh skills/repo-facts/test.sh` passes; `sh skills/repo-facts/repo-facts.sh . track` on the tickets 01 to 03 branch prints `track: detail` (code under `skills/`, over 100 lines) with a `why:` naming the rule.
