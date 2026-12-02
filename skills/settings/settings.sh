#!/bin/sh
# settings: resolve one setting for a repo from the Checks lines, then workflow-settings.md,
# then the toolbox defaults file. See README.md.
# Usage: settings.sh <repo> get <key> [flow] [--source]
#        settings.sh <repo> in-force [--source]
# Exit: 0 done (an unset key prints nothing), 1 not a folder or not a git repo, 2 usage error.

set -u

here="$(cd "$(dirname "$0")" && pwd)"
defaults_file="$here/defaults.md"
tab=$(printf '\t')

usage() {
  echo "usage: settings.sh <repo> get <key> [flow] [--source]" >&2
  echo "       settings.sh <repo> in-force [--source]" >&2
  exit 2
}
die() { echo "settings: $*" >&2; exit 1; }

source_on=
n=0
for a in "$@"; do
  case "$a" in
    --source) source_on=1 ;;
    -*) usage ;;
    *) n=$((n + 1)); eval "p$n=\$a" ;;
  esac
done
[ "$n" -ge 2 ] || usage
arg_repo=$p1 cmd=$p2 key=${p3:-} flow=${p4:-}
case "$cmd" in
  get) [ "$n" -ge 3 ] && [ "$n" -le 4 ] && [ -n "$key" ] || usage ;;
  in-force) [ "$n" -eq 2 ] || usage ;;
  *) usage ;;
esac

[ -d "$arg_repo" ] || die "not a folder: $arg_repo"
repo=$(git -C "$arg_repo" rev-parse --show-toplevel 2>/dev/null) || die "not a git repo: $arg_repo"

# The lines of the Checks section: inline in AGENTS.md, or in docs/agents/checks.md when
# the section is one pointer line naming that file.
checks_lines() {
  agents="$repo/AGENTS.md"
  [ -f "$agents" ] || return 0
  sec=$(awk '
    { l = $0; sub(/\r$/, "", l) }
    /^## / { insec = (l ~ /^## Checks[ \t]*$/); next }
    insec && l ~ /[^ \t]/ { print l }
  ' "$agents")
  [ -n "$sec" ] || return 0
  if [ "$(printf '%s\n' "$sec" | wc -l | tr -d ' ')" -eq 1 ] && printf '%s\n' "$sec" | grep -q 'docs/agents/checks\.md'; then
    [ -f "$repo/docs/agents/checks.md" ] && cat "$repo/docs/agents/checks.md"
  else
    printf '%s\n' "$sec"
  fi
  return 0
}

# Normalise "- key: value" lines (the key is up to the first colon, no space needed after it) to "source<TAB>key<TAB>value". A value in backticks is taken
# between the first and last backtick; otherwise a trailing "  # comment" is dropped; a
# template placeholder such as "<unset>" becomes empty (and counts as unset).
parse() {
  awk -v src="$1" -v tab="$tab" '
    { line = $0; sub(/\r$/, "", line); sub(/^[-*][ \t]+/, "", line) }
    line ~ /^[A-Za-z0-9_.-]+:/ {
      k = line; sub(/:.*/, "", k)
      v = substr(line, length(k) + 2); sub(/^[ \t]+/, "", v)
      if (substr(v, 1, 1) == "`") { v = substr(v, 2); sub(/`[^`]*$/, "", v) }
      else { sub(/[ \t]+#.*$/, "", v); sub(/[ \t]+$/, "", v) }
      if (v ~ /^<.*>$/) v = ""
      print src tab k tab v
    }
  '
}

all=$( { checks_lines | parse checks
         [ -f "$repo/docs/agents/workflow-settings.md" ] && parse settings < "$repo/docs/agents/workflow-settings.md"
         [ -f "$defaults_file" ] && parse defaults < "$defaults_file"
         true; } )

# resolve <key> [flow]: prints "value<TAB>source" for the first source, in order, that has a
# non-empty value for key.flow, else key (in each file the first line for a key decides); prints nothing when unset everywhere.
resolve() {
  printf '%s\n' "$all" | awk -F "$tab" -v k="$1" -v f="${2:-}" -v tab="$tab" '
    { if (!(($1, $2) in seen)) { seen[$1, $2] = 1; val[$1, $2] = $3 } }
    END {
      n = split("checks settings defaults", S, " ")
      m = 0; if (f != "") C[++m] = k "." f; C[++m] = k
      for (i = 1; i <= n; i++) for (j = 1; j <= m; j++)
        if (val[S[i], C[j]] != "") { print val[S[i], C[j]] tab S[i]; exit }
    }'
}

emit() { # $1 = value<TAB>source line
  v=${1%"$tab"*} s=${1##*"$tab"}
  [ -z "$2" ] || { [ -z "$v" ] || v=" $v"; }
  if [ -n "$source_on" ]; then printf '%s  (%s)\n' "$2$v" "$s"; else printf '%s\n' "$2$v"; fi
}

case "$cmd" in
  get)
    r=$(resolve "$key" "$flow")
    [ -z "$r" ] || emit "$r" ""
    ;;
  in-force)
    keys=$( {
      [ -f "$defaults_file" ] && parse defaults < "$defaults_file"
      printf '%s\n' "$all" | awk -F "$tab" '$1 == "checks"'
      printf '%s\n' "$all" | awk -F "$tab" '$1 == "settings" && $2 ~ /^pr\./'
      true; } | awk -F "$tab" '!seen[$2]++ { print $2 }' )
    set -f   # keys hold no glob characters, but never let a word expand
    for k in $keys; do
      r=$(resolve "$k")
      [ -z "$r" ] || emit "$r" "$k:"
    done
    set +f
    ;;
esac
