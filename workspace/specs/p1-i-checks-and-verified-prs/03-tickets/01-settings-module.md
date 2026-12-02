# 01 Settings module and Workflow's Checks

Status: ready-for-agent
Notes: tickets 01 to 03 share one code PR.
Blocked by: -
Spec: [P1-i Checks and verified PRs](../spec.md), settings module and Workflow's own Checks

## What

A new shared script folder, the **settings module** (decision 0024: one POSIX `sh` body, README, fixture test, no `SKILL.md`). `get <repo> <key> [flow]`, `in-force <repo>` and `--source` resolve a setting from the `## Checks` lines (inline in `AGENTS.md`, or behind its one pointer line to `docs/agents/checks.md`), then `workflow-settings.md`, then the module's defaults file; the most specific Checks line wins. Line parsing is `repo-facts`' current rules, moved unchanged.

The defaults file holds the four `everyday` Checks settings and `pr.track` (unset), `pr.track.notes_paths` (the ADR, spec and research folders) and `pr.fast_code_max_lines` (100), each with a short reason. The README says what the module reads, what it connects to, what calls it (none yet; `repo-facts` and `/open-pr` from tickets 02 to 04) and how to see and change each value.

This repo's `AGENTS.md` gets an inline `## Checks` with the `everyday` seeds and a link to the README.

## Acceptance criteria

- [ ] `get` returns the most specific line, with and without a flow; each source wins over the next; an unset key prints nothing with exit 0.
- [ ] Checks are read inline and behind the pointer line; backticked values, trailing comments and `<...>` template values behave as in `repo-facts` today.
- [ ] `in-force` lists every resolved Checks and `pr.*` setting; `--source` names `checks`, `settings` or `defaults` for each.
- [ ] Exit codes 0 / 1 (not a repo) / 2 (usage).
- [ ] Mutation check done once: breaking any one rule fails a check.
- [ ] `AGENTS.md` carries `## Checks` with the five seed lines and the README link.

## Check

`sh skills/settings/test.sh` passes; `sh skills/settings/settings.sh . in-force --source` in this repo prints the five seed lines from `checks` and the `pr.*` lines from `defaults`.
