#!/bin/sh
# Fixture test for status.sh (the home kit body): throwaway repos, a fixture registry, a fake repo-facts (PR lister)
# and a fake idea counter; it never touches this repo or any real clone. A mutation check at the end
# runs the suite against deliberately broken copies of the script.
# Usage: sh skills/home-kit-status/test.sh    (one line per check, exit 1 if any fail)
set -u
sdir="$(cd "$(dirname "$0")" && pwd)"
real="$sdir/status.sh"
tmp=$(mktemp -d) && tmp=$(cd "$tmp" && { pwd -W 2>/dev/null || pwd; }) || exit 2
trap 'rm -rf "$tmp"' EXIT INT TERM
fails=0
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; sed 's/^/     out: /' "$tmp/out"; sed 's/^/     err: /' "$tmp/err"; fi; }
rc() { [ "$(cat "$tmp/rc")" = "$1" ]; }
row() { grep -F "| $1 " "$tmp/out" | head -n 1; }   # the table row of a repo label
tab=$(printf '\t')

mkrepo() { # <dir> <branch>
  mkdir -p "$1/docs/agents"; git init -q -b main "$1"; git -C "$1" config core.autocrlf false
  printf '# Workflow settings\n' > "$1/docs/agents/workflow-settings.md"
  git -C "$1" checkout -q -b "$2" 2> /dev/null || true
}
alpha=$tmp/Alpha beta=$tmp/Beta
mkrepo "$alpha" feature/a
printf '# Log\n\n## 2026-12-01: Did the alpha thing. Next: LOG next A\n\n## 2026-11-01: old\n' > "$alpha/docs/LOG.md"
mkdir -p "$alpha/workspace/sessions"
printf '# Note\n\nNext: note next A\nCheck: x\n' > "$alpha/workspace/sessions/feature-a.md"
at() { GIT_COMMITTER_DATE="$1T12:00:00Z" GIT_AUTHOR_DATE="$1T12:00:00Z"; export GIT_COMMITTER_DATE GIT_AUTHOR_DATE; }
# three note branches, by commit date: feature/a (checked out, oldest), feature/d (middle), feature/c (newest):
# the newest is neither the checked-out branch nor first or last by name, and it is not checked out anywhere
at 2026-12-01; git -C "$alpha" add -A; git -C "$alpha" commit -qm init
git -C "$alpha" checkout -q -b feature/c
printf 'Next: note next C\n' > "$alpha/workspace/sessions/feature-c.md"
printf '# Log\n\n## 2026-12-05: Did the c thing. Next: LOG next C\n\n## 2026-12-01: Did the alpha thing. Next: LOG next A\n' > "$alpha/docs/LOG.md"
at 2026-12-05; git -C "$alpha" add -A; git -C "$alpha" commit -qm c
git -C "$alpha" checkout -q -b feature/d feature/a
printf 'Next: note next D\n' > "$alpha/workspace/sessions/feature-d.md"; at 2026-12-03; git -C "$alpha" add -A; git -C "$alpha" commit -qm d
unset GIT_COMMITTER_DATE GIT_AUTHOR_DATE
git -C "$alpha" checkout -q feature/a
# Fox: no branch holds a note, and the clone is on a feature branch whose LOG differs from main's: the row reads main
fox=$tmp/Fox; mkrepo "$fox" main
printf '# Log\n\n## 2026-12-02: Main line. Next: main next\n' > "$fox/docs/LOG.md"; git -C "$fox" add -A; git -C "$fox" commit -qm init
git -C "$fox" checkout -q -b feature/f
printf '# Log\n\n## 2026-12-04: Feature line. Next: feature next\n' > "$fox/docs/LOG.md"; git -C "$fox" commit -qam f
mkrepo "$beta" main
printf '# Log\n\n## 2026-11-30 (2): Beta work with a | pipe. Next: LOG next B\n' > "$beta/docs/LOG.md"
git -C "$beta" add -A; git -C "$beta" commit -qm init
before_a=$(git -C "$alpha" status --porcelain; git -C "$alpha" rev-parse HEAD)
before_b=$(git -C "$beta" status --porcelain; git -C "$beta" rev-parse HEAD)

