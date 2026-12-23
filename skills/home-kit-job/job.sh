#!/bin/sh
# job (the home kit body; a home's scripts/home-job is a thin caller): one run of the Home job, which keeps the
# home's status page current. Run by a scheduled task at sign-in and unlock (Register-HomeJob.ps1 beside this file,
# which also gives the network a few minutes first) or by hand. Steps, each through a sibling kit folder, after
# `main-commit sync` brings local main level with origin:
#   1. markers and machine-inventory for this machine, each only when its --due says so (they commit through main-commit);
#   2. status --fetch --strict into a temp table;
#   3. the Due list: for every other machine named in markers/ or machines/ on main, `markers --due` and
#      `machine-inventory --due` with that machine's override (MARKERS_MACHINE, INVENTORY_MACHINE), status's due lines,
#      and one `failed:` line per failed step (a PR lookup that failed only because the repo has no workflow settings
#      file is due, not failed: status's `add workflow settings` due line says so, matched through repos-registry);
#   4. the status page (`Last updated` line, table, Due list) committed to main through main-commit:
#      replace status/status.md, message `chore(status): daily run`. A failed step still writes the rows it could build.
# Result: good only when every step exited 0 and no output line held `queued:` (a push left for later); due items
# never fail a run. One log line per run, `<YYYY-MM-DD HH:MM> good` or `<YYYY-MM-DD HH:MM> failed: <reason>; ...`,
# appended to home's .home-job.log (gitignored; the newest 200 lines are kept) and printed as `home-job: <line>`.
# --scheduled (the task's runs): do nothing, printing `home-job: skipped (today's run was good)`, when the log
# already holds a good line for today; a failed run is retried at the next trigger. By hand (no flag) it always runs.
# Usage: sh job.sh --home <home> [--scheduled]   (--home first: the home repo)
# Env (tests): HOME_JOB_NOW (`YYYY-MM-DD HH:MM`), HOME_JOB_MACHINE (default: hostname; made lower case with other
# characters as -, as markers and machine-inventory name their files), HOME_JOB_LOG (default:
# <home>/.home-job.log). Sibling kit folders are found beside this folder, never from the home.
# Never touches Boards or any repo but home, and in home only main through main-commit and the log file.
# Exit: 0 good or skipped, 1 bad use, 2 the log could not be written, 3 the run failed.
set -u
# No prompt may wait on a hidden, unattended run: a missing credential fails fast and becomes a `failed:` line.
export MSYS_NO_PATHCONV=1 GIT_TERMINAL_PROMPT=0 GCM_INTERACTIVE=never
winpwd() { pwd -W 2>/dev/null || pwd; }
kit=$(cd "$(dirname "$0")/.." && winpwd)
usage() { echo "home-job: $*" >&2; echo "usage: job.sh --home <home> [--scheduled]" >&2; exit 1; }
[ "${1:-}" = --home ] && [ -n "${2:-}" ] || usage "missing --home <home> as the first argument"
home=$(cd "$2" 2> /dev/null && winpwd) || usage "no such home: $2"
shift 2
scheduled=
while [ $# -gt 0 ]; do
  case $1 in
    --scheduled) scheduled=1 ;;
    *) usage "unknown argument $1" ;;
  esac
  shift
done

now=${HOME_JOB_NOW:-$(date '+%Y-%m-%d %H:%M')}
today=${now%% *}
machine=${HOME_JOB_MACHINE:-$(hostname)}
# the file name markers and machine-inventory use (lower case, other characters as -), so this machine is known in step 3
machine=$(printf '%s' "$machine" | tr -d '\r' | tr 'A-Z' 'a-z' | tr -c 'a-z0-9-' '-')
[ -n "$machine" ] || machine=unknown
log=${HOME_JOB_LOG:-$home/.home-job.log}

if [ -n "$scheduled" ] && grep -q "^$today [0-9:]* good\$" "$log" 2> /dev/null; then
  echo "home-job: skipped (today's run was good)"
  exit 0
fi

tmpd=$(mktemp -d) && tmpd=$(cd "$tmpd" && winpwd) || exit 2
trap 'rm -rf "$tmpd"' EXIT
trap 'exit 130' INT TERM
fails=$tmpd/fails; due=$tmpd/due; : > "$fails"; : > "$due"
markers=$kit/home-kit-markers/markers.sh
inventory=$kit/home-kit-machine-inventory/machine-inventory.sh
status=$kit/home-kit-status/status.sh
commit=$kit/home-kit-main-commit/main-commit.sh
# (repos-registry, beside these, maps a failed lookup's repo name to its short name in step 2)

# step <name> <cmd...>: run one kit call; a non-zero exit or a `queued:` line in its output is a failure.
step() {
  name=$1; shift
  "$@" > "$tmpd/o" 2> "$tmpd/e"; r=$?
  tr -d '\r' < "$tmpd/o"
  if [ "$r" -ne 0 ]; then
    why=$(tr -d '\r' < "$tmpd/e" | grep -v '^$' | head -n 1)
    echo "$name exited $r${why:+ ($why)}" >> "$fails"
  fi
  q=$(tr -d '\r' < "$tmpd/o" | grep -o 'queued:.*' | head -n 1)
  [ -z "$q" ] || echo "$name: $q" >> "$fails"
  return 0
}

