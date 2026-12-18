#!/bin/sh
# Fixture test for session-facts.sh: builds throwaway repos with a bare remote in a temp
# folder and checks the lines the read call and --end print, and what save and fold write, commit and push. No platform CLI is needed:
# the fixture has no settings file, so repo-facts' PR lines read "?".
# Usage: sh skills/session-facts/test.sh    (prints one line per check, exit 1 if any fail)

set -u
here="$(cd "$(dirname "$0")" && pwd)"
script="$here/session-facts.sh"
facts="$here/../repo-facts/repo-facts.sh"
. "$(cd "$(dirname "$0")/../../tools" && pwd)/test-lib.sh"

export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

run() { capture sh "$script" "$@"; }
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
check "no newer branches: no other_note" 'lacks other_note'

# 1b. No note here, but newer branches on origin hold their own notes (saved from another
#     worktree): one other_note line per such branch, with its Next: line or "-".
other_branch() { # other_branch <branch> <day> <file=text>
  b=$1 d=$2; shift 2
  git_ -C "$tmp/seed" checkout -q -b "$b" main
  for kv in "$@"; do f=${kv%%=*}; mkdir -p "$(dirname "$tmp/seed/$f")"; printf '%s\n' "${kv#*=}" > "$tmp/seed/$f"; done
  git_ -C "$tmp/seed" add -A
  GIT_COMMITTER_DATE="2030-01-0${d}T00:00:00" git_ -C "$tmp/seed" commit -qm "docs: save session"
  git_ -C "$tmp/seed" push -q origin "$b" 2>/dev/null
  git_ -C "$tmp/seed" checkout -q main
}
other_branch feature/y 3 "workspace/sessions/feature-y.md=# Session note: feature/y
Next: finish ticket 05."
other_branch chore/z 2 "workspace/sessions/chore-z.md=# Session note: chore/z"
other_branch feature/w 1 "w.txt=no note here"
run "$proj"
check "read with newer branches exits 0" 'rc 0'
check "other_note with the branch's Next: line" 'has "other_note: feature/y: finish ticket 05."'
check "other_note without a Next: line reads -" 'has "other_note: chore/z: -"'
check "a newer branch with no note gives no line" '! grep -q "^other_note: feature/w" "$tmp/out"'
check "other_note lines newest first, right after note: none" '[ "$(grep -A2 -x "note: none" "$tmp/out" | tail -n 2 | cut -d: -f2 | tr -d " " | tr "\n" ,)" = "feature/y,chore/z," ]'

# 1c. hooks: off passes through from repo-facts.
hk="$tmp/hooks-project"
git_ clone -q "$tmp/origin.git" "$hk" 2>/dev/null
git_ -C "$hk" checkout -q -b feature/h
run "$hk" --no-fetch
check "no .githooks/: no hooks line" 'rc 0 && lacks hooks'
mkdir -p "$hk/.githooks"
run "$hk" --no-fetch
check ".githooks/ and hooksPath unset: hooks: off passes through" 'rc 0 && has "hooks: off"'
git_ -C "$hk" config core.hooksPath .githooks
run "$hk" --no-fetch
check ".githooks/ and hooksPath set: no hooks line" 'rc 0 && lacks hooks'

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
check "own note: no other_note lines" 'lacks other_note'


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

# 7. save and fold (the only commands that write). "Today" is fixed with SESSION_FACTS_TODAY.
export SESSION_FACTS_TODAY=2026-12-02
mkfix() { # mkfix <name> [.gitattributes text]: a bare origin, its seed, and a clone on feature/x
  n=$1
  git_ init -q --bare "$tmp/$n.git"
  git_ clone -q "$tmp/$n.git" "$tmp/$n-seed" 2>/dev/null
  mkdir -p "$tmp/$n-seed/docs"; cp "$tmp/LOG.main" "$tmp/$n-seed/docs/LOG.md"
  [ -z "${2-}" ] || printf '%s\n' "$2" > "$tmp/$n-seed/.gitattributes"
  commit "$tmp/$n-seed" "start" "a.txt=one"
  git_ -C "$tmp/$n-seed" push -q origin main 2>/dev/null
  git_ clone -q "$tmp/$n.git" "$tmp/$n" 2>/dev/null
  git_ -C "$tmp/$n" checkout -q -b feature/x
}
entries() { grep '^## ' "$1/docs/LOG.md"; }
printf '# Session note: feature/x\n\nNext: go on.\n' > "$tmp/note.md"

