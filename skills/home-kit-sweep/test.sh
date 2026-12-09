#!/bin/sh
# Fixture test for sweep.sh (the home kit body): throwaway repos with local bare origins in a temp folder, a made-up
# registry, a fake toolbox clone and a stubbed repo-facts (no network). It never touches the real
# repos. A mutation check at the end runs the suite against deliberately broken copies.
# Usage: sh skills/home-kit-sweep/test.sh    (one line per check, exit 1 if any fail)
set -u
sdir="$(cd "$(dirname "$0")" && pwd)"
real="$sdir/sweep.sh"
tmp=$(mktemp -d) && tmp=$(cd "$tmp" && { pwd -W 2>/dev/null || pwd; }) || exit 2
trap 'rm -rf "$tmp"' EXIT INT TERM
fails=0
T=$(printf '\t')
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; sed 's/^/     out: /' "$tmp/out"; sed 's/^/     err: /' "$tmp/err"; fi; }
# row <label>: that table row with runs of spaces squeezed to one
row() { grep "^$1 " "$tmp/out" | sed 's/  */ /g'; }
row_is() { [ "$(row "$1")" = "$2" ]; }

build() {
fx=$tmp/fx; rm -rf "$fx"; mkdir -p "$fx"
# --- toolbox: a clone whose origin/main has three commits (templates, docs, platforms)
mkdir -p "$fx/tbx"
git init -q --bare -b main "$fx/tbx/origin.git"
git clone -q "$fx/tbx/origin.git" "$fx/tbx/Toolbox" 2> /dev/null; tb="$fx/tbx/Toolbox"
git -C "$tb" config core.autocrlf false; git -C "$tb" checkout -q -b main 2> /dev/null
mkdir -p "$tb/templates" "$tb/platforms"
echo a > "$tb/templates/a.md"; git -C "$tb" add -A; git -C "$tb" commit -qm c1; c1=$(git -C "$tb" rev-parse --short HEAD)
echo r > "$tb/README.md"; git -C "$tb" add -A; git -C "$tb" commit -qm c2; c2=$(git -C "$tb" rev-parse --short HEAD)
echo p > "$tb/platforms/p.md"; git -C "$tb" add -A; git -C "$tb" commit -qm c3; c3=$(git -C "$tb" rev-parse --short HEAD)
mkdir -p "$tb/docs/agents"; printf '%s
' "- workflow_version: $c1" > "$tb/docs/agents/workflow-settings.md"
git -C "$tb" add -A; git -C "$tb" commit -qm settings; git -C "$tb" push -q origin main 2> /dev/null

# --- stub repo-facts: 2 open PRs, except a path containing "nopr" (platform call fails)
cat > "$tmp/facts.sh" <<'EOF'
#!/bin/sh
echo "$1" >> "$FACTS_LOG"
case $1 in *nopr*) echo "prs: ? (gh not signed in)"; exit 0 ;; esac
echo "prs: 2"; echo "pr: #1 one (a)"; echo "pr: #2 two (b)"
EOF
export FACTS_LOG="$tmp/facts.log"