# 0. local main level with origin, so every --due check and step 3 read what the other machines pushed
step sync sh "$commit" --home "$home" sync

# 1. this machine's markers and inventory, when due
export MARKERS_MACHINE="$machine" INVENTORY_MACHINE="$machine"
d=$(sh "$markers" --home "$home" --due 2> /dev/null) || echo "markers --due failed" >> "$fails"
[ -z "$d" ] || step markers sh "$markers" --home "$home"
d=$(sh "$inventory" --home "$home" --due 2> /dev/null) || echo "machine-inventory --due failed" >> "$fails"
[ -z "$d" ] || step machine-inventory sh "$inventory" --home "$home"

# 2. the Status table; its due lines go to the Due list, its failures (stderr, exit 3) to the fails
sh "$status" --home "$home" --fetch --strict --out "$tmpd/table" > "$tmpd/so" 2> "$tmpd/se"; r=$?
tr -d '\r' < "$tmpd/so" | sed -n 's/^status: due (\(.*\))$/\1/p' >> "$due"
if [ "$r" -eq 3 ]; then
  tr -d '\r' < "$tmpd/se" | grep -v '^$' | sed 's/^status: //' > "$tmpd/sf"
  # a PR lookup that failed only for want of a workflow settings file is due (status says so), not a failure:
  # its `<name>: PR lookup failed` line is dropped when its short name (or name) has an `add workflow settings` due line
  sed -n 's/^add workflow settings to \(.*\)$/\1/p' "$due" > "$tmpd/nosettings"
  : > "$tmpd/skip"
  [ ! -s "$tmpd/nosettings" ] || (unset MSYS_NO_PATHCONV; sh "$kit/repos-registry/repos-registry.sh" list "$home/AGENTS.md") 2> /dev/null |
    tr -d '\r' | awk -F'\t' 'NR == FNR { ns[$0] = 1; next } ($6 in ns) || ($1 in ns) { print $1 ": PR lookup failed" }' "$tmpd/nosettings" - > "$tmpd/skip"
  grep -vxF -f "$tmpd/skip" "$tmpd/sf" >> "$fails"
elif [ "$r" -ne 0 ]; then
  why=$(tr -d '\r' < "$tmpd/se" | grep -v '^$' | head -n 1)
  echo "status exited $r${why:+ ($why)}" >> "$fails"
fi

# 3. other machines named on main (local main, else origin/): their due lines, by override
mb=$(sed -n 's/^- main_branch: *\([^ #]*\).*/\1/p' "$home/docs/agents/workflow-settings.md" 2> /dev/null | tr -d '\r' | head -n 1)
mb=${mb:-main}
ref=refs/heads/$mb
git -C "$home" rev-parse -q --verify "$ref" > /dev/null 2>&1 || ref=refs/remotes/origin/$mb
git -C "$home" ls-tree --name-only "$ref" markers/ machines/ 2> /dev/null | tr -d '\r' |
  sed -n 's#^markers/\(.*\)\.tsv$#\1#p; s#^machines/\(.*\)\.md$#\1#p' | sort -u > "$tmpd/machines"
while IFS= read -r m; do
  [ -n "$m" ] && [ "$m" != "$machine" ] || continue
  MARKERS_MACHINE=$m sh "$markers" --home "$home" --due 2> /dev/null | tr -d '\r' | sed "/^\$/d; s/^/$m: /" >> "$due"
  INVENTORY_MACHINE=$m sh "$inventory" --home "$home" --due 2> /dev/null | tr -d '\r' | sed "/^\$/d; s/^/$m: /" >> "$due"
done < "$tmpd/machines"

# 4. the page, committed even when a step failed (the rows that could be built)
{
  echo "# Status"
  echo
  echo "Last updated: $now on $machine (Home job)."
  echo
  if [ -s "$tmpd/table" ]; then cat "$tmpd/table"; else echo "The Status table could not be built: see the Due list."; fi
  echo
  echo "## Due"
  echo
  if [ -s "$due" ] || [ -s "$fails" ]; then
    sed 's/^/- /' "$due"
    sed 's/^/- failed: /' "$fails"
  else
    echo "- nothing"
  fi
} > "$tmpd/page"
step main-commit sh "$commit" --home "$home" replace status/status.md "$tmpd/page" -m "chore(status): daily run"

# 5. the result
if [ -s "$fails" ]; then line="$now failed: $(paste -sd ';' "$fails" | sed 's/;/; /g')"; else line="$now good"; fi
{ [ -f "$log" ] && tail -n 199 "$log"; echo "$line"; } > "$tmpd/log" 2> /dev/null
cp "$tmpd/log" "$log" 2> /dev/null || { echo "home-job: cannot write $log" >&2; echo "home-job: $line"; exit 2; }
echo "home-job: $line"
[ -s "$fails" ] && exit 3
exit 0
