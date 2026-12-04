#!/bin/sh
# place: apply the owner-approved idea-batch table. It decides nothing: every row says where
# its line goes. It writes the lines and the `## Log` entries; it does not commit, clear the
# inbox or run `idea --check` (the skill's steps 5 and 6 do, in that order). See README.md.
# Usage: place.sh [--date YYYY-MM-DD] <table.tsv>
# Exit: 0 applied, 1 malformed row(s), 2 usage error or a target that cannot be written
# (everything rolled back), 3 a row asks for a new decision ticket (refused). A non-zero exit
# leaves every file as it was.

set -u

here="$(cd "$(dirname "$0")" && pwd)"
settings="$here/../settings/settings.sh"
tab=$(printf '\t')
log_intro='One line per idea the batch moves: `YYYY-MM-DD · <idea> · inbox -> <file>[#heading] · <why>[ · changed]`. Undo is reverting the batch commit.'
drop_intro='Dropped ideas, never deleted: `- <idea> (idea YYYY-MM-DD · <project>) · <reason>`.'

usage() { echo "usage: place.sh [--date YYYY-MM-DD] <table.tsv>" >&2; exit 2; }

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
[ -f "$table" ] || { echo "place: no such file: $table" >&2; exit 2; }
[ -n "$date" ] || date=$(date +%F)
case "$date" in
  [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]) ;;
  *) echo "place: --date must be YYYY-MM-DD" >&2; exit 2 ;;
esac

work=$(mktemp -d) || exit 2
trap 'rm -rf "$work"' EXIT
trap 'exit 130' INT TERM

# --- Pass 1: read the table, check every row, write nothing. -----------------------------
tr -d '\r' < "$table" | awk '!/^[ \t]*$/ && !/^#/' > "$work/rows"
[ -s "$work/rows" ] || { echo "place: the table has no rows" >&2; exit 1; }

