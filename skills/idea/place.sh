#!/bin/sh
# place: apply the owner-approved idea-batch table. It decides nothing: every row says where
# its line goes. It writes the lines and the `## Log` entries; it does not commit, clear the
# inbox or run `idea --check` (the skill's steps 5 and 6 do, in that order). See README.md.
# Usage: place.sh [--date YYYY-MM-DD] <table.tsv>
# Exit: 0 applied, 1 malformed row(s), 2 usage error or a target that cannot be written
# (everything rolled back), 3 a row asks for a new decision ticket or is a flag (refused). A
# non-zero exit leaves every file as it was.
# Test-only: PLACE_TEST_HOOK=fail:N makes the Nth file write fail, term:N sends this script
# SIGTERM at the Nth write (the rollback tests use them). Nothing else sets it.

set -u

here="$(cd "$(dirname "$0")" && pwd)"
settings="$here/../settings/settings.sh"
tab=$(printf '\t')
log_intro='One line per idea the batch moves: `YYYY-MM-DD · <idea> · <source> -> <file>[#heading] · <why>[ · changed]`, the source being `inbox` or the ideas file. Undo is reverting the batch commit.'
drop_intro='Dropped ideas, never deleted: `- <idea> (idea YYYY-MM-DD · <project>) · <reason>`.'

usage() { printf '%s\n' "usage: place.sh [--date YYYY-MM-DD] <table.tsv>" >&2; exit 2; }

date=
while [ $# -gt 0 ]; do
  case "$1" in
    --date) [ $# -ge 2 ] || usage; date=$2; shift 2 ;;
    -*) usage ;;
    *) break ;;
  esac
done
[ $# -eq 1 ] || usage
table=$1
[ -f "$table" ] || { printf '%s\n' "place: no such file: $table" >&2; exit 2; }
[ -n "$date" ] || date=$(date +%F)
case "$date" in
  [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]) ;;
  *) printf '%s\n' "place: --date must be YYYY-MM-DD" >&2; exit 2 ;;
esac

work=$(mktemp -d) || exit 2
trap 'rm -rf "$work"' EXIT

# Snapshots, so a failure (or an interrupt) can put every file back as it was.
: > "$work/snaps"
snap() { # snap <file>: remember a file's first state
  grep -qxF -- "$1" "$work/snaps" && return 0
  printf '%s\n' "$1" >> "$work/snaps"
  k=$(awk 'END { print NR }' "$work/snaps")
  if [ -f "$1" ]; then cp "$1" "$work/bak.$k"; else : > "$work/absent.$k"; fi
}
rollback() {
  k=0
  while IFS= read -r f; do
    k=$((k + 1))
    if [ -f "$work/bak.$k" ]; then cat "$work/bak.$k" > "$f"; else rm -f "$f"; fi
  done < "$work/snaps"
}
trap 'rollback; exit 130' INT TERM

# --- Pass 1: read the table, check every row, write nothing. -----------------------------
tr -d '\r' < "$table" | awk '!/^[ \t]*$/ && !/^#/' > "$work/rows"
[ -s "$work/rows" ] || { printf '%s\n' "place: the table has no rows" >&2; exit 1; }

