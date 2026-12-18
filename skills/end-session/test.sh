#!/bin/sh
# Fixture test for log-lines.sh: throwaway repos with bare remotes in a temp folder, a fake gh first on the PATH
# (the platform module calls it). Never touches this repo or its origin.
# Usage: sh skills/end-session/test.sh    (prints one line per check, exit 1 if any fail)

set -u
here="$(cd "$(dirname "$0")" && pwd)"
script="$here/log-lines.sh"
. "$(cd "$here/../../tools" && pwd)/test-lib.sh"
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

# Fake gh: FAKE_PRS holds the open-PR rows "number<TAB>title<TAB>branch"; FAKE_AUTH=no means not signed in.
fake="$tmp/fakebin"; mkdir -p "$fake"
cat > "$fake/gh" <<'EOF'
#!/bin/sh
case "$1 $2" in
  "auth status") [ "${FAKE_AUTH:-yes}" = yes ] ;;
  "pr list") printf '%b' "${FAKE_PRS:-}" ;;
esac
EOF
chmod +x "$fake/gh"

run() { ( PATH="$fake:$PATH"; capture sh "$script" "$@" ); }
today=$(date +%Y-%m-%d)
words="Shipped the thing (from a tool session, tool PR #5)"
want="## $today: $words"

# mkrepo <name> <optin|noopt> <log|nolog>: bare remote + clone on branch feature/x (pushed, dirty tree).
mkrepo() {
  r="$tmp/$1.git"; c="$tmp/$1"
  git init -q --bare -b main "$r"
  git clone -q "$r" "$c" 2> /dev/null; git -C "$c" config core.autocrlf false
  git -C "$c" checkout -q -b main 2> /dev/null
  mkdir -p "$c/scripts" "$c/docs/agents"
  case $2 in
    optin) printf '%s\n' 'inbox/' 'docs/LOG.md append' > "$c/scripts/main-paths" ;;
    optdir) printf '%s\n' 'inbox/' 'docs/' > "$c/scripts/main-paths" ;;           # a plain folder entry holding the file
    optfolderappend) printf '%s\n' 'inbox/' 'docs append' > "$c/scripts/main-paths" ;; # an append-only folder entry
    *) printf '%s\n' 'inbox/' > "$c/scripts/main-paths" ;;
  esac
  printf '%s\n' '- platform: github' '- main_paths_file: scripts/main-paths' > "$c/docs/agents/workflow-settings.md"
  [ "$3" = log ] && printf '## 2026-01-01: first\n' > "$c/docs/LOG.md"
  echo readme > "$c/README.md"
  git -C "$c" add -A; git -C "$c" commit -qm init; git -C "$c" push -q origin main 2> /dev/null
  git -C "$c" checkout -q -b feature/x
  echo pr > "$c/pr.txt"; git -C "$c" add -A; git -C "$c" commit -qm pr; git -C "$c" push -q origin feature/x 2> /dev/null
  echo dirty >> "$c/README.md"; echo scratch > "$c/untracked.txt"
}
remote_file() { git -C "$tmp/$1.git" show "$2:docs/LOG.md" 2> /dev/null; }
snap() { git -C "$1" status --porcelain; git -C "$1" symbolic-ref HEAD; git -C "$1" rev-parse HEAD; cat "$1/README.md"; }

# 1. Opted in: the line lands on main.
mkrepo a optin log; before=$(snap "$tmp/a")
FAKE_PRS= run "$tmp/a" "$words"
check "opted in: exit 0, ok main" 'rc 0 && has "log: a ok main"'
check "opted in: line on origin main" 'remote_file a main | grep -qxF -- "$want"'
check "opted in: old line kept" 'remote_file a main | grep -qxF "## 2026-01-01: first"'
check "opted in: working tree and HEAD untouched" '[ "$(snap "$tmp/a")" = "$before" ]'
check "opted in: PR branch untouched" '! remote_file a feature/x | grep -qF -- "$today"'

# 1b. Opted in by the policy's other entry forms (a plain folder "docs/", an append-only folder "docs append"): the line lands on main.
mkrepo n optdir log; mkrepo o optfolderappend log
FAKE_PRS= run "$tmp/n" "$words"
check "plain folder entry docs/: ok main, line on origin main" 'rc 0 && has "log: n ok main" && remote_file n main | grep -qxF -- "$want"'
FAKE_PRS= run "$tmp/o" "$words"
check "append-only folder entry docs: ok main, line on origin main" 'rc 0 && has "log: o ok main" && remote_file o main | grep -qxF -- "$want"'

