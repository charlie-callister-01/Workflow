#!/bin/sh
# Fixture test for place.sh: builds throwaway git repos and TSV tables in a temp folder (made-up
# names only) and checks the written files, stdout, stderr and the exit code.
# Usage: sh skills/idea/test.sh    (prints one line per check, exit 1 if any fail)

set -u
script="$(cd "$(dirname "$0")" && pwd)/place.sh"
. "$(cd "$(dirname "$0")/../../tools" && pwd)/test-lib.sh"
T=$(printf '\t')
D=2026-12-04
run() { capture sh "$script" --date "$D" "$@"; }
errhas() { grep -Fq -- "$1" "$tmp/err"; }
filehas() { grep -Fq -- "$2" "$1"; }
count() { [ "$(grep -cF -- "$2" "$1")" = "$3" ]; }
# row <idea> <repo> <place> <target> <origin> <reason> <changed> [from]: one TSV row (from defaults to inbox)
row() { printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$4" "$5" "$6" "$7" "${8:-inbox}"; }


# mk <setting lines...>: a git repo with a settings file; prints its path.
mk() {
  d=$(mktemp -d "$tmp/rXXXXXX"); git_ init -q "$d"
  mkdir -p "$d/docs/agents" "$d/notes"
  printf '%s\n' '# Workflow settings' '' "$@" > "$d/docs/agents/workflow-settings.md"
  echo "$d"
}
# ideas <repo>: an ideas file with two topics, a Log and a Dropped section.
ideas() {
  printf '%s\n' '# Ideas' '' '## Direction' '- [ ] Old plan (idea 2026-11-01 · demo)' '' '## Tools' '- [ ] A tool' '' \
    '## Log' 'Log intro.' '2026-11-02 · Old plan · inbox -> notes/ideas.md#Direction · first' '' \
    '## Dropped' 'Dropped intro.' '- Gone (idea 2026-10-01 · demo) · stale' > "$1/notes/ideas.md"
}
snapshot() { find "$1" -type f -not -path '*/.git/*' | sort | while read -r f; do echo "$f"; cat "$f"; done; }

# --- backlog: under an existing topic, ends in its origin, logged ------------------------
r=$(mk '- ideas_file: notes/ideas.md'); ideas "$r"
row 'Try a thing' "$r" backlog Tools '2026-12-03 · demo' 'fits tools' - > "$tmp/t1.tsv"
run "$tmp/t1.tsv"
check "backlog: exit 0 and summary" 'rc 0 && has "place ok · 1 row(s)"'
check "backlog: line under its topic with origin" 'awk "/^## Tools/{f=1;next} /^## /{f=0} f" "$r/notes/ideas.md" | grep -qxF -- "- [ ] Try a thing (idea 2026-12-03 · demo)"'
check "backlog: the other topic is untouched" 'awk "/^## Direction/{f=1;next} /^## /{f=0} f" "$r/notes/ideas.md" | count /dev/stdin "Try" 0'
check "backlog: log line, no changed flag" 'filehas "$r/notes/ideas.md" "2026-12-04 · Try a thing · inbox -> notes/ideas.md#Tools · fits tools" && ! filehas "$r/notes/ideas.md" "fits tools · changed"'
check "backlog: log line sits inside ## Log, before ## Dropped" 'awk "/^## Log/{f=1;next} /^## /{f=0} f" "$r/notes/ideas.md" | grep -qF "Try a thing"'
check "backlog: prints the ideas file for the check" 'has "ideas file: $r/notes/ideas.md"'

# a new topic is created before ## Log
row 'Brand new' "$r" backlog 'Fresh topic' '2026-12-03 · demo' 'new area' changed > "$tmp/t1b.tsv"
run "$tmp/t1b.tsv"
check "backlog: missing topic created before ## Log, changed flag logged" 'rc 0 && awk "/^## Fresh topic/{f=1;next} /^## /{f=0} f" "$r/notes/ideas.md" | grep -qF -- "- [ ] Brand new (idea" && grep -n "^## " "$r/notes/ideas.md" | tr "\n" " " | grep -q "Fresh topic.*## Log" && filehas "$r/notes/ideas.md" "new area · changed"'

# --- drop --------------------------------------------------------------------------------
r=$(mk '- ideas_file: notes/ideas.md'); ideas "$r"
row 'Not needed' "$r" drop - '2026-12-02 · demo' 'outdated: covered by P3-x' - > "$tmp/t2.tsv"
run "$tmp/t2.tsv"
check "drop: line under ## Dropped with origin and reason" 'rc 0 && awk "/^## Dropped/{f=1;next} /^## /{f=0} f" "$r/notes/ideas.md" | grep -qxF -- "- Not needed (idea 2026-12-02 · demo) · outdated: covered by P3-x"'
check "drop: log line points at #Dropped" 'filehas "$r/notes/ideas.md" "2026-12-04 · Not needed · inbox -> notes/ideas.md#Dropped · outdated: covered by P3-x"'

# --- ticket note: heading once per ticket per day ----------------------------------------
r=$(mk '- ideas_file: notes/ideas.md'); ideas "$r"
mkdir -p "$r/workspace/specs/s1/03-tickets"; tk=workspace/specs/s1/03-tickets/01-a.md
printf '%s\n' '# Ticket A' '' 'Status: open' '' '## Check' 'Does it work?' > "$r/$tk"
{ row 'First note' "$r" ticket-note "$tk" '2026-12-03 · demo' 'belongs to A' -
  row 'Second note' "$r" ticket-note "$tk" '2026-12-03 · demo' 'also A' -; } > "$tmp/t3.tsv"
run "$tmp/t3.tsv"
check "ticket note: both lines under one dated heading" 'rc 0 && count "$r/$tk" "## From the inbox (2026-12-04)" 1 && awk "/^## From the inbox/{f=1;next} /^## /{f=0} f" "$r/$tk" | grep -c "idea 2026-12-03" | grep -qx 2'
check "ticket note: ticket body kept" 'filehas "$r/$tk" "Does it work?"'
check "ticket note: log destination is the ticket" 'filehas "$r/notes/ideas.md" "inbox -> $tk#From the inbox (2026-12-04) · belongs to A"'

# --- fog ---------------------------------------------------------------------------------
r=$(mk '- ideas_file: notes/ideas.md'); ideas "$r"
mkdir -p "$r/workspace/maps/m1"; mp=workspace/maps/m1/map.md
printf '%s\n' '# Map' '' '## Decisions' '- one' '' '## Fog' '- old fog' '' '## Notes' 'n' > "$r/$mp"
row 'Foggy' "$r" fog "$mp" '2026-12-03 · demo' 'unclear yet' - > "$tmp/t4.tsv"
run "$tmp/t4.tsv"
check "fog: line at the end of the Fog section, next section intact" 'rc 0 && awk "/^## Fog/{f=1;next} /^## /{f=0} f" "$r/$mp" | grep -qxF -- "- Foggy (idea 2026-12-03 · demo)" && filehas "$r/$mp" "## Notes"'
check "fog: log destination is the map's Fog heading" 'filehas "$r/notes/ideas.md" "inbox -> $mp#Fog · unclear yet"'

# --- merge with two origins --------------------------------------------------------------
r=$(mk '- ideas_file: notes/ideas.md'); ideas "$r"
row 'Old plan again' "$r" merge 'Old plan' '2026-12-02 · demo; 2026-12-03 · other' 'duplicate' - > "$tmp/t5.tsv"
run "$tmp/t5.tsv"
check "merge: one line carries every origin" 'rc 0 && filehas "$r/notes/ideas.md" "- [ ] Old plan (idea 2026-11-01 · demo; idea 2026-12-02 · demo; idea 2026-12-03 · other)"'
check "merge: no second line for the idea" 'count "$r/notes/ideas.md" "Old plan again" 1'
check "merge: log line names the heading of the joined line" 'filehas "$r/notes/ideas.md" "2026-12-04 · Old plan again · inbox -> notes/ideas.md#Direction · duplicate"'
row 'Nothing like it' "$r" merge 'No such line' '2026-12-02 · demo' 'dup' - > "$tmp/t5b.tsv"
before=$(snapshot "$r")
run "$tmp/t5b.tsv"
check "merge: a target line that is not there stops with exit 2 and changes nothing" 'rc 2 && errhas "merge" && [ "$(snapshot "$r")" = "$before" ]'

# --- missing ideas file ------------------------------------------------------------------
r=$(mk '- ideas_file: docs/wishes.md')
row 'First ever' "$r" backlog Ideas '2026-12-03 · demo' 'start' - > "$tmp/t6.tsv"
run "$tmp/t6.tsv"
check "missing file: created at the ideas_file setting with the three sections" 'rc 0 && [ -f "$r/docs/wishes.md" ] && filehas "$r/docs/wishes.md" "## Ideas" && filehas "$r/docs/wishes.md" "## Log" && filehas "$r/docs/wishes.md" "## Dropped" && filehas "$r/docs/wishes.md" "- [ ] First ever (idea 2026-12-03 · demo)"'
check "missing file: nothing written at the default path" '[ ! -e "$r/notes/ideas.md" ]'

# --- missing ## Log and ## Dropped -------------------------------------------------------
r=$(mk '- ideas_file: notes/ideas.md')
printf '%s\n' '# Ideas' '' '## Direction' '- [ ] Only line (idea 2026-11-01 · demo)' > "$r/notes/ideas.md"
{ row 'Placed' "$r" backlog Direction '2026-12-03 · demo' 'ok' -
  row 'Dropped one' "$r" drop - '2026-12-03 · demo' 'no use' -; } > "$tmp/t7.tsv"
run "$tmp/t7.tsv"
check "missing sections: ## Log and ## Dropped added with their entries" 'rc 0 && filehas "$r/notes/ideas.md" "## Log" && filehas "$r/notes/ideas.md" "## Dropped" && awk "/^## Log/{f=1;next} /^## /{f=0} f" "$r/notes/ideas.md" | grep -qF "Placed" && awk "/^## Dropped/{f=1;next} /^## /{f=0} f" "$r/notes/ideas.md" | grep -qF "Dropped one"'
check "missing sections: the one section appears once" 'count "$r/notes/ideas.md" "## Log" 1 && count "$r/notes/ideas.md" "## Dropped" 1'

# --- two repos in one table --------------------------------------------------------------
r1=$(mk '- ideas_file: notes/ideas.md'); ideas "$r1"; r2=$(mk '- ideas_file: notes/ideas.md'); ideas "$r2"
{ row 'For one' "$r1" backlog Tools '2026-12-03 · demo' 'w' -
  row 'For two' "$r2" backlog Tools '2026-12-03 · demo' 'w' -; } > "$tmp/t8.tsv"
run "$tmp/t8.tsv"
check "two repos: each line lands in its own repo and both files are listed" 'rc 0 && filehas "$r1/notes/ideas.md" "For one" && ! filehas "$r1/notes/ideas.md" "For two" && filehas "$r2/notes/ideas.md" "For two" && has "ideas file: $r1/notes/ideas.md" && has "ideas file: $r2/notes/ideas.md"'

# --- refused and malformed rows: non-zero, nothing written -------------------------------
r=$(mk '- ideas_file: notes/ideas.md'); ideas "$r"; before=$(snapshot "$r")
{ row 'Fine row' "$r" backlog Tools '2026-12-03 · demo' 'ok' -
  row 'Needs a ticket' "$r" decision-ticket - '2026-12-03 · demo' 'new question' -; } > "$tmp/t9.tsv"
run "$tmp/t9.tsv"
check "decision ticket row: refused with exit 3, a clear message, nothing written (good rows too)" 'rc 3 && errhas "row 2" && errhas "decision ticket" && errhas "model writes" && [ "$(snapshot "$r")" = "$before" ]'

printf 'only\ttwo columns\n' > "$tmp/t10.tsv"
run "$tmp/t10.tsv"
check "malformed: wrong column count exits 1 and names the row" 'rc 1 && errhas "row 1" && errhas "8"'
row 'Bad place' "$r" sideways Tools '2026-12-03 · demo' 'x' - > "$tmp/t11.tsv"
run "$tmp/t11.tsv"
check "malformed: unknown place exits 1" 'rc 1 && errhas "unknown place"'
row 'Bad origin' "$r" backlog Tools 'yesterday' 'x' - > "$tmp/t12.tsv"
run "$tmp/t12.tsv"
check "malformed: origin without a date exits 1" 'rc 1 && errhas "origin"'
row 'No reason' "$r" backlog Tools '2026-12-03 · demo' - - > "$tmp/t13.tsv"
run "$tmp/t13.tsv"
check "malformed: no reason exits 1" 'rc 1 && errhas "reason"'
{ row 'Fine' "$r" backlog Tools '2026-12-03 · demo' 'ok' -; printf 'broken\n'; } > "$tmp/t14.tsv"
run "$tmp/t14.tsv"
check "malformed: a bad row after a good one writes nothing" 'rc 1 && [ "$(snapshot "$r")" = "$before" ]'
row 'Ghost ticket' "$r" ticket-note workspace/none.md '2026-12-03 · demo' 'x' - > "$tmp/t15.tsv"
run "$tmp/t15.tsv"
check "missing ticket file: exit 2, nothing written" 'rc 2 && errhas "no such ticket" && [ "$(snapshot "$r")" = "$before" ]'
run "$tmp/none.tsv"
check "missing table file: exit 2" 'rc 2'
: > "$tmp/empty.tsv"
run "$tmp/empty.tsv"
check "empty table: exit 1" 'rc 1 && errhas "no rows"'

# --- it never commits, clears or checks --------------------------------------------------
r=$(mk '- ideas_file: notes/ideas.md'); ideas "$r"; git_ -C "$r" add -A; git_ -C "$r" commit -qm base
row 'Uncommitted' "$r" backlog Tools '2026-12-03 · demo' 'w' - > "$tmp/t16.tsv"
run "$tmp/t16.tsv"
check "no commit: the change is left in the working tree" 'rc 0 && [ "$(git_ -C "$r" rev-list --count HEAD)" = 1 ] && [ -n "$(git_ -C "$r" status --porcelain)" ]'

# --- rows about lines already in the ideas file (from=file) ------------------------------
r=$(mk '- ideas_file: notes/ideas.md'); ideas "$r"
row 'Old plan' "$r" drop - '2026-11-01 · demo' 'outdated: covered by P3-x' - file > "$tmp/f1.tsv"
run "$tmp/f1.tsv"
check "file drop: the open line moves under ## Dropped with its origin and the reason" 'rc 0 && awk "/^## Dropped/{f=1;next} /^## /{f=0} f" "$r/notes/ideas.md" | grep -qxF -- "- Old plan (idea 2026-11-01 · demo) · outdated: covered by P3-x"'
check "file drop: the original open line is gone" '! filehas "$r/notes/ideas.md" "- [ ] Old plan"'
check "file drop: log line reads file -> file#Dropped" 'filehas "$r/notes/ideas.md" "2026-12-04 · Old plan · notes/ideas.md -> notes/ideas.md#Dropped · outdated: covered by P3-x" && ! filehas "$r/notes/ideas.md" "2026-12-04 · Old plan · inbox"'
row 'No such line' "$r" drop - '2026-11-01 · demo' 'x' - file > "$tmp/f2.tsv"
before=$(snapshot "$r"); run "$tmp/f2.tsv"
check "file drop: a missing line exits 2 and writes nothing" 'rc 2 && [ "$(snapshot "$r")" = "$before" ]'
r2=$(mk '- ideas_file: notes/ideas.md'); ideas "$r2"; printf '%s\n' '- [ ] Old plan (idea 2026-11-05 · demo)' >> "$r2/notes/ideas.md"
sed -i 's/^## Log$/- [ ] Old plan (idea 2026-11-09 · demo)\n\n## Log/' "$r2/notes/ideas.md"
row 'Old plan' "$r2" drop - '2026-11-01 · demo' 'x' - file > "$tmp/f3.tsv"
before=$(snapshot "$r2"); run "$tmp/f3.tsv"
check "file drop: an ambiguous line exits 2 and writes nothing" 'rc 2 && [ "$(snapshot "$r2")" = "$before" ]'

r=$(mk '- ideas_file: notes/ideas.md'); ideas "$r"
row 'A tool' "$r" merge 'Old plan' '2026-12-03 · other' 'duplicate of the plan' - file > "$tmp/f4.tsv"
run "$tmp/f4.tsv"
check "file merge: the source line is removed and its origins join the target" 'rc 0 && ! filehas "$r/notes/ideas.md" "- [ ] A tool" && filehas "$r/notes/ideas.md" "- [ ] Old plan (idea 2026-11-01 · demo; idea 2026-12-03 · other)"'
check "file merge: log line reads file -> file#heading" 'filehas "$r/notes/ideas.md" "2026-12-04 · A tool · notes/ideas.md -> notes/ideas.md#Direction · duplicate of the plan"'
r=$(mk '- ideas_file: notes/ideas.md'); ideas "$r"; sed -i 's/^- \[ \] A tool$/- [ ] A tool (idea 2026-10-10 · demo)/' "$r/notes/ideas.md"
row 'A tool' "$r" merge 'Old plan' '2026-12-03 · other' 'dup' - file > "$tmp/f5.tsv"
run "$tmp/f5.tsv"
check "file merge: the source line's own origins are the ones added" 'rc 0 && filehas "$r/notes/ideas.md" "- [ ] Old plan (idea 2026-11-01 · demo; idea 2026-10-10 · demo)"'
row 'Nope' "$r" merge 'Old plan' '2026-12-03 · other' 'dup' - file > "$tmp/f6.tsv"
before=$(snapshot "$r"); run "$tmp/f6.tsv"
check "file merge: a missing source line exits 2 and writes nothing" 'rc 2 && [ "$(snapshot "$r")" = "$before" ]'

# --- a flag row is shown, never applied --------------------------------------------------
r=$(mk '- ideas_file: notes/ideas.md'); ideas "$r"; before=$(snapshot "$r")
{ row 'Fine row' "$r" backlog Tools '2026-12-03 · demo' 'ok' -; row 'Question' "$r" flag - '2026-12-03 · demo' 'ticket 05 answers it' -; } > "$tmp/g1.tsv"
run "$tmp/g1.tsv"
check "flag row: refused with exit 3, nothing written" 'rc 3 && errhas "row 2" && errhas "flag" && [ "$(snapshot "$r")" = "$before" ]'
row 'Old name' "$r" "decision ticket" - '2026-12-03 · demo' 'q' - > "$tmp/g2.tsv"
run "$tmp/g2.tsv"
check "aliases: \"decision ticket\" is no longer a place" 'rc 1 && errhas "unknown place"'
row 'Old name' "$r" new-ticket - '2026-12-03 · demo' 'q' - > "$tmp/g3.tsv"
run "$tmp/g3.tsv"
check "aliases: new-ticket is no longer a place" 'rc 1 && errhas "unknown place"'
row 'x' "$r" backlog Tools '2026-12-03 · demo' 'q' - sideways > "$tmp/g4.tsv"
run "$tmp/g4.tsv"
check "from: a value other than inbox or file exits 1" 'rc 1 && errhas "from"'
row 'x' "$r" backlog Tools '2026-12-03 · demo' 'q' - file > "$tmp/g5.tsv"
run "$tmp/g5.tsv"
check "from: file with a place other than drop or merge exits 1" 'rc 1 && errhas "from"'

# --- ## Log and ## Dropped are added on first touch, with no drop row --------------------
r=$(mk '- ideas_file: notes/ideas.md')
printf '%s\n' '# Ideas' '' '## Direction' '- [ ] Only line (idea 2026-11-01 · demo)' > "$r/notes/ideas.md"
row 'Just placed' "$r" backlog Direction '2026-12-03 · demo' 'ok' - > "$tmp/s1.tsv"
run "$tmp/s1.tsv"
check "first touch: ## Dropped is added although no row drops" 'rc 0 && count "$r/notes/ideas.md" "## Dropped" 1 && count "$r/notes/ideas.md" "## Log" 1 && grep -n "^## " "$r/notes/ideas.md" | tr "\n" " " | grep -q "## Log.*## Dropped"'

# --- merge into an undated line; never into ## Dropped or ## Log ------------------------
r=$(mk '- ideas_file: notes/ideas.md'); ideas "$r"
row 'A tool, again' "$r" merge 'A tool' '2026-12-03 · demo' 'dup' - > "$tmp/m1.tsv"
run "$tmp/m1.tsv"
check "merge: an undated target gets a new origin bracket" 'rc 0 && filehas "$r/notes/ideas.md" "- [ ] A tool (idea 2026-12-03 · demo)"'
row 'Gone again' "$r" merge 'Gone' '2026-12-03 · demo' 'dup' - > "$tmp/m2.tsv"
before=$(snapshot "$r"); run "$tmp/m2.tsv"
check "merge: a line under ## Dropped is not a target" 'rc 2 && [ "$(snapshot "$r")" = "$before" ]'
row 'Log again' "$r" merge 'first' '2026-12-03 · demo' 'dup' - > "$tmp/m3.tsv"
run "$tmp/m3.tsv"
check "merge: a line under ## Log is not a target" 'rc 2 && [ "$(snapshot "$r")" = "$before" ]'

# --- a matched line before any heading logs the path alone -------------------------------
r=$(mk '- ideas_file: notes/ideas.md')
printf '%s\n' '- [ ] Early line (idea 2026-11-01 · demo)' '' '## Tools' '- [ ] A tool' > "$r/notes/ideas.md"
row 'Early again' "$r" merge 'Early line' '2026-12-03 · demo' 'dup' - > "$tmp/h1.tsv"
run "$tmp/h1.tsv"
check "no heading: the log destination is the path, without a trailing #" 'rc 0 && filehas "$r/notes/ideas.md" "Early again · inbox -> notes/ideas.md · dup" && ! filehas "$r/notes/ideas.md" "notes/ideas.md#"'

# --- CRLF files keep CRLF ----------------------------------------------------------------
r=$(mk '- ideas_file: notes/ideas.md'); ideas "$r"; sed -i 's/$/\r/' "$r/notes/ideas.md"
{ row 'Crlf one' "$r" backlog Tools '2026-12-03 · demo' 'w' -
  row 'Crlf two' "$r" backlog 'Brand topic' '2026-12-03 · demo' 'w' -
  row 'A tool again' "$r" merge 'A tool' '2026-12-03 · demo' 'dup' -
  row 'Old plan' "$r" drop - '2026-11-01 · demo' 'old' - file; } > "$tmp/c1.tsv"
run "$tmp/c1.tsv"
check "crlf: every line of a CRLF file still ends in CR after backlog, new topic, merge and drop" 'rc 0 && [ "$(wc -l < "$r/notes/ideas.md")" -eq "$(tr -cd "\r" < "$r/notes/ideas.md" | wc -c)" ] && filehas "$r/notes/ideas.md" "Crlf two"'

# --- one heading rule: a sub-heading ends the section ------------------------------------
r=$(mk '- ideas_file: notes/ideas.md')
printf '%s\n' '# Ideas' '' '## Tools' '- [ ] A tool' '' '### Later' '- [ ] Far off' '' '## Log' '' '## Dropped' > "$r/notes/ideas.md"
row 'Sectioned' "$r" backlog Tools '2026-12-03 · demo' 'w' - > "$tmp/k1.tsv"
run "$tmp/k1.tsv"
check "heading rule: a new line goes before a ### sub-heading, as ins and join agree" 'rc 0 && [ "$(grep -n "Sectioned (idea" "$r/notes/ideas.md" | cut -d: -f1)" -lt "$(grep -n "^### Later" "$r/notes/ideas.md" | cut -d: -f1)" ]'
row 'Far again' "$r" merge 'Far off' '2026-12-03 · demo' 'dup' - > "$tmp/k2.tsv"
run "$tmp/k2.tsv"
check "heading rule: a merge logs the nearest heading (the ### one)" 'rc 0 && filehas "$r/notes/ideas.md" "inbox -> notes/ideas.md#Later · dup"'

# --- user text with backslashes goes through verbatim ------------------------------------
r=$(mk '- ideas_file: notes/ideas.md'); ideas "$r"
row 'Use \n and \t here' "$r" backlog 'Tools' '2026-12-03 · demo' 'why \c' - > "$tmp/p1.tsv"
run "$tmp/p1.tsv"
check "printf: backslashes in the idea and reason are written and echoed unchanged" 'rc 0 && filehas "$r/notes/ideas.md" "Use \\n and \\t here (idea" && filehas "$r/notes/ideas.md" "· why \\c"'
row 'x' "$r" merge 'no \n such' '2026-12-03 · demo' 'dup' - > "$tmp/p2.tsv"
run "$tmp/p2.tsv"
check "printf: an error message shows the needle unchanged" 'rc 2 && errhas "no \\n such"'

# --- rollback: an earlier row wrote, a later row fails (test-only hook) -------------------
# PLACE_TEST_HOOK=fail:N makes the Nth file write fail; term:N sends the script SIGTERM at it.
# Test-only: nothing else sets it.
r1=$(mk '- ideas_file: notes/ideas.md'); ideas "$r1"; r2=$(mk '- ideas_file: notes/ideas.md'); ideas "$r2"
{ row 'For one' "$r1" backlog Tools '2026-12-03 · demo' 'w' -
  row 'For two' "$r2" backlog Tools '2026-12-03 · demo' 'w' -; } > "$tmp/b1.tsv"
before1=$(snapshot "$r1"); before2=$(snapshot "$r2")
PLACE_TEST_HOOK=fail:3; export PLACE_TEST_HOOK
run "$tmp/b1.tsv"
unset PLACE_TEST_HOOK
check "rollback: the write fails in row 2 after row 1 wrote; exit 2" 'rc 2'
check "rollback: row 1's file is restored byte for byte, row 2's is untouched" '[ "$(snapshot "$r1")" = "$before1" ] && [ "$(snapshot "$r2")" = "$before2" ]'
PLACE_TEST_HOOK=term:3; export PLACE_TEST_HOOK
run "$tmp/b1.tsv"
unset PLACE_TEST_HOOK
check "interrupt: SIGTERM mid-batch exits 130 and restores the files" 'rc 130 && [ "$(snapshot "$r1")" = "$before1" ] && [ "$(snapshot "$r2")" = "$before2" ]'

finish