# 7a. Add a line (the top line is on main), first push sets the upstream.
mkfix w1; w=$tmp/w1
git_ -C "$w" rev-parse '@{u}' >/dev/null 2>&1 && up_before=yes || up_before=no
run "$w" save --note "$tmp/note.md" --log "first words"
check "save exits 0, prints the commit and push lines" 'rc 0 && grep -q "^commit: [0-9a-f]* docs: save session$" "$tmp/out" && has "push: ok"'
check "save: a new top LOG line, one blank line between entries" '[ "$(sed -n "/^## /,\$p" "$w/docs/LOG.md")" = "$(printf "## 2026-12-02: first words\n\n## 2026-11-30: first session")" ]'
check "save: the note is copied to workspace/sessions/<branch with - for />.md" 'cmp -s "$tmp/note.md" "$w/$note"'
check "save: first push sets the upstream and the remote branch" '[ "$up_before" = no ] && [ "$(git_ -C "$w" rev-parse "@{u}")" = "$(git_ -C "$w" rev-parse HEAD)" ] && [ "$(git_ --git-dir="$tmp/w1.git" rev-parse feature/x)" = "$(git_ -C "$w" rev-parse HEAD)" ]'
check "save: the commit holds only the note and the LOG" '[ "$(git_ -C "$w" show --format= --name-only HEAD | sort | tr "\n" " ")" = "docs/LOG.md $note " ]'

# 7b. Amend: today's line, not on main, is replaced by a new commit (never --amend); plain push.
first_commit=$(git_ -C "$w" rev-parse HEAD)
printf '\nmore\n' >> "$tmp/note.md"
run "$w" save --note "$tmp/note.md" --log "second words"
check "save again amends today's line, no new entry" 'rc 0 && [ "$(entries "$w")" = "$(printf "## 2026-12-02: second words\n## 2026-11-30: first session")" ]'
check "the amend is a new commit on top of the first, pushed plainly" '[ "$(git_ -C "$w" rev-parse HEAD~1)" = "$first_commit" ] && has "push: ok" && [ "$(git_ --git-dir="$tmp/w1.git" rev-parse feature/x)" = "$(git_ -C "$w" rev-parse HEAD)" ]'

# 7c. Nothing changed: no empty commit.
head_before=$(git_ -C "$w" rev-parse HEAD)
run "$w" save --note "$tmp/note.md" --log "second words"
check "save with nothing changed: commit: none, no new commit, exit 0" 'rc 0 && has "commit: none" && [ "$(git_ -C "$w" rev-parse HEAD)" = "$head_before" ] && has "push: ok"'

# 7c2. The log_file setting moves the LOG: read and save use that path, not docs/LOG.md.
mkfix w11; w=$tmp/w11
mkdir -p "$w/docs/agents"; printf -- '- log_file: notes/LOG.md\n' > "$w/docs/agents/workflow-settings.md"
mkdir -p "$w/notes"; log_file "## 2026-11-29: elsewhere" > "$w/notes/LOG.md"
run "$w"
check "log_file setting: read takes the top line from the set path" 'rc 0 && has "log: ## 2026-11-29: elsewhere"'
run "$w" save --note "$tmp/note.md" --log "custom"
check "log_file setting: save writes the set path and leaves docs/LOG.md alone" 'rc 0 && [ "$(grep "^## " "$w/notes/LOG.md" | head -1)" = "## 2026-12-02: custom" ] && [ "$(entries "$w")" = "## 2026-11-30: first session" ] && git_ -C "$w" show --format= --name-only HEAD | grep -qx "notes/LOG.md"'

