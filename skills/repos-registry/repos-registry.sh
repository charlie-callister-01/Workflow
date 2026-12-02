#!/bin/sh
# repos-registry: read a home repo's "## Other repos" table and print one row per repo,
# optionally with each repo's workflow version and how far behind the toolbox it is.
# See README.md for the interface, the table rules and the status columns.
#
# Usage:
#   sh repos-registry.sh list   [--header] [--only <name-or-short>] <registry-file>
#   sh repos-registry.sh status [--header] [--only <name-or-short>] [--toolbox <path>] <registry-file>
# Exit codes: 0 done; 1 malformed table or unknown --only name or short (stdout empty, stderr says why);
#             2 usage error or registry file not found.
# Reads only: never writes, clones or fetches. Needs POSIX sh, awk, sed and git.

set -u

usage() {
  echo "usage: sh repos-registry.sh list|status [--header] [--only <name-or-short>] [--toolbox <path>] <registry-file>" >&2
  exit 2
}

die() { echo "repos-registry: $1" >&2; exit "${2:-1}"; }

[ $# -ge 1 ] || usage
cmd=$1; shift
case "$cmd" in list|status) ;; *) usage ;; esac

header= only= have_only= toolbox= file= have_file=
while [ $# -gt 0 ]; do
  case "$1" in
    --header) header=1 ;;
    --only) [ $# -ge 2 ] || usage; only=$2; have_only=1; shift ;;
    --toolbox) [ "$cmd" = status ] || usage; [ $# -ge 2 ] || usage; toolbox=$2; shift ;;
    -*) usage ;;
    *) [ -z "$have_file" ] || usage; file=$1; have_file=1 ;;
  esac
  shift
done
[ -n "$have_file" ] || usage
[ -f "$file" ] || die "registry file not found: $file" 2

here=$(cd "$(dirname "$0")" && pwd)
regdir=$(cd "$(dirname "$file")" && pwd) || die "registry folder not readable: $file" 2
own_name=$(basename "$regdir")
sfile=docs/agents/workflow-settings.md
TAB=$(printf '\t')

tmp=$(mktemp -d) || die "cannot make a temp folder" 2
trap 'rm -rf "$tmp"' EXIT INT TERM

