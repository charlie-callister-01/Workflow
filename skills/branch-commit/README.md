# branch-commit

A shared script folder, not a skill: it has no `SKILL.md`, and other skills and scripts call it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It commits one change to one file on a **named branch** of a repo and pushes it, without touching any working tree or the checked-out branch. It is the generalised body of a "commit straight to `main`" helper; callers that want a fixed folder policy (an inbox, a log) wrap it. Spec: [P3-a Refactor highs 2](../../workspace/archive/specs/p3-a-refactor-highs-2/spec.md), ticket 04.

It needs POSIX `sh`, `git`, `awk` and `sed` (all part of Git for Windows) and the sibling settings module (`../settings/policy.sh`).

## Usage

```text
sh skills/branch-commit/branch-commit.sh <repo> <branch> append  <path> <line> -m <message>
sh skills/branch-commit/branch-commit.sh <repo> <branch> prepend <path> <line> -m <message>
sh skills/branch-commit/branch-commit.sh <repo> <branch> replace <path> <file> -m <message>
sh skills/branch-commit/branch-commit.sh <repo> <branch> remove  <path> <lines-file> -m <message>
sh skills/branch-commit/branch-commit.sh <repo> <branch> push
sh skills/branch-commit/branch-commit.sh <repo> <branch> sync
```

- `<repo>`: any folder inside the repo. `<branch>`: a branch name that exists locally (the branch is named on the command line, so a caller can write to a repo it has not checked out on that branch).
- `append`: add one line (the file is created if missing). `replace`: set the file to the contents of `<file>`. `remove`: drop each line listed in `<lines-file>` (one copy per listed line); the file is read inside the retry loop, so a line added meanwhile survives, and a listed line that is not found fails and writes nothing.
- `prepend`: add one line at the top of a newest-first file, for `docs/LOG.md`: it goes before the first `## ` line, followed by a blank line; with no `## ` line it goes at the end, after a blank line (the file is created if missing). A pure insertion, so a `<path> append` allow-list entry accepts it (added lines, none removed). A queued prepend is replayed by its trailer `branch-commit: prepend`: the one line it added is inserted at the top of origin's version, so a line origin gained meanwhile stays and none is lost or doubled.
- `push` pushes queued commits; `sync` fetches and brings the local branch level with `origin` (no output).
- Prints one line: `pushed`, `queued: push failed, retries next time` (the commit is on the local branch; a later call pushes it), `unchanged` or `nothing queued`. Exit `0` written or nothing to do; `1` nothing written, or the push was refused (a pre-push hook, a remote rejection, no permission: git's first lines on stderr, nothing on stdout, the commit stays queued; a connection failure or an origin that moved stays `queued`, exit `0`); `2` usage error (wrong arguments, unknown mode, bad branch name).

## How it works

- It builds the commit with a temporary index, so no working tree, index or checkout is read or written, then moves the branch ref with a compare-and-swap (`update-ref <new> <old>`), retrying up to three times if the branch moved. A worktree that has the branch checked out is brought along; if that fails the ref stays moved and a line says to run `git reset --keep <branch>` there.
- When origin has moved on and local has queued commits, it replays the queued commits on origin's tip (an appended line is replayed as an append, a `prepend` as an insert at the top, a `remove` as the removal of the same lines, anything else as the file as committed; a deleted file stays deleted), so history stays linear. A queued commit counts as a `remove` or `replace` when its message's last line is the trailer `branch-commit: remove` / `branch-commit: replace` (home's older `main-commit: remove` / `main-commit: replace` count the same).
- Why a separate op (not a LOG-aware `append`): `append` stays one predictable rule for every file (inbox lists grow at the bottom); newest-first is the caller's choice, so `/end-session` asks for it by name. Decided 2026-12-09 after LOG lines for other repos landed at the bottom of a newest-first LOG.
- Known limit: a queued `replace` (or any non-append change) is replayed as the whole file, so a change origin made to that same file meanwhile is overwritten. Appends and removes are safe. A refusal for this case is a follow-up.
- A path must be relative, name a file and have no `..` part.

## The guarded branch

The branch to protect comes from the settings module: `policy.sh guarded-branch` (`origin/HEAD`, else the `main_branch` setting, else `main`, else `master`).

- **Commit to the guarded branch:** every commit from `origin/<branch>` to the new tip is checked with `policy.sh check <parent> <commit>`, one commit at a time like the pre-push hook (the `main_paths_file` allow-list: folders, exact files, append-only entries), before the ref moves or anything is pushed. That covers queued commits made by hand too, also when origin has not moved (`push` checks them as well). When any prints a refusal the run is refused (exit `1`, the refusal lines on stderr), so the script never creates or pushes a commit the pre-push hook would refuse. A replayed rebuild is checked commit by commit the same way. The allow-list is read from the repo's working tree, like the hooks do.
- **No guarded branch found:** every commit (`append`, `replace`, `remove`) is refused; `push` and `sync` still work.
- **Any other branch:** no allow-list applies, only the safe-path rule.

Speed: the script sources `policy.sh` once (`POLICY_DIR` set to its folder) and runs `guarded-branch` and `check` in-process, so the settings files are read once per run and the allow-list once per run, not once per queued commit.

`policy.sh` is found relative to this script's folder (`../settings/policy.sh`), the same as `repo-facts` and `session-facts`; the installed skills copy keeps that layout.

## Test

`sh skills/branch-commit/test.sh`: fixture repos with a bare remote in a temp folder (never this repo), the modes, the offline and diverged cases, parallel runs, the guarded and non-guarded branch rules, and a mutation check against deliberately broken copies of the script. The mutation check is slow (about 40 minutes), so it is opt-in: `sh skills/branch-commit/test.sh --mutations` (or `MUTATIONS=1`). The default run skips it; CI runs it.