awk -F'\t' '
  BEGIN { origin = "^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9] · .+$" }
  {
    row = NR; bad = 0
    if (NF != 8) { printf "place: row %d: %d columns, want 8 (idea, repo, place, target, origin, reason, changed, from)\n", row, NF > "/dev/stderr"; mal = 1; next }
    for (i = 1; i <= 8; i++) if ($i ~ /^[ ]*$/) { printf "place: row %d: column %d is empty (write - for none)\n", row, i > "/dev/stderr"; bad = 1 }
    if (bad) { mal = 1; next }
    p = $3
    if (p == "decision-ticket") {
      printf "place: row %d: a new decision ticket is not applied by place.sh; the model writes that file (hold or re-place the row)\n", row > "/dev/stderr"; ref = 1; next
    }
    if (p == "flag") {
      printf "place: row %d: a flag row is for the owner to read and is never applied; take it out of the table\n", row > "/dev/stderr"; ref = 1; next
    }
    if (p != "backlog" && p != "ticket-note" && p != "fog" && p != "drop" && p != "merge") {
      printf "place: row %d: unknown place \"%s\" (backlog, ticket-note, fog, drop, merge)\n", row, p > "/dev/stderr"; mal = 1; next
    }
    if ($8 != "inbox" && $8 != "file") { printf "place: row %d: from must be inbox or file, not \"%s\"\n", row, $8 > "/dev/stderr"; mal = 1; next }
    if ($8 == "file" && p != "drop" && p != "merge") { printf "place: row %d: from file only goes with drop or merge, not %s\n", row, p > "/dev/stderr"; mal = 1; next }
    if (p != "drop" && $4 == "-") { printf "place: row %d: place %s needs a target\n", row, p > "/dev/stderr"; mal = 1 }
    if ($7 != "-" && $7 != "changed") { printf "place: row %d: changed must be - or changed\n", row > "/dev/stderr"; mal = 1 }
    if ($6 == "-") { printf "place: row %d: a reason is required\n", row > "/dev/stderr"; mal = 1 }
    n = split($5, o, /;/)
    for (i = 1; i <= n; i++) {
      s = o[i]; sub(/^[ ]+/, "", s); sub(/[ ]+$/, "", s)
      if (s !~ origin) { printf "place: row %d: origin \"%s\" is not YYYY-MM-DD · <project>\n", row, s > "/dev/stderr"; mal = 1 }
    }
  }
  END { if (mal) exit 1; if (ref) exit 3 }
' "$work/rows"
rc=$?
[ "$rc" -eq 0 ] || exit "$rc"

# --- Helpers for pass 2. ------------------------------------------------------------------
fail() { printf '%s\n' "place: $*" >&2; rollback; exit 2; }