# mkrepo <name> [settings lines...]: a clone of a fresh bare origin, on main, in sync
mkrepo() {
  name=$1; shift
  git init -q --bare -b main "$fx/$name.git"
  git clone -q "$fx/$name.git" "$fx/$name" 2> /dev/null; git -C "$fx/$name" config core.autocrlf false
  git -C "$fx/$name" checkout -q -b main 2> /dev/null
  echo readme > "$fx/$name/README.md"
  if [ $# -gt 0 ]; then mkdir -p "$fx/$name/docs/agents"; printf '%s\n' "$@" > "$fx/$name/docs/agents/workflow-settings.md"; fi
  git -C "$fx/$name" add -A; git -C "$fx/$name" commit -qm init; git -C "$fx/$name" push -q origin main 2> /dev/null
}
mkdir -p "$fx/home"; mkrepo clean
mkrepo dirty; echo more >> "$fx/dirty/README.md"; echo x > "$fx/dirty/new.txt"
mkrepo behind
git clone -q "$fx/behind.git" "$fx/behind-other" 2> /dev/null; git -C "$fx/behind-other" config core.autocrlf false
echo up >> "$fx/behind-other/README.md"; git -C "$fx/behind-other" commit -qam upstream; git -C "$fx/behind-other" push -q origin main 2> /dev/null
mkrepo ahead; git -C "$fx/ahead" checkout -q -b feature/x; echo l >> "$fx/ahead/README.md"; git -C "$fx/ahead" commit -qam local
git -C "$fx/ahead" push -q origin feature/x 2> /dev/null; echo l2 >> "$fx/ahead/README.md"; git -C "$fx/ahead" commit -qam local2
mkrepo detached; git -C "$fx/detached" checkout -q --detach
mkrepo nosettings
mkrepo trunky '- main_branch: trunk   # note'
mkrepo seedcur "- workflow_version: $c3"
mkrepo seedbehind "- workflow_version: $c1   # old"
mkrepo seedunknown '- workflow_version: deadbee'
mkrepo noprs; mv "$fx/noprs" "$fx/nopr-clone"
mkrepo brokenremote; git -C "$fx/brokenremote" remote set-url origin "$fx/does-not-exist.git"


reg="$fx/reg.tsv"
{
  for n in clean dirty behind ahead detached nosettings trunky seedcur seedbehind seedunknown brokenremote; do
    printf '%s\t%s\thttps://example.invalid/%s.git\tpersonal\twhat\t-\n' "$n" "$fx/$n" "$n"
  done
  printf '%s\t%s\thttps://example.invalid/s.git\tpersonal\twhat\t%s\n' shorty "$fx/clean" sh
  printf '%s\t%s\thttps://example.invalid/n.git\tpersonal\twhat\t-\n' nopr "$fx/nopr-clone"
  printf '%s\t%s\thttps://example.invalid/t.git\tpersonal\twhat\t-\n' Toolbox "$tb"
  printf '%s\t%s\thttps://example.invalid/g.git\tpersonal\twhat\t-\n' gone "$fx/gone"
} > "$reg"
}

