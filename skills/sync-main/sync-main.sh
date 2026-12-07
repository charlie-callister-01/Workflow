#!/bin/sh
# sync-main: clean up after a session branch's PR has merged.
# See README.md for the rules and the output lines.
#
# Usage: sh sync-main.sh <path> [--remove-worktree]
# Output: one line per action (switched, pulled, detached, removed, deleted), or
#         "refused: <why>" with exit 1: nothing was changed (only remote-tracking refs are fetched), or
#         "failed: <why>" with exit 1: it stopped partway, and the lines before it say what was done.
# Exit codes: 0 done; 1 refused or failed; 2 usage error.
# Needs POSIX sh, git, awk, sed and the platform module (../platform/platform.sh, which calls gh or az).
# No python or jq.

set -u

usage() { echo "usage: sh sync-main.sh <path> [--remove-worktree]" >&2; exit 2; }
refuse() { echo "refused: $*"; exit 1; }   # before anything is changed
fail() { echo "failed: $*"; exit 1; }      # after the act point: something may already be changed

[ $# -ge 1 ] || usage
case "$1" in -*) usage ;; esac
arg_path=$1; shift
remove_wt=
while [ $# -gt 0 ]; do
  case "$1" in
    --remove-worktree) remove_wt=1 ;;
    *) usage ;;
  esac
  shift
done

[ -d "$arg_path" ] || refuse "not a folder: $arg_path"
repo=$(git -C "$arg_path" rev-parse --show-toplevel 2>/dev/null) || refuse "not a git repo: $arg_path"
wt_git() { git -C "$repo" "$@"; }   # the checkout at <path> (the session's branch)
policy_sh="$(cd "$(dirname "$0")" && pwd)/../settings/policy.sh"
[ -f "$policy_sh" ] || refuse "settings module not found: $policy_sh"
platform_sh="$(cd "$(dirname "$0")" && pwd)/../platform/platform.sh"
[ -f "$platform_sh" ] || refuse "platform module not found: $platform_sh"

# The first worktree listed is the main clone; $repo may be a linked one.
primary=$(wt_git worktree list --porcelain | sed -n '1s/^worktree //p')
[ -n "$primary" ] || primary=$repo
main_git() { git -C "$primary" "$@"; }   # the main clone

branch=$(wt_git symbolic-ref --short -q HEAD) || refuse "no branch checked out (detached HEAD)"
main=$(sh "$policy_sh" "$repo" guarded-branch 2>/dev/null) || refuse "no guarded branch found"
[ "$branch" != "$main" ] || refuse "already on $main"

[ -z "$(wt_git status --porcelain)" ] || refuse "working tree is dirty"

wt_git fetch -q --prune origin 2>/dev/null || refuse "fetch origin failed"
wt_git show-ref --verify --quiet "refs/remotes/origin/$main" || refuse "no origin/$main"

# PR state, from the platform module: only "merged" goes on. Platform trouble (exit 3), an
# unknown answer, or a merged PR with no head commit ("-") refuses, changing nothing.
pr_err=$(mktemp)
pr_out=$(sh "$platform_sh" "$repo" pr_state "$branch" 2>"$pr_err"); pr_rc=$?
pr_err_line=$(head -n 1 "$pr_err" | tr -d '\r'); rm -f "$pr_err"
pr_out=$(printf '%s\n' "$pr_out" | tr -d '\r')
if [ "$pr_rc" -ne 0 ]; then
  why=$(printf '%s\n' "$pr_out" | sed -n 's/^? (\(.*\))$/\1/p' | tail -n 1)
  if [ -z "$why" ]; then
    why="platform module failed"
    [ "$pr_rc" -ne 2 ] || why="platform module failed (exit 2: ${pr_err_line:-no message})"
  fi
  refuse "$why"