# 2. Not opted in, the target's open PR (number 12, not the session's #5 in the words): the line lands on the PR branch.
mkrepo b noopt log; git -C "$tmp/b" checkout -q main; before=$(snap "$tmp/b"); main_before=$(git -C "$tmp/b.git" rev-parse main)
FAKE_PRS='5\tUnrelated (v2)\tfeature/y\n12\tAdd thing (v2)\tfeature/x\n' run "$tmp/b" "$words" 12
check "no opt-in, target PR 12 (session PR 5): exit 0, ok on the PR branch" 'rc 0 && has "log: b ok feature/x"'
check "no opt-in, open PR: line on origin feature/x" 'remote_file b feature/x | grep -qxF -- "$want"'
check "no opt-in, open PR: main untouched" '[ "$(git -C "$tmp/b.git" rev-parse main)" = "$main_before" ]'
check "no opt-in, open PR: working tree untouched" '[ "$(snap "$tmp/b")" = "$before" ]'
FAKE_PRS='5\tUnrelated\tfeature/x\n' run "$tmp/b" "$words" 12
check "target PR absent, unrelated PR shares the session number: skipped" 'rc 3 && has "log: b skipped (no main opt-in, no open PR)"'

# 3. Not opted in, no open PR or no number: skipped, nothing written.
mkrepo c noopt log; main_before=$(git -C "$tmp/c.git" rev-parse main); br_before=$(git -C "$tmp/c.git" rev-parse feature/x)
FAKE_PRS= run "$tmp/c" "$words" 12
check "no opt-in, no PR: skipped, exit 3" 'rc 3 && has "log: c skipped (no main opt-in, no open PR)"'
check "no opt-in, no PR: remote unchanged" '[ "$(git -C "$tmp/c.git" rev-parse main)" = "$main_before" ] && [ "$(git -C "$tmp/c.git" rev-parse feature/x)" = "$br_before" ]'
FAKE_PRS='9\tOther\tfeature/x\n' run "$tmp/c" "$words" 12
check "other PR number open only: skipped" 'rc 3 && has "log: c skipped (no main opt-in, no open PR)"'
FAKE_PRS='5\tSession number\tfeature/x\n' run "$tmp/c" "$words"
check "no PR number given: skipped, #n in the words is never used" 'rc 3 && has "log: c skipped (no main opt-in, no PR number given)"'
FAKE_AUTH=no run "$tmp/c" "$words" 12
check "platform not signed in: skipped" 'rc 3 && has "log: c skipped (no main opt-in, no open PR)"'

# 3a. Not opted in, local main behind origin and checked out: skipped, and main, the index and the worktree stay as they were.
mkrepo k noopt log
git clone -q "$tmp/k.git" "$tmp/k-other" 2> /dev/null; git -C "$tmp/k-other" config core.autocrlf false
git -C "$tmp/k" checkout -q -- README.md   # plain case: clean tree apart from the untracked scratch file
echo theirs > "$tmp/k-other/theirs.txt"; git -C "$tmp/k-other" add theirs.txt; git -C "$tmp/k-other" commit -qm "remote moves"; git -C "$tmp/k-other" push -q origin main 2> /dev/null
git -C "$tmp/k" checkout -q main; git -C "$tmp/k" fetch -q origin
before=$(snap "$tmp/k"); idx_before=$(git -C "$tmp/k" diff --cached)
FAKE_PRS= run "$tmp/k" "$words"
check "no opt-in, main behind and checked out: skipped, exit 3" 'rc 3 && has "log: k skipped (no main opt-in, no PR number given)"'
check "no opt-in, main behind and checked out: main, index and worktree untouched" '[ "$(snap "$tmp/k")" = "$before" ] && [ "$(git -C "$tmp/k" diff --cached)" = "$idx_before" ] && [ ! -e "$tmp/k/theirs.txt" ]'
# the same with a local README edit that conflicts with origin's change (mkrepo leaves README dirty)
mkrepo l noopt log
git clone -q "$tmp/l.git" "$tmp/l-other" 2> /dev/null; git -C "$tmp/l-other" config core.autocrlf false
echo theirs >> "$tmp/l-other/README.md"; git -C "$tmp/l-other" commit -qam "remote moves"; git -C "$tmp/l-other" push -q origin main 2> /dev/null
git -C "$tmp/l" checkout -q main; git -C "$tmp/l" fetch -q origin
before=$(snap "$tmp/l"); idx_before=$(git -C "$tmp/l" diff --cached)
FAKE_PRS= run "$tmp/l" "$words"
check "no opt-in, conflicting local edit: skipped, ref, index and worktree untouched" 'rc 3 && [ "$(snap "$tmp/l")" = "$before" ] && [ "$(git -C "$tmp/l" diff --cached)" = "$idx_before" ]'

