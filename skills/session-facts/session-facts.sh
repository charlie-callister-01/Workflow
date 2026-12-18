#!/bin/sh
# session-facts: the session-state module. The only script that reads or writes the
# session note and the LOG line. See README.md for the interface and the output lines.
#
# Usage:
#   sh session-facts.sh <path> [--end] [--no-fetch]
#                                            read: repo-facts' summary plus the session lines (--no-fetch: no git fetch)
#   sh session-facts.sh <path> save --note <file> --log <text>
#                                            write the note and the LOG line, commit, push
#   sh session-facts.sh <path> fold --log <text>
#                                            final LOG line, delete the note, commit, push
# save and fold are the only commands that write. <text> is the words only: the script writes
# "## <today>: <text>". SESSION_FACTS_TODAY=YYYY-MM-DD overrides today (tests).
# Exit codes: 0 done (also when the push failed: push: failed (...)); 1 not a git repo, repo-facts
# failed, or save/fold on the main branch or a detached HEAD (stderr says why); 2 usage error.
# Needs POSIX sh, git, awk and sed (Git for Windows ships all of them), and repo-facts
# beside this folder (../repo-facts/repo-facts.sh).

set -u

usage() {
  echo "usage: sh session-facts.sh <path> [--end] [--no-fetch] | save --note <file> --log <text> | fold --log <text>" >&2
  exit 2
}

die() { echo "session-facts: $*" >&2; exit 1; }

here=$(dirname "$0")
facts="$here/../repo-facts/repo-facts.sh"

[ $# -ge 1 ] || usage
case "$1" in -*) usage ;; esac
arg_path=$1; shift

# The command defaults to read; save and fold are words.
cmd= end= no_fetch= note_file= log_text= have_log=
while [ $# -gt 0 ]; do
  case "$1" in
    --end) end=1 ;;
    --no-fetch) no_fetch=1 ;;
    --note) [ $# -ge 2 ] || usage; note_file=$2; shift ;;
    --log) [ $# -ge 2 ] || usage; log_text=$2; have_log=1; shift ;;
    save|fold) [ -z "$cmd" ] || usage; cmd=$1 ;;
    *) usage ;;
  esac
  shift
done
cmd=${cmd:-read}

# Usage errors (exit 2) come before any repo work.
log_text=$(printf '%s' "$log_text" | tr '\r\n' '  ' | sed 's/^ *//; s/ *$//')
case "$cmd" in
  read) [ -z "$note_file$have_log" ] || usage ;;
  save)
    [ -z "$end$no_fetch" ] && [ -n "$note_file" ] && [ -n "$log_text" ] || usage
    [ -f "$note_file" ] || { echo "session-facts: note file not found: $note_file" >&2; exit 2; } ;;
  fold) [ -z "$end$no_fetch$note_file" ] && [ -n "$log_text" ] || usage ;;
esac

[ -d "$arg_path" ] || die "not a folder: $arg_path"
repo=$(git -C "$arg_path" rev-parse --show-toplevel 2>/dev/null) || die "not a git repo: $arg_path"
g() { git -C "$repo" "$@"; }

# The LOG path is the log_file setting (the default is in skills/settings/defaults.md), read through the settings module.
settings_sh="$here/../settings/settings.sh"
[ -f "$settings_sh" ] || die "settings module not found: $settings_sh (install skills/settings next to skills/session-facts)"
log_path=$(sh "$settings_sh" "$repo" get log_file)
[ -n "$log_path" ] || die "no log_file setting"

# The session note of a branch: workspace/sessions/<branch with / replaced by ->.md.
note_path() { echo "workspace/sessions/$(printf '%s' "$1" | tr '/' '-').md"; }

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

