#!/bin/sh
# Fixture test for markers.sh (the home kit body): each case builds a throwaway clone, a bare remote and a temp HOME
# with fixture transcripts; it never touches this repo, its origin or the real ~/.claude. The reader
# is a stub (one row per file) except for one case through the real marker reader. A mutation check
# at the end runs the suite against deliberately broken copies of the script.
# Usage: sh skills/home-kit-markers/test.sh    (one line per check, exit 1 if any fail)
set -u
sdir="$(cd "$(dirname "$0")" && pwd)"
real="$sdir/markers.sh"
skills="$(cd "$sdir/.." && pwd)"
repo="$(cd "$sdir/../.." && pwd)"
[ -f "$skills/branch-commit/branch-commit.sh" ] && [ -f "$skills/settings/policy.sh" ] || { echo "test: toolbox skills not found under $skills" >&2; exit 2; }
tmp=$(mktemp -d) && tmp=$(cd "$tmp" && { pwd -W 2>/dev/null || pwd; }) || exit 2
trap 'rm -rf "$tmp"' EXIT INT TERM
fails=0
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid
export MARKERS_MACHINE=Box-1

ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; sed 's/^/     out: /' "$tmp/out"; sed 's/^/     err: /' "$tmp/err"; fi; }
rc() { [ "$(cat "$tmp/rc")" = "$1" ]; }
out_is() { [ "$(cat "$tmp/out")" = "$1" ]; }
on_remote() { git -C "$r" show "main:$1" 2> /dev/null | tr -d '\r'; }
slug() { printf '%s' "$1" | sed 's/[^A-Za-z0-9]/-/g'; }
winpath() { (cd "$1" && { pwd -W 2>/dev/null || pwd; }); }

# stub reader: header with --header, then session id, a date and a fixed value per file
cat > "$tmp/stub-reader" <<'STUB'
#!/bin/sh
if [ "${1:-}" = "--header" ]; then printf 'session\tdate\tturns\n'; shift; fi
for f in "$@"; do printf '%s\t2026-01-01\t5\n' "$(basename "$f" .jsonl)"; done
STUB
# stubs with sub_tokens, before (old) and after (new) the reader's wall_min and active_min columns
cat > "$tmp/stub-old" <<'STUB'
#!/bin/sh
if [ "${1:-}" = "--header" ]; then printf 'session\tdate\tsub_tokens\n'; shift; fi
for f in "$@"; do printf '%s\t2026-01-01\t7\n' "$(basename "$f" .jsonl)"; done
STUB
cat > "$tmp/stub-new" <<'STUB'
#!/bin/sh
if [ "${1:-}" = "--header" ]; then printf 'session\tdate\tsub_tokens\twall_min\tactive_min\n'; shift; fi
for f in "$@"; do printf '%s\t2026-01-01\t7\t3\t2\n' "$(basename "$f" .jsonl)"; done
STUB

