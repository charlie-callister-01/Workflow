#!/bin/sh
# settings: resolve settings for a repo from the Checks lines, then workflow-settings.md,
# then the toolbox defaults file, through policy.sh (the one resolver), and check each value
# against the kind defaults.md declares for its key. See README.md.
# Usage: settings.sh <repo> get <key>... [--flow <flow>] [--source]
#        settings.sh <repo> in-force [--source]
#        settings.sh <repo> retired
# One key prints the bare value; several print "<key>: <value>" lines in the order asked.
# retired prints "<key>: <reason>" for each retired key (defaults.md, kind [retired]) the project still has; get refuses one (exit 2).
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
  echo "       settings.sh <repo> retired" >&2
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
  retired) [ "$#" -eq 0 ] && [ -z "$flow" ] || usage ;;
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

# The reason a key is retired: the text after "# [retired]" on its defaults.md line; nothing when it is not retired.
retired_reason() {
  [ -f "$here/defaults.md" ] || return 0
  awk -v k="$1" '
    { l = $0; sub(/\r$/, "", l) }
    index(l, "- " k ":") == 1 {
      i = index(l, "# [retired]")
      if (i) { r = substr(l, i + 11); sub(/^[ \t]+/, "", r); sub(/[ \t]+$/, "", r); print (r != "" ? r : "retired") }
      exit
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
      # More than 9 digits is refused before any comparison (it could overflow `test`).
      case "$ck_v" in *[!0-9]* | ??????????*) bad_setting "$ck_k" "$ck_what" "$ck_v" "$ck_s" ;; esac
      if [ -n "$ck_lo" ]; then
        [ "$ck_v" -lt "$ck_lo" ] 2>/dev/null; ck_a=$?
        [ "$ck_v" -gt "$ck_hi" ] 2>/dev/null; ck_b=$?
        # status 0 = out of range on that side; 1 = in range; anything else = the test itself failed.
        { [ "$ck_a" -eq 1 ] && [ "$ck_b" -eq 1 ]; } || bad_setting "$ck_k" "$ck_what" "$ck_v" "$ck_s"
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
# A key with no value anywhere is exit 2 when defaults.md is missing, or declares a kind for the key
# without a placeholder default (an older defaults.md, say, with the default blanked); a key whose default
# is a <...> placeholder (pr.track) or that declares no kind is simply unset.
unset_ok() { # unset_ok <key>: success when defaults.md gives the key a <...> placeholder default
  [ -f "$here/defaults.md" ] || return 1
  awk -v k="$1" '
    { l = $0; sub(/\r$/, "", l) }
    index(l, "- " k ":") == 1 { v = substr(l, length(k) + 4); sub(/^[ \t]+/, "", v); found = (substr(v, 1, 1) == "<"); exit }
    END { exit !found }' "$here/defaults.md"
}
get_checked() {
  reason=$(retired_reason "$1")
  [ -z "$reason" ] || { echo "retired setting: $1 no longer exists ($reason)" >&2; exit 2; }
  r=$(policy_resolve "$1" "$flow")
  d=$(kind_of "$1")
  kind=${d#declared"$tab"}
  if [ -z "$r" ]; then
    if [ ! -f "$here/defaults.md" ] || { [ -n "$kind" ] && ! unset_ok "$1"; }; then
      echo "no value for $1; is skills/settings/defaults.md installed?" >&2; exit 2
    fi
    got=
    return 0
  fi
  v=${r%"$tab"*} s=${r##*"$tab"}
  check_value "$1" "$v" "$s" "$kind"
  got=$r
}

case "$cmd" in
  get)
    set -f
    # Check every key first so a bad one prints nothing; then print in the order asked.
    # Each result is kept (checked_1, checked_2, ...) so nothing is resolved twice.
    i=0
    for k in "$@"; do
      get_checked "$k"; i=$((i + 1)); eval "checked_$i=\$got"
    done
    if [ "$#" -eq 1 ]; then
      [ -z "$checked_1" ] || emit "$checked_1" ""
    else
      i=0
      for k in "$@"; do
        i=$((i + 1)); eval "got=\$checked_$i"
        [ -n "$got" ] || got="${tab}unset"
        emit "$got" "$k:"
      done
    fi
    set +f
    ;;
  retired)
    # Every retired key in defaults.md that the project's Checks or settings file still has (any value).
    [ -f "$here/defaults.md" ] || exit 0
    for k in $(awk '{ sub(/\r$/, "") } /^- [^: ]*:.*# \[retired\]/ { sub(/^- /, ""); sub(/:.*/, ""); print }' "$here/defaults.md"); do
      printf '%s\n' "$policy_all" | awk -F "$tab" -v k="$k" '$1 != "defaults" && $2 == k { f = 1 } END { exit !f }' || continue
      printf '%s: %s\n' "$k" "$(retired_reason "$k")"
    done
    ;;
  in-force)
    keys=$( {
      printf '%s\n' "$policy_all" | awk -F "$tab" '$1 == "defaults"'
      printf '%s\n' "$policy_all" | awk -F "$tab" '$1 == "checks"'
      printf '%s\n' "$policy_all" | awk -F "$tab" '$1 == "settings" && $2 ~ /^pr\./'
      true; } | awk -F "$tab" '!seen[$2]++ { print $2 }' )
    set -f   # keys hold no glob characters, but never let a word expand
    for k in $keys; do
      [ -z "$(retired_reason "$k")" ] || continue   # a retired key is refused by get, so it is not in force
      r=$(policy_resolve "$k")
      [ -z "$r" ] || emit "$r" "$k:"
    done
    set +f
    ;;
esac
