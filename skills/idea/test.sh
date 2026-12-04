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
# row <idea> <repo> <place> <target> <origin> <reason> <changed>: one TSV row
row() { printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$@"; }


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
check "malformed: wrong column count exits 1 and names the row" 'rc 1 && errhas "row 1" && errhas "7"'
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

finish
