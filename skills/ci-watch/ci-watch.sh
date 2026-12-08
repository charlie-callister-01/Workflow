#!/bin/sh
# ci-watch: one blocking run that waits for a PR's checks and prints the result. See README.md.
#
# Usage: sh ci-watch.sh <path> [<pr>]
# Prints exactly one of:
#   ci: pass
#   ci: fail                  then one "check: <name>" line per failing check and the first failing
#                             check's log tail (or "log: <url>" when there is no log to read)
#   ci: pending (timed out after <n>m)                         or "(timed out after <n>m, no checks registered)"
#   ci: none
# Exit codes: 0 a result was printed; 2 usage error or a bad setting (stderr names the key and value);
# 3 platform problem (stdout: one "? (<why>)" line).
# Settings: ship.ci_watch (auto|on|off), ship.ci_grace (seconds), ship.ci_timeout (minutes).
# The poll interval is 15 s; CI_WATCH_INTERVAL (seconds) overrides it, for tests.
# Needs POSIX sh, awk and sed, plus the platform and settings folders next to this one.

set -u
[ $# -ge 1 ] && [ $# -le 2 ] || { echo "usage: sh ci-watch.sh <path> [<pr>]" >&2; exit 2; }
repo=$1 pr=${2:-}
[ -d "$repo" ] || { echo "usage: sh ci-watch.sh <path> [<pr>]" >&2; exit 2; }
repo=$(cd "$repo" && pwd)

here="$(cd "$(dirname "$0")" && pwd)"
platform_sh="$here/../platform/platform.sh"
settings_sh="$here/../settings/settings.sh"
platform() { sh "$platform_sh" "$repo" "$@"; }

tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
trap 'exit 130' INT TERM
rows="$tmp/rows"

# Settings: read and checked in one call by the settings module (kinds and defaults are in
# skills/settings/defaults.md; a bad or missing value is its exit 2 and its message, passed on).
# ship.ci_tries is read by /open-pr, but a bad one is refused here too, before a watch starts.
ship=$(sh "$settings_sh" "$repo" get ship.ci_watch ship.ci_grace ship.ci_timeout ship.ci_tries 2> "$tmp/set.err") || { cat "$tmp/set.err" >&2; exit 2; }
mode=$(printf '%s\n' "$ship" | sed -n 's/^ship\.ci_watch: //p')
grace=$(printf '%s\n' "$ship" | sed -n 's/^ship\.ci_grace: //p')
timeout_min=$(printf '%s\n' "$ship" | sed -n 's/^ship\.ci_timeout: //p')
# A key an older defaults.md lacks has no kind, so the settings module lets it through empty: refuse it here.
for pair in ship.ci_watch:"$mode" ship.ci_grace:"$grace" ship.ci_timeout:"$timeout_min"; do
  [ -n "${pair#*:}" ] || { echo "no value for ${pair%%:*}; is skills/settings/defaults.md installed?" >&2; exit 2; }
done
interval=${CI_WATCH_INTERVAL:-15}
case "$interval" in ''|*[!0-9]*) echo "bad setting: CI_WATCH_INTERVAL must be a whole number of seconds, got '$interval'" >&2; exit 2 ;; esac

if [ "$mode" = off ]; then echo "ci: none"; exit 0; fi

# The PR: given, else the open PR of the current branch.
if [ -z "$pr" ]; then
  branch=$(git -C "$repo" branch --show-current 2>/dev/null)
  [ -n "$branch" ] || { echo "? (no branch checked out and no PR number given)"; exit 3; }
  state=$(platform pr_state "$branch") || { echo "$state"; exit 3; }
  set -- $state   # the platform module's answer: first word open, merged, closed or none (a "?" line was passed on above)
  case "$1" in
    open) pr=${2#"#"} ;;
    *) echo "? (no open PR for $branch)"; exit 3 ;;
  esac
fi

start=$(date +%s)
seen=
while :; do
  platform ci_checks "$pr" > "$rows" || { cat "$rows"; exit 3; }
  waited=$(( $(date +%s) - start ))
  total=$(awk 'END { print NR }' "$rows")
  pending=$(awk -F '\t' '$1 == "pending" { n++ } END { print n + 0 }' "$rows")
  [ "$total" -eq 0 ] || seen=1
  if [ "$total" -gt 0 ] && [ "$pending" -eq 0 ]; then break; fi
  if [ "$total" -eq 0 ] && [ "$mode" = auto ] && [ "$waited" -ge "$grace" ]; then echo "ci: none"; exit 0; fi
  if [ "$waited" -ge $(( timeout_min * 60 )) ]; then
    none_note=; [ -n "$seen" ] || none_note=", no checks registered"
    echo "ci: pending (timed out after $(( waited / 60 ))m$none_note)"; exit 0
  fi
  sleep "$interval"
done

fails=$(awk -F '\t' '$1 == "fail" { n++ } END { print n + 0 }' "$rows")
if [ "$fails" -eq 0 ]; then echo "ci: pass"; exit 0; fi

echo "ci: fail"
awk -F '\t' '$1 == "fail" { print "check: " $2 }' "$rows"
link=$(awk -F '\t' '$1 == "fail" && $3 != "" { print $3; exit }' "$rows")
if [ -n "$link" ]; then
  if log=$(platform ci_log "$link") && [ -n "$log" ]; then printf '%s\n' "$log"; else echo "log: $link"; fi
fi
exit 0
