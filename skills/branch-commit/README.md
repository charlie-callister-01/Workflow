# branch-commit

A shared script folder, not a skill: it has no `SKILL.md`, and other skills and scripts call it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It commits one change to one file on a **named branch** of a repo and pushes it, without touching any working tree or the checked-out branch. It is the generalised body of a "commit straight to `main`" helper; callers that want a fixed folder policy (an inbox, a log) wrap it. Spec: [P3-a Refactor highs 2](../../workspace/specs/p3-a-refactor-highs-2/spec.md), ticket 04.

It needs POSIX `sh`, `git`, `awk` and `sed` (all part of Git for Windows) and the sibling settings module (`../settings/policy.sh`).

## Usage

```text
sh skills/branch-commit/branch-commit.sh <repo> <branch> append  <path> <line> -m <message>
sh skills/branch-commit/branch-commit.sh <repo> <branch> replace <path> <file> -m <message>
sh skills/branch-commit/branch-commit.sh <repo> <branch> remove  <path> <lines-file> -m <message>
sh skills/branch-commit/branch-commit.sh <repo> <branch> push
sh skills/branch-commit/branch-commit.sh <repo> <branch> sync
```

- `<repo>`: any folder inside the repo. `<branch>`: a branch name that exists locally (the branch is named on the command line, so a caller can write to a repo it has not checked out on that branch).
- `append`: add one line (the file is created if missing). `replace`: set the file to the contents of `<file>`. `remove`: drop each line listed in `<lines-file>` (one copy per listed line); the file is read inside the retry loop, so a line added meanwhile survives, and a listed line that is not found fails and writes nothing.
- `push` pushes queued commits; `sync` fetches and brings the local branch level with `origin` (no output).
- Prints one line: `pushed`, `queued: push failed, retries next time` (the commit is on the local branch; a later call pushes it), `unchanged` or `nothing queued`. Exit `0` written or nothing to do; `1` nothing written (the reason is on stderr).

## How it works

- It builds the commit with a temporary index, so no working tree, index or checkout is read or written, then moves the branch ref with a compare-and-swap (`update-ref <new> <old>`), retrying up to three times if the branch moved. A worktree that has the branch checked out is brought along; if that fails the ref stays moved and a line says to run `git reset --keep <branch>` there.
- When origin has moved on and local has queued commits, it replays the queued commits on origin's tip (an appended line is replayed as an append, a `remove` as the removal of the same lines, anything else as the file as committed), so history stays linear.
- A path must be relative, name a file and have no `..` part.

## The guarded branch

The branch to protect comes from the settings module: `policy.sh guarded-branch` (`origin/HEAD`, else the `main_branch` setting, else `main`, else `master`).

- **Commit to the guarded branch:** the new commit is checked with `policy.sh check <old> <new>` (the `main_paths_file` allow-list: folders, exact files, append-only entries) before the ref moves. When it prints anything the commit is refused (exit `1`, the refusal lines on stderr), so the script never creates a commit the pre-push hook would refuse. A replayed rebuild is checked the same way. The allow-list is read from the repo's working tree, like the hooks do.
- **No guarded branch found:** every commit (`append`, `replace`, `remove`) is refused; `push` and `sync` still work.
- **Any other branch:** no allow-list applies, only the safe-path rule.

`policy.sh` is found relative to this script's folder (`../settings/policy.sh`), the same as `repo-facts` and `session-facts`; the installed skills copy keeps that layout.

## Test

`sh skills/branch-commit/test.sh`: fixture repos with a bare remote in a temp folder (never this repo), the modes, the offline and diverged cases, parallel runs, the guarded and non-guarded branch rules, and a mutation check against deliberately broken copies of the script.
