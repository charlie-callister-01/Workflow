#!/bin/sh
# branch-commit: commit one change to a file on a named branch of a repo and push it, without
# touching any working tree or the checked-out branch (compare-and-swap on the branch ref).
# Usage: sh branch-commit.sh <repo> <branch> append  <path> <line> -m <message>   append one line (file created if missing)
#        sh branch-commit.sh <repo> <branch> prepend <path> <line> -m <message>   insert one line before the first "## " line (newest-first LOG);
#                                                                                 no "## " line: after the header, blank-line separated
#        sh branch-commit.sh <repo> <branch> replace <path> <file> -m <message>   set <path> to <file>'s contents
#        sh branch-commit.sh <repo> <branch> remove  <path> <lines-file> -m <msg> remove each listed line (one copy per line)
#                                                                                 from <path>; the file is read inside the retry
#                                                                                 loop, so lines added meanwhile survive
#        sh branch-commit.sh <repo> <branch> push                                 push queued commits
#        sh branch-commit.sh <repo> <branch> sync                                 fetch and bring the local branch level with origin (no output)
# <repo> is any folder inside the repo; <branch> must exist locally (a branch name, not a ref path).
# On the guarded branch (policy.sh guarded-branch) every commit from origin's tip to the new tip is
# checked with policy.sh check, one commit against its parent like the pre-push hook, before the ref
# moves or anything is pushed; one the allow-list (main_paths_file) refuses refuses the whole run. With no
# guarded branch found, every commit is refused. Other branches are not checked beyond a safe relative path.
# A queued commit is replayed by its last message line: "branch-commit: replace" / "branch-commit: remove" / "branch-commit: prepend"
# (home's older "main-commit: replace" / "main-commit: remove" count the same).
# Prints one line: pushed | queued: <reason> | unchanged | nothing queued (push).
# A push refused by a hook or the remote (anything but a connection failure or an origin that moved) prints git's first lines on stderr, no stdout, exit 1; the commit stays queued.
# Exit: 0 written (or nothing to do), 1 nothing written or the push refused (reason on stderr), 2 usage error.
# See README.md.
set -u
# MSYS_NO_PATHCONV and winpwd: git.exe on Windows needs Windows-style paths, and Git Bash would rewrite them otherwise.
export MSYS_NO_PATHCONV=1 GIT_TERMINAL_PROMPT=0
winpwd() { pwd -W 2> /dev/null || pwd; }
fail() { echo "branch-commit: $*" >&2; exit 1; }
usage() {
  echo "branch-commit: $*" >&2
  echo "usage: branch-commit.sh <repo> <branch> append <path> <line> -m <msg> | prepend <path> <line> -m <msg> | replace <path> <file> -m <msg> | remove <path> <lines-file> -m <msg> | push | sync" >&2
  exit 2
}