awk -F'\t' '
  BEGIN { origin = "^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9] · .+$" }
  {
    row = NR; bad = 0
    if (NF != 7) { printf "place: row %d: %d columns, want 7 (idea, repo, place, target, origin, reason, changed)\n", row, NF > "/dev/stderr"; mal = 1; next }
    for (i = 1; i <= 7; i++) if ($i ~ /^[ ]*$/) { printf "place: row %d: column %d is empty (write - for none)\n", row, i > "/dev/stderr"; bad = 1 }
    if (bad) { mal = 1; next }
    p = $3
    if (p == "decision-ticket" || p == "decision ticket" || p == "new-ticket") {
      printf "place: row %d: a new decision ticket is not applied by place.sh; the model writes that file (hold or re-place the row)\n", row > "/dev/stderr"; ref = 1; next
    }
    if (p != "backlog" && p != "ticket-note" && p != "fog" && p != "drop" && p != "merge") {
      printf "place: row %d: unknown place \"%s\" (backlog, ticket-note, fog, drop, merge)\n", row, p > "/dev/stderr"; mal = 1; next
    }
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
fail() { echo "place: $*" >&2; rollback; exit 2; }

: > "$work/snaps"
snap() { # snap <file>: remember a file's first state so a failure can restore it
  grep -qxF -- "$1" "$work/snaps" && return 0
  echo "$1" >> "$work/snaps"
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

# ins <file> <heading line> <line> [intro] [anchor heading]...: add <line> at the end of the
# section whose heading line is exactly <heading line> (a section ends at the next "# " or "## "
# heading). A missing section is created, with its intro line, before the first anchor heading
# that exists, else at the end of the file.
ins() {
  f=$1; h=$2; l=$3; intro=$4; shift 4
  snap "$f"
  INS_H=$h INS_L=$l INS_INTRO=$intro INS_ANCH=$(printf '%s\n' "$@") awk '
    function sec_end(from,   i) { for (i = from; i <= n; i++) if (T[i] ~ /^##? /) return i; return n + 1 }
    { L[++n] = $0; T[n] = $0; sub(/\r$/, "", T[n]) }
    END {
      h = ENVIRON["INS_H"]; line = ENVIRON["INS_L"]; intro = ENVIRON["INS_INTRO"]
      at = 0
      for (i = 1; i <= n; i++) if (T[i] == h) { at = i; break }
      if (at) {
        e = sec_end(at + 1); last = at
        for (i = at + 1; i < e; i++) if (T[i] !~ /^[ \t]*$/) last = i
        for (i = 1; i <= last; i++) print L[i]
        print line
        for (i = last + 1; i <= n; i++) print L[i]
        exit
      }
      na = split(ENVIRON["INS_ANCH"], A, "\n"); to = n + 1
      for (a = 1; a <= na && to == n + 1; a++) {
        if (A[a] == "") continue
        for (i = 1; i <= n; i++) if (T[i] == A[a]) { to = i; break }
      }
      top = to - 1
      while (top > 0 && T[top] ~ /^[ \t]*$/) top--
      for (i = 1; i <= top; i++) print L[i]
      if (top > 0) print ""
      print h
      if (intro != "") print intro
      print line
      if (to <= n) { print ""; for (i = to; i <= n; i++) print L[i] }
    }' "$f" > "$work/new" || fail "cannot update $f"
  cat "$work/new" > "$f"
}

# join <file> <needle> <origins>: add origins to the one line holding <needle>; prints its heading.
join() {
  snap "$1"
  JOIN_N=$2 JOIN_O=$3 JOIN_OUT=$work/new awk '
    { L[++n] = $0; T[n] = $0; sub(/\r$/, "", T[n]) }
    END {
      needle = ENVIRON["JOIN_N"]; add = ENVIRON["JOIN_O"]; sec = ""; hit = 0
      for (i = 1; i <= n; i++) {
        if (T[i] ~ /^#+ /) { sec = T[i]; sub(/^#+ +/, "", sec); continue }
        if (sec == "Log") continue
        if (index(T[i], needle)) { hit++; at = i; heading[i] = sec }
      }
      if (hit != 1) { printf "%d lines hold \"%s\" (need exactly one to merge into)\n", hit, needle > "/dev/stderr"; exit 3 }
      s = T[at]; rest = s; pos = 0; mstart = 0
      while (match(rest, /\(idea [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9] · [^)]+\)/)) {
        mstart = pos + RSTART; mlen = RLENGTH; pos += RSTART + RLENGTH - 1; rest = substr(s, pos + 1)
      }
      if (!mstart) { printf "the line to merge into has no origin (idea YYYY-MM-DD · project)\n" > "/dev/stderr"; exit 3 }
      L[at] = substr(s, 1, mstart + mlen - 2) "; " add ")" substr(s, mstart + mlen)
      for (i = 1; i <= n; i++) print L[i] > ENVIRON["JOIN_OUT"]
      print heading[at]
    }' "$1" 2> "$work/joinerr"
}

# render_origins "<D · p>; <D · p>" -> "idea D · p; idea D · p"
render_origins() {
  printf '%s\n' "$1" | awk -F';' '{ for (i = 1; i <= NF; i++) { s = $i; sub(/^[ ]+/, "", s); sub(/[ ]+$/, "", s); printf "%sidea %s", (i > 1 ? "; " : ""), s } print "" }'
}

# --- Pass 2: apply every row; any failure restores the files. ------------------------------
count=0; : > "$work/files"
while IFS="$tab" read -r idea repo place target origin reason changed; do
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
  grep -qxF -- "$ipath" "$work/files" || echo "$ipath" >> "$work/files"
  org=$(render_origins "$origin")
  topic=$(printf '%s' "$target" | sed 's/^#*[ ]*//')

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
      ins "$ipath" "## Dropped" "- $idea ($org) · $reason" "$drop_intro"
      dest="$ifile#Dropped" ;;
    merge)
      sec=$(join "$ipath" "$target" "$org") || fail "row $count: merge: $(cat "$work/joinerr")"
      cat "$work/new" > "$ipath"
      dest="$ifile#$sec" ;;
  esac

  logline="$date · $idea · inbox -> $dest · $reason"
  [ "$changed" = changed ] && logline="$logline · changed"
  ins "$ipath" "## Log" "$logline" "$log_intro" "## Dropped"
  echo "placed $count: $place -> $dest"
done < "$work/rows"

echo "place ok · $count row(s)"
while IFS= read -r f; do echo "ideas file: $f"; done < "$work/files"
exit 0
