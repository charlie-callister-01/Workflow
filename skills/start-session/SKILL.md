---
name: start-session
description: "[wf] Start a work session on one repo (the session project): read its rules and settings and one session-facts call (branch, open PRs, the session note's next step), and propose the next step in under 10 lines. Optional argument: the repo's name or short from the starting folder's `## Other repos` table."
disable-model-invocation: true
tier: core
---

`session-facts`, `repo-facts` and `repos-registry` are script folders next to this skill's folder; run `sh <this skill's folder>/../session-facts/session-facts.sh`, `.../repo-facts/repo-facts.sh` and `.../repos-registry/repos-registry.sh`. If `session-facts` isn't installed, run `repo-facts` instead (or, without it, the plain `git` commands and `pr_list_command`), read the session note `workspace/sessions/<branch with / replaced by ->.md` and the top line of `docs/LOG.md` by path.

0. **Session project.** The registry is `AGENTS.md` in the starting folder, if it has an `## Other repos` table.
   - `/start-session <name>` (a name or its short, e.g. `/start-session wf`) with a registry: `repos-registry list --only <name> <registry>`; take its path. If it fails (exit 1, unknown name), say so, print the full `list` as the menu and ask.
   - No argument with a registry: print `repos-registry list <registry>` as a menu and ask which.
   - No table: the session project is the starting folder.
   - Path missing: show `git clone <url> <path>` from the registry; run it only after a yes.

   Make the first line of your output `Session project: <name> (<path>)`. The rest of the session acts on that path, never the starting folder; use `git -C <path>` for every git command.
1. **Read the rules.** The project's `docs/agents/workflow-settings.md`; names in `backticks` below are its settings. Unless the session started inside the project, also its `AGENTS.md` (say you did); the project's rules win over the starting folder's. Read `status_file` and the files `handoff_file` lists only when the settings name them and the files exist. Do not read anything else: no README.
2. **Facts.** `session-facts <path>` (once; it carries `repo-facts`' lines). Check its `remote:` is the session project's remote, not the starting folder's. Report `behind`, a `dirty` clone, `newer_branches` (another session may be using this clone) and any `fetch:` or `prs: ?` line. Only report these; do not offer a worktree. `hooks: off`: report it and offer `git -C <path> config core.hooksPath .githooks`. `missed_save: yes` means "the last session may have ended without saving". Open PRs are the `pr:` lines and `pr_state` is this branch's PR; if it says `prs: ?`, say why and skip.
3. **Ideas.** If the starting folder has `scripts/idea`, run `sh scripts/idea --push` then `sh scripts/idea --count` from it (a failed push is not an error). Its count line becomes the report line `Ideas: <repo> N · <repo> N`, each short swapped for its registry name; if the session project has 5 or more, offer `/idea` to batch them. No script, no line.
4. **Next step**, first that applies: `next:` (the session note's line, when `note:` is a path; `check:` is how it is verified); else an `other_note:` line (the last save is on that branch, likely from another worktree: give its next step and propose checking that branch out, or ask which when there are several); else the `map:` line, listing its frontier and proposing `/wayfinder <that map.md>`; else the `log:` line. If STATUS (when read) or the note disagrees with git or the platform, say which and trust git/the platform.
5. Report in under 10 lines: branch and whether it is current, open PRs and `pr_state`, where we are, the `Ideas:` line when there is one, the proposed next step. Wait for `owner` to confirm the step before starting work.
