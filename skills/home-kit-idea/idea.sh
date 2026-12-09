#!/bin/sh
# idea: capture one idea line into inbox/<machine>.md on this repo's local main and push it,
# without touching the working tree or the checked-out branch (the commit plumbing is the kit's main-commit.sh).
# A shared script folder body (home kit): a home keeps a thin caller scripts/idea that passes its path.
# --home <home> must come first: the home repo (its inbox/, docs/agents/workflow-settings.md, AGENTS.md registry). The kit's
# main-commit.sh and the repos-registry skill are found beside this folder.
# Usage: sh idea.sh --home <home> [--transcript <path>] [<target>:] <text...>
#        sh idea.sh --home <home> --push      push queued idea commits
#        sh idea.sh --home <home> --count     print the inbox count per target
#        sh idea.sh --home <home> --list      print every inbox line on main as <inbox file><TAB><line>
#        sh idea.sh --home <home> --clear <file>   remove the lines listed in <file> from the inbox, one commit per inbox file.
#                                    <file> holds the --list format (<inbox file><TAB><line>); a bare line (no file) is
#                                    removed from the first inbox file holding it. A line missing when the list is resolved: exit 1,
#                                    nothing written. A line removed elsewhere between resolve and commit fails that file's commit and
#                                    exits 2; inbox files already cleared stay cleared (named on stderr).
#        sh idea.sh --home <home> --check <ideas file>...   check the ideas files against the batch rules (exit 1 naming each failing line);
#                                    a <file> in a ## Log line is read from the repo root holding the ideas file (its folder if none)
# Exit: 0 done, 1 bad use, 2 git or registry failure.
set -u
export MSYS_NO_PATHCONV=1 GIT_TERMINAL_PROMPT=0
# Windows-style path under Git Bash (git.exe needs it with path conversion off), plain pwd elsewhere.
winpwd() { pwd -W 2>/dev/null || pwd; }
[ "${1:-}" = "--home" ] && [ -n "${2:-}" ] || { echo "idea: missing --home <home> (the home repo's path) as the first argument" >&2; exit 2; }
[ -d "$2" ] || { echo "idea: no such home folder: $2" >&2; exit 2; }
home=$(cd "$2" && winpwd); shift 2
kits=$(cd "$(dirname "$0")/.." && winpwd)   # the folder holding the sibling kit folders
tmpd=$(mktemp -d) && tmpd=$(cd "$tmpd" && winpwd) || exit 2
trap 'rm -rf "$tmpd"' EXIT
trap 'exit 130' INT TERM

g() { git -C "$home" "$@"; }
bad() { echo "idea: $*" >&2; echo "usage: idea [--transcript <path>] [<target>:] <text...> | --push | --count | --list | --clear <file> | --check <ideas file>..." >&2; exit 1; }
fail() { echo "idea: $*" >&2; exit 2; }
mcall() { sh "$kits/home-kit-main-commit/main-commit.sh" --home "$home" "$@"; }
pushfail="queued (push failed, retries next time)"

# main branch name from the settings file (trailing comment ignored); main when missing
br=$(sed -n 's/^- main_branch: *\([^ #]*\).*/\1/p' "$home/docs/agents/workflow-settings.md" 2> /dev/null | head -n 1)
br=${br:-main}

mode=add transcript=
while [ $# -gt 0 ]; do
  case $1 in
    --transcript) [ $# -ge 2 ] || bad "--transcript needs a path"; transcript=$2; shift 2 ;;
    --push) mode=push; shift ;;
    --count) mode=count; shift ;;
    --list) mode=list; shift ;;
    --clear) mode=clear; shift ;;
    --check) mode=check; shift ;;
    --) shift; break ;;
    --*) bad "unknown flag $1" ;;
    *) break ;;
  esac
