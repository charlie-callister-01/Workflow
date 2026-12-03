# P1-g Session project

Status: agreed 2026-12-01 (grilling, two rounds); live 2026-12-01 ([bundle record](../../../../notes/trials/p1-move-to-home.md); azure adapter unproven on a real repo)
Roadmap: [P1-g](../../../roadmap.md). From decision ticket [36 Working from home](../../maps/toolbox-roadmap/decisions/36-working-from-home.md) and [decision 0010](../../../../docs/adr/0010-repo-profile-is-a-seed.md) (amended: the `platform:` setting); module shapes from the architecture review, candidates 1 and 2 ([research](../../../research/2026-12-01-architecture-candidates-vs-decisions.md)); [decision 0024](../../../../docs/adr/0024-one-sh-body-shared-script-folders.md) for script folders. Built before P1-f, so sessions keep their skills (P1-f removes this repo's copies only once home's skills can act on it).

## Why

Sessions are moving to home, but `/start-session`, `/open-pr` and `/end-session` act on whatever folder the agent started in. Started in home, they would read home's git, PRs and LOG. This slice makes them act on one chosen repo, the **session project**, through two shared script folders.

## What it is

Two shared script folders (0024: one POSIX `sh` body each, a `README.md`, no `SKILL.md`, installed by `copy-skills`):

- **`skills/repo-facts/`**, the repo-facts module: one deep module that asks git and the platform about one repo.

  ```text
  sh repo-facts.sh <path> [summary]        # default; --no-fetch skips the fetch
  sh repo-facts.sh <path> default-branch
  sh repo-facts.sh <path> prs
  sh repo-facts.sh <path> pr-create --title <t> --body-file <f>
  ```

  `pr-create` is the only command that writes; its README says so.
- **`skills/repos-registry/`**: built to the interface its [README](../../../../skills/repos-registry/README.md) already sets (`list`, `status`).

## Decisions

1. **Summary** (about 10 lines, `key: value`): `project`, `path`, `remote`, `branch`, `main_branch`, `behind`, `ahead` (against `origin/<main_branch>`), `dirty`, `newer_branches` (remote branches newer than this branch's tip), then one `pr: #<n> <title> (<branch>)` line per open PR. Fetches first unless `--no-fetch`. P1-h's `session-facts` builds on it; nothing else is added now.
2. **Failures.** Not a git repo, or a bad argument: exit `1` or `2`, stderr says why. The platform CLI missing or not signed in, no `platform:` line, or a failed fetch: still exit `0`, with that line reading `prs: ? (<why>)` (or `fetch: failed`), so `/start-session` reports it and carries on.
3. **Settings** are read from the session project's working tree `docs/agents/workflow-settings.md` (the clone being worked on): `platform`, `main_branch`, `pr_list_command`, `pr_command`. The settings resolver comes in P1-i.
4. **Default branch** is owned here: `origin/HEAD`, else `main`, else `master` (the rule in the repos-registry README). The settings file's `main_branch` never chooses it; when it disagrees, a `note:` line says so and git wins. `repos-registry status` calls `repo-facts default-branch`, so the rule lives in one place.
5. **Platform adapters**: `github` (`gh`) and `azure` (`az repos`), chosen by the project's `platform:` line, each answering `prs` and `pr-create`, run inside the project folder (`gh` has no `-C`). Overrides: `pr_list_command` replaces `prs`, and `pr_command` replaces `pr-create`, run in the project folder with `<title>` and `<file>` filled in. `pr-create`'s base is `main_branch` from decision 4.
6. **Azure** is built and tested with a fake `az` only; the bundle record says it is unproven on a real Azure repo until a work project uses it.
7. **Choosing the session project** (36 points 1 to 4):
   - `/start-session <name>` looks the name up with `repos-registry list --only <name>`; with no argument it prints the `list` as a menu and asks.
   - The registry is the starting folder's `AGENTS.md` when it has an `## Other repos` table; the toolbox never names home. With no such table, the session project is the starting folder itself.
   - A missing path: show `git clone <url> <path>` from the registry and run it only after a yes (36 point 2).
   - `/start-session` reads the session project's `AGENTS.md` and settings and says it did (36 point 4).
   - The other session skills use the session project named in the conversation; otherwise the current folder if it has `docs/agents/workflow-settings.md`; otherwise they ask. Never guess between two repos (36 point 3; this step stays with the model, since a script can't read the conversation).
   - Each session skill's first line names the session project.
8. **Acting on it** (36 points 5, 6): every git command is `git -C <path>`; every platform call goes through repo-facts. `/open-pr` branches, commits and opens the PR in the session project; `/end-session` writes its LOG line there, naming any other repo's PR in the same line.
9. **Fallback** (34 point 12): each skill keeps one line: if `repo-facts` isn't installed, run the plain `git` commands and `pr_list_command` instead, so shared repos' teammates are not stuck.
10. **Not now:** the worktree offer for a dirty clone or another session's branch (36 point 7) goes to P3's session bookends; P1-g only reports it.

## Tickets (one PR each, merge commit)

1. **repo-facts**: `skills/repo-facts/` (`repo-facts.sh`, the two adapters inside it or beside it, `README.md`, `test.sh`). Check: `test.sh` passes, with a fake `gh` and `az` on the `PATH` checking the commands each adapter builds, the overrides, every failure line of decision 2, and the default-branch rule (`origin/HEAD` set and missing, `main`, `master`, a `main_branch` mismatch).
2. **repos-registry**: `repos-registry.sh` built to its README, its `status` calling `repo-facts default-branch`; `test.sh` with the cases the README lists. Check: `test.sh` passes; one real run on home's `AGENTS.md`, shown in the PR conversation, never committed.
3. **Session skills**: `start-session`, `open-pr`, `end-session` act on the session project (decisions 7 to 9). Check: wording review against 36; home's copies refreshed with `copy-skills` after merge.
4. **Check and close**: a session started in home runs `/start-session Workflow`, then `/open-pr` and `/end-session` on a small docs change: the PR opens in Workflow, and the LOG line lands in Workflow, not home. Bundle record line; P1-g `live`; "Working from home" guide updated.

## Done when

- [ ] Both `test.sh` files pass.
- [ ] The ticket 4 session run works as described, with each skill naming the session project in its first line.
- [ ] A session started inside a project still works, with no argument and no registry.
- [ ] Bundle record line (Azure marked unproven); `CHANGELOG.md` lines; roadmap `live`.

## Not doing

- The worktree offer (P3), `session-facts` and the session note (P1-h), the settings resolver (P1-i).
- Removing this repo's `.claude/skills/` copies (P1-f, next).
- `pr-facts`, `ci-watch`, `sync-main` (P3 Shipping, as views over repo-facts).
