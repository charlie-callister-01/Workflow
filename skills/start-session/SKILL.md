---
name: start-session
description: "[wf] Start a work session on one repo (the session project): read its rules and settings, make one session-facts call (branch, open PRs, next step), propose the next step in under 10 lines. Optional argument: repo name or short from `## Other repos`."
disable-model-invocation: true
tier: core
---

`session-facts`, `repo-facts` and `repos-registry` are script folders next to this skill's folder: `sh <this skill's folder>/../session-facts/session-facts.sh`, `.../repo-facts/repo-facts.sh`, `.../repos-registry/repos-registry.sh`. Without `session-facts`, run `repo-facts` (or, without it, plain `git` and `pr_list_command`) and read the session note `workspace/sessions/<branch with / replaced by ->.md` and the top line of `docs/LOG.md` by path.

0. **Session project.** The registry is `AGENTS.md` in the starting folder, if it has an `## Other repos` table.
   - `/start-session <name>` (name or short) with a registry: `repos-registry list --only <name> <registry>`; take its path. On exit 1 (unknown name), say so, print the full `list` as the menu and ask.
   - No argument with a registry: print `sh scripts/status` (when the starting folder has it, else `repos-registry list <registry>`) as the menu and ask.
   - No table: the session project is the starting folder.
   - Path missing: show `git clone <url> <path>` from the registry; run it only after a yes.

   Make the first line of your output `Session project: <name> (<path>)`. The rest of the session acts on that path, never the starting folder: `git -C <path>` for every git command.
1. **Read the rules.** The project's `docs/agents/workflow-settings.md`; names in `backticks` below are its settings. Unless the session started inside the project, also its `AGENTS.md` (say you did); the project's rules win over the starting folder's. Nothing else: no README.
2. **Facts.** `session-facts <path>` (once; it carries `repo-facts`' lines). Check its `remote:` is the session project's, not the starting folder's. Report `behind`, a `dirty` clone, `newer_branches` (another session may be using this clone) and any `fetch:` or `prs: ?` line; do not offer a worktree. `hooks: off`: report it and offer `git -C <path> config core.hooksPath .githooks`. `missed_save: yes` means "the last session may have ended without saving". Open PRs are the `pr:` lines; `pr_state` is this branch's PR; on `prs: ?` say why and skip.
   - **After a merge.** When `pr_state` is `merged #<n>` and `dirty` is 0, or `owner` says "merged", run `sh <this skill's folder>/../sync-main/sync-main.sh <path>` (once; it checks the merge itself) and put its action lines in the report. A `refused:` or `failed:` line is reported as is; do not switch, pull or delete by hand. Dirty tree: report it, run nothing. Then redo `session-facts <path>` for the next step.
3. **Ideas, due lines.** If the starting folder has `scripts/idea`, run `sh scripts/idea --push` then `sh scripts/idea --count` from it (ignore a failed push). Its count line becomes the report line `Ideas: <repo> N · <repo> N`; if the session project has 5 or more, offer `/idea` to batch them. No script, no line. Print any output line of `sh scripts/markers --due` and `sh scripts/machine-inventory --due`, each when the starting folder has it.
4. **Next step**, first that applies: `next:` (the session note's line, when `note:` is a path; `check:` is how it is verified); else an `other_note:` line (the last save is on that branch, likely from another worktree: give its next step and propose checking that branch out, or ask which when there are several); else the `map:` line, listing its frontier and proposing `/wayfinder <that map.md>`; else the `log:` line. If the note disagrees with git or the platform, say which and trust git/the platform.
5. Report in under 10 lines: branch and whether current, open PRs and `pr_state`, where we are, the `Ideas:` line if any, the proposed next step. Wait for `owner` to confirm before starting work.
