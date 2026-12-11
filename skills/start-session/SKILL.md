---
name: start-session
description: "[wf] Start a work session on one repo (the session project): read its rules and settings, make one session-facts call (branch, open PRs, next step), propose the next step in under 10 lines. Optional argument: repo name or short from `## Other repos`."
tier: core
---

`session-facts`, `repo-facts` and `repos-registry` are script folders next to this skill's folder: `sh <this skill's folder>/../session-facts/session-facts.sh`, `.../repo-facts/repo-facts.sh`, `.../repos-registry/repos-registry.sh`. Without `session-facts`, run `repo-facts` (else plain `git` and `pr_list_command`) and read the note `workspace/sessions/<branch with / replaced by ->.md` and the top line of `docs/LOG.md`.

0. **Session project.** The registry is `AGENTS.md` in the starting folder, if it has an `## Other repos` table.
   - `/start-session <name>` (name or short) with a registry: `repos-registry list --only <name> <registry>`; take its path. Exit 1 (unknown name): say so, print the full `list` as the menu and ask.
   - No argument with a registry: print `sh scripts/status` (when the starting folder has it, else `repos-registry list <registry>`) as the menu and ask.
   - No table: the session project is the starting folder.
   - Path missing: show `git clone <url> <path>` from the registry; run it only after a yes.

   First output line: `Session project: <name> (<path>)`. The rest of the session acts on that path, never the starting folder: `git -C <path>` for every git command.
1. **Read the rules.** The project's `docs/agents/workflow-settings.md`; names in `backticks` below are its settings. Unless the session started inside the project, also its `AGENTS.md` (say you did); the project's rules win over the starting folder's. Nothing else: no README.
2. **Facts.** `session-facts <path>` (once; it carries `repo-facts`' lines). Check its `remote:` is the session project's. Report `behind`, a `dirty` clone, `newer_branches` (another session may use this clone) and any `fetch:` or `prs: ?` line; no worktree offer. `hooks: off`: report it and offer `git -C <path> config core.hooksPath .githooks`. `missed_save: yes`: the last session may have ended without saving. Open PRs are the `pr:` lines; `pr_state` is this branch's PR; on `prs: ?` say why and skip.
   - **After a merge.** When `pr_state` is `merged #<n>` and `dirty` is 0, or `owner` says "merged", run `sh <this skill's folder>/../sync-main/sync-main.sh <path>` (once; it checks the merge itself) and report its action lines. Report a `refused:` or `failed:` line as is; do not switch, pull or delete by hand. Dirty tree: report it, run nothing. Then redo `session-facts <path>` for the next step.
3. **Ideas, due lines.** If the starting folder has `scripts/idea`, run `sh scripts/idea --push` then `sh scripts/idea --count` from it (ignore a failed push). The count becomes the report line `Ideas: <repo> N · <repo> N`; at 5 or more for the session project, ask the owner to type `/idea` to batch them. No script, no line. Print any output line of `sh scripts/markers --due` and `sh scripts/machine-inventory --due`, each when the starting folder has it.
4. **Next step**, first that applies: `next:` (the session note's line, when `note:` is a path; `check:` is how it is verified); else an `other_note:` line (the last save is on that branch, likely another worktree: give its next step, propose checking it out or ask which); else the `map:` line: list its frontier and ask the owner to type `/wayfinder <that map.md>`; else the `log:` line. If the note disagrees with git or the platform, say which and trust git/the platform.
5. Report in under 10 lines: branch and whether current, open PRs and `pr_state`, where we are, the `Ideas:` line if any, the proposed next step. Wait for `owner` to confirm before starting work.
