#!/bin/sh
# branch-commit: commit one change to a file on a named branch of a repo and push it, without
# touching any working tree or the checked-out branch (compare-and-swap on the branch ref).
# Usage: sh branch-commit.sh <repo> <branch> append  <path> <line> -m <message>   append one line (file created if missing)
#        sh branch-commit.sh <repo> <branch> replace <path> <file> -m <message>   set <path> to <file>'s contents
#        sh branch-commit.sh <repo> <branch> remove  <path> <lines-file> -m <msg> remove each listed line (one copy per line)
#                                                                                 from <path>; the file is read inside the retry
#                                                                                 loop, so lines added meanwhile survive
#        sh branch-commit.sh <repo> <branch> push                                 push queued commits
#        sh branch-commit.sh <repo> <branch> sync                                 fetch and bring the local branch level with origin (no output)
# <repo> is any folder inside the repo; <branch> must exist locally (a branch name, not a ref path).
# On the guarded branch (policy.sh guarded-branch) a commit is first checked with policy.sh check
# and refused when the allow-list (main_paths_file) does not allow it; with no guarded branch found,
# every commit is refused. Other branches are not checked beyond a safe relative path.
# Prints one line: pushed | queued: <reason> | unchanged | nothing queued (push).
# Exit: 0 written (or nothing to do), 1 nothing written (reason on stderr).
# See README.md.
set -u
export MSYS_NO_PATHCONV=1 GIT_TERMINAL_PROMPT=0
# Windows-style path under Git Bash (git.exe needs it with path conversion off), plain pwd elsewhere.
winpwd() { pwd -W 2> /dev/null || pwd; }
fail() { echo "branch-commit: $*" >&2; exit 1; }
usage() {
  echo "branch-commit: $*" >&2
  echo "usage: branch-commit.sh <repo> <branch> append <path> <line> -m <msg> | replace <path> <file> -m <msg> | remove <path> <lines-file> -m <msg> | push | sync" >&2
  exit 1
}

