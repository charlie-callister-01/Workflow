#!/bin/sh
# machine-inventory (the home kit body; a home's scripts/machine-inventory is a thin caller): write machines/<machine>.md, a snapshot of what this machine has (tools with
# versions and paths, installed skills) and lacks, and commit it straight to main through
# the kit's main-commit (like inbox/). One file per machine, replaced on every run.
# Usage: sh machine-inventory.sh --home <home> [--no-commit | --due]   (--home first: the home repo; machines/, .agents/skills, docs/agents/workflow-settings.md are read from it; --no-commit: write the file, no commit)
#   --due: read-only; prints `inventory: stale (N days)` when machines/<machine>.md on main is over 30 days old
#   (its `- date:` line, else its last commit), `inventory: missing` when absent, else nothing; exit 0; never commits.
# Prints: with a commit, main-commit's line (pushed | queued: <reason> | unchanged); else the file path.
# Test hooks (env): INVENTORY_MACHINE, INVENTORY_PATH
# (where tools are looked up instead of PATH). Exit: 0 done, 1 bad use, 2 failure.
set -u
export MSYS_NO_PATHCONV=1 GIT_TERMINAL_PROMPT=0
winpwd() { pwd -W 2>/dev/null || pwd; }
kitskills=$(cd "$(dirname "$0")/.." && winpwd)
[ "${1:-}" = --home ] && [ -n "${2:-}" ] || { echo "machine-inventory: usage: machine-inventory.sh --home <home> [--no-commit | --due]" >&2; exit 1; }
home=$(cd "$2" && winpwd) || { echo "machine-inventory: no such home: $2" >&2; exit 1; }
shift 2
tmpd=$(mktemp -d) && tmpd=$(cd "$tmpd" && winpwd) || exit 2
trap 'rm -rf "$tmpd"' EXIT
trap 'exit 130' INT TERM

commit=1 due=
for a in "$@"; do
  case $a in
    --no-commit) commit= ;;
    --due) due=1 ;;
    *) echo "machine-inventory: unknown argument $a" >&2; echo "usage: machine-inventory [--no-commit | --due]" >&2; exit 1 ;;
  esac
done

machine=${INVENTORY_MACHINE:-$(hostname)}
machine=$(printf '%s' "$machine" | tr -d '\r' | tr 'A-Z' 'a-z' | tr -c 'a-z0-9-' '-')
[ -n "$machine" ] || machine=unknown
file=machines/$machine.md
toolpath=${INVENTORY_PATH:-$PATH}

# --due: say when the file is missing or over 30 days old; read-only, never commits
if [ -n "$due" ]; then
  br=$(sed -n 's/^- main_branch: *\([^ #]*\).*/\1/p' "$home/docs/agents/workflow-settings.md" 2> /dev/null | head -n 1)
  br=${br:-main}
  ref=
  for r in "refs/heads/$br" "refs/remotes/origin/$br"; do
    if git -C "$home" cat-file -e "$r:$file" 2> /dev/null; then ref=$r; break; fi
  done
  if [ -z "$ref" ]; then echo "inventory: missing"; exit 0; fi
  d=$(git -C "$home" cat-file -p "$ref:$file" | tr -d '\r' | sed -n 's/^- date: *\([0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]\).*/\1/p' | head -n 1)
  [ -n "$d" ] || d=$(git -C "$home" log -1 --format=%cs "$ref" -- "$file" 2> /dev/null)
  [ -n "$d" ] || exit 0
  age=$(( ($(date +%s) - $(date -d "$d" +%s)) / 86400 )) || exit 0
  [ "$age" -le 30 ] || echo "inventory: stale ($age days)"
  exit 0
fi

tools="git gh az claude node npm python dotnet pwsh jq sh"
have=$tmpd/have missing=$tmpd/missing
: > "$have"; : > "$missing"

for t in $tools; do
  p=$(PATH=$toolpath command -v "$t" 2> /dev/null) || p=
  case $p in /* | [A-Za-z]:*) ;; *) p= ;; esac
  v=
  if [ "$t" = python ]; then case $p in *WindowsApps*) echo "python (Store stub)" >> "$missing"; continue ;; esac; fi
  [ -z "$p" ] || v=$(PATH=$toolpath "$p" --version 2> /dev/null < /dev/null | tr -d '\r' | head -n 1 | sed 's/  */ /g')
  if [ "$t" = python ] && [ -n "$p" ]; then
    if [ -z "$v" ]; then echo "python (Store stub)" >> "$missing"; continue; fi
  fi
  if [ -z "$p" ]; then echo "$t" >> "$missing"; continue; fi
  echo "- $t: ${v:-version unknown} ($p)" >> "$have"
done

# skills_in <folder>: one "- name" line per skill folder with a SKILL.md, with [wf] when its description has the stamp
skills_in() {
  found=
  for d in "$1"/*/; do
    [ -f "${d}SKILL.md" ] || continue
    found=1
    n=$(basename "$d")
    if sed 's/\r$//' "${d}SKILL.md" | grep -q '^description:.*\[wf\]'; then echo "- $n [wf]"; else echo "- $n"; fi
  done
  [ -n "$found" ] || echo "- (none)"
}

out=$tmpd/inventory.md
{
  echo "# Machine inventory: $machine"
  echo
  echo "- machine: $machine"
  echo "- date: $(date +%Y-%m-%d)"
  echo "- OS: $(uname -a 2> /dev/null | tr -d '\r')"
  echo
  echo "## Tools"
  echo
  cat "$have"
  echo
  echo "## Skills"
  echo
  echo "Home (.agents/skills):"
  echo
  skills_in "$home/.agents/skills"
  echo
  echo "User (~/.claude/skills):"
  echo
  skills_in "${HOME:-/nonexistent}/.claude/skills"
  echo
  echo "## Not installed"
  echo
  if [ -s "$missing" ]; then sed 's/^/- /' "$missing"; else echo "- (nothing missing)"; fi
} > "$out" || { echo "machine-inventory: cannot write the inventory" >&2; exit 2; }

if [ -z "$commit" ]; then
  mkdir -p "$home/machines" && cp "$out" "$home/$file" || { echo "machine-inventory: cannot write $file" >&2; exit 2; }
  echo "wrote $file (not committed)"
  exit 0
fi

sh "$kitskills/home-kit-main-commit/main-commit.sh" --home "$home" replace "$file" "$out" -m "chore(machines): inventory $machine" || exit 2