printf 'Alpha\t%s\thttps://x.invalid/a.git\tpersonal\tfirst\ta\nBeta\t%s\thttps://x.invalid/b.git\tpersonal\tsecond\tb\nGone\t%s/nope\thttps://x.invalid/g.git\tpersonal\tmissing\tg\n' "$alpha" "$beta" "$tmp" > "$tmp/registry"
# a gh that fails if called (default status must not look PRs up), and an origin for Beta that gets a new commit
mkdir -p "$tmp/bin"; printf '#!/bin/sh\necho called >> "%s/gh-calls"\nexit 1\n' "$tmp" > "$tmp/bin/gh"; chmod +x "$tmp/bin/gh"
export FACTS_LOG="$tmp/facts-calls"
git init -q --bare -b main "$tmp/beta.git"; git -C "$beta" remote add origin "$tmp/beta.git"; git -C "$beta" push -q origin main 2> /dev/null
git -C "$beta" fetch -q origin 2> /dev/null
git clone -q "$tmp/beta.git" "$tmp/betaother" 2> /dev/null; git -C "$tmp/betaother" commit -q --allow-empty -m newer; git -C "$tmp/betaother" push -q origin main 2> /dev/null
beta_origin=$(git -C "$beta" rev-parse refs/remotes/origin/main)
# registries for --strict: Plain is a folder but not a repo; Delta's origin does not exist; reg-ok fails nowhere
mkdir -p "$tmp/plain"; delta=$tmp/Delta; mkrepo "$delta" main
printf '# Log\n' > "$delta/docs/LOG.md"; git -C "$delta" add -A; git -C "$delta" commit -qm init; git -C "$delta" remote add origin "$tmp/no-such-origin.git"
printf 'Alpha\t%s\tu\tpersonal\tfirst\ta\nPlain\t%s/plain\tu\tpersonal\tnot a repo\t-\n' "$alpha" "$tmp" > "$tmp/reg-plain"
printf 'Alpha\t%s\tu\tpersonal\tfirst\ta\nDelta\t%s\tu\tpersonal\tbad origin\td\n' "$alpha" "$delta" > "$tmp/reg-delta"
empty=$tmp/Empty; git init -q -b main "$empty"   # registered and cloned, no commits yet (unborn HEAD)
printf 'Alpha\t%s\tu\tpersonal\tfirst\ta\nGone\t%s/nope\tu\tpersonal\tmissing\tg\nEmpty\t%s\tu\tpersonal\tno commits\tm\n' "$alpha" "$tmp" "$empty" > "$tmp/reg-ok"
# Echo has no workflow settings file: the real repo-facts answers `prs: ? (no ...)` with exit 0
echo_=$tmp/Echo; mkrepo "$echo_" main; rm "$echo_/docs/agents/workflow-settings.md"
printf '# Log\n' > "$echo_/docs/LOG.md"; git -C "$echo_" add -A; git -C "$echo_" commit -qm init
printf 'Alpha\t%s\tu\tpersonal\tfirst\ta\nEcho\t%s\tu\tpersonal\tno settings\te\n' "$alpha" "$echo_" > "$tmp/reg-echo"
# Golf: the only note is unsaved, on disk in the checked-out branch's worktree: it is read from there
golf=$tmp/Golf; mkrepo "$golf" feature/g
printf '# Log\n\n## 2026-12-06: Golf line. Next: golf LOG next\n' > "$golf/docs/LOG.md"; git -C "$golf" add -A; git -C "$golf" commit -qm init
mkdir -p "$golf/workspace/sessions"; printf 'Next: golf disk next\n' > "$golf/workspace/sessions/feature-g.md"
printf 'Fox\t%s\tu\tpersonal\tno notes\tf\nGolf\t%s\tu\tpersonal\tunsaved note\tgo\n' "$fox" "$golf" > "$tmp/reg-fox"
# fake PR lister: Alpha and Delta have 2 PRs, anything else fails
cat > "$tmp/facts" <<'F'
#!/bin/sh
echo called >> "$FACTS_LOG"
case $1 in *Alpha|*Delta) echo "prs: 2"; echo "pr: #1 t (b)" ;; *Echo) echo "prs: ? (no docs/agents/workflow-settings.md)" ;; *) echo "prs: ? (gh failed)"; exit 1 ;; esac
F
printf '#!/bin/sh\necho "inbox: a 3 · b 1 · ? 1"\n' > "$tmp/ideas-ok"
printf '#!/bin/sh\nexit 2\n' > "$tmp/ideas-fail"