[ $# -ge 3 ] || usage "needs <repo> <branch> <mode>"
[ -d "$1" ] || fail "not a folder: $1"
repo_dir=$(cd "$1" && winpwd) || fail "not a folder: $1"
top=$(git -C "$repo_dir" rev-parse --show-toplevel 2> /dev/null) || fail "not a git repo: $1"
br=$2
case $br in "" | -* | refs/* | *..* | *" "*) fail "not a branch name: $br" ;; esac
shift 2

policy=$(cd "$(dirname "$0")/../settings" 2> /dev/null && winpwd)/policy.sh
[ -f "$policy" ] || fail "policy.sh not found next to the settings folder: $policy"
tmpd=$(mktemp -d) && tmpd=$(cd "$tmpd" && winpwd) || exit 1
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
fetch() { g fetch --quiet origin "$br" > /dev/null 2>&1; }

# guarded: the guarded branch's name, or empty when none is found
guarded=$(sh "$policy" "$top" guarded-branch 2> /dev/null) || guarded=

# check_guarded <old> <new>: on the guarded branch, refuse a change the allow-list does not allow
check_guarded() {
  [ "$br" = "$guarded" ] || return 0
  lines=$(sh "$policy" "$top" check "$1" "$2" 2> "$tmpd/checkerr"); rcc=$?
  [ "$rcc" -ne 0 ] || [ -n "$lines" ] || return 0
  [ -n "$lines" ] || lines=$(cat "$tmpd/checkerr")
  echo "branch-commit: refused on $br (not allowed by the allow-list):" >&2
  printf '%s\n' "$lines" | sed 's/^/  /' >&2
  exit 1
}

# mkcommit <parent> <path> <contentfile> <message>: commit via a temporary index, prints its id
mkcommit() (
  GIT_INDEX_FILE=$tmpd/index; export GIT_INDEX_FILE
  rm -f "$GIT_INDEX_FILE"
  blob=$(g hash-object -w --no-filters "$3") || exit 1
  g read-tree "$1" || exit 1
  g update-index --add --cacheinfo "100644,$blob,$2" || exit 1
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

# rebuild <origin tip> <our tip>: replay our queued commits on top of origin's tip. A commit that
# only appended lines is replayed as an append; a queued remove (its trailer) is replayed as the removal of the lines it
# removed, taken out of origin's version of the file, so a line another machine already removed is ignored; any other
# change replays the file as it was committed. On the guarded branch the result is checked against the allow-list.
rebuild() {
  b=$1
  for c in $(g rev-list --reverse "$1..$2"); do
    p=$(g rev-parse "$c^") || fail "cannot rebuild queued commit $c"
    msg=$(g log -1 --format=%B "$c")
    isrep=; case $msg in *"$replace_trailer"*) isrep=1 ;; esac
    isrm=; case $msg in *"$remove_trailer"*) isrm=1 ;; esac
    g diff-tree -r -z --no-commit-id --name-only "$p" "$c" | tr '\0' '\n' > "$tmpd/files"
    while IFS= read -r f; do
      path_ok "$f" || fail "queued commit $c touches $f; fix $br by hand"
      pl=0
      current_content "$p" "$f" "$tmpd/pcont"
      if [ -s "$tmpd/pcont" ]; then with_newline "$tmpd/pcont"; pl=$(awk 'END { print NR }' "$tmpd/pcont"); fi
      g cat-file -p "$c:$f" > "$tmpd/ccont"
      head -n "$pl" "$tmpd/ccont" > "$tmpd/chead"
      if [ -n "$isrm" ]; then
        # a queued remove: take the lines it removed out of origin's version of the file
        awk 'FILENAME == ARGV[1] { n[$0]++; next } { n[$0]-- } END { for (k in n) for (i = 0; i < n[k]; i++) print k }' "$tmpd/pcont" "$tmpd/ccont" > "$tmpd/gone"
        current_content "$b" "$f" "$tmpd/bcont"
        drop_lines "$tmpd/bcont" "$tmpd/gone" "$tmpd/new" "$tmpd/lost"
      elif [ -z "$isrep" ] && cmp -s "$tmpd/pcont" "$tmpd/chead"; then
        current_content "$b" "$f" "$tmpd/new"; with_newline "$tmpd/new"
        awk -v n="$pl" 'NR > n' "$tmpd/ccont" >> "$tmpd/new"
      else
        cp "$tmpd/ccont" "$tmpd/new"
      fi
      b=$(mkcommit "$b" "$f" "$tmpd/new" "$msg") || fail "could not rebuild queued commit $c"
    done < "$tmpd/files"
  done
  check_guarded "$1" "$b"
  base=$b
}

# settle: sets old (local branch) and base (where the next commit should sit)
settle() {
  old=$(g rev-parse -q --verify "refs/heads/$br") || fail "no local $br branch"
  base=$old
  rem=$(g rev-parse -q --verify "refs/remotes/origin/$br") || return 0
  [ "$rem" != "$old" ] || return 0
  if g merge-base --is-ancestor "$old" "$rem"; then base=$rem
  elif g merge-base --is-ancestor "$rem" "$old"; then base=$old
  else rebuild "$rem" "$old"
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
  n=0
  while [ $n -lt 3 ]; do
    n=$((n + 1)); settle
    [ "$base" != "$old" ] || return 0
    if move_branch "$old" "$base"; then old=$base; return 0; fi
  done
  fail "$br kept moving while syncing; try again"
}

push_branch() { g push --quiet origin "$br" > "$tmpd/pusherr" 2>&1; }
pushfail="queued: push failed, retries next time"

mode=${1:-}
[ $# -eq 0 ] || shift
case $mode in
sync) [ $# -eq 0 ] || usage "sync takes no arguments"; fetch; sync_branch; exit 0 ;;
push)
  [ $# -eq 0 ] || usage "push takes no arguments"
  fetch; sync_branch
  rem=$(g rev-parse -q --verify "refs/remotes/origin/$br") || rem=
  if [ -n "$rem" ] && [ "$(g rev-list --count "$rem..refs/heads/$br")" = 0 ]; then echo "nothing queued"; exit 0; fi
  if push_branch; then echo "pushed"; else echo "$pushfail"; fi
  exit 0 ;;
append | replace | remove)
  [ $# -eq 4 ] && [ "$3" = "-m" ] || usage "$mode needs <path> <line-or-file> -m <message>"
  path=$1 arg=$2 msg=$4
  [ -n "$msg" ] || usage "empty message"
  [ -n "$guarded" ] || fail "no main branch found (no origin/HEAD, main_branch setting, main or master): refusing to commit"
  path_ok "$path" || fail "$path is not a safe relative file path"
  if [ "$mode" = replace ] || [ "$mode" = remove ]; then
    [ -f "$arg" ] || fail "no such file: $arg"
    cat "$arg" > "$tmpd/want" || fail "cannot read $arg"
  fi ;;
*) usage "unknown or missing mode '$mode'" ;;
esac

fetch
new=
tries=0
while [ $tries -lt 3 ]; do
  tries=$((tries + 1))
  sync_branch
  if [ "$mode" = append ]; then
    current_content "$base" "$path" "$tmpd/new"; with_newline "$tmpd/new"
    printf '%s\n' "$arg" >> "$tmpd/new"
  elif [ "$mode" = remove ]; then
    # the file as it stands on base, read here inside the loop: a line appended since the last try is kept
    current_content "$base" "$path" "$tmpd/rcur"
    drop_lines "$tmpd/rcur" "$tmpd/want" "$tmpd/new" "$tmpd/lost"
    if [ -s "$tmpd/lost" ]; then fail "line not found in $path (nothing written): $(head -n 1 "$tmpd/lost")"; fi
    if cmp -s "$tmpd/rcur" "$tmpd/new"; then echo unchanged; exit 0; fi
  else
    current_content "$base" "$path" "$tmpd/cur"
    if g cat-file -e "$base:$path" 2> /dev/null && cmp -s "$tmpd/cur" "$tmpd/want"; then echo unchanged; exit 0; fi
    cp "$tmpd/want" "$tmpd/new"
  fi
  case $mode in replace) trailer=$replace_trailer ;; remove) trailer=$remove_trailer ;; *) trailer= ;; esac
  full_msg=$msg
  [ -z "$trailer" ] || full_msg="$msg

$trailer"
  c=$(mkcommit "$base" "$path" "$tmpd/new" "$full_msg") || fail "could not build the commit"
  check_guarded "$base" "$c"
  if move_branch "$old" "$c"; then new=$c; break; fi
done
[ -n "$new" ] || fail "$br kept moving, gave up after 3 tries (nothing written)"

if push_branch; then echo pushed; else echo "$pushfail"; fi