sweep() { SWEEP_REGISTRY_FILE="$reg" SWEEP_REPO_FACTS="$tmp/facts.sh" SWEEP_TOOLBOX="$tb" sh "$S/home-kit-sweep/sweep.sh" --home "$fx/home" "$@" > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"; }

suite() {
  S=$1; build; : > "$FACTS_LOG"

  sweep --no-fetch
  check "header row lists the columns" "head -n 1 '$tmp/out' | sed 's/  */ /g' | grep -Fxq 'repo clone branch dirty behind ahead PRs seed'"
  check "--no-fetch: behind not seen yet" "row_is behind 'behind ok main 0 0 0 2 -'"
  check "--no-fetch: nothing fetched, so no fetch failure either" "row_is brokenremote 'brokenremote ok main 0 0 0 2 -'"

  sweep
  check "exit 0 and one row per registry line" "[ \"\$(cat '$tmp/rc')\" = 0 ] && [ \"\$(wc -l < '$tmp/out' | tr -d ' ')\" = 16 ]"
  check "clean repo" "row_is clean 'clean ok main 0 0 0 2 -'"
  check "dirty repo counts tracked and untracked changes" "row_is dirty 'dirty ok main 2 0 0 2 -'"
  check "behind repo: fetch shows it" "row_is behind 'behind ok main 0 1 0 2 -'"
  check "ahead repo on a feature branch" "row_is ahead 'ahead ok feature/x 0 0 2 2 -'"
  check "detached HEAD" "row_is detached 'detached ok detached 0 0 0 2 -'"
  check "no settings file: main assumed" "row_is nosettings 'nosettings ok main 0 0 0 2 -'"
  check "main_branch trunk with no origin/trunk: ?" "row_is trunky 'trunky ok main 0 ? ? 2 -'"
  check "short is shown before the name" "row_is 'sh shorty' 'sh shorty ok main 0 0 0 2 -'"
  check "missing clone: clone command, rest are -" "row_is gone \"gone missing: git clone https://example.invalid/g.git $fx/gone - - - - - -\""
  check "failed fetch is flagged, the sweep goes on" "row_is brokenremote 'brokenremote ok, fetch: failed main 0 0 0 2 -' && row_is seedcur \"seedcur ok main 0 0 0 2 current\""
  check "PR call failing shows ?" "row_is nopr 'nopr ok main 0 0 0 ? -'"
  check "seed current" "row_is seedcur 'seedcur ok main 0 0 0 2 current'"
  check "seed behind counts toolbox commits touching templates/presets/platforms" "row_is seedbehind 'seedbehind ok main 0 0 0 2 1 behind'"
  check "seed version unknown to the toolbox: ?" "row_is seedunknown 'seedunknown ok main 0 0 0 2 ?'"
  check "toolbox repo itself: seed -" "row_is Toolbox 'Toolbox ok main 0 0 0 2 -'"

  # read-only: nothing changed in the fixtures' work trees, branches or heads
  check "read-only: dirty repo unchanged" "[ \"\$(git -C '$fx/dirty' status --porcelain | wc -l | tr -d ' ')\" = 2 ] && [ \"\$(git -C '$fx/behind' rev-parse HEAD)\" != \"\$(git -C '$fx/behind' rev-parse origin/main)\" ]"
  check "PR column asks repo-facts once per present repo" "[ \"\$(wc -l < '$FACTS_LOG' | tr -d ' ')\" -ge 14 ]"

  # --no-fetch makes no fetch: a new upstream commit stays unseen
  git -C "$fx/behind-other" commit -q --allow-empty -m more; git -C "$fx/behind-other" push -q origin main 2> /dev/null
  sweep --no-fetch
  check "--no-fetch: new upstream commit not seen" "row_is behind 'behind ok main 0 1 0 2 -'"
  sweep
  check "default: new upstream commit seen after fetch" "row_is behind 'behind ok main 0 2 0 2 -'"

  sweep --bogus
  check "unknown argument: exit 1" "[ \"\$(cat '$tmp/rc')\" = 1 ]"
}

echo "== suite"
kitdir="$tmp/kit"; mkdir -p "$kitdir/home-kit-sweep"; cp "$real" "$kitdir/home-kit-sweep/sweep.sh"; suite "$kitdir"
real_fails=$fails

# Mutation check: run the suite against broken copies (placed in a scripts-like folder), expect failures.
mutate() { # <label> <sed expr>
  mkdir -p "$tmp/mutdir/home-kit-sweep"; sed "$2" "$real" > "$tmp/mutdir/home-kit-sweep/sweep.sh"
  if cmp -s "$real" "$tmp/mutdir/home-kit-sweep/sweep.sh"; then bad "mutation '$1' did not apply"; return; fi
  saved_fails=$fails; fails=0; mutsuite="$tmp/mutdir"; suite "$mutsuite" > "$tmp/mutlog" 2>&1; grep -c '^FAIL' "$tmp/mutlog" > "$tmp/caught"; caught=$(cat "$tmp/caught")
  fails=$saved_fails
  if [ "$caught" -gt 0 ]; then ok "mutation caught: $1 ($caught checks failed)"; else bad "mutation survived: $1"; fi
}
echo "== mutations"
mutate "seed count ignores the path filter" 's/ -- templates presets platforms//'
mutate "behind and ahead swapped" 's/behind=\${counts%% \*}; ahead=\${counts##\* }/ahead=${counts%% *}; behind=${counts##* }/'

[ "$fails" -eq 0 ] && echo "all ok" || echo "$fails FAILED"
[ "$fails" -eq 0 ]