run() { # <script> <idea stand-in> [args]
  S=$1; I=$2; shift 2
  mkdir -p "$tmp/home/docs" "$tmp/kit/home-kit-status"; cp "$S" "$tmp/kit/home-kit-status/status.sh"
  rm -f "$tmp/home/STATUS.md" "$tmp/gh-calls" "$tmp/facts-calls"; [ -n "${KEEP_CACHE:-}" ] || rm -f "$tmp/cache"
  PATH="$tmp/bin:$PATH" STATUS_PR_CACHE="$tmp/cache" STATUS_REGISTRY_FILE="${REG:-$tmp/registry}" STATUS_REPO_FACTS="$tmp/facts" STATUS_IDEA_CMD="$I" \
    sh "$tmp/kit/home-kit-status/status.sh" --home "$tmp/home" "$@" > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"
}

suite() {
  run "$1" "$tmp/ideas-ok"
  check "default: no network (gh and the PR lister never called, origin not fetched)" "rc 0 && [ ! -e '$tmp/gh-calls' ] && [ ! -e '$tmp/facts-calls' ] && [ \"\$(git -C '$beta' rev-parse refs/remotes/origin/main)\" = \"$beta_origin\" ]"
  check "default, no cache: PR cell is - and the rest of the row is still filled" "row Alpha | grep -Fq '| - | note next C | 3 |' && row Beta | grep -Fq '| LOG next B |'"
  check "default writes no cache" "[ ! -e '$tmp/cache' ]"
  run "$1" "$tmp/ideas-ok" --fetch
  check "--fetch: asks the PR lister, fetches origin, writes the cache" "rc 0 && [ -s '$tmp/facts-calls' ] && [ \"\$(git -C '$beta' rev-parse refs/remotes/origin/main)\" != \"$beta_origin\" ] && grep -q '^Alpha	2	[0-9]' '$tmp/cache' && ! grep -q '^Beta' '$tmp/cache'"
  git -C "$beta" update-ref refs/remotes/origin/main "$beta_origin"
  run "$1" "$tmp/ideas-ok" --fetch
  check "exit 0, header and separator" "rc 0 && head -n 1 '$tmp/out' | grep -Fxq '| repo | branch | last LOG line | open PRs | next step | ideas | live sessions |' && sed -n 2p '$tmp/out' | grep -q '^| --- |'"
  check "one row per registry repo, in order" "[ \"\$(sed -n '3,\$p' '$tmp/out' | cut -d' ' -f2 | tr '\n' ,)\" = 'Alpha,Beta,Gone,' ]"
  check "Alpha: date and gist from its newest note branch's LOG line, without the Next: text" "row Alpha | grep -Fq '| 2026-12-05 Did the c thing. |'"
  check "Alpha: the newest note branch by commit date is named (not the checked-out one, not first or last by name)" "row Alpha | grep -Fq '| Alpha (a) | feature/c | '"
  check "Alpha: open PRs from the lister" "row Alpha | grep -Fq '| 2 |'"
  check "Alpha: next step is the newest note branch's session note Next:, read from its ref" "row Alpha | grep -Fq '| note next C |' && ! row Alpha | grep -q 'LOG next'"
  check "Alpha: ideas from the count (by short name)" "row Alpha | grep -Fq '| 3 |'"
  check "Alpha: live sessions are branches with a note, checked-out one marked wt" "row Alpha | grep -Fq '| 3: feature/a (wt), feature/c, feature/d |'"
  check "Beta: next step falls back to the LOG line's Next: text" "row Beta | grep -Fq '| LOG next B |'"
  check "Beta: no note branch: the branch cell is main" "row Beta | grep -Fq '| Beta (b) | main | 2026-11-30 '"
  check "Beta: date with a counter, pipe in the text does not break the table" "row Beta | grep -Fq '| 2026-11-30 Beta work with a   pipe. |'"
  check "Beta: failing PR lister prints ? and the table goes on" "row Beta | grep -Fq '| ? |' && row Gone | grep -q '^| Gone (g) | -'"
  check "Beta: no session notes: live sessions -, ideas 1" "row Beta | grep -Fq '| 1 | - |'"
  check "missing clone: a - in every column" "[ \"\$(row Gone)\" = '| Gone (g) | - | - | - | - | - | - |' ]"
  check "STATUS.md written, identical to the printed table" "cmp -s '$tmp/out' '$tmp/home/STATUS.md'"
  check "no repo touched (status, HEAD) and no file added" "[ \"\$(git -C '$alpha' status --porcelain; git -C '$alpha' rev-parse HEAD)\" = \"$before_a\" ] && [ \"\$(git -C '$beta' status --porcelain; git -C '$beta' rev-parse HEAD)\" = \"$before_b\" ]"

  run "$1" "$tmp/ideas-fail"
  check "failing idea count: ? in the ideas cell, table still printed" "rc 0 && row Alpha | grep -Fq '| ? | 3: feature/a' && row Beta | grep -Fq '| ? | - |'"
  run "$1" "$tmp/ideas-ok" --fetch
  check "--fetch accepted (a fetch failure is ignored)" "rc 0 && row Alpha | grep -Fq '| 2 |'"
  # cache: shown with its age by the default run, no lookups
  run "$1" "$tmp/ideas-ok" --fetch
  KEEP_CACHE=1 run "$1" "$tmp/ideas-ok"
  check "default after --fetch: cached PR count with its age, still no lookups" "rc 0 && row Alpha | grep -Fq '| 2 (0m old) |' && [ ! -e '$tmp/gh-calls' ] && [ ! -e '$tmp/facts-calls' ] && row Beta | grep -Fq '| - | LOG next B |'"
  printf 'Alpha\t5\t%s\n' "$(( $(date +%s) - 7200 ))" > "$tmp/cache"
  KEEP_CACHE=1 run "$1" "$tmp/ideas-ok"
  check "cache age in hours" "row Alpha | grep -Fq '| 5 (2h old) |'"
  printf 'Alpha\t5\t%s\n' "$(( $(date +%s) - 3 * 86400 ))" > "$tmp/cache"
  KEEP_CACHE=1 run "$1" "$tmp/ideas-ok"
  check "cache age in days" "row Alpha | grep -Fq '| 5 (3d old) |'"
  KEEP_CACHE=1 run "$1" "$tmp/ideas-ok" --fetch
  check "--fetch replaces a stale cache entry" "row Alpha | grep -Fq '| 2 |' && grep -q '^Alpha	2	' '$tmp/cache'"
  REG=$tmp/reg-fox run "$1" "$tmp/ideas-ok"
  check "no note branch, clone on another branch: LOG line and next step come from main, named main" "rc 0 && row Fox | grep -Fq '| Fox (f) | main | 2026-12-02 Main line. |' && row Fox | grep -Fq '| main next |' && ! row Fox | grep -q 'eature'"
  check "a note only on disk in a worktree: read from the worktree, branch named" "row Golf | grep -Fq '| Golf (go) | feature/g | 2026-12-06 Golf line. |' && row Golf | grep -Fq '| golf disk next |'"
  run "$1" "$tmp/ideas-ok" --bogus
  check "unknown argument: exit 1" "rc 1"
  rm -rf "$tmp/home/status"
  run "$1" "$tmp/ideas-ok" --out "$tmp/home/status/status.md"
  check "--out: the table goes to that path (its folder made), not to STATUS.md" "rc 0 && cmp -s '$tmp/out' '$tmp/home/status/status.md' && [ ! -e '$tmp/home/STATUS.md' ]"
  run "$1" "$tmp/ideas-ok" --out
  check "--out without a path: exit 1" "rc 1"

  # --strict (no --fetch): nothing fails; the missing clone is a due line after the table, never in the page
  run "$1" "$tmp/ideas-ok" --strict
  check "--strict: missing clone is not a failure: exit 0, '-' row, 'status: due (clone g)' after the table" "rc 0 && [ \"\$(row Gone)\" = '| Gone (g) | - | - | - | - | - | - |' ] && [ \"\$(tail -n 1 '$tmp/out')\" = 'status: due (clone g)' ]"
  check "--strict: the page holds only the table" "! grep -q 'status: due' '$tmp/home/STATUS.md' && [ \"\$(grep -c '^|' '$tmp/home/STATUS.md')\" = 5 ]"
  run "$1" "$tmp/ideas-ok"
  check "without --strict: no due line" "rc 0 && ! grep -q '^status: due' '$tmp/out'"
  # --strict failures: exit 3 after the table is printed and written, one stderr line per failure
  REG=$tmp/reg-plain run "$1" "$tmp/ideas-ok" --strict
  check "--strict: a clone that cannot be read: exit 3, named on stderr, page still written" "rc 3 && grep -q '^status: Plain: cannot read' '$tmp/err' && row Plain | grep -Fq '| Plain | - |' && cmp -s '$tmp/out' '$tmp/home/STATUS.md'"
  REG=$tmp/reg-plain run "$1" "$tmp/ideas-ok"
  check "without --strict: an unreadable clone still exits 0" "rc 0 && [ ! -s '$tmp/err' ]"
  REG=$tmp/reg-delta run "$1" "$tmp/ideas-ok" --fetch --strict
  check "--strict --fetch: a failed fetch: exit 3, only that repo named" "rc 3 && grep -q '^status: Delta: fetch failed' '$tmp/err' && ! grep -q Alpha '$tmp/err'"
  run "$1" "$tmp/ideas-ok" --fetch --strict
  check "--strict --fetch: a failed PR lookup: exit 3, named on stderr" "rc 3 && grep -q '^status: Beta: PR lookup failed' '$tmp/err' && ! grep -q Alpha '$tmp/err'"
  check "--strict --fetch: a repo with its settings file is never a settings due line" "! grep -q 'due (add workflow settings' '$tmp/out'"
  REG=$tmp/reg-echo run "$1" "$tmp/ideas-ok" --fetch --strict
  check "--strict --fetch: no settings file: PR lookup failed (exit 3) and 'status: due (add workflow settings to e)'" "rc 3 && grep -q '^status: Echo: PR lookup failed' '$tmp/err' && [ \"\$(tail -n 1 '$tmp/out')\" = 'status: due (add workflow settings to e)' ]"
  REG=$tmp/reg-ok run "$1" "$tmp/ideas-ok" --fetch --strict
  check "--strict --fetch: a repo with no commits yet is not a failure: '-' row" "row Empty | grep -Fq '| Empty (m) | - |'"
  check "--strict --fetch: everything read, fetched and looked up: exit 0" "rc 0 && [ ! -s '$tmp/err' ] && [ \"\$(tail -n 1 '$tmp/out')\" = 'status: due (clone g)' ]"
  REG=$tmp/no-registry run "$1" "$tmp/ideas-ok" --strict
  check "--strict: an unreadable registry: exit 2" "rc 2"

  # --fetch never syncs home: a real home (main checked out, behind origin) counted through the real idea kit
  hh=$tmp/hh; hor=$tmp/hh-origin.git; hot=$tmp/hh-other
  rm -rf "$hh" "$hor" "$hot"
  git init -q --bare -b main "$hor"
  git clone -q "$hor" "$hh" 2> /dev/null; git -C "$hh" config core.autocrlf false; git -C "$hh" checkout -q -b main 2> /dev/null || true
  mkdir -p "$hh/inbox" "$hh/scripts" "$hh/docs/agents"
  printf -- '- 2026-12-01 · a · one\n' > "$hh/inbox/m.md"; printf 'v1\n' > "$hh/tracked.txt"; printf 'inbox/\n' > "$hh/scripts/main-paths"
  printf '#!/bin/sh\nexec sh "%s/home-kit-idea/idea.sh" --home "$(cd "$(dirname "$0")/.." && pwd -W 2>/dev/null || pwd)" "$@"\n' "$(cd "$sdir/.." && { pwd -W 2>/dev/null || pwd; })" > "$hh/scripts/idea"
  git -C "$hh" add -A; git -C "$hh" commit -qm init; git -C "$hh" push -q origin main 2> /dev/null
  git clone -q "$hor" "$hot" 2> /dev/null
  printf 'v2\n' > "$hot/tracked.txt"; printf -- '- 2026-12-02 · a · two\n' >> "$hot/inbox/m.md"
  git -C "$hot" commit -qam newer; git -C "$hot" push -q origin main 2> /dev/null
  hh_ref=$(git -C "$hh" rev-parse refs/heads/main)
  printf 'Home\t%s\thttps://x.invalid/h.git\tpersonal\thome\ta\n' "$hh" > "$tmp/registry-h"
  mkdir -p "$tmp/kit/home-kit-status"; cp "$1" "$tmp/kit/home-kit-status/status.sh"
  PATH="$tmp/bin:$PATH" STATUS_OUT="$tmp/hh-status.md" STATUS_PR_CACHE="$tmp/hh-cache" STATUS_REGISTRY_FILE="$tmp/registry-h" STATUS_REPO_FACTS="$tmp/facts" \
    sh "$tmp/kit/home-kit-status/status.sh" --home "$hh" --fetch > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"
  check "--fetch never moves home's main ref or worktree (main behind origin, checked out); count is from local main" "rc 0 && [ \"\$(git -C '$hh' rev-parse refs/heads/main)\" = '$hh_ref' ] && [ \"\$(cat '$hh/tracked.txt')\" = v1 ] && [ -z \"\$(git -C '$hh' status --porcelain)\" ] && row Home | grep -Fq '| 1 |'"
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
mutate "note Next: ignored (LOG text always)" 's/if (next_ == "") next_ = lognext/next_ = lognext/'
mutate "failed PR lookup counted as 0" "s/prs='?'/prs=0/"
mutate "default run looks PRs up" 's/^  if . -n "$fetch" .; then$/  if true; then/'
mutate "--fetch lets idea sync home" 's/IDEA_NO_SYNC=1/IDEA_NO_SYNC=/'
mutate "--out ignored" 's/outarg=\$2; shift/shift/'
mutate "--strict failures exit 0" 's/^exit 3$/exit 0/'
mutate "unreadable clone taken for a missing one" 's/if \[ ! -e "\$gpath" \]; then/if true; then/'
mutate "empty repo counted as unreadable" 's/elif ! git -C "\$gpath" rev-parse --git-dir > \/dev\/null 2>&1; then/else/'
mutate "failed fetch ignored again" 's/|| echo "status: \$name: fetch failed" >> "\$failf"/|| true/'
mutate "failed PR lookup not a strict failure" "s/|| echo \"status: \\\$name: PR lookup failed\"/|| true/"
mutate "settings due line for every failed lookup" 's| \[ -f "\$gpath/docs/agents/workflow-settings.md" \] \|\||:; |'
mutate "due lines dropped" 's/^cat "\$duef"$/:/'
mutate "missing clone row dropped" 's/printf .%s\\t-\\t-\\t-\\t-\\t-\\t-\\n. "\$label" >> "\$rows"$/:/'
mutate "first note branch by name, not the newest" 's/if (d > nd) { nd = d; newest = b }/if (newest == "") newest = b/'
mutate "oldest note branch picked" 's/if (d > nd) { nd = d; newest = b }/if (nd < 0 || d < nd) { nd = d; newest = b }/'
mutate "branch read from the clone's working tree, not its ref" 's/if (ref != "") { cmd = /if (0) { cmd = /'
mutate "no note branch: the clone's branch, not main" 's/else if (("refs\/heads\/" mainb) in rdate) ref = "refs\/heads\/" mainb/else if (0) ref = ""/'
mutate "worktree note ignored (read from the ref)" 's/if (srcb in wt) base = wt\[srcb\]/if (0) base = g/'
mutate "branch not named" 's/cell(srcb), date/"-", date/'

[ "$fails" -eq 0 ] && echo "all ok" || echo "$fails FAILED"
[ "$fails" -eq 0 ]
