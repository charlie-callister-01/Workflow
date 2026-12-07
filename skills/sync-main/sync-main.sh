#!/bin/sh
# sync-main: clean up after a session branch's PR has merged.
# See README.md for the rules and the output lines.
#
# Usage: sh sync-main.sh <path> [--remove-worktree]
# Output: one line per action (switched, pulled, detached, removed, deleted), or one
#         "refused: <why>" line with exit 1 and nothing changed (only remote refs are fetched).
# Exit codes: 0 done; 1 refused; 2 usage error.
# Needs POSIX sh, git, awk and gh (github). No python or jq.

set -u

usage() { echo "usage: sh sync-main.sh <path> [--remove-worktree]" >&2; exit 2; }
refuse() { echo "refused: $*"; exit 1; }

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
g() { git -C "$repo" "$@"; }
policy_sh="$(cd "$(dirname "$0")" && pwd)/../settings/policy.sh"
[ -f "$policy_sh" ] || refuse "settings module not found: $policy_sh"

# The first worktree listed is the main clone; $repo may be a linked one.
primary=$(g worktree list --porcelain | sed -n '1s/^worktree //p')
[ -n "$primary" ] || primary=$repo
p() { git -C "$primary" "$@"; }

branch=$(g symbolic-ref --short -q HEAD) || refuse "no branch checked out (detached HEAD)"
main=$(sh "$policy_sh" "$repo" guarded-branch 2>/dev/null) || refuse "no guarded branch found"
[ "$branch" != "$main" ] || refuse "already on $main"

[ -z "$(g status --porcelain)" ] || refuse "working tree is dirty"

g fetch -q --prune origin 2>/dev/null || refuse "fetch origin failed"
g show-ref --verify --quiet "refs/remotes/origin/$main" || refuse "no origin/$main"

# PR state: any open PR refuses; otherwise the first merged PR; else refuse.
command -v gh >/dev/null 2>&1 || refuse "gh not installed"
rows=$(cd "$repo" && gh pr list --head "$branch" --state all --json number,state,headRefOid \
  --jq '.[] | [.number,.state,.headRefOid] | @tsv' 2>&1) || refuse "gh pr list failed: $(echo "$rows" | head -n 1)"
rows=$(printf '%s\n' "$rows" | tr -d '\r')
tab=$(printf '\t')
open_row=$(printf '%s\n' "$rows" | awk -F "$tab" 'toupper($2) == "OPEN" { print $1; exit }')
[ -z "$open_row" ] || refuse "PR #$open_row is open"
merged=$(printf '%s\n' "$rows" | awk -F "$tab" 'toupper($2) == "MERGED" { print $1 "\t" $3; exit }')
[ -n "$merged" ] || refuse "no merged PR for $branch"
pr_num=${merged%%"$tab"*}; pr_oid=${merged#*"$tab"}

# Commits not on the remote: against origin/<branch>; when that is gone (deleted on merge),
# the local tip must be the merged PR's head or an ancestor of it.
if g show-ref --verify --quiet "refs/remotes/origin/$branch"; then
  [ "$(g rev-list --count "origin/$branch..HEAD")" = 0 ] || refuse "$branch has commits not on origin/$branch"
else
  { [ -n "$pr_oid" ] && g cat-file -e "$pr_oid^{commit}" 2>/dev/null && g merge-base --is-ancestor HEAD "$pr_oid"; } \
    || refuse "$branch has commits not in the merged PR (origin/$branch is gone)"
fi

# Local main must be able to fast-forward.
if p show-ref --verify --quiet "refs/heads/$main"; then
  p merge-base --is-ancestor "$main" "origin/$main" || refuse "$main has commits not on origin/$main"
fi

# --- all checks passed: act ---
old=$(p rev-parse --short "refs/heads/$main" 2>/dev/null || echo)
new=$(p rev-parse --short "origin/$main")

if [ "$repo" = "$primary" ]; then
  if [ "$(g symbolic-ref --short -q HEAD)" != "$main" ]; then
    g checkout -q "$main" 2>/dev/null || { echo "refused: could not switch to $main"; exit 1; }
    echo "switched $main"
  fi
  g merge -q --ff-only "origin/$main" >/dev/null 2>&1 || { echo "refused: could not fast-forward $main"; exit 1; }
else
  # The branch is checked out in a linked worktree: update main wherever it lives, then
  # detach that worktree at origin/<main> (kept), or remove it.
  wt_name=$(basename "$repo")
  if [ "$(p symbolic-ref --short -q HEAD 2>/dev/null)" = "$main" ]; then
    p merge -q --ff-only "origin/$main" >/dev/null 2>&1 || { echo "refused: could not fast-forward $main"; exit 1; }
  elif p show-ref --verify --quiet "refs/heads/$main"; then
    p update-ref "refs/heads/$main" "origin/$main"
  else
    p branch -q "$main" "origin/$main"
  fi
  if [ -n "$remove_wt" ]; then
    p worktree remove "$repo" >/dev/null 2>&1 || { echo "refused: could not remove worktree $wt_name"; exit 1; }
    echo "removed $wt_name"
  else
    g checkout -q --detach "origin/$main" 2>/dev/null || { echo "refused: could not detach $wt_name"; exit 1; }
    echo "detached $wt_name"
  fi
fi
if [ -n "$old" ] && [ "$old" != "$new" ]; then echo "pulled $main $old..$new"; else echo "pulled $main up to date"; fi

p branch -q -D "$branch" 2>/dev/null || { echo "refused: could not delete $branch"; exit 1; }
echo "deleted $branch"

exit 0
