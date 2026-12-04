#!/bin/sh
# policy: the one body that resolves a setting for a repo (Checks lines, then
# docs/agents/workflow-settings.md, then defaults.md), reading lines through parse.awk.
# Run it:     sh policy.sh <repo> get <key> [flow]
# Source it:  . "$(dirname "$0")/policy.sh"   (defines functions, does nothing on load)
#   policy_get <repo-top> <key> [flow]   print the resolved value, nothing when unset
#   policy_load <repo-top>               read all sources into $policy_all
#   policy_resolve <key> [flow]          print "value<TAB>source" from $policy_all
#   policy_guarded_branch <repo-top>     print the branch to guard; return 1 when none is found
#                                        (origin/HEAD, else main_branch, else main, else master)
# parse.awk and defaults.md are found in this script's folder: $POLICY_DIR if set, else the
# folder of $0 (right for a hook or a script that sits next to it). A missing defaults.md is
# skipped, so a copy without it still resolves Checks and workflow-settings.
# Run mode: exit 0 done (an unset key prints nothing), 1 not a folder or not a git repo, 2 usage error,
# 3 guarded-branch found no main branch (prints nothing; stderr says why).
# See README.md.

policy_tab=$(printf '\t')
[ -n "${POLICY_DIR:-}" ] || POLICY_DIR=$(cd "$(dirname "$0")" && pwd)

# The lines of the Checks section: inline in AGENTS.md, or in docs/agents/checks.md when
# the section is one pointer line naming that file.
policy_checks_lines() { # $1 = repo top
  agents="$1/AGENTS.md"
  [ -f "$agents" ] || return 0
  sec=$(awk '
    { l = $0; sub(/\r$/, "", l) }
    /^## / { insec = (l ~ /^## Checks[ \t]*$/); next }
    insec && l ~ /[^ \t]/ { print l }
  ' "$agents")
  [ -n "$sec" ] || return 0
  if [ "$(printf '%s\n' "$sec" | wc -l | tr -d ' ')" -eq 1 ] && printf '%s\n' "$sec" | grep -q 'docs/agents/checks\.md'; then
    [ -f "$1/docs/agents/checks.md" ] && cat "$1/docs/agents/checks.md"
  else
    printf '%s\n' "$sec"
  fi
  return 0
}

# Normalise "- key: value" lines to "source<TAB>key<TAB>value" with the shared line rule in parse.awk.
policy_parse() { awk -v src="$1" -f "$POLICY_DIR/parse.awk"; }

policy_load() { # $1 = repo top
  policy_all=$( { policy_checks_lines "$1" | policy_parse checks
                  [ -f "$1/docs/agents/workflow-settings.md" ] && policy_parse settings < "$1/docs/agents/workflow-settings.md"
                  [ -f "$POLICY_DIR/defaults.md" ] && policy_parse defaults < "$POLICY_DIR/defaults.md"
                  true; } )
}

# policy_resolve <key> [flow]: prints "value<TAB>source" for the first source, in order, that has a
# non-empty value for key.flow, else key (in each file the first line for a key decides); prints nothing when unset everywhere.
policy_resolve() {
  printf '%s\n' "$policy_all" | awk -F "$policy_tab" -v k="$1" -v f="${2:-}" -v tab="$policy_tab" '
    { if (!(($1, $2) in seen)) { seen[$1, $2] = 1; val[$1, $2] = $3 } }
    END {
      n = split("checks settings defaults", S, " ")
      m = 0; if (f != "") C[++m] = k "." f; C[++m] = k
      for (i = 1; i <= n; i++) for (j = 1; j <= m; j++)
        if (val[S[i], C[j]] != "") { print val[S[i], C[j]] tab S[i]; exit }
    }'
}

policy_get() { # $1 = repo top, $2 = key, $3 = flow (optional)
  policy_load "$1"
  policy_r=$(policy_resolve "$2" "${3:-}")
  [ -z "$policy_r" ] || printf '%s\n' "${policy_r%"$policy_tab"*}"
}

# policy_guarded_branch <repo-top>: print the branch to guard, or return 1 (no main branch found).
# Order (P3-a decision 3): origin/HEAD, else the main_branch setting (taken as written), else
# main, else master (a remote-tracking branch, a local branch, or the unborn branch HEAD is on).
policy_guarded_branch() {
  pg_b=$(git -C "$1" symbolic-ref --short -q refs/remotes/origin/HEAD 2> /dev/null)
  pg_b=${pg_b#origin/}
  [ -n "$pg_b" ] || pg_b=$(policy_get "$1" main_branch)
  if [ -z "$pg_b" ]; then
    pg_head=$(git -C "$1" symbolic-ref --short -q HEAD 2> /dev/null)
    for pg_c in main master; do
      if git -C "$1" show-ref --verify --quiet "refs/remotes/origin/$pg_c" \
        || git -C "$1" show-ref --verify --quiet "refs/heads/$pg_c" \
        || { [ "$pg_head" = "$pg_c" ] && ! git -C "$1" rev-parse -q --verify HEAD > /dev/null 2>&1; }; then
        pg_b=$pg_c; break
      fi
    done
  fi
  [ -n "$pg_b" ] || return 1
  printf '%s\n' "$pg_b"
}

policy_main() {
  if [ "$#" -eq 2 ] && [ "$2" = guarded-branch ]; then
    [ -d "$1" ] || { echo "policy: not a folder: $1" >&2; return 1; }
    policy_top=$(git -C "$1" rev-parse --show-toplevel 2> /dev/null) || { echo "policy: not a git repo: $1" >&2; return 1; }
    policy_guarded_branch "$policy_top" || { echo "policy: no main branch found (no origin/HEAD, main_branch setting, main or master)" >&2; return 3; }
    return 0
  fi
  if [ "$#" -lt 3 ] || [ "$2" != get ] || [ "$#" -gt 4 ] || [ -z "$3" ]; then
    echo "usage: policy.sh <repo> get <key> [flow] | policy.sh <repo> guarded-branch" >&2
    return 2
  fi
  [ -d "$1" ] || { echo "policy: not a folder: $1" >&2; return 1; }
  policy_top=$(git -C "$1" rev-parse --show-toplevel 2> /dev/null) || { echo "policy: not a git repo: $1" >&2; return 1; }
  policy_get "$policy_top" "$3" "${4:-}"
}

# Run mode only when this file is the script: a sourcing script keeps its own $0.
case "${0##*/}" in
  policy.sh) policy_main "$@"; exit $? ;;
esac