# 7d. A line already on main is never rewritten: a new line goes in above it.
cp "$tmp/LOG.main" "$tmp/LOG.keep"
printf '# Log\n\nOne line per session, newest first.\n\n## 2026-12-02: other session\n' > "$tmp/LOG.main"
mkfix w2; w=$tmp/w2; cp "$tmp/LOG.keep" "$tmp/LOG.main"
run "$w" save --note "$tmp/note.md" --log "mine"
check "a line dated today but already on main: a new line, main's untouched" 'rc 0 && [ "$(entries "$w")" = "$(printf "## 2026-12-02: mine\n## 2026-12-02: other session")" ]'

# 7e. Yesterday's line on the branch is kept; a new line goes in above it.
mkfix w3; w=$tmp/w3
log_file "## 2026-12-01: yesterday" "## 2026-11-30: first session" > "$w/docs/LOG.md"; git_ -C "$w" commit -qam "docs: save session"
run "$w" save --note "$tmp/note.md" --log "today words"
check "yesterday's line on the branch: a new line, yesterday's kept" 'rc 0 && [ "$(entries "$w")" = "$(printf "## 2026-12-02: today words\n## 2026-12-01: yesterday\n## 2026-11-30: first session")" ]'
log_file "## 2026-12-02 (3): counted" "## 2026-11-30: first session" > "$w/docs/LOG.md"
run "$w" save --note "$tmp/note.md" --log "recounted"
check "a line dated 'today (n):' is amended too" 'rc 0 && [ "$(entries "$w")" = "$(printf "## 2026-12-02: recounted\n## 2026-11-30: first session")" ]'

# 7e2. Another repo's line (added by end-session's log-lines) is never the branch's own entry: kept, and the own entry is replaced around it.
foreign="## 2026-12-02: shipped (from a tool session, tool PR #5)"
mkfix w5; w=$tmp/w5
log_file "$foreign" "## 2026-11-30: first session" > "$w/docs/LOG.md"; git_ -C "$w" commit -qam "docs(log): session line from another repo"
run "$w" save --note "$tmp/note.md" --log "own v1"
run "$w" save --note "$tmp/note.md" --log "own v2"
check "foreign same-day line kept; own entry added, then replaced alone" 'rc 0 && [ "$(entries "$w")" = "$(printf "## 2026-12-02: own v2\n%s\n## 2026-11-30: first session" "$foreign")" ]'

# 7f. After a rebase onto a main that gained another session's line (merge=union keeps both).
mkfix w4 'docs/LOG.md merge=union'; w=$tmp/w4
run "$w" save --note "$tmp/note.md" --log "ours v1"
git_ -C "$tmp/w4-seed" pull -q origin main 2>/dev/null
log_file "## 2026-12-02: theirs" "## 2026-11-30: first session" > "$tmp/w4-seed/docs/LOG.md"
git_ -C "$tmp/w4-seed" commit -qam "docs: end of session"; git_ -C "$tmp/w4-seed" push -q origin main 2>/dev/null
git_ -C "$w" fetch -q origin; git_ -C "$w" rebase -q origin/main >/dev/null 2>&1
run "$w" save --note "$tmp/note.md" --log "ours v2"
check "after a rebase: ours amended once, theirs untouched, nothing lost" 'rc 0 && [ "$(entries "$w" | sort)" = "$(printf "## 2026-11-30: first session\n## 2026-12-02: ours v2\n## 2026-12-02: theirs")" ]'
check "after a rebase: no line of main is changed" '[ "$(git_ -C "$w" diff origin/main -- docs/LOG.md | grep -c "^-[^-]")" = 0 ]'

# 7g. Refusals: main, detached HEAD, for save and fold; nothing written.
mkfix w5; w=$tmp/w5; git_ -C "$w" checkout -q main
run "$w" save --note "$tmp/note.md" --log "x"
check "save on main: exit 1, says to branch first, writes nothing" 'rc 1 && grep -q "branch first" "$tmp/err" && [ -z "$(git_ -C "$w" status --porcelain)" ] && [ "$(git_ -C "$w" rev-list --count HEAD)" = 1 ]'
run "$w" fold --log "x"
check "fold on main: exit 1" 'rc 1 && grep -q "branch first" "$tmp/err"'
git_ -C "$w" checkout -q --detach
run "$w" save --note "$tmp/note.md" --log "x"
check "save on a detached HEAD: exit 1" 'rc 1 && grep -q "detached" "$tmp/err" && [ -z "$(git_ -C "$w" status --porcelain)" ]'

