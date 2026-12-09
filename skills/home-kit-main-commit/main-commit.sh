#!/bin/sh
# main-commit: commit one change to a file under an allowed folder (scripts/main-paths) onto this
# repo's local main and push it, without touching the working tree or the checked-out branch.
# A shared script folder body (home kit): a home keeps a thin caller that passes its path. It adds only the
# folder rule below. branch-commit does the commit, the retries, the queue and the policy check.
# Usage: sh main-commit.sh --home <home> append  <path> <line> -m <message>   append one line (file created if missing)
#        sh main-commit.sh --home <home> replace <path> <file> -m <message>   set <path> to <file>'s contents
#        sh main-commit.sh --home <home> remove  <path> <lines-file> -m <msg> remove each listed line (one copy per line) from <path>;
#                                                                    the file is read inside the retry loop, so lines added meanwhile survive
#        sh main-commit.sh --home <home> push                                 push queued commits
#        sh main-commit.sh --home <home> sync                                 fetch and bring local main level with origin (no output)
# Prints one line: pushed | queued: <reason> | unchanged | nothing queued (push).
# Exit: 0 written (or nothing to do), 1 nothing written (reason on stderr).
# Folder rule: only folder entries of scripts/main-paths (a line ending in /) are allowed here. Exact-file and
# "<path> append" entries (docs/LOG.md append) are for the hooks and for callers of branch-commit, not for main-commit.
# --home <home> must come first: the home repo (its scripts/main-paths and docs/agents/workflow-settings.md are read from it). branch-commit is found beside this folder.
set -u
export MSYS_NO_PATHCONV=1 GIT_TERMINAL_PROMPT=0
# Windows-style path under Git Bash (git.exe needs it with path conversion off), plain pwd elsewhere.
winpwd() { pwd -W 2>/dev/null || pwd; }
fail() { echo "main-commit: $*" >&2; exit 1; }
usage() { echo "main-commit: $*" >&2; echo "usage: main-commit append <path> <line> -m <msg> | replace <path> <file> -m <msg> | remove <path> <lines-file> -m <msg> | push | sync" >&2; exit 1; }

[ "${1:-}" = "--home" ] && [ -n "${2:-}" ] || fail "missing --home <home> (the home repo's path) as the first argument"
[ -d "$2" ] || fail "no such home folder: $2"
home=$(cd "$2" && winpwd); shift 2

# branch-commit sits beside this folder (the toolbox's skills/ or a home's .agents/skills).
bc=$(cd "$(dirname "$0")/.." && pwd)/branch-commit/branch-commit.sh
[ -f "$bc" ] || fail "branch-commit is not installed ($bc): reinstall the home's skills"

# Branch name from the main_branch line of docs/agents/workflow-settings.md; main when unset. Read in
# the shell itself: the policy module costs ~0.5 s per call here (several forks, each slow under Git
# Bash) and branch-commit already runs it for the guarded-branch and allow-list checks.
cr=$(printf '\r')
trim() { t=${1%%#*}; t=${t#"${t%%[![:space:]]*}"}; t=${t%"${t##*[![:space:]]}"}; }
br=
while IFS= read -r line; do
  case ${line%"$cr"} in
  "- main_branch:"*) trim "${line%"$cr"}"; trim "${t#- main_branch:}"; br=$t; break ;;
  esac
done < "$home/docs/agents/workflow-settings.md" 2> /dev/null
br=${br:-main}

# path_ok <path>: relative, no .. part, under an allowed folder of scripts/main-paths (folder entries
# only: one word ending in /; comments and blanks skipped). Pure shell, no subprocess.
path_ok() {
  case $1 in /* | *\\*) return 1 ;; esac
  case /$1/ in */../*) return 1 ;; esac
  found=
  while IFS= read -r a || [ -n "$a" ]; do
    trim "${a%"$cr"}"
    case $t in *[[:space:]]*) continue ;; */) found=1; case $1 in "$t"?*) return 0 ;; esac ;; esac
  done < "$home/scripts/main-paths" 2> /dev/null
  [ -n "$found" ] || fail "no allowed folders: scripts/main-paths is missing or has no folder entry"
  return 1
}

# run <args...>: branch-commit on main; its usage error (2) is reported as 1, like this script's
run() { sh "$bc" "$home" "$br" "$@"; rc=$?; [ "$rc" -ne 2 ] || rc=1; exit "$rc"; }

mode=${1:-}
[ $# -eq 0 ] || shift
case $mode in
sync) [ $# -eq 0 ] || usage "sync takes no arguments"; run sync ;;
push) [ $# -eq 0 ] || usage "push takes no arguments"; run push ;;
append | replace | remove)
  [ $# -eq 4 ] && [ "$3" = "-m" ] || usage "$mode needs <path> <line-or-file> -m <message>"
  [ -n "$4" ] || usage "empty message"
  path_ok "$1" || fail "$1 is not under an allowed folder (see scripts/main-paths)"
  if [ "$mode" = replace ] || [ "$mode" = remove ]; then [ -f "$2" ] || fail "no such file: $2"; fi
  run "$mode" "$1" "$2" -m "$4" ;;
*) usage "unknown or missing mode '$mode'" ;;
esac