# One value from settings text on stdin: a "- key: value" line (a backticked value is taken
# between the first and last backtick; otherwise a trailing "  # comment" is dropped; a
# <placeholder> counts as unset). With a section name, only lines under that "## " heading count.
# Mirrors repo-facts' setting() parsing until the P1-i settings resolver replaces both.
kv() { # kv <key> [section]
  awk -v key="$1" -v sect="${2:-}" '
    { line = $0; sub(/\r$/, "", line) }
    line ~ /^## / { insec = (sect != "" && line ~ ("^## " sect "[ \t]*$")); next }
    { sub(/^[-*] +/, "", line) }
    (sect == "" || insec) && index(line, key ":") == 1 {
      v = substr(line, length(key) + 2); sub(/^[ \t]+/, "", v)
      if (substr(v, 1, 1) == "`") { v = substr(v, 2); sub(/`[^`]*$/, "", v) }
      else { sub(/[ \t]+#.*$/, "", v); sub(/[ \t]+$/, "", v) }
      if (v ~ /^<.*>$/) v = ""
      print v; exit
    }
  '
}

# The registry repo's own short: registry_short: in its settings file.
own_short=; [ ! -f "$regdir/$sfile" ] || own_short=$(kv registry_short < "$regdir/$sfile")
[ "$own_short" != - ] || own_short=

# --- The table ---------------------------------------------------------------------------
# Writes "name<TAB>abs path<TAB>url<TAB>kind<TAB>what<TAB>short" per row, or one stderr line per
# problem and exit 1 (nothing on stdout).
awk -v own="$own_name" -v ownshort="$own_short" -v base="$regdir" '
  function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
  function cell(s) { s = trim(s); if (length(s) >= 2 && s ~ /^`.*`$/) s = substr(s, 2, length(s) - 2); return trim(s) }
  function err(m) { print "repos-registry: line " NR ": " m | "cat 1>&2"; bad = 1 }
  function errg(m) { print "repos-registry: " m | "cat 1>&2"; bad = 1 }
  function istable(s) { return s ~ /^[ \t]*\|/ }
  function split_cells(s,   t) { t = trim(s); sub(/^\|/, "", t); sub(/\|$/, "", t); return split(t, c, "|") }
  function norm(p,   n, a, i, top, st, out) {
    n = split(p, a, "/"); top = 0
    for (i = 1; i <= n; i++) {
      if (a[i] == "" || a[i] == ".") continue
      if (a[i] == "..") { if (top > 0) top--; continue }
      st[++top] = a[i]
    }
    out = ""
    for (i = 1; i <= top; i++) out = out "/" st[i]
    return out == "" ? "/" : out
  }
  { sub(/\r$/, "") }
  !found { if ($0 ~ /^##[ \t]+Other repos[ \t]*$/) { found = 1; state = 1 } ; next }
  /^##[ \t]/ { done = 1 }
  done { next }
  state == 1 {
    if (istable($0)) {
      n = split_cells($0); h = ""
      for (i = 1; i <= n; i++) h = h (i > 1 ? "|" : "") cell(c[i])
      if (h == "name|path|clone URL|kind|what it is") ncol = 5
      else if (h == "name|path|clone URL|kind|what it is|short") ncol = 6
      else { err("header cells must be exactly: name | path | clone URL | kind | what it is [| short]"); ncol = 5 }
      state = 2
    }
    next
  }
  state == 2 {
    if (!istable($0)) { err("separator row missing: put |---|---|---|---|---| right under the header"); state = 9; next }
    n = split_cells($0); ok = (n == ncol)
    for (i = 1; i <= n; i++) if (trim(c[i]) !~ /^:?-+:?$/) ok = 0
    if (!ok) err("second row must be the separator: |---|---|---|---|---|" (ncol == 6 ? "---|" : ""))
    state = 3; seen[own] = -1
    next
  }
  state == 3 {
    if (!istable($0)) { state = 4; next }
    if (index($0, "\t") > 0) { err("a tab inside a row is not supported; every row needs exactly " ncol " cells"); next }
    n = split_cells($0)
    if (n != ncol) { err("row has " n " cells, needs exactly " ncol " like the header (a | inside a cell is not supported)"); next }
    name = cell(c[1]); p = cell(c[2]); u = cell(c[3]); k = cell(c[4]); w = cell(c[5])
    short = (ncol == 6 ? cell(c[6]) : "")
    if (short == "-") short = ""
    good = 1
    if (short != "" && short !~ /^[a-z0-9-]+$/) { err("short \"" short "\" must be lowercase letters, digits and -: fix it or leave the cell empty"); short = ""; good = 0 }
    if (name != "") { nt++; tn[nt] = name; ts[nt] = short; tl[nt] = NR }
    if (name == "") { err("name is empty: give the repo a name"); good = 0 }
    else if (name in seen) {
      if (seen[name] == -1) err("name \"" name "\" is the registry repo itself (always listed): rename or drop this row")
      else err("name \"" name "\" is not unique (also on line " seen[name] "): rename one")
      good = 0
    } else seen[name] = NR
    if (p == "") { err("path is empty: give a path relative to the registry file"); good = 0 }
    else if (p ~ /^[\/\\]/ || p ~ /^[A-Za-z]:/) { err("path \"" p "\" is absolute: paths are relative to the registry file"); good = 0 }
    if (k != "personal" && k != "shared") { err("kind \"" k "\" must be personal or shared"); good = 0 }
    if (good) {
      gsub(/\\/, "/", p)
      rows[++nr] = name "\t" norm(base "/" p) "\t" (u == "" ? "-" : u) "\t" k "\t" (w == "" ? "-" : w) "\t" (short == "" ? "-" : short)
    }
    next
  }
  END {
    if (!found) errg("section \"## Other repos\" is missing: add it with the table")
    else if (state == 1) errg("header row missing under \"## Other repos\": add | name | path | clone URL | kind | what it is |")
    else if (state == 2) errg("separator row missing: put |---|---|---|---|---| right under the header")
    if (ownshort != "" && ownshort !~ /^[a-z0-9-]+$/) errg("registry_short \"" ownshort "\" in docs/agents/workflow-settings.md must be lowercase letters, digits and -: fix or remove the line")
    # The registry repo own short must not equal any table name or short.
    for (i = 1; i <= nt; i++) {
      if (ownshort != "" && tolower(tn[i]) == ownshort) { print "repos-registry: line " tl[i] ": name \"" tn[i] "\" clashes with the registry repo\x27s own short (registry_short): rename the row or change registry_short" | "cat 1>&2"; bad = 1 }
    }
    # A short must not equal any name or any other short (case-insensitive), the registry repo included.
    for (i = 1; i <= nt; i++) {
      s = ts[i]; if (s == "") continue
      hit = ""
      if (tolower(own) == s) hit = "the registry repo\x27s own name"
      else if (ownshort == s) hit = "the registry repo\x27s own short (registry_short)"
      for (j = 1; hit == "" && j <= nt; j++) {
        if (j != i && tolower(tn[j]) == s) hit = "the name \"" tn[j] "\" on line " tl[j]
        else if (j != i && ts[j] == s) hit = "the short on line " tl[j]
      }
      if (hit != "") { print "repos-registry: line " tl[i] ": short \"" s "\" clashes with " hit ": pick another" | "cat 1>&2"; bad = 1 }
    }
    if (bad) exit 1
    for (i = 1; i <= nr; i++) print rows[i]
  }
' "$file" > "$tmp/table" || exit 1

# --- Helpers for status --------------------------------------------------------------------
has_ref() { git -C "$1" show-ref --verify --quiet "$2"; }

# The toolbox clone: --toolbox, else workflow_repo: from the registry repo's own settings
# (a trailing "(comment)" dropped), relative to the registry repo's folder.
tb=$toolbox
if [ "$cmd" = status ] && [ -z "$tb" ] && [ -f "$regdir/$sfile" ]; then
  w=$(kv workflow_repo < "$regdir/$sfile" | sed 's/ *([^)]*) *$//')
  case "$w" in
    "") ;;
    /*|[A-Za-z]:*) tb=$w ;;
    *) tb="$regdir/$w" ;;
  esac
fi
tb_ok=
if [ "$cmd" = status ] && [ -n "$tb" ] && git -C "$tb" rev-parse --git-dir >/dev/null 2>&1; then tb_ok=1; fi

status_cols() { # status_cols <path>: the eight status columns, tab-separated
  d=$1
  if ! { [ -d "$d" ] && sp=$(git -C "$d" rev-parse --show-prefix 2>/dev/null) && [ -z "$sp" ]; }; then
    printf 'missing\t-\t-\t-\t-\t-\t-\t-\n'; return 0
  fi
  if [ -f "$d/AGENTS.md" ]; then instr=AGENTS.md; elif [ -f "$d/CLAUDE.md" ]; then instr=CLAUDE.md; else instr=-; fi

  # The default-branch rule lives only in repo-facts.
  branch=$(sh "$here/../repo-facts/repo-facts.sh" "$d" default-branch 2>/dev/null) || branch=-
  [ -n "$branch" ] || branch=-

  settings=- content=
  if [ "$branch" != - ] && has_ref "$d" "refs/remotes/origin/$branch"; then
    if content=$(git -C "$d" show "origin/$branch:$sfile" 2>/dev/null); then settings="origin/$branch"; else content=; fi
  elif [ "$branch" != - ] && has_ref "$d" "refs/heads/$branch"; then
    if content=$(git -C "$d" show "$branch:$sfile" 2>/dev/null); then settings=$branch; else content=; fi
  elif [ -f "$d/$sfile" ]; then
    settings=worktree; content=$(cat "$d/$sfile")
  fi

  ver=- track=production note=-
  if [ "$settings" != - ]; then
    ver=$(printf '%s\n' "$content" | kv version "Seeded from")
    [ -n "$ver" ] || ver=$(printf '%s\n' "$content" | kv workflow_version)
    [ -n "$ver" ] || ver=-
    [ "$(printf '%s\n' "$content" | kv workflow_track)" != beta ] || track=beta
    mb=$(printf '%s\n' "$content" | kv main_branch)
    if [ -n "$mb" ] && [ "$branch" != - ] && [ "$mb" != "$branch" ]; then note="main_branch=$mb"; fi
  fi

  behind='?'
  if [ "$ver" = - ]; then behind=-
  elif [ -n "$tb_ok" ]; then
    if rc=$(git -C "$tb" rev-parse -q --verify "$ver^{commit}" 2>/dev/null); then
      if git -C "$tb" rev-parse -q --verify origin/main >/dev/null 2>&1; then
        specs="templates/ platforms/"; [ "$track" != beta ] || specs="$specs beta/templates/"
        # $specs is split on purpose: one pathspec per word.
        if out=$(git -C "$tb" diff --name-only "$rc" origin/main -- $specs 2>/dev/null); then
          behind=$(printf '%s\n' "$out" | awk 'NF { n++ } END { print n + 0 }')
          if git -C "$tb" cat-file -e origin/main:migrations 2>/dev/null; then
            m=$(git -C "$tb" diff --name-only --diff-filter=A "$rc" origin/main -- migrations/ 2>/dev/null | awk 'NF { n++ } END { print n + 0 }')
            behind=$((behind + m))
          fi
        fi
      fi
    else
      ver='?'
    fi
  fi
  printf 'yes\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$instr" "$branch" "$settings" "$ver" "$track" "$behind" "$note"
}

# --- Output --------------------------------------------------------------------------------
own_url=$(git -C "$regdir" remote get-url origin 2>/dev/null) || own_url=
printf '%s\t%s\t%s\tpersonal\thome repo (this registry)\t%s\n' "$own_name" "$regdir" "${own_url:--}" "${own_short:--}" > "$tmp/rows"
cat "$tmp/table" >> "$tmp/rows"

onlyl=$(printf %s "$only" | tr 'A-Z' 'a-z')
if [ -n "$have_only" ]; then
  awk -F '\t' -v n="$onlyl" 'tolower($1) == n || ($6 != "-" && tolower($6) == n) { f = 1 } END { exit !f }' "$tmp/rows" ||
    die "no repo named or shortened \"$only\" in $file (known: $(cut -f1 "$tmp/rows" | tr '\n' ' '))"
fi

{
  if [ -n "$header" ]; then
    printf 'name\tpath\turl\tkind\twhat'
    [ "$cmd" = list ] || printf '\tpresent\tinstructions\tbranch\tsettings\tversion\ttrack\tbehind\tnote'
    printf '\tshort\n'
  fi
  while IFS="$TAB" read -r n p u k w s; do
    if [ -n "$have_only" ]; then
      nl=$(printf %s "$n" | tr 'A-Z' 'a-z'); sl=$(printf %s "$s" | tr 'A-Z' 'a-z')
      [ "$nl" = "$onlyl" ] || { [ "$sl" != - ] && [ "$sl" = "$onlyl" ]; } || continue
    fi
    printf '%s\t%s\t%s\t%s\t%s' "$n" "$p" "$u" "$k" "$w"
    if [ "$cmd" = status ]; then printf '\t%s' "$(status_cols "$p" < /dev/null)"; fi
    printf '\t%s\n' "$s"
  done < "$tmp/rows"
} > "$tmp/out"
cat "$tmp/out"
