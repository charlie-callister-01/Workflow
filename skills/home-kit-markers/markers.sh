#!/bin/sh
# markers (the home kit body; a home's scripts/markers is a thin caller): one row per finished home session in markers/<machine>.tsv, committed to main in one
# call through the kit's main-commit (replace of the whole file). Hand-run, at least every few weeks
# (Claude Code keeps transcripts 30 days).
# Reads only home's transcript folder under ~/.claude/projects/ (the folder name is the path with
# every non-alphanumeric character as '-') and those of home's worktrees. Other folders are never read.
# Skips: a session id already in the file; a transcript changed in the last 60 minutes (still running).
# Columns: the marker reader's, then project (first "Session project:" line, else -) and flow (n/a).
# An old file (no wall_min, active_min after sub_tokens) is migrated when the reader writes them: header
# rewritten, n/a n/a in each old row, in the same commit. A header that still differs from the reader's
# (plus project, flow) stops the run: no mixed rows.
# Usage: sh markers.sh --home <home> [--due]   (--home first: the home repo; markers/, docs/agents/workflow-settings.md and its worktrees are read from it)
#   --due: prints `markers: due (last sweep N days ago)` when the newest date in markers/<machine>.tsv
#   (on main, local else origin) is over 21 days old, `markers: due (no sweep yet)` when there is no file,
#   else nothing; exit 0 either way; never syncs, writes or commits.
# Prints: markers: <n> rows added, <k> skipped as running, <main-commit's line | no new rows, no commit>
# Env (tests, worktrees): MARKER_READER (default: the marker-reader folder beside this one;
# kit folders are found beside this folder, never from the home), MARKERS_MACHINE (default: hostname), HOME (transcripts live in $HOME/.claude/projects).
# Spec: workspace/archive/specs/p2-b-evidence/spec.md, decisions 3 to 6, 8, 9. Exit: 0 done, 1 failure.
set -u
export MSYS_NO_PATHCONV=1 GIT_TERMINAL_PROMPT=0
winpwd() { pwd -W 2>/dev/null || pwd; }
kitskills=$(cd "$(dirname "$0")/.." && winpwd)
[ "${1:-}" = --home ] && [ -n "${2:-}" ] || { echo "markers: usage: markers.sh --home <home> [--due]" >&2; exit 1; }
home=$(cd "$2" && winpwd) || { echo "markers: no such home: $2" >&2; exit 1; }
shift 2
mc=$kitskills/home-kit-main-commit/main-commit.sh
tmpd=$(mktemp -d) && tmpd=$(cd "$tmpd" && winpwd) || exit 1
trap 'rm -rf "$tmpd"' EXIT
trap 'exit 130' INT TERM
fail() { echo "markers: $*" >&2; exit 1; }
due=
[ $# -eq 0 ] || { [ $# -eq 1 ] && [ "$1" = --due ] && due=1; } || { echo "usage: markers [--due]" >&2; exit 1; }

machine=${MARKERS_MACHINE:-$(hostname)}
machine=$(printf '%s' "$machine" | tr -d '\r' | tr 'A-Z' 'a-z' | tr -c 'a-z0-9-' '-')
[ -n "$machine" ] || machine=unknown
file=markers/$machine.tsv
br=$(sed -n 's/^- main_branch: *\([^ #]*\).*/\1/p' "$home/docs/agents/workflow-settings.md" 2> /dev/null | head -n 1)
br=${br:-main}

# --due: say when the last sweep is over 21 days old (or there is none); read-only, never syncs or commits
if [ -n "$due" ]; then
  newest=
  for ref in "refs/heads/$br" "refs/remotes/origin/$br"; do
    if git -C "$home" cat-file -e "$ref:$file" 2> /dev/null; then
      newest=$(git -C "$home" cat-file -p "$ref:$file" | tr -d '\r' | awk -F'\t' 'NR > 1 && substr($2, 1, 10) ~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/ { d = substr($2, 1, 10); if (d > m) m = d } END { print m }')
      break
    fi
  done
  if [ -z "$newest" ]; then echo "markers: due (no sweep yet)"; exit 0; fi
  age=$(( ($(date +%s) - $(date -d "$newest" +%s)) / 86400 )) || exit 0
  [ "$age" -le 21 ] || echo "markers: due (last sweep $age days ago)"
  exit 0
fi

reader=${MARKER_READER:-$kitskills/marker-reader/marker-reader.sh}
[ -f "$reader" ] || fail "marker reader not found: $reader (reinstall the home kit, or set MARKER_READER)"
slug() { printf '%s' "$1" | sed 's/[^A-Za-z0-9]/-/g'; }

# the file as it is on main now (after syncing local main with origin)
sh "$mc" --home "$home" sync || fail "could not sync main"
cur=$tmpd/current
if git -C "$home" cat-file -e "refs/heads/$br:$file" 2> /dev/null; then
  git -C "$home" cat-file -p "refs/heads/$br:$file" | tr -d '\r' > "$cur" || fail "cannot read $file from $br"
else : > "$cur"; fi
awk -F'\t' 'NR > 1 { print $1 }' "$cur" > "$tmpd/known"

# transcript folders: home and each of its worktrees (exact folder), and Claude's own worktrees
# folder (<home>--claude-worktrees-<name>), which may outlive the worktree
git -C "$home" worktree list --porcelain | sed -n 's/^worktree //p' | tr -d '\r' > "$tmpd/wts"
[ -s "$tmpd/wts" ] || fail "cannot list the worktrees of $home"
mainwt=$(head -n 1 "$tmpd/wts")
proj=$HOME/.claude/projects
: > "$tmpd/folders"
while IFS= read -r w; do
  [ -d "$proj/$(slug "$w")" ] && printf '%s\n' "$proj/$(slug "$w")" >> "$tmpd/folders"
done < "$tmpd/wts"
for d in "$proj/$(slug "$mainwt")"--claude-worktrees-*; do
  [ -d "$d" ] && printf '%s\n' "$d" >> "$tmpd/folders"
done
sort -u "$tmpd/folders" -o "$tmpd/folders"

rows=$tmpd/rows; : > "$rows"
header=
added=0 running=0 migrated=
while IFS= read -r d; do
  for t in "$d"/*.jsonl; do
    [ -f "$t" ] || continue
    id=$(basename "$t" .jsonl)
    grep -Fxq "$id" "$tmpd/known" && continue
    if [ -n "$(find "$t" -mmin -60 2> /dev/null)" ]; then running=$((running + 1)); continue; fi
    sh "$reader" --header "$t" 2> "$tmpd/rerr" | tr -d '\r' > "$tmpd/one"
    [ "$(awk 'END { print NR }' "$tmpd/one")" = 2 ] || fail "marker reader failed on $t: $(head -n 1 "$tmpd/rerr")"
    [ -n "$header" ] || header=$(sed -n 1p "$tmpd/one")
    p=$(grep -m 1 -o '"text":"Session project: [A-Za-z0-9._-]*' "$t" 2> /dev/null | sed 's/.*Session project: //')
    printf '%s\t%s\tn/a\n' "$(sed -n 2p "$tmpd/one")" "${p:--}" >> "$rows"
    added=$((added + 1))
  done
done < "$tmpd/folders"

if [ "$added" -eq 0 ]; then echo "markers: 0 rows added, $running skipped as running, no new rows, no commit"; exit 0; fi
new=$tmpd/new
if [ -s "$cur" ]; then
  # migration (P3-g): a file from before the reader's wall_min and active_min columns gets them after
  # sub_tokens: the header names, n/a n/a in each old row; only when the reader now writes them
  ch=$(sed -n 1p "$cur")
  case "	$header	" in *"	wall_min	active_min	"*)
    case "	$ch	" in *"	wall_min	"*) ;; *)
      k=$(printf '%s\n' "$ch" | awk -F'\t' '{ for (i = 1; i <= NF; i++) if ($i == "sub_tokens") { print i; exit } }')
      [ -n "$k" ] || fail "cannot migrate $file: its header has no sub_tokens column"
      awk -F'\t' -v OFS='\t' -v k="$k" '$0 == "" { print; next } { o = ""; for (i = 1; i <= NF; i++) { o = o (i > 1 ? OFS : "") $i; if (i == k) o = o OFS (NR == 1 ? "wall_min" OFS "active_min" : "n/a" OFS "n/a") } print o }' "$cur" > "$tmpd/mig" && mv "$tmpd/mig" "$cur" || fail "cannot migrate $file"
      migrated=1 ;;
    esac ;;
  esac
  [ "$(sed -n 1p "$cur")" = "$header	project	flow" ] || fail "header of $file does not match the marker reader's (reinstall the home kit, or set MARKER_READER)"
  cp "$cur" "$new"; [ -z "$(tail -c 1 "$new")" ] || printf '\n' >> "$new"
else printf '%s\tproject\tflow\n' "$header" > "$new"; fi
cat "$rows" >> "$new"
msg="chore(markers): $added rows for $machine"
[ -z "$migrated" ] || msg="$msg, wall_min and active_min added"
line=$(sh "$mc" --home "$home" replace "$file" "$new" -m "$msg") || exit 1
echo "markers: $added rows added, $running skipped as running, $line"