[ $# -ge 3 ] || usage "needs <repo> <branch> <mode>"
[ -d "$1" ] || fail "not a folder: $1"
repo_dir=$(cd "$1" && winpwd) || fail "not a folder: $1"
top=$(git -C "$repo_dir" rev-parse --show-toplevel 2> /dev/null) || fail "not a git repo: $1"
br=$2
case $br in "" | -* | refs/* | *"@{"*) usage "not a branch name: $br" ;; esac
git -C "$top" check-ref-format --branch "$br" > /dev/null 2>&1 || usage "not a branch name: $br"
shift 2

script_dir=$(dirname "$0")
settings_dir=$(cd "$script_dir/../settings" 2> /dev/null && winpwd) || fail "cannot find the settings folder next to $script_dir (expected ../settings/policy.sh)"
policy=$settings_dir/policy.sh
[ -f "$policy" ] || fail "policy.sh not found: $policy"
tmpd=$(mktemp -d) || fail "cannot create a temporary folder (mktemp -d failed)"
tmpd=$(cd "$tmpd" && winpwd) || fail "cannot enter the temporary folder $tmpd"
trap 'rm -rf "$tmpd"' EXIT
trap 'exit 130' INT TERM

g() { git -C "$top" "$@"; }

# path_ok <path>: relative, no .. part, not a folder
path_ok() {
  case $1 in "" | /* | *\\* | */) return 1 ;; esac
  case /$1/ in */../*) return 1 ;; esac
  return 0
}

replace_trailer="branch-commit: replace"
remove_trailer="branch-commit: remove"
prepend_trailer="branch-commit: prepend"
legacy_replace_trailer="main-commit: replace"
legacy_remove_trailer="main-commit: remove"
fetch() { g fetch --quiet origin "$br" > /dev/null 2>&1; }
origin_tip() { g rev-parse -q --verify "refs/remotes/origin/$br"; }

# policy.sh is sourced once and its settings read once: a `sh policy.sh` per call re-read every settings
# file each time. Sourcing keeps our $0, so it only defines functions. top is the toplevel policy.sh resolves.
POLICY_DIR=$settings_dir
# shellcheck source=../settings/policy.sh
. "$policy"
policy_load "$top"

# guarded: the guarded branch's name, or empty when none is found (policy's own reason is kept for a writer)
if guarded=$(policy_guarded_branch "$top"); then : > "$tmpd/guarderr"
else guarded=; echo "policy: $policy_none_msg" > "$tmpd/guarderr"; fi

# The allow-list is read once, at the first check, and handed back to policy_check for every later commit
# (it runs in this shell, so the redefinition holds).
allow_cached=
cache_allow_entries() {
  [ -z "$allow_cached" ] || return 0
  allow_entries=$(policy_allow_entries "$top"); allow_cached=1
  policy_allow_entries() { printf '%s\n' "$allow_entries"; }
}

# check_commit <parent> <commit>: on the guarded branch, refuse a commit the allow-list does not allow
check_commit() {
  [ "$br" = "$guarded" ] || return 0
  cache_allow_entries
  lines=$(policy_check "$top" "$1" "$2" 2> "$tmpd/checkerr"); check_rc=$?
  [ "$check_rc" -ne 0 ] || [ -n "$lines" ] || return 0
  [ -n "$lines" ] || lines=$(cat "$tmpd/checkerr")
  echo "branch-commit: refused on $br (not allowed by the allow-list), commit $(g rev-parse --short "$2"):" >&2
  printf '%s\n' "$lines" | sed 's/^/  /' >&2
  exit 1
}

# check_queue <tip> [<parent>]: on the guarded branch, check every commit from origin's tip to <tip>, each against
# its own parent as pre-push does. With no origin branch, only <tip> against <parent> (when given).
check_queue() {
  [ "$br" = "$guarded" ] || return 0
  if remote_sha=$(origin_tip); then
    # --parents prints "<commit> <parents...>": the first parent comes with the commit (one git call, not one per commit)
    g rev-list --reverse --parents "$remote_sha..$1" > "$tmpd/queue" || fail "cannot list the queued commits"
    while read -r queued queued_parent _; do
      [ -n "$queued_parent" ] || fail "cannot read the parent of queued commit $queued"
      check_commit "$queued_parent" "$queued"
    done < "$tmpd/queue"
  elif [ -n "${2:-}" ]; then
    check_commit "$2" "$1"
  fi
  return 0
}

# mkcommit <parent> <path> <contentfile> <message>: commit via a temporary index, prints its id.
# An empty <contentfile> deletes <path>.
mkcommit() (
  GIT_INDEX_FILE=$tmpd/index; export GIT_INDEX_FILE
  rm -f "$GIT_INDEX_FILE"
  g read-tree "$1" || exit 1
  if [ -z "$3" ]; then
    g update-index --force-remove -- "$2" || exit 1
  else
    blob=$(g hash-object -w --no-filters "$3") || exit 1
    g update-index --add --cacheinfo "100644,$blob,$2" || exit 1
  fi
  tree=$(g write-tree) || exit 1
  g commit-tree "$tree" -p "$1" -m "$4"
)

# current_content <commit> <path> <outfile>: the file as of that commit (empty when missing)
current_content() {
  if g cat-file -e "$1:$2" 2> /dev/null; then g cat-file -p "$1:$2" > "$3"; else : > "$3"; fi
}

# with_newline <file>: make the file end in a newline (an empty file stays empty)
with_newline() { [ ! -s "$1" ] || [ -z "$(tail -c 1 "$1")" ] || printf '\n' >> "$1"; }

# drop_lines <content> <lines-file> <out> <missing-out>: <out> is <content> without one copy of each
# listed line (CR ignored in the list, blank entries skipped); listed lines not found go to <missing-out>
drop_lines() {
  : > "$4"
  awk -v miss="$4" '
    FILENAME == ARGV[1] { sub(/\r$/, ""); if ($0 != "") need[$0]++; next }
    ($0 in need) && need[$0] > 0 { need[$0]--; next }
    { print }
    END { for (k in need) for (i = 0; i < need[k]; i++) print k > miss }' "$2" "$1" > "$3"
}

# commit_kind <commit>: remove | prepend | replace | plain, from the trailer on the message's last line
commit_kind() {
  last_line=$(g log -1 --format=%B "$1" | tr -d '\r' | awk 'NF { l = $0 } END { print l }')
  case $last_line in
  "$remove_trailer" | "$legacy_remove_trailer") echo remove ;;
  "$prepend_trailer") echo prepend ;;
  "$replace_trailer" | "$legacy_replace_trailer") echo replace ;;
  *) echo plain ;;
  esac
}

# is_append_only_change <parent-file> <commit-file>: the commit file starts with the whole parent file
is_append_only_change() {
  [ -s "$1" ] || return 0
  with_newline "$1"
  head -n "$(awk 'END { print NR }' "$1")" "$2" | cmp -s "$1" -
}

# replay_remove <parent-file> <commit-file> <origin-file> <out>: the lines the commit removed, taken out of
# origin's version of the file, so a line another machine already removed is ignored
replay_remove() {
  awk 'FILENAME == ARGV[1] { n[$0]++; next } { n[$0]-- } END { for (k in n) for (i = 0; i < n[k]; i++) print k }' "$1" "$2" > "$tmpd/gone"
  drop_lines "$3" "$tmpd/gone" "$4" "$tmpd/lost"
}

# replay_append <parent-file> <commit-file> <origin-file> <out>: origin's version plus the lines the commit added
replay_append() {
  parent_lines=$(awk 'END { print NR }' "$1")
  cp "$3" "$4"; with_newline "$4"
  awk -v n="$parent_lines" 'NR > n' "$2" >> "$4"
}

# insert_top <in> <line> <out>: <out> is <in> with <line> put before the first "## " line, then a blank line
# (a newest-first LOG: header, then one "## " line per entry). With no "## " line it goes after the header,
# blank-line separated, at the end. <in> must end in a newline (or be empty). The line goes in through the
# environment so awk does not read backslashes in it.
insert_top() {
  BC_LINE=$2 awk 'BEGIN { l = ENVIRON["BC_LINE"] }
    /^## / && !done { print l; print ""; done = 1 }
    { print }
    END { if (!done) { if (NR > 0) print ""; print l } }' "$1" > "$3"
}

# replay_prepend <parent-file> <commit-file> <origin-file> <out>: origin's version with the line the commit
# inserted (the one non-blank line the commit file has more of) put at the top the same way
replay_prepend() {
  awk 'FILENAME == ARGV[1] { n[$0]++; next } { n[$0]-- } END { for (k in n) if (k != "" && n[k] < 0) print k }' "$1" "$2" > "$tmpd/added"
  [ "$(awk 'END { print NR }' "$tmpd/added")" = 1 ] || return 1
  cp "$3" "$4"; with_newline "$4"
  insert_top "$4" "$(cat "$tmpd/added")" "$tmpd/ins" && cp "$tmpd/ins" "$4"
}

# replay_file <kind> <parent> <commit> <path> <origin-tip> <out>: write the replayed file to <out>.
# A commit that only appended lines is replayed as an append; a queued remove as a removal; any other
# change (a replace, or an edit in the middle) replays the file as it was committed. Returns 2 when the
# commit deleted the file (nothing written).
replay_file() {
  g cat-file -e "$3:$4" 2> /dev/null || return 2
  current_content "$2" "$4" "$tmpd/parent_file"
  g cat-file -p "$3:$4" > "$tmpd/commit_file"
  current_content "$5" "$4" "$tmpd/origin_file"
  if [ "$1" = prepend ]; then
    replay_prepend "$tmpd/parent_file" "$tmpd/commit_file" "$tmpd/origin_file" "$6" || return 1
  elif [ "$1" = remove ]; then
    replay_remove "$tmpd/parent_file" "$tmpd/commit_file" "$tmpd/origin_file" "$6"
  elif [ "$1" = plain ] && is_append_only_change "$tmpd/parent_file" "$tmpd/commit_file"; then
    replay_append "$tmpd/parent_file" "$tmpd/commit_file" "$tmpd/origin_file" "$6"
  else
    cp "$tmpd/commit_file" "$6"
  fi
}

# rebuild <origin tip> <our tip>: replay our queued commits on top of origin's tip, one commit per changed
# file, each checked against the allow-list on the guarded branch. Prints the new tip.
rebuild() {
  rebuilt_tip=$1
  for queued in $(g rev-list --reverse "$1..$2"); do
    queued_parent=$(g rev-parse "$queued^") || fail "cannot rebuild queued commit $queued"
    queued_msg=$(g log -1 --format=%B "$queued")
    queued_kind=$(commit_kind "$queued")
    g diff-tree -r -z --no-commit-id --name-only "$queued_parent" "$queued" | tr '\0' '\n' > "$tmpd/files"
    while IFS= read -r file; do
      path_ok "$file" || fail "queued commit $queued touches $file; fix $br by hand"
      replay_file "$queued_kind" "$queued_parent" "$queued" "$file" "$rebuilt_tip" "$tmpd/new"; replayed=$?
      case $replayed in
      0) new_content=$tmpd/new ;;
      2) new_content= ;;
      *) fail "cannot rebuild queued commit $queued" ;;
      esac
      next_tip=$(mkcommit "$rebuilt_tip" "$file" "$new_content" "$queued_msg") || fail "could not rebuild queued commit $queued"
      check_commit "$rebuilt_tip" "$next_tip"
      rebuilt_tip=$next_tip
    done < "$tmpd/files"
  done
  echo "$rebuilt_tip"
}

# settle: sets old (local branch) and base (where the next commit should sit)
settle() {
  old=$(g rev-parse -q --verify "refs/heads/$br") || fail "no local $br branch"
  base=$old
  origin_sha=$(origin_tip) || return 0
  [ "$origin_sha" != "$old" ] || return 0
  if g merge-base --is-ancestor "$old" "$origin_sha"; then base=$origin_sha
  elif g merge-base --is-ancestor "$origin_sha" "$old"; then base=$old
  else base=$(rebuild "$origin_sha" "$old") || exit 1
  fi
}

# move_branch <old> <new>: compare-and-swap the branch, then bring any worktree that has it checked out
# along (two-way read-tree). If that fails the ref stays moved; the user is told how to catch up.
warned=
move_branch() {
  g update-ref "refs/heads/$br" "$2" "$1" 2> /dev/null || return 1
  g worktree list --porcelain 2> /dev/null | awk -v b="refs/heads/$br" '/^worktree / { p = substr($0, 10) } $0 == "branch " b { print p }' > "$tmpd/wts"
  while IFS= read -r wt; do
    [ -n "$wt" ] || continue
    if ! git -C "$wt" read-tree -m -u "$1" "$2" > /dev/null 2>&1 && [ -z "$warned" ]; then
      warned=1; echo " · $br worktree not updated: run git reset --keep $br there" >&2
    fi
  done < "$tmpd/wts"
  return 0
}

# sync_branch: fast-forward or rebuild the local branch onto origin's (compare-and-swap, 3 tries)
sync_branch() {
  tries_left=3
  while [ $tries_left -gt 0 ]; do
    tries_left=$((tries_left - 1)); settle
    [ "$base" != "$old" ] || return 0
    if move_branch "$old" "$base"; then old=$base; return 0; fi
  done
  fail "$br kept moving while syncing; try again"
}

pushfail="queued: push failed, retries next time"
# push_and_report: push the branch and print the one result line
# A push error that is a connection failure (no route to the remote) or a race (origin moved; the next run
# syncs and retries) stays "queued", exit 0. Anything else (a pre-push hook, a remote rejection, no permission,
# a protected branch) can never succeed on a retry: the first lines of git's error go to stderr and the exit is 1.
transient_push_error() {
  # permission and authentication errors also contain "unable to access" / "could not read from remote": a refusal
  ! grep -qiE 'returned error: 40[13]|permission denied|authentication failed' "$tmpd/pusherr" || return 1
  grep -qiE 'could not resolve host|unable to access|could not read from remote|does not appear to be a git repository|connection (timed out|refused|reset)|timed out|network is unreachable|no route to host|could not connect|operation timed out|non-fast-forward|fetch first|stale info|cannot lock ref' "$tmpd/pusherr"
}
push_and_report() {
  if g push --quiet origin "$br" > "$tmpd/pusherr" 2>&1; then echo pushed; return 0; fi
  if transient_push_error; then echo "$pushfail"; return 0; fi
  echo "branch-commit: push refused (the commit is kept on $br, not pushed); git said:" >&2
  head -n 4 "$tmpd/pusherr" | sed 's/^/  /' >&2
  exit 1
}

run_sync() {
  [ $# -eq 0 ] || usage "sync takes no arguments"
  fetch; sync_branch; exit 0
}

run_push() {
  [ $# -eq 0 ] || usage "push takes no arguments"
  fetch; sync_branch
  if remote_sha=$(origin_tip) && [ "$(g rev-list --count "$remote_sha..refs/heads/$br")" = 0 ]; then echo "nothing queued"; exit 0; fi
  check_queue "refs/heads/$br"
  push_and_report; exit 0
}

# The content builders: build_<mode> <base> writes the new file to $tmpd/new; returns 1 when nothing changes.
build_append() {
  current_content "$1" "$path" "$tmpd/new"; with_newline "$tmpd/new"
  printf '%s\n' "$arg" >> "$tmpd/new"
}
build_prepend() {
  current_content "$1" "$path" "$tmpd/cur"; with_newline "$tmpd/cur"
  insert_top "$tmpd/cur" "$arg" "$tmpd/new"
}
build_remove() {
  # the file as it stands on base, read here inside the retry loop: a line appended since the last try is kept
  current_content "$1" "$path" "$tmpd/rcur"
  drop_lines "$tmpd/rcur" "$tmpd/want" "$tmpd/new" "$tmpd/lost"
  if [ -s "$tmpd/lost" ]; then fail "line not found in $path (nothing written): $(head -n 1 "$tmpd/lost")"; fi
  ! cmp -s "$tmpd/rcur" "$tmpd/new"
}
build_replace() {
  current_content "$1" "$path" "$tmpd/cur"
  if g cat-file -e "$1:$path" 2> /dev/null && cmp -s "$tmpd/cur" "$tmpd/want"; then return 1; fi
  cp "$tmpd/want" "$tmpd/new"
}

# writer_args <args after the mode>: check a writing mode's arguments; sets path, arg, msg
writer_args() {
  [ $# -eq 4 ] && [ "$3" = "-m" ] || usage "$mode needs <path> <line-or-file> -m <message>"
  path=$1 arg=$2 msg=$4
  [ -n "$msg" ] || usage "empty message"
  [ -n "$guarded" ] || fail "$(cat "$tmpd/guarderr"); refusing to commit"
  path_ok "$path" || fail "$path is not a safe relative file path"
  if [ "$mode" != append ] && [ "$mode" != prepend ]; then
    [ -f "$arg" ] || fail "no such file: $arg"
    cat "$arg" > "$tmpd/want" || fail "cannot read $arg"
  fi
}

# One dispatch: the mode sets its content builder and its trailer together.
mode=${1:-}
[ $# -eq 0 ] || shift
case $mode in
sync) run_sync "$@" ;;
push) run_push "$@" ;;
append) build=build_append trailer= ;;
prepend) build=build_prepend trailer=$prepend_trailer ;;
replace) build=build_replace trailer=$replace_trailer ;;
remove) build=build_remove trailer=$remove_trailer ;;
*) usage "unknown or missing mode '$mode'" ;;
esac
writer_args "$@"

fetch
new=
tries=0
while [ $tries -lt 3 ]; do
  tries=$((tries + 1))
  # settle only works out old and base (objects, no ref or worktree moves); the one move comes after check_queue,
  # so a refused call changes no ref, index or file
  settle
  if ! $build "$base"; then sync_branch; echo unchanged; exit 0; fi
  full_msg=$msg
  [ -z "$trailer" ] || full_msg="$msg

$trailer"
  commit=$(mkcommit "$base" "$path" "$tmpd/new" "$full_msg") || fail "could not build the commit"
  check_queue "$commit" "$base"
  if move_branch "$old" "$commit"; then new=$commit; break; fi
done
[ -n "$new" ] || fail "$br kept moving, gave up after 3 tries (nothing written)"

push_and_report