# 3a2. Opted in, but a queued commit on local main is outside the allow-list: branch-commit's refusal is shown (stderr).
mkrepo m optin log
git -C "$tmp/m" checkout -q main; echo bad > "$tmp/m/bad.txt"; git -C "$tmp/m" add bad.txt; git -C "$tmp/m" commit -qm "bad queued"
FAKE_PRS= run "$tmp/m" "$words"
check "opted in, queued commit refused: skipped line, refusal shown on stderr" 'rc 3 && grep -q "refused on main" "$tmp/err"'

# 3b. PR branch is ahead of origin (unpushed WIP): skipped, never pushed.
mkrepo h noopt log
echo wip > "$tmp/h/wip.txt"; git -C "$tmp/h" add wip.txt; git -C "$tmp/h" commit -qm wip
br_before=$(git -C "$tmp/h.git" rev-parse feature/x)
FAKE_PRS='12\tT\tfeature/x\n' run "$tmp/h" "$words" 12
check "PR branch ahead of origin: skipped, exit 3" 'rc 3 && has "log: h skipped (PR branch feature/x has unpushed local commits)"'
check "PR branch ahead of origin: nothing pushed" '[ "$(git -C "$tmp/h.git" rev-parse feature/x)" = "$br_before" ]'

# 3c. PR branch checked out in the clone with a dirty docs/LOG.md: line lands on origin, edit kept, the reset hint is shown.
mkrepo i noopt log
git -C "$tmp/i" checkout -q -- README.md; printf 'scratch\n' >> "$tmp/i/pr.txt"
printf '## 2026-01-01: first\n## local note\n' > "$tmp/i/docs/LOG.md"
git -C "$tmp/i" add docs/LOG.md; git -C "$tmp/i" commit -qm "log local"; git -C "$tmp/i" push -q origin feature/x 2> /dev/null
echo '## mine' >> "$tmp/i/docs/LOG.md"
FAKE_PRS='12\tT\tfeature/x\n' run "$tmp/i" "$words" 12
check "checked-out PR branch, dirty LOG.md: ok" 'rc 0 && has "log: i ok feature/x"'
check "checked-out PR branch: line on origin, dirty LOG.md edit kept" 'remote_file i feature/x | grep -qxF -- "$want" && grep -qxF "## mine" "$tmp/i/docs/LOG.md"'
check "checked-out PR branch: branch-commit warning passed on (success path)" 'grep -q "git reset --keep feature/x" "$tmp/err"'

# 3d. Opted in but no local main: made from origin/main; name comes from the remote, not a worktree folder.
mkrepo j optin log
git -C "$tmp/j" checkout -q feature/x; git -C "$tmp/j" branch -q -D main
git -C "$tmp/j" worktree add -q "$tmp/wt-other" feature/x 2> /dev/null || git -C "$tmp/j" worktree add -q "$tmp/wt-other" -b wt/x
FAKE_PRS= run "$tmp/wt-other" "$words"
check "no local main + worktree path: ok main, repo name from the remote" 'rc 0 && has "log: j ok main"'
check "no local main: line on origin main" 'remote_file j main | grep -qxF -- "$want"'

# 4. No docs/LOG.md: skipped, the file is not created anywhere.
mkrepo d optin nolog
FAKE_PRS='5\tT\tfeature/x\n' run "$tmp/d" "$words"
check "no docs/LOG.md: skipped, exit 3" 'rc 3 && has "log: d skipped (no docs/LOG.md)"'
check "no docs/LOG.md: not created on main or the PR branch" '! remote_file d main > /dev/null && ! remote_file d feature/x > /dev/null && [ ! -e "$tmp/d/docs/LOG.md" ]'

# 5. Push fails: the commit is kept, the line says failed.
mkrepo e optin log
git -C "$tmp/e" remote set-url origin "$tmp/does-not-exist.git"
FAKE_PRS= run "$tmp/e" "$words"
check "push fails: failed line, exit 1" 'rc 1 && has "log: does-not-exist failed push failed (commit kept on main, not pushed)"'
check "push fails: commit kept on local main" 'git -C "$tmp/e" show main:docs/LOG.md | grep -qxF -- "$want"'

