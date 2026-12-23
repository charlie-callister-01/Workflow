#!/bin/sh
# doc-check: two checks over a repo's live docs. See README.md for the interface.
#
# Usage (from inside the repo, any folder):
#   sh doc-check.sh links [<path>]    relative markdown links in live docs resolve (anchors ignored)
#   sh doc-check.sh names <term>...   live-doc lines that still mention a term (fixed string)
#   sh doc-check.sh placeholders <file>...   `{{name}}` placeholders left in exactly those files
# Output: one line per finding, `<file>:<line>: <detail>`, paths relative to the repo root.
# Exit codes: 0 clean; 1 something found; 2 usage error or not in a git repo.
# Reads only. Needs POSIX sh, awk, sed and git.

set -u

usage() {
  echo "usage: sh doc-check.sh links [<path>] | names <term>... | placeholders <file>..." >&2
  exit 2
}

[ $# -ge 1 ] || usage
cmd=$1; shift
case "$cmd" in
  links) [ $# -le 1 ] || usage ;;
  names) [ $# -ge 1 ] || usage ;;
  placeholders) [ $# -ge 1 ] || usage ;;
  *) usage ;;
esac

# placeholders checks exactly the files it is given (no live-docs set, no git repo needed):
# every {{...}} left in them, one `<file>:<line>: {{name}}` line each. Paths print as given.
if [ "$cmd" = placeholders ]; then
  for f in "$@"; do
    [ -f "$f" ] || { echo "doc-check: no such file: $f" >&2; exit 2; }
  done
  out=$(for f in "$@"; do
    awk -v f="$f" '{
      s = $0
      while (match(s, /\{\{[^{}]*\}\}/)) {
        print f ":" NR ": " substr(s, RSTART, RLENGTH)
        s = substr(s, RSTART + RLENGTH)
      }
    }' "$f"
  done)
  [ -z "$out" ] && exit 0
  printf '%s\n' "$out"
  exit 1
fi

settings_sh="$(cd "$(dirname "$0")" && pwd)/../settings/settings.sh"
[ -f "$settings_sh" ] || { echo "doc-check: settings module not found: $settings_sh" >&2; exit 2; }
root=$(git rev-parse --show-toplevel 2> /dev/null) || { echo "doc-check: not inside a git repo" >&2; exit 2; }
cd "$root" || exit 2

tmp=$(mktemp -d) || exit 2
trap 'rm -rf "$tmp"' EXIT
trap 'exit 130' INT TERM

# The one definition of live docs: tracked markdown, minus the LOG file (log_file setting) and
# any archive/ folder. One path per line, relative to the repo root.
log=$(sh "$settings_sh" "$root" get log_file 2> /dev/null)
[ -n "$log" ] || log=docs/LOG.md
git ls-files -z -- '*.md' '*.MD' 2> /dev/null | tr '\0' '\n' | awk -v logf="$log" '
  $0 == logf { next }
  $0 ~ /(^|\/)archive\// { next }
  { print }' > "$tmp/live"

found=0

case "$cmd" in
  names)
    : >"$tmp/pat"
    for t in "$@"; do printf '%s\n' "$t" >> "$tmp/pat"; done
    while IFS= read -r f; do
      [ -f "$f" ] || continue
      grep -nFf "$tmp/pat" -- "$f" 2> /dev/null | sed "s|^\([0-9]*\):|$(printf '%s' "$f" | sed 's/[|&\\]/\\&/g'):\1: |"
    done < "$tmp/live" > "$tmp/found"
    ;;
  links)
    only=${1:-}
    only=${only#./}; only=${only%/}
    while IFS= read -r f; do
      [ -f "$f" ] || continue
      if [ -n "$only" ]; then
        case "$f" in "$only"|"$only"/*) ;; *) continue ;; esac
      fi
      dir=$(dirname "$f")
      # One tab-separated row per link outside code fences: line, target.
      awk '
        /^[ \t]*(```|~~~)/ { fence = !fence; next }
        fence { next }
        {
          s = $0
          gsub(/`[^`]*`/, "", s)   # link syntax inside an inline code span is text, not a link
          while (match(s, /\]\([^)]*\)/)) {
            t = substr(s, RSTART + 2, RLENGTH - 3)
            s = substr(s, RSTART + RLENGTH)
            sub(/^</, "", t); sub(/>.*$/, "", t)
            sub(/[ \t]+".*$/, "", t)
            print NR "\t" t
          }
        }' "$f" | while IFS="$(printf '\t')" read -r n t; do
        case "$t" in
          ""|"#"*|*://*|mailto:*|tel:*|data:*) continue ;;
        esac
        t=${t%%#*}; t=${t%%\?*}
        [ -n "$t" ] || continue
        case "$t" in
          /*) p=".$t" ;;
          *) p="$dir/$t" ;;
        esac
        [ -e "$p" ] || printf '%s:%s: broken link: %s\n' "$f" "$n" "$t"
      done
    done < "$tmp/live" > "$tmp/found"
    ;;
esac

if [ -s "$tmp/found" ]; then
  cat "$tmp/found"
  exit 1
fi
exit 0
