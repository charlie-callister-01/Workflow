#!/bin/sh
# settings: resolve settings for a repo from the Checks lines, then workflow-settings.md,
# then the toolbox defaults file, through policy.sh (the one resolver), and check each value
# against the kind defaults.md declares for its key. See README.md.
# Usage: settings.sh <repo> get <key>... [--flow <flow>] [--source]
#        settings.sh <repo> in-force [--source]
# One key prints the bare value; several print "<key>: <value>" lines in the order asked.
# Exit: 0 done (an unset key prints nothing), 1 not a folder or not a git repo, 2 usage error,
# a bad value ("bad setting: ...") or no value anywhere ("no value for ...").

set -u

here="$(cd "$(dirname "$0")" && pwd)"
POLICY_DIR=$here
. "$here/policy.sh"
tab=$(printf '\t')

usage() {
  echo "usage: settings.sh <repo> get <key>... [--flow <flow>] [--source]" >&2
  echo "       settings.sh <repo> in-force [--source]" >&2
  exit 2
}
die() { echo "settings: $*" >&2; exit 1; }

source_on= flow=
# Walk the arguments once: options are consumed, every other word is re-queued as a positional.
argc=$#
while [ "$argc" -gt 0 ]; do
  a=$1; shift; argc=$((argc - 1))
  case "$a" in
    --source) source_on=1 ;;
    --flow) [ "$argc" -gt 0 ] || usage; flow=$1; shift; argc=$((argc - 1)) ;;
    -*) usage ;;
    *) set -- "$@" "$a" ;;
  esac
done
n=$#
[ "$n" -ge 2 ] || usage
arg_repo=$1 cmd=$2
shift 2
case "$cmd" in
  get) [ "$#" -ge 1 ] || usage ;;
  in-force) [ "$#" -eq 0 ] && [ -z "$flow" ] || usage ;;
  *) usage ;;
esac

[ -d "$arg_repo" ] || die "not a folder: $arg_repo"
repo=$(git -C "$arg_repo" rev-parse --show-toplevel 2>/dev/null) || die "not a git repo: $arg_repo"

policy_load "$repo"

emit() { # $1 = value<TAB>source line, $2 = key prefix ("<key>:" or empty)
  v=${1%"$tab"*} s=${1##*"$tab"}
  [ -z "$2" ] || { [ -z "$v" ] || v=" $v"; }
  if [ -n "$source_on" ]; then printf '%s  (%s)\n' "$2$v" "$s"; else printf '%s\n' "$2$v"; fi
}

# The kind defaults.md declares for a key: the first bracket of its comment. Prints "declared<TAB>kind"
# when defaults.md has a line for the key (kind empty when it has no bracket), nothing otherwise.
kind_of() {
  [ -f "$here/defaults.md" ] || return 0
  awk -v k="$1" -v tab="$tab" '
    { l = $0; sub(/\r$/, "", l) }
    index(l, "- " k ":") == 1 {
      kind = ""; i = index(l, "# [")
      if (i) { s = substr(l, i + 3); j = index(s, "]"); if (j) kind = substr(s, 1, j - 1) }
      print "declared" tab kind; exit
    }' "$here/defaults.md"
}

bad_setting() { echo "bad setting: $1 must be $2, got '$3' (from $4)" >&2; exit 2; } # key what value source

# check_value <key> <value> <source> <kind>: exit 2 when the value breaks the kind.
check_value() {
  ck_k=$1 ck_v=$2 ck_s=$3 ck_kind=$4
  case "$ck_kind" in
    '' | text) ;;
    paths)
      for ck_p in $ck_v; do
        case "$ck_p" in
          /* | [A-Za-z]:* | .. | ../* | */../* | */.. ) bad_setting "$ck_k" "space-separated relative paths" "$ck_v" "$ck_s" ;;
        esac
      done ;;
    n | n\ *)
      ck_lo= ck_hi=
      case "$ck_kind" in n\ *) ck_range=${ck_kind#n }; ck_lo=${ck_range%%..*}; ck_hi=${ck_range#*..} ;; esac
      ck_what="a whole number"
      [ -z "$ck_lo" ] || ck_what="a whole number from $ck_lo to $ck_hi"
      case "$ck_v" in *[!0-9]*) bad_setting "$ck_k" "$ck_what" "$ck_v" "$ck_s" ;; esac
      if [ -n "$ck_lo" ] && { [ "$ck_v" -lt "$ck_lo" ] || [ "$ck_v" -gt "$ck_hi" ]; }; then
        bad_setting "$ck_k" "$ck_what" "$ck_v" "$ck_s"
      fi ;;
    *\|*)
      ck_ok=
      ck_rest=$ck_kind
      while :; do
        ck_item=${ck_rest%%|*}
        [ "$ck_item" != "$ck_v" ] || ck_ok=1
        case "$ck_rest" in *\|*) ck_rest=${ck_rest#*|} ;; *) break ;; esac
      done
      if [ -z "$ck_ok" ]; then
        ck_what=$(printf '%s' "$ck_kind" | sed 's/|/, /g; s/\(.*\), /\1 or /')
        bad_setting "$ck_k" "$ck_what" "$ck_v" "$ck_s"
      fi ;;
  esac
}

# get_checked <key>: sets $got to "value<TAB>source" after the checks, or exits 2.
get_checked() {
  r=$(policy_resolve "$1" "$flow")
  d=$(kind_of "$1")
  if [ -z "$r" ]; then
    if [ -z "$d" ] && [ ! -f "$here/defaults.md" ]; then
      echo "no value for $1; is skills/settings/defaults.md installed?" >&2; exit 2
    fi
    got=
    return 0
  fi
  v=${r%"$tab"*} s=${r##*"$tab"}
  check_value "$1" "$v" "$s" "${d#declared"$tab"}"
  got=$r
}

case "$cmd" in
  get)
    set -f
    # Check every key first so a bad one prints nothing; then print in the order asked.
    for k in "$@"; do get_checked "$k"; done
    if [ "$#" -eq 1 ]; then
      get_checked "$1"
      [ -z "$got" ] || emit "$got" ""
    else
      for k in "$@"; do
        get_checked "$k"
        [ -n "$got" ] || got="${tab}unset"
        emit "$got" "$k:"
      done
    fi
    set +f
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