done
case $mode in
  add) ;;
  clear) [ $# -eq 1 ] || bad "--clear needs one file of lines" ;;
  check) [ $# -ge 1 ] || bad "--check needs at least one ideas file" ;;
  *) [ $# -eq 0 ] || bad "$1 takes no text" ;;
esac
T=$(printf '\t')

# inbox_lines: every non-blank inbox line on main as <inbox file><TAB><line>
inbox_lines() {
  mcall sync || return 1
  g ls-tree -z --name-only "refs/heads/$br" inbox/ | tr '\0' '\n' > "$tmpd/files"
  while IFS= read -r f; do
    case $f in inbox/*.md) g cat-file -p "refs/heads/$br:$f" | sed 's/\r$//' | awk -v f="$f" -v t="$T" 'NF { print f t $0 }' ;; esac
  done < "$tmpd/files"
}

# pair_awk: awk code that splits a <file><TAB><line> pair; split_pair(s) sets pair_file and pair_line.
# Every place that reads a pair uses it, so the format is parsed one way.
pair_awk='function split_pair(s,   i) { i = index(s, "\t"); pair_file = substr(s, 1, i - 1); pair_line = substr(s, i + 1) }'

# resolve_lines <list> <all> <out> <missing-out>: every listed line as <inbox file><TAB><line> against <all> (what main
# holds). A listed line is used once; a bare line goes to the first inbox file holding it; lines not found go to <missing-out>.
resolve_lines() {
  sed 's/\r$//' "$1" | awk 'NF' > "$tmpd/want"
  : > "$4"
  awk -v err="$4" "$pair_awk"'
    FILENAME == ARGV[1] { split_pair($0); c[pair_file SUBSEP pair_line]++; if (!(pair_file in seen)) { seen[pair_file] = 1; files[++nf] = pair_file }; next }
    { line = $0; f = ""
      if (line ~ /^inbox\/[^\t]*\.md\t/) { split_pair(line); f = pair_file; line = pair_line }
      else for (i = 1; i <= nf; i++) if (c[files[i] SUBSEP line] > 0) { f = files[i]; break }
      if (f == "" || c[f SUBSEP line] <= 0) { print "not found in the inbox: " line > err; next }
      c[f SUBSEP line]--; print f "\t" line }' "$2" "$tmpd/want" > "$3"
}

# clear_lines <list file>: remove the listed lines from the inbox, one main-commit per inbox file.
# Nothing is written when a line is missing at resolve time. A line removed elsewhere between resolve and
# commit fails that file's commit; files already cleared stay cleared and are named on stderr.
clear_lines() {
  inbox_lines > "$tmpd/all" || exit 2
  resolve_lines "$1" "$tmpd/all" "$tmpd/resolved" "$tmpd/missing"
  if [ -s "$tmpd/missing" ]; then cat "$tmpd/missing" >&2; echo "idea: nothing cleared" >&2; exit 1; fi
  awk "$pair_awk"'{ split_pair($0); if (!(pair_file in s)) { s[pair_file] = 1; print pair_file } }' "$tmpd/resolved" > "$tmpd/rfiles"
  state=pushed nl=0 nf=0 cleared=
  while IFS= read -r f; do
    awk -v f="$f" "$pair_awk"'{ split_pair($0); if (pair_file == f) print pair_line }' "$tmpd/resolved" > "$tmpd/rm"
    if ! out=$(mcall remove "$f" "$tmpd/rm" -m "chore(inbox): clear routed ideas from $(basename "$f" .md)" 2> "$tmpd/mcerr"); then
      [ -z "$cleared" ] || echo "idea: already cleared before this failure:$cleared" >&2
      fail "$(cat "$tmpd/mcerr")"
    fi
    case $out in pushed | unchanged) ;; *) state=$pushfail ;; esac
    cleared="$cleared $f"; nf=$((nf + 1)); nl=$((nl + $(awk 'END { print NR }' "$tmpd/rm")))
  done < "$tmpd/rfiles"
  echo "cleared · $nl lines · $nf files · $state"
}

# check_file <ideas file>: apply the batch rules to one file; failing lines go to stderr, status 1 when any fails.
# Rules (spec p2-i decision 10) apply only to lines the ## Log names, i.e. lines under a topic heading or
# ## Dropped that contain the idea text of a log line; every other line is grandfathered.
# A ## Log line reads: [- ]YYYY-MM-DD · <idea> · <source> -> <file>[#heading] · <why>[ · changed], the
# source being `inbox` or, for a line the batch moved within the ideas file, that file's path (place.sh).
# It is parsed by anchors: the date first, the first " · inbox -> " (else the first " -> ", its source the
# last " · " field before it) leads to the destination, the idea is everything between (so an idea may
# itself contain " · "), and a " · <why>" must follow the destination.
# A named line needs an origin (idea YYYY-MM-DD · <project>); under ## Dropped, text after the origin is its reason.
check_file() {
  [ -f "$1" ] || { echo "idea: no such file: $1" >&2; return 1; }
  dir=$(cd "$(dirname "$1")" && winpwd) || fail "cannot read the folder of $1"
  root=$(git -C "$dir" rev-parse --show-toplevel 2> /dev/null) || root=$dir
  awk -v fname="$1" -v root="$root" '
    function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
    function heading_in(path, h,   l, x) {
      while ((getline l < path) > 0) {
        sub(/\r$/, "", l)
        if (l ~ /^#+[ \t]/) { x = l; sub(/^#+[ \t]+/, "", x); if (trim(x) == h) { close(path); return 1 } }
      }
      close(path); return 0
    }
    function fail(i, why) { if (!(i in rep)) { rep[i] = 1; printf "%s:%d: %s: %s\n", fname, i, why, text[i]; bad = 1 } }
    { sub(/\r$/, ""); text[++n] = $0 }
    END {
      sec = ""
      for (i = 1; i <= n; i++) {
        if (text[i] ~ /^#+[ \t]/) { h = text[i]; sub(/^#+[ \t]+/, "", h); sec = trim(h); S[i] = "#"; continue }
        S[i] = sec
      }
      origin = "\\(idea [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9] · [^)]+\\)"
      marker = " · inbox -> "; sep = " · "
      for (i = 1; i <= n; i++) {
        if (S[i] != "Log" || text[i] !~ /^(- )?[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9] · /) continue
        rest = text[i]; sub(/^- /, "", rest); sub(/^[0-9-]+ · /, "", rest)
        k = index(rest, marker)
        if (k) { idea = substr(rest, 1, k - 1); after = substr(rest, k + length(marker)) }
        else { # a file-sourced row: the source is the last " · " field before the first " -> "
          a = index(rest, " -> "); pre = substr(rest, 1, a - 1); k = 0; p = 0
          while (a && (q = index(substr(pre, p + 1), sep)) > 0) { p += q; k = p }
          if (k) { src = trim(substr(pre, k + length(sep))); if (src == "" || src ~ /[ \t]/) k = 0 }
          idea = substr(pre, 1, k - 1); after = substr(rest, a + 4)
        }
        j = index(after, " · ")
        if (!k || !j) { fail(i, "malformed log line"); continue }
        idea = trim(idea); dest = trim(substr(after, 1, j - 1))
        hi = index(dest, "#"); file = dest; head = ""
        if (hi) { file = trim(substr(dest, 1, hi - 1)); head = substr(dest, hi + 1); sub(/^#+[ \t]*/, "", head); head = trim(head) }
        path = root "/" file
        dest_exists = (file != "" && (getline junk < path) >= 0); close(path)
        if (!dest_exists) fail(i, "log destination file does not exist (" file ")")
        else if (head != "" && !heading_in(path, head)) fail(i, "log destination heading does not exist (" dest ")")
        if (idea == "") continue
        for (j = 1; j <= n; j++) {
          if (S[j] == "" || S[j] == "#" || S[j] == "Log" || text[j] ~ /^[ \t]*$/ || index(text[j], idea) == 0) continue
          if (match(text[j], origin) == 0) { fail(j, "no origin (idea YYYY-MM-DD · project)"); continue }
          if (S[j] == "Dropped") {
            reason = substr(text[j], RSTART + RLENGTH); sub(/^([ \t:;,.-]|·|—|–)+/, "", reason)
            if (trim(reason) == "") fail(j, "dropped line has no reason")
          }
        }
      }
      exit bad
    }' "$1" >&2
}