# 7h. A failed push exits 0 with push: failed (why); the commit is kept.
mkfix w6; w=$tmp/w6
printf '#!/bin/sh\necho "no pushes here" >&2\nexit 1\n' > "$tmp/w6.git/hooks/pre-receive"; chmod +x "$tmp/w6.git/hooks/pre-receive"
run "$w" save --note "$tmp/note.md" --log "unpushed"
check "failed push: exit 0, push: failed (why), commit kept" 'rc 0 && grep -q "^push: failed (.*)$" "$tmp/out" && grep -q "^commit: " "$tmp/out" && [ "$(git_ -C "$w" log -1 --format=%s)" = "docs: save session" ]'
check "failed push: the reason is one line" '[ "$(grep -c "^push:" "$tmp/out")" = 1 ]'

# 7i. Unrelated work stays uncommitted: save commits only the note and the LOG.
mkfix w7; w=$tmp/w7
printf 'edited\n' > "$w/a.txt"; printf 'new\n' > "$w/untracked.txt"; printf 'staged\n' > "$w/staged.txt"; git_ -C "$w" add staged.txt
run "$w" save --note "$tmp/note.md" --log "focused"
check "save leaves modified, untracked and staged files uncommitted" 'rc 0 && [ "$(git_ -C "$w" show --format= --name-only HEAD | sort | tr "\n" " ")" = "docs/LOG.md $note " ] && git_ -C "$w" status --porcelain | grep -q "^ M a.txt" && git_ -C "$w" status --porcelain | grep -q "^?? untracked.txt" && git_ -C "$w" status --porcelain | grep -q "^A  staged.txt"'

# 7j. No LOG file: save creates one with a minimal header.
mkfix w8; w=$tmp/w8; git_ -C "$w" rm -q docs/LOG.md; git_ -C "$w" commit -qm "no log"
run "$w" save --note "$tmp/note.md" --log "first ever"
check "no LOG file: created with a header and the line" 'rc 0 && [ "$(head -1 "$w/docs/LOG.md")" = "# Log" ] && [ "$(entries "$w")" = "## 2026-12-02: first ever" ]'

# 7k. fold: deletes the note, final LOG line, docs: end of session, pushed.
mkfix w9; w=$tmp/w9
run "$w" save --note "$tmp/note.md" --log "saved"
run "$w" fold --log "final words"
check "fold: the note is deleted and committed as docs: end of session" 'rc 0 && [ ! -e "$w/$note" ] && [ "$(git_ -C "$w" log -1 --format=%s)" = "docs: end of session" ] && ! git_ -C "$w" ls-files --error-unmatch "$note" >/dev/null 2>&1 && has "push: ok"'
check "fold: the LOG rule applies (today's line amended)" '[ "$(entries "$w")" = "$(printf "## 2026-12-02: final words\n## 2026-11-30: first session")" ]'
check "fold: the remote branch has the end commit and no note" '[ "$(git_ --git-dir="$tmp/w9.git" rev-parse feature/x)" = "$(git_ -C "$w" rev-parse HEAD)" ] && ! git_ --git-dir="$tmp/w9.git" cat-file -e "feature/x:$note" 2>/dev/null'
mkfix w10; w=$tmp/w10
run "$w" fold --log "never saved"
check "fold with no note: fine, LOG line committed" 'rc 0 && [ "$(git_ -C "$w" log -1 --format=%s)" = "docs: end of session" ] && [ "$(entries "$w" | head -1)" = "## 2026-12-02: never saved" ]'

