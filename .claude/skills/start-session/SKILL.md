---
name: start-session
description: "[wf] Start a work session on one repo (the session project): check the branch is current, read STATUS and the files HANDOFF lists, list open PRs, and propose the next step in under 10 lines. Optional argument: the repo's name from the starting folder's `## Other repos` table."
disable-model-invocation: true
tier: core
---

`repo-facts` and `repos-registry` are script folders next to this skill's folder; run `sh <this skill's folder>/../repo-facts/repo-facts.sh` and `sh <this skill's folder>/../repos-registry/repos-registry.sh`. If `repo-facts` isn't installed, run the plain `git` commands (fetch, status, log, branch dates) and `pr_list_command` instead.

0. **Session project.** The registry is `AGENTS.md` in the starting folder, if it has an `## Other repos` table.
   - `/start-session <name>` with a registry: `repos-registry list --only <name> <registry>`; take its path. If it fails (exit 1, unknown name), say so, print the full `list` as the menu and ask.
   - No argument with a registry: print `repos-registry list <registry>` as a menu and ask which.
   - No table: the session project is the starting folder.
   - Path missing: show `git clone <url> <path>` from the registry; run it only after a yes.

   Make the first line of your output `Session project: <name> (<path>)`. The rest of the session acts on that path, never the starting folder; use `git -C <path>` for every git command.
1. `repo-facts <path>` (summary). Check its `remote:` is the session project's remote, not the starting folder's. Report `behind`, a `dirty` clone, `newer_branches` (another session may be using this clone) and any `fetch:` or `prs: ?` line. Only report these; do not offer a worktree.
2. Read the project's `docs/agents/workflow-settings.md`; names in `backticks` below are its settings. Unless the session started inside the project, also read its `AGENTS.md` and say you did; the project's rules win over the starting folder's. Every file below is the project's. Read `status_file` in full, then only the files listed in `handoff_file`, in order. Do not read anything else yet. (Preset `lite`: no state files; read the README and `git -C <path> log --oneline -5` instead.)
3. **Active wayfinder map?** In the project's folder: if a `workspace/maps/*/map.md` (or, in a repo not yet moved to the workspace, `.scratch/map-*/map.md`) exists outside the archive and has open decision tickets, list its frontier (open, unblocked, unclaimed `decisions/NN-*.md`, first number first) and propose `/mattpocock-skills:wayfinder <that map.md>` as the next step.
4. Open PRs are the summary's `pr:` lines; if it says `prs: ?`, say why and skip.
5. Report in under 10 lines: branch and whether it is current, open PRs, where we are, the proposed next step (from STATUS "Next action", or the map frontier). If STATUS disagrees with git or the platform, say which and trust git/the platform.
6. Wait for `owner` to confirm the step before starting work.
