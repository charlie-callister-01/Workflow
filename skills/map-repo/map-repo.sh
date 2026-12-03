#!/bin/sh
# map-repo.sh: write a repo's map (docs/agents/repo-map.md), its drift report and audit table.
# Usage: sh map-repo.sh <path> [--kind toolbox|home|project] [--skills <dir>] [--out <file>]
#   --kind    override the detected kind (skills/ + templates/ = toolbox; `## Other repos` in
#             AGENTS.md = home; else project)
#   --skills  skills folder to grep for readers (default: the toolbox's skills/, else ../home/.agents/skills (home's copies, which
#             sessions use), else the repo's .agents/skills; none found: readers are `-`)
#   --out     write here instead of <path>/docs/agents/repo-map.md (that file is still the source
#             of the carried-forward "What it holds" cells)
# Output: the whole map file; stdout gets one "wrote" line and the drift list. Exit 0 (drift is
# not a failure), 2 on bad usage. Deterministic: sorted, no timestamps; the header names the last
# commit that did not touch the map file; if only that commit differs from the existing file,
# the file is left as it is, so committing the map with other changes does not change the next run.
# Rules: layout.tsv (next to this script) and decision 43 point 6 (names, in the awk below).
# POSIX sh, awk and git only.

set -u
LC_ALL=C; export LC_ALL
T=$(printf '\t')
here=$(cd "$(dirname "$0")" && pwd)
MAPFILE=docs/agents/repo-map.md

usage() {
  echo "usage: map-repo.sh <path> [--kind toolbox|home|project] [--skills <dir>] [--out <file>]" >&2
  exit 2
}

path=; kind=; skills=; out=
while [ $# -gt 0 ]; do
  case $1 in
    --kind) [ $# -ge 2 ] || usage; kind=$2; shift 2 ;;
    --skills) [ $# -ge 2 ] || usage; skills=$2; shift 2 ;;
    --out) [ $# -ge 2 ] || usage; out=$2; shift 2 ;;
    -*) usage ;;
    *) [ -z "$path" ] || usage; path=$1; shift ;;
  esac
done
[ -n "$path" ] || usage
case $kind in "" | toolbox | home | project) ;; *) usage ;; esac
[ -f "$here/layout.tsv" ] || { echo "map-repo: layout.tsv not found next to the script" >&2; exit 2; }
root=$(git -C "$path" rev-parse --show-toplevel 2>/dev/null) || { echo "map-repo: not a git repo: $path" >&2; exit 2; }
if [ -n "$skills" ] && [ ! -d "$skills" ]; then echo "map-repo: --skills is not a folder: $skills" >&2; exit 2; fi
[ -n "$out" ] || out="$root/$MAPFILE"

tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
trap 'exit 130' INT TERM

# Tracked files only: worktrees, untracked and ignored folders stay out.
git -C "$root" -c core.quotepath=off ls-files | sort > "$tmp/files"

# Kind.
kindnote=detected
if [ -n "$kind" ]; then kindnote='`--kind`'
elif grep -q '^skills/' "$tmp/files" && grep -q '^templates/' "$tmp/files"; then kind=toolbox
elif [ -f "$root/AGENTS.md" ] && grep -q '^## Other repos' "$root/AGENTS.md"; then kind=home
else kind=project; fi

# Layout rows for this kind (kind rows first, then `all`): pattern TAB layer.
awk -F'\t' -v k="$kind" '/^#/ || NF < 3 { next } $1 == k { print $2 "\t" $3 }' "$here/layout.tsv" > "$tmp/layout"
awk -F'\t' '/^#/ || NF < 3 { next } $1 == "all" { print $2 "\t" $3 }' "$here/layout.tsv" >> "$tmp/layout"