# The one heading rule, shared by every awk program below: a heading is a line of one or more
# `#` then a space. A section runs to the next heading of any level; `top` names the nearest
# `#` or `##` heading, which is how ## Log and ## Dropped are recognised.
awk_lib='
function is_h(s) { return s ~ /^#+ / }
function is_top(s) { return s ~ /^##? / }
function h_text(s) { sub(/^#+ +/, "", s); return s }
function out(s) { printf "%s%s\n", s, ENVIRON["PL_CR"] }
function outf(s, f) { printf "%s%s\n", s, ENVIRON["PL_CR"] > f }
'

# cr_of <file>: prints a CR when the file's first line ends in one. awk reads (and strips) the CR
# on every line and out/outf put it back (PL_CR), so a CRLF file stays CRLF.
cr_of() { if [ "$(head -n 1 "$1" | tr -cd '\r' | wc -c)" -gt 0 ]; then printf '\r'; fi; }

writes=0
commit_new() { # commit_new <file>: replace the file with $work/new (the one place that writes)
  writes=$((writes + 1))
  case "${PLACE_TEST_HOOK:-}" in
    fail:"$writes") return 1 ;;
    term:"$writes") kill -TERM $$ ;;
  esac
  cat "$work/new" > "$1"
}

# ins <file> <heading line> <line> [intro] [anchor heading]...: add <line> at the end of the
# section whose heading line is exactly <heading line>. A missing section is created, with its
# intro line, before the first anchor heading that exists, else at the end of the file. An empty
# <line> only makes sure the section exists. New lines take the file's line ending.
ins() {
  f=$1; h=$2; l=$3; intro=$4; shift 4
  snap "$f"
  PL_CR=$(cr_of "$f") INS_H=$h INS_L=$l INS_INTRO=$intro INS_ANCH=$(printf '%s\n' "$@") awk "$awk_lib"'
    function sec_end(from,   i) { for (i = from; i <= n; i++) if (is_h(T[i])) return i; return n + 1 }
    { sub(/\r$/, ""); L[++n] = $0; T[n] = $0 }
    END {
      h =ENVIRON["INS_H"]; line = ENVIRON["INS_L"]; intro = ENVIRON["INS_INTRO"]
      at = 0
      for (i = 1; i <= n; i++) if (T[i] == h) { at = i; break }
      if (at) {
        e = sec_end(at + 1); last = at
        for (i = at + 1; i < e; i++) if (T[i] !~ /^[ \t]*$/) last = i
        for (i = 1; i <= last; i++) out(L[i])
        if (line != "") out(line)
        for (i = last + 1; i <= n; i++) out(L[i])
        exit
      }
      na = split(ENVIRON["INS_ANCH"], A, "\n"); to = n + 1
      for (a = 1; a <= na && to == n + 1; a++) {
        if (A[a] == "") continue
        for (i = 1; i <= n; i++) if (T[i] == A[a]) { to = i; break }
      }
      top = to - 1
      while (top > 0 && T[top] ~ /^[ \t]*$/) top--
      for (i = 1; i <= top; i++) out(L[i])
      if (top > 0) out("")
      out(h)
      if (intro != "") out(intro)
      if (line != "") out(line)
      if (to <= n) { out(""); for (i = to; i <= n; i++) out(L[i]) }
    }' "$f" > "$work/new" || fail "cannot update $f"
  cmp -s "$work/new" "$f" && return 0
  commit_new "$f" || fail "cannot write $f"
}

# take <file> <idea>: find the one open `- [ ] ` line whose idea text is exactly <idea> (outside
# ## Log and ## Dropped); leave the file without it in $work/new and the line in $work/taken.
# On no match or several, say so on stderr and exit 3.
take() {
  snap "$1"; : > "$work/new"
  PL_CR=$(cr_of "$1") TK_I=$2 TK_OUT=$work/new TK_LINE=$work/taken awk "$awk_lib"'
    { sub(/\r$/, ""); L[++n] = $0; T[n] = $0 }
    END {
      want =ENVIRON["TK_I"]; top = ""
      for (i = 1; i <= n; i++) {
        if (is_h(T[i])) { if (is_top(T[i])) top = h_text(T[i]); continue }
        if (top == "Log" || top == "Dropped") continue
        if (T[i] !~ /^- \[ \] /) continue
        t = T[i]; sub(/^- \[ \] /, "", t)
        if (t == want || index(t, want " (idea ") == 1) { hit++; at = i }
      }
      if (hit != 1) { printf "%d open lines have the idea text \"%s\" (need exactly one)\n", hit, want > "/dev/stderr"; exit 3 }
      for (i = 1; i <= n; i++) if (i != at) outf(L[i], ENVIRON["TK_OUT"])
      print T[at] > ENVIRON["TK_LINE"]
    }' "$1" 2> "$work/takeerr"
}

# join <file> <needle> <origins>: add origins to the one line holding <needle> (outside ## Log
# and ## Dropped); a line with no origin bracket gets a new one. Prints the line's nearest heading.
join() {
  snap "$1"
  PL_CR=$(cr_of "$1") JOIN_N=$2 JOIN_O=$3 JOIN_OUT=$work/new awk "$awk_lib"'
    { sub(/\r$/, ""); L[++n] = $0; T[n] = $0 }
    END {
      needle = ENVIRON["JOIN_N"]; add = ENVIRON["JOIN_O"]; sec = ""; top = ""; hit = 0
      for (i = 1; i <= n; i++) {
        if (is_h(T[i])) { sec = h_text(T[i]); if (is_top(T[i])) top = sec; continue }
        if (top == "Log" || top == "Dropped") continue
        if (index(T[i], needle)) { hit++; at = i; heading[i] = sec }
      }
      if (hit != 1) { printf "%d lines hold \"%s\" (need exactly one to merge into)\n", hit, needle > "/dev/stderr"; exit 3 }
      s = T[at]; rest = s; pos = 0; mstart = 0
      while (match(rest, /\(idea [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9] · [^)]+\)/)) {
        mstart = pos + RSTART; mlen = RLENGTH; pos += RSTART + RLENGTH - 1; rest = substr(s, pos + 1)
      }
      if (mstart) L[at] = substr(s, 1, mstart + mlen - 2) "; " add ")" substr(s, mstart + mlen)
      else L[at] = s " (" add ")"
      for (i = 1; i <= n; i++) outf(L[i], ENVIRON["JOIN_OUT"])
      print heading[at]
    }' "$1" 2> "$work/joinerr"
}

# render_origins "<D · p>; <D · p>" -> "idea D · p; idea D · p"
render_origins() {
  printf '%s\n' "$1" | awk -F';' '{ for (i = 1; i <= NF; i++) { s = $i; sub(/^[ ]+/, "", s); sub(/[ ]+$/, "", s); printf "%sidea %s", (i > 1 ? "; " : ""), s } print "" }'
}

# --- Pass 2: apply every row; any failure restores the files. ------------------------------
count=0; : > "$work/files"
while IFS="$tab" read -r idea repo place target origin reason changed from; do
  count=$((count + 1))
  [ -d "$repo" ] || fail "row $count: no such repo folder: $repo"
  repo=$(cd "$repo" && pwd)
  ifile=$(sh "$settings" "$repo" get ideas_file < /dev/null) || fail "row $count: cannot read the ideas_file setting of $repo"
  ifile=$(printf '%s' "$ifile" | tr -d '\r')
  [ -n "$ifile" ] || fail "row $count: no ideas_file setting for $repo"
  ipath="$repo/$ifile"
  if [ ! -f "$ipath" ]; then
    snap "$ipath"
    mkdir -p "$(dirname "$ipath")" || fail "row $count: cannot create the folder of $ipath"
    printf '# Ideas\n\n## Ideas\n\n## Log\n%s\n\n## Dropped\n%s\n' "$log_intro" "$drop_intro" > "$ipath"
  fi
  if ! grep -qxF -- "$ipath" "$work/files"; then
    printf '%s\n' "$ipath" >> "$work/files"
    ins "$ipath" "## Log" "" "$log_intro" "## Dropped"
    ins "$ipath" "## Dropped" "" "$drop_intro"
  fi
  org=$(render_origins "$origin")
  topic=$(printf '%s' "$target" | sed 's/^#*[ ]*//')
  src=inbox; [ "$from" = file ] && src=$ifile

  case "$place" in
    backlog)
      ins "$ipath" "## $topic" "- [ ] $idea ($org)" "" "## Log" "## Dropped"
      dest="$ifile#$topic" ;;
    ticket-note)
      tpath="$repo/$target"
      [ -f "$tpath" ] || fail "row $count: no such ticket file: $target"
      ins "$tpath" "## From the inbox ($date)" "- $idea ($org)" ""
      dest="$target#From the inbox ($date)" ;;
    fog)
      mpath="$repo/$target"
      [ -f "$mpath" ] || fail "row $count: no such map file: $target"
      ins "$mpath" "## Fog" "- $idea ($org)" ""
      dest="$target#Fog" ;;
    drop)
      if [ "$from" = file ]; then
        take "$ipath" "$idea" || fail "row $count: drop: $(cat "$work/takeerr")"
        commit_new "$ipath" || fail "cannot write $ipath"
        body=$(sed 's/^- \[ \] //' "$work/taken")
        case "$body" in
          *"(idea "*) dline="- $body · $reason" ;;
          *) dline="- $body ($org) · $reason" ;;
        esac
      else
        dline="- $idea ($org) · $reason"
      fi
      ins "$ipath" "## Dropped" "$dline" "$drop_intro"
      dest="$ifile#Dropped" ;;
    merge)
      add=$org
      if [ "$from" = file ]; then
        take "$ipath" "$idea" || fail "row $count: merge: $(cat "$work/takeerr")"
        commit_new "$ipath" || fail "cannot write $ipath"
        own=$(sed -n 's/^.*(\(idea [0-9-]* · [^)]*\))[^)]*$/\1/p' "$work/taken")
        [ -n "$own" ] && add=$own
      fi
      sec=$(join "$ipath" "$target" "$add") || fail "row $count: merge: $(cat "$work/joinerr")"
      commit_new "$ipath" || fail "cannot write $ipath"
      dest=$ifile; [ -n "$sec" ] && dest="$ifile#$sec" ;;
  esac

  logline="$date · $idea · $src -> $dest · $reason"
  [ "$changed" = changed ] && logline="$logline · changed"
  ins "$ipath" "## Log" "$logline" "$log_intro" "## Dropped"
  printf '%s\n' "placed $count: $place -> $dest"
done < "$work/rows"

printf '%s\n' "place ok · $count row(s)"
while IFS= read -r f; do printf '%s\n' "ideas file: $f"; done < "$work/files"
exit 0