plain='{"type":"user"}'
# install_bc <clone> <markers body>: a fixture home: the kit folders (the markers body under test, main-commit, branch-commit,
# settings) in .agents/skills, the hooks copy, the main-paths file and the settings file
install_bc() {
  mkdir -p "$1/.githooks" "$1/.agents/skills/home-kit-markers" "$1/docs/agents" "$1/scripts"
  for f in policy.sh parse.awk defaults.md; do cp "$repo/templates/.githooks/$f" "$1/.githooks/$f"; done
  cp -r "$skills/branch-commit" "$skills/settings" "$skills/home-kit-main-commit" "$1/.agents/skills/"
  cp "$2" "$1/.agents/skills/home-kit-markers/markers.sh"
  printf "%s\n" "# fixture" "inbox/" "markers/" "machines/" "docs/LOG.md append" > "$1/scripts/main-paths"
  printf '%s\n' '- main_branch: main' '- main_paths_file: scripts/main-paths' > "$1/docs/agents/workflow-settings.md"
}
n=0
# mkenv <script>: sets e, r (bare remote), c (clone on feature/x), cw (its path), H (temp HOME), pf (home's project folder)
mkenv() {
  n=$((n + 1)); e="$tmp/e$n"; r="$e/remote.git"; c="$e/clone"; H="$e/home"; mkdir -p "$e" "$H/.claude/projects"
  git init -q --bare -b main "$r"
  git clone -q "$r" "$c" 2> /dev/null; git -C "$c" config core.autocrlf false
  git -C "$c" checkout -q -b main 2> /dev/null
  install_bc "$c" "$1"
  echo readme > "$c/README.md"
  git -C "$c" add -A; git -C "$c" commit -qm init; git -C "$c" push -q origin main 2> /dev/null
  git -C "$c" checkout -q -b feature/x
  cw=$(winpath "$c")
  pf="$H/.claude/projects/$(slug "$cw")"; mkdir -p "$pf"
}
# tx <folder> <id> <age> <text>: a transcript; age is a touch -d phrase, or "now" (still running)
tx() { printf '%s\n' "$4" > "$1/$2.jsonl"; [ "$3" = now ] || touch -d "$3" "$1/$2.jsonl"; }
# mk <reader>: run the clone's script
mk() { HOME="$H" MARKER_READER="$1" sh "$c/.agents/skills/home-kit-markers/markers.sh" --home "$c" > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"; }

suite() {
  S=$1

  mkenv "$S"
  tx "$pf" aaa "3 hours ago" '{"type":"assistant","message":{"content":[{"type":"text","text":"Session project: Workflow (`../Workflow`)\n\nhi"}]}}'
  tx "$pf" bbb "5 hours ago" '{"type":"user","message":"Make the first line `Session project: Decoy (<path>)` here"}'
  tx "$pf" ccc now "$plain"
  mk "$tmp/stub-reader"
  check "first run: two finished rows added, running one skipped, summary line" "rc 0 && out_is 'markers: 2 rows added, 1 skipped as running, pushed'"
  check "file named for the lowercased machine, header with project and flow" "[ \"\$(on_remote markers/box-1.tsv | head -n 1)\" = \"\$(printf 'session\tdate\tturns\tproject\tflow')\" ]"
  check "project is the first Session project: name" "on_remote markers/box-1.tsv | grep -q \"^aaa	.*	Workflow	n/a\$\""
  check "no project line (a quoted instruction does not count): - and flow n/a" "on_remote markers/box-1.tsv | grep -q \"^bbb	.*	-	n/a\$\""
  check "running transcript has no row" "! on_remote markers/box-1.tsv | grep -q '^ccc'"
  check "all new rows in one commit" "[ \"\$(git -C '$r' rev-list --count main)\" = 2 ] && [ \"\$(git -C '$r' log -1 --format=%s main)\" = 'chore(markers): 2 rows for box-1' ]"
  check "working tree untouched" "[ -z \"\$(git -C '$c' status --porcelain)\" ] && [ ! -e '$c/markers' ]"

  mk "$tmp/stub-reader"
  check "second run straight after: 0 rows added, no commit" "rc 0 && out_is 'markers: 0 rows added, 1 skipped as running, no new rows, no commit' && [ \"\$(git -C '$r' rev-list --count main)\" = 2 ]"

  touch -d "2 hours ago" "$pf/ccc.jsonl"
  tx "$pf" ddd "4 hours ago" "$plain"
  mk "$tmp/stub-reader"
  check "later run: new sessions appended, old rows kept" "rc 0 && out_is 'markers: 2 rows added, 0 skipped as running, pushed' && [ \"\$(on_remote markers/box-1.tsv | cut -f1 | tr '\n' ,)\" = session,aaa,bbb,ccc,ddd, ]"
  check "header written once" "[ \"\$(on_remote markers/box-1.tsv | grep -c '^session')\" = 1 ]"

  # folder filter: home's worktrees count, any other folder does not
  git -C "$c" worktree add -q "$e/wt" -b feature/wt 2> /dev/null
  wtw=$(winpath "$e/wt")
  pr="$H/.claude/projects"
  mkdir -p "$pr/$(slug "$wtw")" "$pr/$(slug "$cw")--claude-worktrees-side" "$pr/$(slug "$cw")-extra" \
    "$pr/$(slug "$cw")--claude-other" "$pr/other-project"
  tx "$pr/$(slug "$wtw")" wt1 "2 hours ago" "$plain"
  tx "$pr/$(slug "$cw")--claude-worktrees-side" side1 "2 hours ago" "$plain"
  tx "$pr/$(slug "$cw")-extra" xtra1 "2 hours ago" "$plain"
  tx "$pr/$(slug "$cw")--claude-other" oth1 "2 hours ago" "$plain"
  tx "$pr/other-project" other1 "2 hours ago" "$plain"
  mk "$tmp/stub-reader"
  check "folder filter: worktree and .claude/worktrees folders read, other folders never" "rc 0 && out_is 'markers: 2 rows added, 0 skipped as running, pushed' && on_remote markers/box-1.tsv | grep -q '^wt1' && on_remote markers/box-1.tsv | grep -q '^side1' && ! on_remote markers/box-1.tsv | grep -q '^xtra1\|^oth1\|^other1'"

  # dedup reads main's file: a second clone with the same session in its folder adds nothing
  mkenv "$S"
  tx "$pf" k1 "3 hours ago" "$plain"
  mk "$tmp/stub-reader"
  git clone -q "$r" "$e/other" 2> /dev/null; git -C "$e/other" config core.autocrlf false; git -C "$e/other" checkout -q main
  install_bc "$e/other" "$S"
  of="$H/.claude/projects/$(slug "$(winpath "$e/other")")"; mkdir -p "$of"
  tx "$of" k1 "3 hours ago" "$plain"
  HOME="$H" MARKER_READER="$tmp/stub-reader" sh "$e/other/.agents/skills/home-kit-markers/markers.sh" --home "$e/other" > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"
  check "session already on main is not added again, even from a clone behind origin" "rc 0 && out_is 'markers: 0 rows added, 0 skipped as running, no new rows, no commit'"

  # real marker reader, when this machine has it installed
  rr=${MARKER_READER_REAL:-$skills/marker-reader/marker-reader.sh}
  if [ -f "$rr" ]; then
    mkenv "$S"
    tx "$pf" real1 "3 hours ago" '{"type":"assistant","message":{"content":[{"type":"text","text":"Session project: home (`.`)"}]}}'
    mk "$rr"
    check "real marker reader: its columns, then project and flow" "rc 0 && on_remote markers/box-1.tsv | head -n 1 | grep -Eq '^session	date	cli	.*	sub_tokens	(wall_min	active_min	)?project	flow\$' && on_remote markers/box-1.tsv | tail -n 1 | grep -q '^real1	.*	home	n/a\$'"
  else
    ok "real marker reader: skipped (not found at $rr; set MARKER_READER_REAL)"
  fi

  # --due: read-only reminder when the newest row date is over 21 days old
  mkenv "$S"
  due() { HOME="$H" sh "$c/.agents/skills/home-kit-markers/markers.sh" --home "$c" --due > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"; }
  # setmk <date>...: commit markers/box-1.tsv with one row per date to main, then back to feature/x
  setmk() {
    git -C "$c" checkout -q main; mkdir -p "$c/markers"; printf 'session\tdate\tturns\n' > "$c/markers/box-1.tsv"
    for d in "$@"; do printf 's\t%s\t1\n' "$d" >> "$c/markers/box-1.tsv"; done
    git -C "$c" add -A; git -C "$c" commit -qm "markers"; git -C "$c" push -q origin main 2> /dev/null; git -C "$c" checkout -q feature/x
  }
  due
  check "--due, no file: due (no sweep yet), exit 0" "rc 0 && out_is 'markers: due (no sweep yet)'"
  setmk "$(date -d '60 days ago' +%F)" "$(date -d '40 days ago' +%F)"
  commits=$(git -C "$r" rev-list --count main)
  due
  check "--due, newest row 40 days old: due with the days, exit 0" "rc 0 && out_is 'markers: due (last sweep 40 days ago)'"
  check "--due never commits" "[ \"\$(git -C '$r' rev-list --count main)\" = $commits ]"
  setmk "$(date -d '60 days ago' +%F)" "$(date -d '10 days ago' +%F)"
  due
  check "--due, newest row 10 days old (an older row does not count): nothing, exit 0" "rc 0 && [ ! -s '$tmp/out' ]"
  setmk "$(date -d '21 days ago' +%F)"
  due
  check "--due, exactly 21 days old: not due yet" "rc 0 && [ ! -s '$tmp/out' ]"
  HOME="$H" sh "$c/.agents/skills/home-kit-markers/markers.sh" --home "$c" --bogus > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"
  check "unknown argument: exit 1" "rc 1"

  # migration (P3-g): an old file gains wall_min and active_min after sub_tokens when the reader writes them
  # seed <header> <row>...: commit markers/box-1.tsv to main, then back to feature/x
  seed() {
    git -C "$c" checkout -q main; mkdir -p "$c/markers"; printf '%s\n' "$@" > "$c/markers/box-1.tsv"
    git -C "$c" add -A; git -C "$c" commit -qm "markers"; git -C "$c" push -q origin main 2> /dev/null; git -C "$c" checkout -q feature/x
  }
  T='	'
  mkenv "$S"
  seed "session${T}date${T}sub_tokens${T}project${T}flow" "old1${T}2025-12-01${T}9${T}home${T}n/a" "old2${T}2025-12-02${T}4${T}-${T}n/a"
  tx "$pf" new1 "3 hours ago" "$plain"
  mk "$tmp/stub-new"
  check "migration: header gains wall_min, active_min after sub_tokens" "rc 0 && [ \"\$(on_remote markers/box-1.tsv | head -n 1)\" = 'session${T}date${T}sub_tokens${T}wall_min${T}active_min${T}project${T}flow' ]"
  check "migration: old rows get n/a n/a after sub_tokens, rest kept" "[ \"\$(on_remote markers/box-1.tsv | sed -n 2,3p | tr '\n' '|')\" = 'old1${T}2025-12-01${T}9${T}n/a${T}n/a${T}home${T}n/a|old2${T}2025-12-02${T}4${T}n/a${T}n/a${T}-${T}n/a|' ]"
  check "migration: new row appended in the new layout" "[ \"\$(on_remote markers/box-1.tsv | tail -n 1)\" = 'new1${T}2026-01-01${T}7${T}3${T}2${T}-${T}n/a' ]"
  check "migration: one commit with the new rows, message says so" "[ \"\$(git -C '$r' log -1 --format=%s main)\" = 'chore(markers): 1 rows for box-1, wall_min and active_min added' ] && [ \"\$(git -C '$r' rev-list --count main)\" = 3 ]"
  tx "$pf" new2 "3 hours ago" "$plain"
  mk "$tmp/stub-new"
  check "migrated file: next run appends only, no second migration" "rc 0 && [ \"\$(on_remote markers/box-1.tsv | head -n 1 | grep -o wall_min | wc -l)\" = 1 ] && [ \"\$(git -C '$r' log -1 --format=%s main)\" = 'chore(markers): 1 rows for box-1' ] && [ \"\$(on_remote markers/box-1.tsv | sed -n 2p)\" = 'old1${T}2025-12-01${T}9${T}n/a${T}n/a${T}home${T}n/a' ]"
  tx "$pf" new3 "3 hours ago" "$plain"
  commits=$(git -C "$r" rev-list --count main)
  mk "$tmp/stub-old"
  check "reader older than the file (no wall_min): stops, exit 1, no commit" "rc 1 && grep -q 'does not match the marker reader' '$tmp/err' && [ \"\$(git -C '$r' rev-list --count main)\" = $commits ]"
  mkenv "$S"
  seed "session${T}date${T}sub_tokens${T}project${T}flow" "old1${T}2025-12-01${T}9${T}home${T}n/a"
  tx "$pf" new1 "3 hours ago" "$plain"
  mk "$tmp/stub-old"
  check "old file, old reader: appended unmigrated" "rc 0 && [ \"\$(on_remote markers/box-1.tsv | tr '\n' '|')\" = 'session${T}date${T}sub_tokens${T}project${T}flow|old1${T}2025-12-01${T}9${T}home${T}n/a|new1${T}2026-01-01${T}7${T}-${T}n/a|' ]"

  # no transcript folder for this repo at all
  mkenv "$S"; rm -rf "$pf"
  mk "$tmp/stub-reader"
  check "no transcript folder: 0 rows, no commit" "rc 0 && out_is 'markers: 0 rows added, 0 skipped as running, no new rows, no commit'"
}

suite "$real"
real_fails=$fails

mutate() { # <label> <sed expr>
  sed "$2" "$real" > "$tmp/mut"
  if cmp -s "$real" "$tmp/mut"; then bad "mutation '$1' did not apply"; return; fi
  saved_fails=$fails; fails=0; suite "$tmp/mut" > "$tmp/mutlog" 2>&1; caught=$(grep -c '^FAIL' "$tmp/mutlog")
  fails=$saved_fails
  if [ "$caught" -gt 0 ]; then ok "mutation caught: $1 ($caught checks failed)"; else bad "mutation survived: $1"; fi
}
echo "== mutations"
mutate "dedup key ignored" 's/grep -Fxq "\$id" "\$tmpd\/known" && continue/false/'
mutate "60-minute skip removed" 's/-mmin -60/-mmin -0/'
mutate "folder filter widened to any folder starting with home's name" 's/--claude-worktrees-\*/*/'
mutate "migration skipped (no sub_tokens found)" 's/\$i == "sub_tokens"/$i == "nope"/'
mutate "migration columns one field early" 's/if (i == k)/if (i == k - 1)/'
mutate "header guard removed" 's/|| fail "header of/|| true "header of/'
mutate "project line: any text counts, not only an assistant text block" 's/"text":"Session project: /Session project: /'

[ "$fails" -eq 0 ] && echo "all ok" || echo "$fails FAILED"
[ "$fails" -eq 0 ]