fi
pr_out=$(printf '%s\n' "$pr_out" | head -n 1)
set -f
set -- $pr_out
set +f
pr_word=${1:-}; pr_num=${2:-}; pr_num=${pr_num#"#"}; pr_oid=${3:--}
case "$pr_word" in
  open) refuse "PR #$pr_num is open" ;;
  none|closed) refuse "no merged PR for $branch" ;;
  merged)
    case "$pr_num" in ''|*[!0-9]*) refuse "unexpected pr_state answer: ${pr_out:-nothing}" ;; esac
    [ "$pr_oid" != - ] || refuse "merged PR #$pr_num has no head commit" ;;
  *) refuse "unexpected pr_state answer: ${pr_out:-nothing}" ;;
esac

# No commits that are not safe: none ahead of origin/<branch> (when that still exists), and always
# the local tip must be the merged PR's head commit or an ancestor of it (a reused branch name, or
# commits pushed after the merge, fail here). An oid not available locally refuses too.
if wt_git show-ref --verify --quiet "refs/remotes/origin/$branch"; then
  [ "$(wt_git rev-list --count "origin/$branch..HEAD")" = 0 ] || refuse "$branch has commits not on origin/$branch"
fi
{ [ -n "$pr_oid" ] && wt_git cat-file -e "$pr_oid^{commit}" 2>/dev/null && wt_git merge-base --is-ancestor HEAD "$pr_oid"; } \
  || refuse "$branch has commits not in merged PR #$pr_num"

# Local main must be able to fast-forward.
if main_git show-ref --verify --quiet "refs/heads/$main"; then
  main_git merge-base --is-ancestor "$main" "origin/$main" || refuse "$main has commits not on origin/$main"
fi

# On the linked-worktree path, main must not be checked out in some other linked worktree.
if [ "$repo" != "$primary" ]; then
  main_wt=$(main_git worktree list --porcelain | awk -v b="branch refs/heads/$main" '/^worktree /{ w = substr($0, 10) } $0 == b { print w; exit }')
  if [ -n "$main_wt" ] && [ "$main_wt" != "$primary" ] && [ "$main_wt" != "$repo" ]; then
    refuse "$main is checked out in $main_wt"
  fi
fi

# --- all checks passed: act ---
old=$(main_git rev-parse --short "refs/heads/$main" 2>/dev/null || echo)
new=$(main_git rev-parse --short "origin/$main")

if [ "$repo" = "$primary" ]; then
  if [ "$(wt_git symbolic-ref --short -q HEAD)" != "$main" ]; then
    wt_git checkout -q "$main" 2>/dev/null || fail "could not switch to $main"
    echo "switched $main"
  fi
  wt_git merge -q --ff-only "origin/$main" >/dev/null 2>&1 || fail "could not fast-forward $main"
else
  # The branch is checked out in a linked worktree: update main wherever it lives, then
  # detach that worktree at origin/<main> (kept), or remove it.
  wt_name=$(basename "$repo")
  if [ "$(main_git symbolic-ref --short -q HEAD 2>/dev/null)" = "$main" ]; then
    main_git merge -q --ff-only "origin/$main" >/dev/null 2>&1 || fail "could not fast-forward $main"
  elif main_git show-ref --verify --quiet "refs/heads/$main"; then
    main_git update-ref "refs/heads/$main" "origin/$main" || fail "could not move $main to origin/$main"
  else
    main_git branch -q "$main" "origin/$main" || fail "could not create $main at origin/$main"
  fi
  if [ -n "$remove_wt" ]; then
    main_git worktree remove "$repo" >/dev/null 2>&1 || fail "could not remove worktree $wt_name"
    echo "removed $wt_name"
  else
    wt_git checkout -q --detach "origin/$main" 2>/dev/null || fail "could not detach $wt_name"
    echo "detached $wt_name"
  fi
fi
if [ -n "$old" ] && [ "$old" != "$new" ]; then echo "pulled $main $old..$new"; else echo "pulled $main up to date"; fi

main_git branch -q -D "$branch" 2>/dev/null || fail "could not delete $branch"
echo "deleted $branch"

exit 0
