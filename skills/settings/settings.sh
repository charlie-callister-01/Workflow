#!/bin/sh
# settings: resolve one setting for a repo from the Checks lines, then workflow-settings.md,
# then the toolbox defaults file, through policy.sh (the one resolver). See README.md.
# Usage: settings.sh <repo> get <key> [flow] [--source]
#        settings.sh <repo> in-force [--source]
# Exit: 0 done (an unset key prints nothing), 1 not a folder or not a git repo, 2 usage error.

set -u

here="$(cd "$(dirname "$0")" && pwd)"
POLICY_DIR=$here
. "$here/policy.sh"
tab=$(printf '\t')

usage() {
  echo "usage: settings.sh <repo> get <key> [flow] [--source]" >&2
  echo "       settings.sh <repo> in-force [--source]" >&2
  exit 2
}
die() { echo "settings: $*" >&2; exit 1; }

source_on=
# Walk the arguments once: options are consumed, every other word is re-queued as a positional.
argc=$#
while [ "$argc" -gt 0 ]; do
  a=$1; shift; argc=$((argc - 1))
  case "$a" in
    --source) source_on=1 ;;
    -*) usage ;;
    *) set -- "$@" "$a" ;;
  esac
done
n=$#
[ "$n" -ge 2 ] || usage
arg_repo=$1 cmd=$2 key=${3:-} flow=${4:-}
case "$cmd" in
  get) [ "$n" -ge 3 ] && [ "$n" -le 4 ] && [ -n "$key" ] || usage ;;
  in-force) [ "$n" -eq 2 ] || usage ;;
  *) usage ;;
esac

[ -d "$arg_repo" ] || die "not a folder: $arg_repo"
repo=$(git -C "$arg_repo" rev-parse --show-toplevel 2>/dev/null) || die "not a git repo: $arg_repo"

policy_load "$repo"

emit() { # $1 = value<TAB>source line
  v=${1%"$tab"*} s=${1##*"$tab"}
  [ -z "$2" ] || { [ -z "$v" ] || v=" $v"; }
  if [ -n "$source_on" ]; then printf '%s  (%s)\n' "$2$v" "$s"; else printf '%s\n' "$2$v"; fi
}

case "$cmd" in
  get)
    r=$(policy_resolve "$key" "$flow")
    [ -z "$r" ] || emit "$r" ""
    ;;
  in-force)
    keys=$( {
      printf '%s\n' "$policy_all" | awk -F "$tab" '$1 == "defaults"'
      printf '%s\n' "$policy_all" | awk -F "$tab" '$1 == "checks"'
      printf '%s\n' "$policy_all" | awk -F "$tab" '$1 == "settings" && $2 ~ /^pr\./'
      true; } | awk -F "$tab" '!seen[$2]++ { print $2 }' )
    set -f   # keys hold no glob characters, but never let a word expand
    for k in $keys; do
      r=$(policy_resolve "$k")
      [ -z "$r" ] || emit "$r" "$k:"
    done
    set +f
    ;;
esac
