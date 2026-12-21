#!/bin/sh
# refit: list the migrations a project still needs, and re-run one migration's Check.
# See README.md. A migration is migrations/NNNN-<slug>.md in the toolbox, read from origin/main;
# it is pending when its `Check:` command, run from the project root, fails.
#
# Usage:
#   sh refit.sh pending --toolbox <path> <project>
#   sh refit.sh check <NNNN> --toolbox <path> <project>
# Exit codes: pending 0 listed, 1 listed with at least one error line; check 0 passes, 1 fails,
# 2 the Check errored or the migration was not found; 2 also for usage errors and missing folders.
# Needs POSIX sh, awk and git.

set -u

usage() { echo "usage: sh refit.sh pending|check <NNNN> --toolbox <path> <project>" >&2; exit 2; }
die() { echo "refit: $1" >&2; exit 2; }

[ $# -ge 1 ] || usage
cmd=$1; shift
num=
case "$cmd" in
  pending) ;;
  check) [ $# -ge 1 ] || usage; num=$1; shift
         case "$num" in [0-9][0-9][0-9][0-9]) ;; *) usage ;; esac ;;
  *) usage ;;
esac

toolbox= project=
while [ $# -gt 0 ]; do
  case "$1" in
    --toolbox) [ $# -ge 2 ] || usage; toolbox=$2; shift ;;
    -*) usage ;;
    *) [ -z "$project" ] || usage; project=$1 ;;
  esac
  shift
done
[ -n "$toolbox" ] && [ -n "$project" ] || usage
[ -d "$toolbox" ] || die "toolbox not found: $toolbox"
[ -d "$project" ] || die "project not found: $project"
project=$(cd "$project" && pwd)
git -C "$toolbox" rev-parse --verify -q origin/main >/dev/null || die "no origin/main in $toolbox"

# Every Check gets the shared scripts' locations (the folders next to this one), so a Check can search
# live docs and read settings without knowing where the toolbox is.
here=$(cd "$(dirname "$0")" && pwd)
DOC_CHECK="$here/../doc-check/doc-check.sh"
SETTINGS_SH="$here/../settings/settings.sh"

# names: the migration file names on origin/main, in NNNN order, without the 0000 template.
names() {
  git -C "$toolbox" ls-tree --name-only origin/main:migrations/ 2>/dev/null |
    grep -E '^[0-9]{4}-.+\.md$' | grep -v '^0000-' | sort
}

# run_check <file name>: prints the outcome word: pass, fail, or error (with $why set by the caller's read).
# The Check line is `Check: <command>`, the command optionally wrapped in backticks.
run_check() {
  line=$(git -C "$toolbox" show "origin/main:migrations/$1" 2>/dev/null | tr -d '\r' | grep -m1 '^Check:')
  [ -n "$line" ] || { why="no Check: line"; return 2; }
  c=${line#Check:}; c=${c# }
  case "$c" in \`*\`) c=${c#\`}; c=${c%\`} ;; esac
  [ -n "$c" ] || { why="empty Check: line"; return 2; }
  (cd "$project" && DOC_CHECK="$DOC_CHECK" SETTINGS_SH="$SETTINGS_SH" sh -c "$c" >/dev/null 2>&1); r=$?
  case $r in 0) return 0 ;; 1) return 1 ;; *) why="check exited $r"; return 2 ;; esac
}

why=
if [ "$cmd" = check ]; then
  f=$(names | grep "^$num-" | head -n 1)
  [ -n "$f" ] || { echo "error: $num (no such migration on origin/main)" >&2; exit 2; }
  run_check "$f"; r=$?
  [ "$r" -eq 2 ] && { echo "error: $num ($why)" >&2; exit 2; }
  exit "$r"
fi

bad=0
for f in $(names); do
  run_check "$f"; r=$?
  case $r in
    1) echo "pending: ${f%.md}" ;;
    2) echo "error: ${f%%-*} ($why)"; bad=1 ;;
  esac
done
exit "$bad"