# 6. The loop the skill runs: a failing repo does not stop the next one.
mkrepo f optin log; mkrepo g optin log
git -C "$tmp/f" remote set-url origin "$tmp/does-not-exist.git"
loop() { for p in "$tmp/f" "$tmp/g"; do ( PATH="$fake:$PATH"; FAKE_PRS= sh "$script" "$p" "$words" ); done; }
capture loop
check "loop: both result lines, first failed, second ok" 'grep -q "^log: does-not-exist failed " "$tmp/out" && has "log: g ok main"'
check "loop: second repo has the line on origin" 'remote_file g main | grep -qxF -- "$want"'

# 6b. A line added to another repo's open PR branch survives that repo's own same-day saves (own entry there already, or not yet).
sf="$here/../session-facts/session-facts.sh"
printf '# Session note: feature/x\n\nNext: go on.\n' > "$tmp/note.md"
save() { ( cd "$1" && git config user.name test && git config user.email test@example.invalid && capture sh "$sf" "$1" save --note "$tmp/note.md" --log "$2" ); }
mkrepo p noopt log; mkrepo q noopt log
git -C "$tmp/p" checkout -q -- README.md; git -C "$tmp/q" checkout -q -- README.md
save "$tmp/p" "own work one"; git -C "$tmp/p" push -q origin feature/x 2> /dev/null
FAKE_PRS='12\tT\tfeature/x\n' run "$tmp/p" "$words" 12; git -C "$tmp/p" reset -q --keep feature/x
save "$tmp/p" "own work two"
check "foreign line then the repo's own same-day save: both lines in docs/LOG.md" 'grep -qxF -- "$want" "$tmp/p/docs/LOG.md" && grep -qxF "## $today: own work two" "$tmp/p/docs/LOG.md"'
check "a second own save replaced only its own entry" '! grep -qxF "## $today: own work one" "$tmp/p/docs/LOG.md" && [ "$(grep -c -- "^## $today" "$tmp/p/docs/LOG.md")" = 2 ]'
FAKE_PRS='12\tT\tfeature/x\n' run "$tmp/q" "$words" 12; git -C "$tmp/q" reset -q --keep feature/x
save "$tmp/q" "own work one"; save "$tmp/q" "own work two"
check "no own entry yet: foreign line kept, own entry added then replaced" 'grep -qxF -- "$want" "$tmp/q/docs/LOG.md" && grep -qxF "## $today: own work two" "$tmp/q/docs/LOG.md" && ! grep -qxF "## $today: own work one" "$tmp/q/docs/LOG.md"'

# 6c. The same line on main (log-lines) and on the PR branch (a same-day save of the same text): after the merge, with the
# union driver set in the repo's .gitattributes, docs/LOG.md holds it once; a line that differs slightly is kept as well.
mkrepo u optin log
git -C "$tmp/u" checkout -q -- README.md
cp "$here/../../.gitattributes" "$tmp/u/.gitattributes"
git -C "$tmp/u" checkout -q main; git -C "$tmp/u" add .gitattributes; git -C "$tmp/u" commit -qm attrs; git -C "$tmp/u" push -q origin main 2> /dev/null
git -C "$tmp/u" checkout -q feature/x; git -C "$tmp/u" merge -q main 2> /dev/null; git -C "$tmp/u" push -q origin feature/x 2> /dev/null
FAKE_PRS= run "$tmp/u" "$words"
FAKE_PRS= run "$tmp/u" "Other thing (from a tool session, tool PR #6)"
fline="## $today: Branch note (from a tool session, tool PR #7)"   # another repo's line already on the PR branch, below where a save puts its own
{ printf '%s\n\n' "$fline"; cat "$tmp/u/docs/LOG.md"; } > "$tmp/u-log"; cp "$tmp/u-log" "$tmp/u/docs/LOG.md"; git -C "$tmp/u" commit -qam "foreign line on branch"
save "$tmp/u" "$words"; git -C "$tmp/u" push -q origin feature/x 2> /dev/null
git -C "$tmp/u" checkout -q main; git -C "$tmp/u" pull -q origin main 2> /dev/null; git -C "$tmp/u" merge -q --no-edit feature/x > /dev/null 2>&1
check "same line on main and on the PR branch: docs/LOG.md holds it once after the union merge" '[ "$(grep -cxF -- "$want" "$tmp/u/docs/LOG.md")" = 1 ]'
check "the other line on main is kept" 'grep -qxF -- "## $today: Other thing (from a tool session, tool PR #6)" "$tmp/u/docs/LOG.md"'

# 7. Usage.
run
check "no arguments: usage, exit 2" 'rc 2'
run "$tmp/a" ""
check "empty words: usage, exit 2" 'rc 2'
run "$tmp/nothing" "$words"
check "not a folder: failed, exit 1" 'rc 1 && grep -q "failed (not a folder)" "$tmp/out"'

finish
