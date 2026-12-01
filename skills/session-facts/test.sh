#!/bin/sh
# Fixture test for session-facts.sh: builds throwaway repos with a bare remote in a temp
# folder and checks the lines the read call and --end print. No platform CLI is needed:
# the fixture has no settings file, so repo-facts' PR lines read "?".
# Usage: sh skills/session-facts/test.sh    (prints one line per check, exit 1 if any fail)

set -u
here="$(cd "$(dirname "$0")" && pwd)"
script="$here/session-facts.sh"
facts="$here/../repo-facts/repo-facts.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT INT TERM
fails=0

ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; sed 's/^/     out: /' "$tmp/out"; sed 's/^/     err: /' "$tmp/err"; fi; }

git_() { git -c core.autocrlf=false -c user.name=test -c user.email=test@example.invalid -c init.defaultBranch=main "$@"; }
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

run() { sh "$script" "$@" > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"; }
rc() { [ "$(cat "$tmp/rc")" = "$1" ]; }
has() { grep -qxF -- "$1" "$tmp/out"; }
lacks() { ! grep -q -- "^$1:" "$tmp/out"; }
commit() { # commit <repo> <message> <file=text>...
  r=$1 m=$2; shift 2
  for kv in "$@"; do f=${kv%%=*}; mkdir -p "$(dirname "$r/$f")"; printf '%s\n' "${kv#*=}" > "$r/$f"; done
  git_ -C "$r" add -A; git_ -C "$r" commit -qm "$m"
}
log_file() { printf '# Log\n\nOne line per session, newest first.\n'; for l in "$@"; do printf '\n%s\n' "$l"; done; }

# A bare origin whose main has a LOG with one line, and a clone on a session branch.
git_ init -q --bare "$tmp/origin.git"
git_ clone -q "$tmp/origin.git" "$tmp/seed" 2>/dev/null
log_file "## 2026-11-30: first session" > "$tmp/LOG.main"
mkdir -p "$tmp/seed/docs"; cp "$tmp/LOG.main" "$tmp/seed/docs/LOG.md"
commit "$tmp/seed" "start" "a.txt=one"
git_ -C "$tmp/seed" push -q origin main 2>/dev/null
proj="$tmp/my-project"
git_ clone -q "$tmp/origin.git" "$proj" 2>/dev/null
git_ -C "$proj" checkout -q -b feature/x
note="workspace/sessions/feature-x.md"

# 1. No note: repo-facts' lines pass through, then log, log_on_main and note.
run "$proj"
check "read exits 0" 'rc 0'
sh "$facts" "$proj" summary --no-fetch > "$tmp/facts"
check "every repo-facts summary line passes through first, in order" '[ "$(head -n "$(wc -l < "$tmp/facts")" "$tmp/out")" = "$(cat "$tmp/facts")" ]'
check "top LOG line" 'has "log: ## 2026-11-30: first session"'
check "LOG line already on main" 'has "log_on_main: yes"'
check "no note" 'has "note: none" && lacks next && lacks check && lacks missed_save'
check "no map line without workspace/maps" 'lacks map'



# 2. A note with Next: and Check: lines, saved with a LOG line that is only on the branch.
mkdir -p "$proj/workspace/sessions"
cat > "$proj/$note" <<'NOTE'
# Session note: feature/x

## Status and next
Next: write the README.

## Checks run
Check: sh skills/session-facts/test.sh
NOTE
log_file "## 2026-12-01: this session" "## 2026-11-30: first session" > "$proj/docs/LOG.md"
git_ -C "$proj" add -A; git_ -C "$proj" commit -qm "docs: save session"
run "$proj"
check "LOG line only on the branch" 'has "log: ## 2026-12-01: this session" && has "log_on_main: no"'
check "note path" 'has "note: $note"'
check "Next: and Check: lines" 'has "next: write the README." && has "check: sh skills/session-facts/test.sh"'
check "saved note: no missed save" 'lacks missed_save'


# 3. Missed save: commits after the note's last commit count only when they touch
#    something beyond the note and docs/LOG.md.
log_file "## 2026-12-01: this session, amended" "## 2026-11-30: first session" > "$proj/docs/LOG.md"
git_ -C "$proj" add -A; git_ -C "$proj" commit -qm "docs: LOG only"
run "$proj"
check "a LOG-only commit after the save does not flag" 'lacks missed_save'
commit "$proj" "work" "b.txt=work"
run "$proj"
check "work after the save flags a missed save" 'has "missed_save: yes"'
printf -- '- b.txt added\n' >> "$proj/$note"
log_file "## 2026-12-01: this session, saved" "## 2026-11-30: first session" > "$proj/docs/LOG.md"
git_ -C "$proj" add -A; git_ -C "$proj" commit -qm "docs: save session"
run "$proj"
check "a save-only commit clears the flag" 'lacks missed_save'

commit "$tmp/seed" "other work on main" "c.txt=main"
git_ -C "$tmp/seed" push -q origin main 2>/dev/null
git_ -C "$proj" fetch -q origin; git_ -C "$proj" merge -q --no-edit origin/main
run "$proj"
check "a merge of main does not flag" 'lacks missed_save'

# 4. An active map: the frontier is its open, unblocked, unclaimed decision numbers.
decision() { # decision <map> <NN-slug> <status> <blocked by>
  mkdir -p "$proj/workspace/maps/$1/decisions"
  printf '# %s\n\nType: grilling\nStatus: %s\nBlocked by: %s\n' "$2" "$3" "$4" > "$proj/workspace/maps/$1/decisions/$2.md"
}
mkdir -p "$proj/workspace/maps/effort" "$proj/workspace/maps/old"
printf '# Map: Effort\r\n\r\nStatus: active\r\n' > "$proj/workspace/maps/effort/map.md"
printf '# Map: Old\n\nStatus: closed (2026-11-01)\n' > "$proj/workspace/maps/old/map.md"
decision effort 01-done resolved none
decision effort 02-next open 01
decision effort 03-waiting open "04, 01"
decision effort 04-taken claimed none
decision effort 05-free open -
decision old 01-left open none
run "$proj"
check "active map with its frontier; closed map skipped" 'has "map: workspace/maps/effort/map.md: 02, 05" && [ "$(grep -c "^map:" "$tmp/out")" = 1 ]'
decision effort 02-next claimed 01
decision effort 05-free resolved -
run "$proj"
check "empty frontier reads -" 'has "map: workspace/maps/effort/map.md: -"'
mkdir -p "$proj/workspace/maps/plain"; printf '# Map: Plain\n' > "$proj/workspace/maps/plain/map.md"
decision plain 01-first open none
run "$proj"
check "a map with no Status line is active" 'has "map: workspace/maps/plain/map.md: 01"'
rm -r "$proj/workspace/maps"


# 5. --end: one commit line per commit since the last LOG line, oldest first.
commit "$proj" "feat: first change" "d.txt=one"
commit "$proj" "fix: second change" "d.txt=two"
run "$proj"
check "no commit lines without --end" 'lacks commit'
run "$proj" --end
first=$(git_ -C "$proj" rev-parse --short HEAD~1) second=$(git_ -C "$proj" rev-parse --short HEAD)
check "--end lists the session's commits since the LOG line" 'rc 0 && [ "$(grep "^commit:" "$tmp/out")" = "$(printf "commit: %s feat: first change\ncommit: %s fix: second change" "$first" "$second")" ]'
check "--end keeps the read lines" 'has "note: $note" && grep -q "^branch: feature/x$" "$tmp/out"'


# 6. No LOG, usage and repo errors.
bare="$tmp/no-log"; git_ init -q "$bare"; commit "$bare" "x" "x.txt=x"
run "$bare"
check "no LOG file: log none, no log_on_main" 'rc 0 && has "log: none" && lacks log_on_main && has "note: none"'
mkdir -p "$tmp/plain"
run "$tmp/plain"
check "not a git repo: exit 1" 'rc 1 && grep -q "not a git repo" "$tmp/err" && [ ! -s "$tmp/out" ]'
run "$proj" --bogus
check "bad option: exit 2" 'rc 2'
run
check "no path: exit 2" 'rc 2'

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
