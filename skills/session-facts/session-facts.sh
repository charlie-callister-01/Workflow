#!/bin/sh
# session-facts: the session-state module. The only script that reads or writes the
# session note and the LOG line. See README.md for the interface and the output lines.
#
# Usage:
#   sh session-facts.sh <path> [--end]       read: repo-facts' summary plus the session lines
# Exit codes: 0 done; 1 not a git repo or repo-facts failed (stderr says why); 2 usage error.
# Needs POSIX sh, git, awk and sed (Git for Windows ships all of them), and repo-facts
# beside this folder (../repo-facts/repo-facts.sh).

set -u

usage() {
  echo "usage: sh session-facts.sh <path> [--end]" >&2
  exit 2
}

die() { echo "session-facts: $*" >&2; exit 1; }

here=$(dirname "$0")
facts="$here/../repo-facts/repo-facts.sh"

[ $# -ge 1 ] || usage
case "$1" in -*) usage ;; esac
arg_path=$1; shift

# The command defaults to read; the write commands (save, fold) join this loop as words.
cmd= end=
while [ $# -gt 0 ]; do
  case "$1" in
    --end) end=1 ;;
    *) usage ;;
  esac
  shift
done
cmd=${cmd:-read}

[ -d "$arg_path" ] || die "not a folder: $arg_path"
repo=$(git -C "$arg_path" rev-parse --show-toplevel 2>/dev/null) || die "not a git repo: $arg_path"
g() { git -C "$repo" "$@"; }

log_path=docs/LOG.md

# The top LOG line: the first "## " line of a LOG file read from stdin.
top_log_line() { awk '{ sub(/\r$/, "") } /^## / { print; exit }'; }

# The note's "<Label>: ..." line as "<key>: ...", or "<key>: -" when the note has none.
note_line() { # note_line <Label> <key>
  v=$(awk -v l="$1: " '{ sub(/\r$/, "") } index($0, l) == 1 { print substr($0, length(l) + 1); exit }' "$repo/$note")
  echo "$2: ${v:--}"
}

# Prints "missed_save: yes" when the branch's own commits after the note's last commit touch
# anything beyond the note and the LOG (those commits never touch the note, by the choice of
# "last", so only the LOG is left out). Merges and the commits they bring in are skipped.
missed_save() {
  last=$(g log -1 --format=%H -- "$note") && [ -n "$last" ] || return 0
  g log --first-parent --no-merges --format= --name-only "$last..HEAD" |
    awk -v l="$log_path" '{ sub(/\r$/, "") } NF && $0 != l { found = 1 } END { exit !found }' &&
    echo "missed_save: yes"
}

# One "map: <map.md path>: <frontier>" line per active map (workspace/maps/*/map.md whose
# Status is not closed). The frontier is the decision numbers whose Status is open and whose
# Blocked by numbers are all resolved, or "-" when there are none.
maps() {
  for m in "$repo"/workspace/maps/*/map.md; do
    [ -f "$m" ] || continue
    awk '{ sub(/\r$/, "") } /^Status:/ { closed = ($2 == "closed"); exit } END { exit !closed }' "$m" && continue
    dir=${m%/map.md}
    set -- "$dir"/decisions/[0-9]*.md
    frontier=-
    if [ -f "$1" ]; then
      frontier=$(awk '
        FNR == 1 { f = FILENAME; sub(/.*\//, "", f); n = f; sub(/-.*/, "", n); sub(/\.md$/, "", n); order[++count] = n }
        { sub(/\r$/, "") }
        /^Status:/ && !(n in status) { status[n] = $2 }
        /^Blocked by:/ && !(n in blocked) { b = $0; sub(/^Blocked by:[ \t]*/, "", b); blocked[n] = b }
        END {
          for (i = 1; i <= count; i++) {
            n = order[i]
            if (status[n] != "open") continue
            k = split(blocked[n], ids, /[^0-9]+/); free = 1
            for (j = 1; j <= k; j++) if (ids[j] != "" && status[ids[j]] != "resolved") free = 0
            if (free) list = list (list ? ", " : "") n
          }
          print list ? list : "-"
        }' "$@")
    fi
    echo "map: ${m#"$repo"/}: $frontier"
  done
}

# --end: one "commit: <hash> <subject>" line per commit on this branch since the last commit
# that changed the LOG (or since origin/<main_branch> when none did), oldest first.
# Merges and the commits they bring in are skipped.
end_commits() {
  last=$(g log -1 --format=%H -- "$log_path")
  if [ -n "$last" ]; then range="$last..HEAD"
  elif [ "$main" != - ] && g rev-parse -q --verify "refs/remotes/origin/$main" >/dev/null; then range="origin/$main..HEAD"
  else range=HEAD; fi
  g log --first-parent --no-merges --reverse --format='commit: %h %s' "$range"
}

# One value from repo-facts' summary ("key: value" lines).
summary_value() { printf '%s\n' "$summary" | awk -v k="$1" 'index($0, k ": ") == 1 { print substr($0, length(k) + 3); exit }'; }

# The read call: repo-facts' summary (one call, one fetch), every line passed through,
# then the session lines. With --end, the commit lines follow.
read_facts() {
  [ -f "$facts" ] || die "repo-facts not found: $facts"
  summary=$(sh "$facts" "$repo" summary) || die "repo-facts failed"
  printf '%s\n' "$summary"
  branch=$(summary_value branch) main=$(summary_value main_branch)

  log=
  [ -f "$repo/$log_path" ] && log=$(top_log_line < "$repo/$log_path")
  if [ -n "$log" ]; then
    echo "log: $log"
    on_main=no
    if [ "$main" != - ] && g show "origin/$main:$log_path" 2>/dev/null | tr -d '\r' | grep -qxF -- "$log"; then on_main=yes; fi
    echo "log_on_main: $on_main"
  else
    echo "log: none"
  fi

  note="workspace/sessions/$(printf '%s' "$branch" | tr '/' '-').md"
  if [ "$branch" != "(detached)" ] && [ -f "$repo/$note" ]; then
    echo "note: $note"
    note_line Next next
    note_line Check check
    missed_save
  else
    echo "note: none"
  fi
  maps
  [ -z "$end" ] || end_commits
}

case "$cmd" in
  read) read_facts ;;
esac
