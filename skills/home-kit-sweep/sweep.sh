#!/bin/sh
# sweep (the home kit body; a home's scripts/sweep is a thin caller): one read-only table over every repo in the registry (home included): clone state, branch,
# dirty files, behind/ahead of origin/<main>, open PRs, and how far its seed is behind the toolbox.
# Usage: sh sweep.sh --home <home> [--no-fetch]   (--home first: the home repo, its AGENTS.md registry and settings; sibling kit folders are found beside this one)
# Never changes a repo, branch or file; the only network use is `git fetch` and the PR count.
# Test hooks (env): SWEEP_REGISTRY_FILE (a registry list
# output instead of the real one), SWEEP_REPO_FACTS (a repo-facts script stand-in), SWEEP_TOOLBOX.
# Exit: 0 done, 1 bad use, 2 registry failure.
set -u
export MSYS_NO_PATHCONV=1 GIT_TERMINAL_PROMPT=0
winpwd() { pwd -W 2>/dev/null || pwd; }
me=$(cd "$(dirname "$0")" && winpwd)
kitskills=$(cd "$me/.." && winpwd)
[ "${1:-}" = --home ] && [ -n "${2:-}" ] || { echo "sweep: usage: sweep.sh --home <home> [--no-fetch]" >&2; exit 1; }
home=$(cd "$2" && winpwd) || { echo "sweep: no such home: $2" >&2; exit 1; }
shift 2
tmpd=$(mktemp -d) && tmpd=$(cd "$tmpd" && winpwd) || exit 2
trap 'rm -rf "$tmpd"' EXIT
trap 'exit 130' INT TERM

bad() { echo "sweep: $*" >&2; echo "usage: sweep.sh --home <home> [--no-fetch]" >&2; exit 1; }
fetch=1
for a in "$@"; do
  case $a in --no-fetch) fetch= ;; *) bad "unknown argument $a" ;; esac
done

# setting <repo> <key>: the value from the repo's settings file (trailing comment ignored), else nothing
setting() { sed -n "s/^- $2: *\\([^ #]*\\).*/\\1/p" "$1/docs/agents/workflow-settings.md" 2> /dev/null | head -n 1 | tr -d '\r'; }

facts=${SWEEP_REPO_FACTS:-$kitskills/repo-facts/repo-facts.sh}

# the toolbox clone: workflow_repo from home's settings (a trailing "(comment)" dropped), else ../Workflow
tb=${SWEEP_TOOLBOX:-}
if [ -z "$tb" ]; then
  tb=$(sed -n 's/^- workflow_repo: *\([^ #(]*\).*/\1/p' "$home/docs/agents/workflow-settings.md" 2> /dev/null | head -n 1 | tr -d '\r')
  tb=${tb:-../Workflow}
  case $tb in /* | [A-Za-z]:*) ;; *) tb=$home/$tb ;; esac
fi
tbtop=$(cd "$tb" 2> /dev/null && git rev-parse --show-toplevel 2> /dev/null) || tbtop=
[ -z "$fetch" ] || [ -z "$tbtop" ] || git -C "$tbtop" fetch --quiet > /dev/null 2>&1 || true

reg=$tmpd/reg
if [ -n "${SWEEP_REGISTRY_FILE:-}" ]; then
  cat "$SWEEP_REGISTRY_FILE" > "$reg" 2> "$tmpd/regerr"
else
  (unset MSYS_NO_PATHCONV; sh "$kitskills/repos-registry/repos-registry.sh" list "$home/AGENTS.md") > "$reg" 2> "$tmpd/regerr"
fi || { echo "sweep: registry: $(cat "$tmpd/regerr")" >&2; exit 2; }

rows=$tmpd/rows
printf 'repo\tclone\tbranch\tdirty\tbehind\tahead\tPRs\tseed\n' > "$rows"

sed 's/\r$//' "$reg" | while IFS="$(printf '\t')" read -r name path url kind what short; do
  [ -n "$name" ] || continue
  label=$name
  gpath=$(cygpath -m "$path" 2> /dev/null) || gpath=$path   # git.exe needs a Windows path under Git Bash
  [ -z "${short:-}" ] || [ "$short" = - ] || label="$short $name"
  if ! git -C "$gpath" rev-parse --git-dir > /dev/null 2>&1; then
    printf '%s\tmissing: git clone %s %s\t-\t-\t-\t-\t-\t-\n' "$label" "$url" "$path" >> "$rows"
    continue
  fi
  clone=ok
  if [ -n "$fetch" ] && ! git -C "$gpath" fetch --quiet > /dev/null 2>&1; then clone="ok, fetch: failed"; fi

  branch=$(git -C "$gpath" symbolic-ref --short -q HEAD) || branch=detached
  dirty=$(git -C "$gpath" status --porcelain 2> /dev/null | awk 'END { print NR }')
  main=$(setting "$gpath" main_branch); main=${main:-main}
  behind='?' ahead='?'
  if git -C "$gpath" rev-parse -q --verify "refs/remotes/origin/$main" > /dev/null 2>&1; then
    counts=$(git -C "$gpath" rev-list --left-right --count "origin/$main...HEAD" 2> /dev/null | tr '\t' ' ')
    [ -z "$counts" ] || { behind=${counts%% *}; ahead=${counts##* }; }
  fi

  prs='?'
  if p=$(sh "$facts" "$gpath" prs 2> /dev/null); then
    v=$(printf '%s\n' "$p" | sed -n 's/^prs: *\([0-9?][0-9]*\).*/\1/p' | head -n 1)
    [ -z "$v" ] || prs=$v
  fi

  # seed: toolbox commits since the repo's workflow_version that touch templates/, presets/, platforms/
  seed=-
  top=$(git -C "$gpath" rev-parse --show-toplevel 2> /dev/null)
  ver=$(setting "$gpath" workflow_version)
  if [ -n "$ver" ] && [ -n "$tbtop" ] && [ "$top" != "$tbtop" ]; then
    if git -C "$tbtop" rev-parse -q --verify "$ver^{commit}" > /dev/null 2>&1 &&
       git -C "$tbtop" rev-parse -q --verify refs/remotes/origin/main > /dev/null 2>&1; then
      cnt=$(git -C "$tbtop" rev-list --count "$ver..origin/main" -- templates presets platforms 2> /dev/null) || cnt=
      if [ -z "$cnt" ]; then seed='?'; elif [ "$cnt" = 0 ]; then seed=current; else seed="$cnt behind"; fi
    else
      seed='?'
    fi
  elif [ -n "$ver" ] && [ -z "$tbtop" ]; then
    seed='?'
  fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$label" "$clone" "$branch" "$dirty" "$behind" "$ahead" "$prs" "$seed" >> "$rows"
done

# aligned table: pad every column but the last to its widest cell
awk -F'\t' '
  { for (i = 1; i <= NF; i++) { cell[NR, i] = $i; if (length($i) > w[i]) w[i] = length($i) } nf = NF; nr = NR }
  END { for (r = 1; r <= nr; r++) { line = ""
          for (i = 1; i <= nf; i++) line = line (i < nf ? sprintf("%-" w[i] "s  ", cell[r, i]) : cell[r, i])
          print line } }' "$rows"