case $mode in
list)
  inbox_lines > "$tmpd/all" || exit 2
  cat "$tmpd/all"
  exit 0 ;;
clear)
  [ -f "$1" ] || bad "no such file: $1"
  clear_lines "$1"
  exit 0 ;;
check)
  any_failed=0
  for f in "$@"; do check_file "$f" || any_failed=1; done
  [ "$any_failed" = 0 ] || exit 1
  echo "check ok · $# file(s)"
  exit 0 ;;
esac

# map: one "name<TAB>short" line per registry repo (short is - when none). The last column is
# read as short only when there are 6 or more fields (5-column output from older registries still parses).
reg=$tmpd/reg map=$tmpd/map
if [ -n "${IDEA_REGISTRY_FILE:-}" ]; then
  cat "$IDEA_REGISTRY_FILE" > "$reg" 2> "$tmpd/regerr"
else
  (unset MSYS_NO_PATHCONV; sh "$kits/repos-registry/repos-registry.sh" list "$home/AGENTS.md") > "$reg" 2> "$tmpd/regerr"
fi || fail "registry: $(cat "$tmpd/regerr")"
sed 's/\r$//' "$reg" | awk -F'\t' '$1 != "" { s = "-"; if (NF >= 6 && $NF != "-" && $NF != "") s = $NF; print $1 "\t" s }' > "$map"

