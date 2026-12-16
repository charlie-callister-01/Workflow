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
  mkdir -p "$1/docs"; git init -q -b main "$1"; git -C "$1" config core.autocrlf false
  git -C "$1" checkout -q -b "$2" 2> /dev/null || true
}
alpha=$tmp/Alpha beta=$tmp/Beta
mkrepo "$alpha" feature/a
printf '# Log\n\n## 2026-12-01: Did the alpha thing. Next: LOG next A\n\n## 2026-11-01: old\n' > "$alpha/docs/LOG.md"
mkdir -p "$alpha/workspace/sessions"
printf '# Note\n\nNext: note next A\nCheck: x\n' > "$alpha/workspace/sessions/feature-a.md"
git -C "$alpha" add -A; git -C "$alpha" commit -qm init
git -C "$alpha" checkout -q -b feature/c
printf 'Next: c\n' > "$alpha/workspace/sessions/feature-c.md"; git -C "$alpha" add -A; git -C "$alpha" commit -qm c
git -C "$alpha" checkout -q feature/a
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
# fake PR lister: Alpha has 2 PRs, anything else fails
cat > "$tmp/facts" <<'F'
#!/bin/sh
echo called >> "$FACTS_LOG"
case $1 in *Alpha) echo "prs: 2"; echo "pr: #1 t (b)" ;; *) echo "prs: ? (gh failed)"; exit 1 ;; esac
F
printf '#!/bin/sh\necho "inbox: a 3 · b 1 · ? 1"\n' > "$tmp/ideas-ok"
printf '#!/bin/sh\nexit 2\n' > "$tmp/ideas-fail"

run() { # <script> <idea stand-in> [args]
  S=$1; I=$2; shift 2
  mkdir -p "$tmp/home/docs" "$tmp/kit/home-kit-status"; cp "$S" "$tmp/kit/home-kit-status/status.sh"
  rm -f "$tmp/home/STATUS.md" "$tmp/gh-calls" "$tmp/facts-calls"; [ -n "${KEEP_CACHE:-}" ] || rm -f "$tmp/cache"
  PATH="$tmp/bin:$PATH" STATUS_PR_CACHE="$tmp/cache" STATUS_REGISTRY_FILE="$tmp/registry" STATUS_REPO_FACTS="$tmp/facts" STATUS_IDEA_CMD="$I" \
    sh "$tmp/kit/home-kit-status/status.sh" --home "$tmp/home" "$@" > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"
}

suite() {
  run "$1" "$tmp/ideas-ok"
  check "default: no network (gh and the PR lister never called, origin not fetched)" "rc 0 && [ ! -e '$tmp/gh-calls' ] && [ ! -e '$tmp/facts-calls' ] && [ \"\$(git -C '$beta' rev-parse refs/remotes/origin/main)\" = \"$beta_origin\" ]"
  check "default, no cache: PR cell is - and the rest of the row is still filled" "row Alpha | grep -Fq '| - | note next A | 3 |' && row Beta | grep -Fq '| LOG next B |'"
  check "default writes no cache" "[ ! -e '$tmp/cache' ]"
  run "$1" "$tmp/ideas-ok" --fetch
  check "--fetch: asks the PR lister, fetches origin, writes the cache" "rc 0 && [ -s '$tmp/facts-calls' ] && [ \"\$(git -C '$beta' rev-parse refs/remotes/origin/main)\" != \"$beta_origin\" ] && grep -q '^Alpha	2	[0-9]' '$tmp/cache' && ! grep -q '^Beta' '$tmp/cache'"
  git -C "$beta" update-ref refs/remotes/origin/main "$beta_origin"
  run "$1" "$tmp/ideas-ok" --fetch
  check "exit 0, header and separator" "rc 0 && head -n 1 '$tmp/out' | grep -Fxq '| repo | last LOG line | open PRs | next step | ideas | live sessions |' && sed -n 2p '$tmp/out' | grep -q '^| --- |'"
  check "one row per registry repo, in order" "[ \"\$(sed -n '3,\$p' '$tmp/out' | cut -d' ' -f2 | tr '\n' ,)\" = 'Alpha,Beta,Gone,' ]"
  check "Alpha: date and gist from its LOG line, without the Next: text" "row Alpha | grep -Fq '| 2026-12-01 Did the alpha thing. |'"
  check "Alpha: open PRs from the lister" "row Alpha | grep -Fq '| 2 |'"
  check "Alpha: next step is the current branch's session note Next:" "row Alpha | grep -Fq '| note next A |' && ! row Alpha | grep -q 'LOG next A'"
  check "Alpha: ideas from the count (by short name)" "row Alpha | grep -Fq '| 3 |'"
  check "Alpha: live sessions are branches with a note, checked-out one marked wt" "row Alpha | grep -Fq '| 2: feature/a (wt), feature/c |'"
  check "Beta: next step falls back to the LOG line's Next: text" "row Beta | grep -Fq '| LOG next B |'"
  check "Beta: date with a counter, pipe in the text does not break the table" "row Beta | grep -Fq '| 2026-11-30 Beta work with a   pipe. |'"
  check "Beta: failing PR lister prints ? and the table goes on" "row Beta | grep -Fq '| ? |' && row Gone | grep -q '^| Gone (g) | -'"
  check "Beta: no session notes: live sessions -, ideas 1" "row Beta | grep -Fq '| 1 | - |'"
  check "missing clone: a - in every column" "[ \"\$(row Gone)\" = '| Gone (g) | - | - | - | - | - |' ]"
  check "STATUS.md written, identical to the printed table" "cmp -s '$tmp/out' '$tmp/home/STATUS.md'"
  check "no repo touched (status, HEAD) and no file added" "[ \"\$(git -C '$alpha' status --porcelain; git -C '$alpha' rev-parse HEAD)\" = \"$before_a\" ] && [ \"\$(git -C '$beta' status --porcelain; git -C '$beta' rev-parse HEAD)\" = \"$before_b\" ]"

  run "$1" "$tmp/ideas-fail"
  check "failing idea count: ? in the ideas cell, table still printed" "rc 0 && row Alpha | grep -Fq '| ? | 2: feature/a' && row Beta | grep -Fq '| ? | - |'"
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
  run "$1" "$tmp/ideas-ok" --bogus
  check "unknown argument: exit 1" "rc 1"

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
mutate "missing clone row dropped" 's/printf .%s\\t-\\t-\\t-\\t-\\t-\\n. "\$label" >> "\$rows"; continue/continue/'

[ "$fails" -eq 0 ] && echo "all ok" || echo "$fails FAILED"
[ "$fails" -eq 0 ]