# Folders, layers and drift: one awk pass. Output: "D<TAB>folder<TAB>layer" and "X<TAB>path<TAB>why".
awk -F'\t' '
function rx(p,   i, c, o) {
  o = "^"
  for (i = 1; i <= length(p); i++) {
    c = substr(p, i, 1)
    if (c == "*") o = o "[^/]*"
    else if (c == ".") o = o "\\."
    else o = o c
  }
  return o "$"
}
function layerof(p,   i) { for (i = 1; i <= nl; i++) if (p ~ lrx[i]) return llay[i]; return "" }
function hidden(p,   a, n, i, q) {
  n = split(p, a, "/"); q = ""
  for (i = 1; i < n; i++) { q = (q == "" ? "" : q "/") a[i]; if (layerof(q) == "not loaded") return 1 }
  return 0
}
function base(p) { sub(/.*\//, "", p); return p }
# Decision 43 point 6: lowercase kebab-case (also covers NN-slug, NNNN-slug, YYYY-MM-DD-slug);
# YYYY-Www for weekly reviews. A leading dot and the extensions are not part of the name.
function bad(b, isfile) {
  sub(/^\.+/, "", b)
  if (isfile) sub(/\..*$/, "", b)
  if (b == "") return 0
  if (b ~ /^[a-z0-9]+(-[a-z0-9]+)*$/) return 0
  if (b ~ /^[0-9][0-9][0-9][0-9]-W[0-9][0-9]$/) return 0
  return 1
}
# UPPERCASE allowed: the well-known root files (and their seeds under templates/), docs/LOG.md,
# SKILL.md, README.md inside skills/, CONTEXT.md in the workspace; .ps1 scripts keep PowerShell
# Verb-Noun names.
function exempt(f,   b) {
  b = base(f)
  if (f ~ /(^|\/)docs\/LOG\.md$/) return 1
  if (b == "SKILL.md" || f ~ /\.ps1$/) return 1
  if ((b in wk) && (index(f, "/") == 0 || f ~ /^templates\//)) return 1
  if (b == "README.md" && f ~ /^skills\//) return 1
  if (b == "CONTEXT.md" && f ~ /^workspace\//) return 1
  return 0
}
BEGIN {
  n = split("AGENTS.md CLAUDE.md GLOSSARY.md CHANGELOG.md README.md LICENSE LICENSE.md SETUP.md USING.md DEVELOPING.md CUSTOMISING.md CONTRIBUTING.md SECURITY.md CODEOWNERS NOTICE", w, " ")
  for (i = 1; i <= n; i++) wk[w[i]] = 1
}
FNR == NR { lrx[++nl] = rx($1); llay[nl] = $2; next }
{
  f = $0; files[f] = 1
  n = split(f, a, "/"); q = ""
  for (i = 1; i < n; i++) { q = (q == "" ? "" : q "/") a[i]; dirs[q] = 1 }
}
END {
  root = 0
  for (f in files) {
    if (index(f, "/") == 0) root = 1
    else if (hidden(f)) continue
    if (!exempt(f) && bad(base(f), 1)) print "X\t" f "\tname"
  }
  if (root) { l = layerof("."); print "D\t.\t" (l == "" ? "off layout" : l) }
  for (d in dirs) {
    if (hidden(d)) continue
    n = split(d, a, "/"); l = layerof(d)
    if (bad(a[n], 0)) print "X\t" d "/\tname"
    if (l != "") print "D\t" d "\t" l
    else if (n <= 2) { print "D\t" d "\toff layout"; print "X\t" d "/\tlayout" }
  }
}' "$tmp/layout" "$tmp/files" > "$tmp/raw"

grep "^D$T" "$tmp/raw" | cut -f2,3 | sort -t "$T" -k1,1 > "$tmp/dirs"
grep "^X$T" "$tmp/raw" | sort -t "$T" -k2,2 -u | awk -F'\t' '
  $3 == "layout" { printf "- `%s`: off the layout (no row in `layout.tsv` for this kind)\n", $2; next }
  { printf "- `%s`: name breaks the naming rules (decision 43 point 6: lowercase kebab-case)\n", $2 }' > "$tmp/drift"
ndrift=$(awk 'END { print NR }' "$tmp/drift")

# Readers: skills source, in the order sessions use them: `--skills`, the toolbox's own skills/,
# home's copies, the repo's own copies.
sk=; sklabel=
homesk=$(cd "$root/../home/.agents/skills" 2>/dev/null && pwd)
mysk=$(cd "$root/.agents/skills" 2>/dev/null && pwd)
if [ -n "$skills" ]; then sk=$(cd "$skills" && pwd); sklabel='the `--skills` folder'
elif [ "$kind" = toolbox ] && [ -d "$root/skills" ]; then sk=$root/skills; sklabel='`skills/`'
elif [ -n "$homesk" ]; then
  sk=$homesk
  if [ "$homesk" = "$mysk" ]; then sklabel='`.agents/skills`'; else sklabel='`../home/.agents/skills`'; fi
elif [ -n "$mysk" ]; then sk=$mysk; sklabel='`.agents/skills`'
fi
: > "$tmp/rfiles"; nskills=0
if [ -n "$sk" ]; then
  # SKILL.md and every script file (*.sh, *.awk, *.ps1) of each skill folder, script-only folders
  # included (credited by folder name); not a test.sh nor this generator.
  ( cd "$sk" && for d in */; do
      d=${d%/}
      [ -f "$d/SKILL.md" ] && echo "$d/SKILL.md"
      for f in "$d"/*.sh "$d"/*.awk "$d"/*.ps1; do
        [ -f "$f" ] || continue
        case $f in */test.sh | */map-repo.sh) continue ;; esac
        echo "$f"
      done
    done ) | sort > "$tmp/rfiles"
  nskills=$(sed 's,/.*,,' "$tmp/rfiles" | sort -u | awk 'END { print NR }')
fi

# One awk pass over the reader files: each path-like token (a run of [A-Za-z0-9._/-], so `skills/`
# is not found inside `.agents/skills/`) credits the deepest listed folder it falls under.
: > "$tmp/readers"
if [ -s "$tmp/rfiles" ]; then
  cut -f1 "$tmp/dirs" > "$tmp/folders"
  ( cd "$sk" && awk -v list="$tmp/rfiles" '
    NR == FNR { isdir[$0] = 1; next }
    END {
      while ((getline f < list) > 0) {
        who = f; sub(/\/.*/, "", who)
        while ((getline line < f) > 0) {
          nt = split(line, t, /[^A-Za-z0-9._\/-]+/)
          for (i = 1; i <= nt; i++) {
            tok = t[i]; sub(/^\.\//, "", tok)
            ns = split(tok, s, "/")
            for (j = ns - 1; j >= 1; j--) {
              q = s[1]; for (m = 2; m <= j; m++) q = q "/" s[m]
              if (q in isdir) { print q "\t" who; break }
            }
          }
        }
        close(f)
      }
    }' "$tmp/folders" ) | sort -u > "$tmp/readers"
fi

: > "$tmp/rows"
while IFS="$T" read -r p lay; do
  r=-
  if [ "$p" != . ]; then
    r=$(awk -F'\t' -v p="$p" '$1 == p { printf "%s%s", (n++ ? ", " : ""), $2 }' "$tmp/readers")
    [ -n "$r" ] || r=-
  fi
  printf '%s\t%s\t%s\n' "$p" "$lay" "$r" >> "$tmp/rows"
done < "$tmp/dirs"

# Carry forward "What it holds" from the existing map, by folder. Only the folder table is read
# (up to the first `## ` heading). The last two cells are the script's own (layer, readers), so the
# description is everything between; a `|` in it is written back as `\|`.
: > "$tmp/prev"
[ -f "$root/$MAPFILE" ] && awk '
# esc: every unescaped | becomes \| (an already escaped one stays).
function esc(d,   o, i, c, p) {
  o = ""; p = ""
  for (i = 1; i <= length(d); i++) {
    c = substr(d, i, 1)
    if (c == "|" && p != "\\") o = o "\\"
    o = o c; p = c
  }
  return o
}
  /^## / { exit }
  index($0, "| ") == 1 {
    s = substr($0, 3); sub(/ \|[ ]*$/, "", s)
    n = split(s, a, / \| /); k = a[1]; gsub(/`/, "", k); sub(/\/$/, "", k)
    if (k == "Folder" || n < 4) next
    d = a[2]; for (i = 3; i <= n - 2; i++) d = d " | " a[i]
    d = esc(d)
    print k "\t" d
  }' "$root/$MAPFILE" > "$tmp/prev"

awk -F'\t' -v counts="$tmp/counts" '
  FILENAME == ARGV[1] { prev[$1] = $2; next }
  {
    key = ($1 == "." ? "root files" : $1)
    shown = ($1 == "." ? "root files" : "`" $1 "/`")
    used[key] = 1
    if ((key in prev) && prev[key] != "" && prev[key] != "?") { d = prev[key]; carried++ } else { d = "?"; fresh++ }
    if ($2 == "not loaded") collapsed++
    rows++
    print "| " shown " | " d " | " $2 " | " $3 " |"
  }
  END {
    for (k in prev) if (!(k in used)) dropped++
    print "carried=" carried + 0 "\nnew=" fresh + 0 "\ndropped=" dropped + 0 "\nrows=" rows + 0 "\ncollapsed=" collapsed + 0 > counts
  }' "$tmp/prev" "$tmp/rows" > "$tmp/table"
getc() { sed -n "s/^$1=//p" "$tmp/counts"; }

commit=$(git -C "$root" log -1 --format=%h -- . ":(exclude)$MAPFILE" 2>/dev/null)
[ -n "$commit" ] || commit=$(git -C "$root" rev-parse --short HEAD 2>/dev/null) || commit=none
[ -n "$commit" ] || commit=none

render() {
  commit=$1
  {
  echo "# Repo map"
  echo
  echo "Generated by \`/map-repo\` at \`$commit\`; edit only the 'What it holds' column."
  echo
  echo "Layers: 0 \`AGENTS.md\`; 1 settings, LOG tail, workspace routing, active map, session note; 2 stage skill or stage contract; 3 \`docs/agents/*.md\`, \`GLOSSARY.md\`, \`docs/adr/\` (when listed); 4 working files and code (when named); \`not loaded\`: one row for the folder and everything under it. Read or written by: the skills whose \`SKILL.md\` or scripts name the folder; \`-\` means none."
  echo
  echo "| Folder | What it holds | Layer | Read or written by |"
  echo "|---|---|---|---|"
  cat "$tmp/table"
  echo
  echo "## Drift"
  echo
  echo "Folders matching no row of \`layout.tsv\` and names breaking the naming rules (lowercase kebab-case; \`NN-slug\`, \`NNNN-slug\`, \`YYYY-MM-DD-slug\`; UPPERCASE only for well-known root files and \`docs/LOG.md\`)."
  echo
  if [ "$ndrift" -eq 0 ]; then echo "None."; else cat "$tmp/drift"; fi
  echo
  echo "## Audit"
  echo
  echo "| Check | Result |"
  echo "|---|---|"
  echo "| Kind | \`$kind\` ($kindnote) |"
  echo "| Folders | $(getc rows) rows from \`git ls-files\` (untracked and ignored folders left out); $(getc collapsed) collapsed as \`not loaded\` |"
  if [ -n "$sk" ]; then echo "| Readers | $nskills skills grepped in $sklabel |"
  else echo "| Readers | no skills folder found: \`Read or written by\` is \`-\` for every row |"; fi
  echo "| Drift | $ndrift items |"
  echo "| Generated by | \`/map-repo\` at \`$commit\` |"
  } > "$tmp/result"
}

# Stable header: when the map differs from the existing file only in the commit it names (the map
# was committed together with other changes), keep the existing file as it is.
mkdir -p "$(dirname "$out")"
render "$commit"
if [ -f "$out" ]; then
  old=$(sed -n '3s/^Generated by `\/map-repo` at `\([^`]*\)`.*/\1/p' "$out")
  if [ -n "$old" ] && [ "$old" != "$commit" ]; then
    cp "$tmp/result" "$tmp/result.new"
    render "$old"
    if cmp -s "$tmp/result" "$out"; then commit=$old; else cp "$tmp/result.new" "$tmp/result"; fi
  fi
fi
cat "$tmp/result" > "$out"

echo "map-repo: wrote $out ($kind, $(getc rows) rows, $(getc carried) descriptions carried, $(getc new) to describe, $(getc dropped) dropped, $ndrift drift)"
if [ "$ndrift" -eq 0 ]; then echo "No drift."; else cat "$tmp/drift"; fi
exit 0