# resolve <key>: the repo name for a name or short (case ignored), else nothing
resolve() {
  awk -F'\t' -v k="$1" 'BEGIN { k = tolower(k) } tolower($1) == k || ($2 != "-" && tolower($2) == k) { print $1; exit }' "$map"
}

case $mode in
count)
  [ -n "${IDEA_NO_SYNC:-}" ] || mcall sync || exit 2   # IDEA_NO_SYNC=1: count local main, no fetch (status uses it)
  g ls-tree -z --name-only "refs/heads/$br" inbox/ | tr '\0' '\n' > "$tmpd/files"
  while IFS= read -r f; do
    case $f in inbox/*.md) g cat-file -p "refs/heads/$br:$f"; echo ;; esac
  done < "$tmpd/files" | awk -v map="$map" '
    BEGIN { FS = " · "; while ((getline l < map) > 0) { split(l, a, "\t"); if (a[2] != "-") short[a[1]] = a[2] } }
    /^- / && NF >= 3 { c[$2]++ }
    END { for (t in c) { lab = (t in short) ? short[t] : t; n[lab] += c[t] }
          for (lab in n) printf "%s\t%s\t%d\n", (lab == "?" ? "~" : lab), lab, n[lab] }' |
    LC_ALL=C sort -t "$(printf '\t')" -k1,1 |
    awk -F'\t' 'BEGIN { printf "inbox:" } { printf "%s%s %s", (NR > 1 ? " · " : " "), $2, $3 } END { if (!NR) printf " empty"; printf "\n" }'
  exit 0 ;;
push)
  out=$(mcall push) || exit 2
  case $out in queued:*) echo "$pushfail" ;; *) echo "$out" ;; esac
  exit 0 ;;
esac

# --- add an idea ---
text=$(printf '%s' "$*" | sed 's/\r$//' | tr '\n\r' '  ' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
target=
first=${text%%[[:space:]]*}
case $first in
  *:)
    key=${first%:}
    case $key in
      '' | *[!A-Za-z0-9._-]*) ;;
      *)
        name=$(resolve "$key")
        if [ -n "$name" ]; then
          target=$name
          text=$(printf '%s' "${text#"$first"}" | sed 's/^[[:space:]]*//')
        fi ;;
    esac ;;
esac
[ -n "$text" ] || bad "empty idea text"

if [ -z "$target" ] && [ -n "$transcript" ] && [ -f "$transcript" ]; then
  proj=$(grep -o 'Session project: [*`]*[A-Za-z0-9._-][A-Za-z0-9._-]*' "$transcript" | tail -n 1 | sed 's/^Session project: [*`]*//')
  [ -z "$proj" ] || target=$(resolve "$proj")
fi
[ -n "$target" ] || target='?'

machine=${IDEA_MACHINE:-$(hostname)}
machine=$(printf '%s' "$machine" | tr -d '\r' | tr 'A-Z' 'a-z' | tr -c 'a-z0-9-' '-')
[ -n "$machine" ] || machine=unknown
file=inbox/$machine.md
line="- $(date +%Y-%m-%d) · $target · $text"

out=$(mcall append "$file" "$line" -m "chore(inbox): idea from $machine" 2> "$tmpd/mcerr") || fail "$(cat "$tmpd/mcerr")"
[ ! -s "$tmpd/mcerr" ] || cat "$tmpd/mcerr" >&2
case $out in pushed) state=pushed ;; *) state=$pushfail ;; esac
echo "noted · $target · $file · $state"