# 7k2. No fetch for save and fold, and --no-fetch for the read call. A commit is pushed to
#      origin's main from the seed; origin/main in the clone moves only when something fetches.
mkfix w12; w=$tmp/w12
commit "$tmp/w12-seed" "more" "b.txt=two"; git_ -C "$tmp/w12-seed" push -q origin main 2>/dev/null
before=$(git_ -C "$w" rev-parse origin/main)
run "$w" save --note "$tmp/note.md" --log "no fetch"
check "save does not fetch" 'rc 0 && [ "$(git_ -C "$w" rev-parse origin/main)" = "$before" ]'
run "$w" fold --log "no fetch either"
check "fold does not fetch" 'rc 0 && [ "$(git_ -C "$w" rev-parse origin/main)" = "$before" ]'
run "$w" --no-fetch
check "read --no-fetch does not fetch" 'rc 0 && [ "$(git_ -C "$w" rev-parse origin/main)" = "$before" ]'
run "$w"
check "read without --no-fetch fetches" 'rc 0 && [ "$(git_ -C "$w" rev-parse origin/main)" != "$before" ]'
run "$w" save --note "$tmp/note.md" --log "x" --no-fetch
check "save with --no-fetch: exit 2" 'rc 2'

# 7l. Usage errors.
run "$w" save --log "x"
check "save without --note: exit 2" 'rc 2'
run "$w" save --note "$tmp/missing.md" --log "x"
check "save with a missing note file: exit 2" 'rc 2'
run "$w" save --note "$tmp/note.md"
check "save without --log: exit 2" 'rc 2'
run "$w" fold
check "fold without --log: exit 2" 'rc 2'
run "$w" fold --log "x" --note "$tmp/note.md"
check "fold with --note: exit 2" 'rc 2'
run "$w" bogus --log "x"
check "unknown command: exit 2" 'rc 2'
run "$w" --note "$tmp/note.md"
check "read with --note: exit 2" 'rc 2'
# 8. The guarded branch, the fixture set up four ways (the same four as skills/settings/test.sh,
# tools/githooks-test.sh and skills/repo-facts/test.sh): save names it in its refusal on that branch,
# and refuses to write at all when none is found.
gbq() { git_ -C "$1" init -q -b "$2"; mkdir -p "$1/docs"; cp "$tmp/LOG.main" "$1/docs/LOG.md"; echo x > "$1/f"; git_ -C "$1" add -A; git_ -C "$1" commit -qm c; }
mkdir -p "$tmp/g1" "$tmp/g2" "$tmp/g3" "$tmp/g4"
gbq "$tmp/g1" trunk; git_ -C "$tmp/g1" branch -q main; git_ -C "$tmp/g1" branch -q develop
mkdir -p "$tmp/g1/docs/agents"; echo "- main_branch: develop" > "$tmp/g1/docs/agents/workflow-settings.md"
git_ -C "$tmp/g1" update-ref refs/remotes/origin/trunk trunk; git_ -C "$tmp/g1" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/trunk
run "$tmp/g1" save --note "$tmp/note.md" --log "x"
check "guarded branch, origin/HEAD set: save on trunk refused as the main branch" 'rc 1 && grep -q "on trunk: branch first" "$tmp/err"'
gbq "$tmp/g2" trunk; git_ -C "$tmp/g2" branch -q main
mkdir -p "$tmp/g2/docs/agents"; echo "- main_branch: trunk" > "$tmp/g2/docs/agents/workflow-settings.md"
run "$tmp/g2" save --note "$tmp/note.md" --log "x"
check "guarded branch, setting only: save on trunk refused as the main branch" 'rc 1 && grep -q "on trunk: branch first" "$tmp/err"'
gbq "$tmp/g3" main
run "$tmp/g3" save --note "$tmp/note.md" --log "x"
check "guarded branch, main only: save on main refused as the main branch" 'rc 1 && grep -q "on main: branch first" "$tmp/err"'
gbq "$tmp/g4" trunk; git_ -C "$tmp/g4" checkout -q -b feature/x
run "$tmp/g4" save --note "$tmp/note.md" --log "x"
check "guarded branch, nothing found: save refuses to write" 'rc 1 && grep -q "no main branch found" "$tmp/err" && [ ! -e "$tmp/g4/workspace/sessions/feature-x.md" ]'
run "$tmp/g4"
check "guarded branch, nothing found: the read call prints main_branch: -" 'rc 0 && has "main_branch: -"'

unset SESSION_FACTS_TODAY

finish