# When this branch has no note: one "other_note: <branch>: <Next line or ->" line per branch in
# repo-facts' newer_branches whose origin copy holds its own session note, newest first. A
# session saved from another worktree or before switching branches is found this way.
other_notes() {
  newer=$(summary_value newer_branches)
  [ -n "$newer" ] && [ "$newer" != - ] || return 0
  printf '%s\n' "$newer" | tr ',' '\n' | while read -r ref; do
    [ -n "$ref" ] || continue
    b=${ref#origin/}
    path=$(note_path "$b")
    text=$(g show "$ref:$path" 2>/dev/null) || continue
    v=$(printf '%s\n' "$text" | awk '{ sub(/\r$/, "") } index($0, "Next: ") == 1 { print substr($0, 7); exit }')
    echo "other_note: $b: ${v:--}"
  done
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

# The read call: repo-facts' summary (one call, one fetch unless --no-fetch), every line passed through,
# then the session lines. With --end, the commit lines follow.
read_facts() {
  [ -f "$facts" ] || die "repo-facts not found: $facts"
  summary=$(sh "$facts" "$repo" summary ${no_fetch:+--no-fetch}) || die "repo-facts failed"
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

  note=$(note_path "$branch")
  if [ "$branch" != "(detached)" ] && [ -f "$repo/$note" ]; then
    echo "note: $note"
    note_line Next next
    note_line Check check
    missed_save
  else
    echo "note: none"
    other_notes
  fi
  maps
  [ -z "$end" ] || end_commits
}

# The LOG rule. Rewrites the LOG file in the working tree with "## <today>: <words>":
# the first entry that is not on origin/<main_branch> and is not another repo's line (its words end "(from a <project> session, <project> PR #n)", added by end-session's log-lines) is the branch's own; when it is dated
# today (the line starts "## <today>:" or "## <today> (") that line is replaced, otherwise
# the new line goes in at the top, below the header, one blank line between entries. A line
# already on main is never touched. No LOG file: one is created with a minimal header.
apply_log_rule() { # apply_log_rule <today> <words>
  new="## $1: $2"
  [ -f "$repo/$log_path" ] || { mkdir -p "$repo/docs"; printf '# Log\n\nOne line per session, newest first.\n' > "$repo/$log_path"; }
  mainlog="$tmpdir/log.main"; : > "$mainlog"
  if [ "$main" != - ]; then g show "origin/$main:$log_path" 2>/dev/null >> "$mainlog" || : > "$mainlog"; fi
  echo "#" >> "$mainlog"  # never empty: awk tells the two files apart by FNR == NR
  SF_NEW=$new awk -v today="## $1" '
    BEGIN { new = ENVIRON["SF_NEW"] }
    NR == FNR { sub(/\r$/, ""); onmain[$0] = 1; next }
    { lines[++n] = $0; l = $0; sub(/\r$/, "", l)
      if (l ~ /^## /) { if (!first) first = n; if (!tgt && !(l in onmain) && l !~ / \(from a [^()]* session, [^()]* PR #[0-9]+\)$/) tgt = n } }
    END {
      if (tgt) { t = lines[tgt]; sub(/\r$/, "", t)
        if (index(t, today ":") == 1 || index(t, today " (") == 1) amend = 1 }
      dup = (new in onmain)  # exact copy already on main (log-lines wrote it there): adding it would land twice after the union merge
      for (i = 1; i <= n; i++) {
        if (amend && i == tgt) { if (dup) { if (lines[i + 1] ~ /^\r?$/) i++ } else print new; continue }
        if (!amend && !dup && first && i == first) { print new; print "" }
        print lines[i]
      }
      if (!amend && !dup && !first) { print ""; print new }
    }' "$mainlog" "$repo/$log_path" > "$tmpdir/log.new" || die "could not rewrite $log_path"
  cat "$tmpdir/log.new" > "$repo/$log_path"
}

# Commit only the given paths (other staged or dirty files stay as they are), then print
# "commit: <hash> <subject>", or "commit: none" when those paths did not change.
commit_paths() { # commit_paths <subject> <path>...
  subject=$1; shift
  if g diff --cached --quiet -- "$@"; then echo "commit: none"; return 0; fi
  g commit -q -m "$subject" -- "$@" >/dev/null || die "commit failed"
  echo "commit: $(g log -1 --format='%h %s')"
}

# Push the session branch: "push: ok", or "push: failed (<why>)". Never fails the command:
# the commit is kept. -u origin <branch> on the first push (no upstream), plain push after.
push_branch() {
  if g rev-parse --abbrev-ref --symbolic-full-name '@{u}' >/dev/null 2>&1; then
    g push -q > "$tmpdir/push" 2>&1
  else
    g push -q -u origin "$branch" > "$tmpdir/push" 2>&1
  fi
  if [ $? -eq 0 ]; then echo "push: ok"; return 0; fi
  why=$(tr -d '\r' < "$tmpdir/push" | sed 's/^remote: *//' | awk '
    /rejected|fatal:|error:/ && !/failed to push some refs/ && !w { w = $0 }
    NF { last = $0 }
    END { print w ? w : last }' | cut -c1-200)
  echo "push: failed (${why:-unknown})"
}

# save and fold: the only commands that write.
write_facts() {
  [ -f "$facts" ] || die "repo-facts not found: $facts"
  # Only the branch and the main branch are needed: git and repo-facts default-branch, no fetch, no platform.
  branch=$(g symbolic-ref --short -q HEAD) || branch="(detached)"
  main=$(sh "$facts" "$repo" default-branch) || die "refusing to write (see the line above)"
  [ "$branch" != "(detached)" ] && [ -n "$branch" ] || die "HEAD is detached: check out a session branch first"
  [ "$branch" != "$main" ] || die "on $main: branch first (feature/<name>, chore/ or fix/)"
  today=${SESSION_FACTS_TODAY:-$(date +%F)}
  note=$(note_path "$branch")
  tmpdir=$(mktemp -d) || die "no temp folder"
  trap 'rm -rf "$tmpdir"' EXIT INT TERM
  apply_log_rule "$today" "$log_text"
  case "$cmd" in
    save)
      mkdir -p "$repo/workspace/sessions"
      cat "$note_file" > "$repo/$note" || die "could not write $note"
      g add -- "$note" "$log_path" || die "git add failed"
      commit_paths "docs: save session" "$note" "$log_path" ;;
    fold)
      set -- "$log_path"
      if g ls-files --error-unmatch -- "$note" >/dev/null 2>&1; then set -- "$note" "$log_path"; fi
      g rm -q -f --ignore-unmatch -- "$note" >/dev/null 2>&1; rm -f "$repo/$note"
      g add -- "$log_path" || die "git add failed"
      commit_paths "docs: end of session" "$@" ;;
  esac
  push_branch
}

case "$cmd" in
  read) read_facts ;;
  save|fold) write_facts ;;
esac
