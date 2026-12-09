#!/bin/sh
# Fixture test for main-commit.sh (the home kit body), which wraps branch-commit: every case builds a throwaway
# clone plus a bare remote in a temp folder, with the installed branch-commit and policy copies, and
# runs the script there; it never touches this repo or its origin. It checks the CLI contract (modes,
# output, exit codes, the folder rule, the settings it reads); branch-commit's own internals (retries,
# rebuilds, races) are tested in the toolbox.
# Runs in the toolbox: branch-commit, settings and the hooks template come from their toolbox folders.
# Usage: sh skills/home-kit-main-commit/test.sh    (one line per check, exit 1 if any fail)
set -u
sdir="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$sdir/../.." && pwd)"
skills="$repo/skills"
[ -f "$skills/branch-commit/branch-commit.sh" ] && [ -f "$skills/settings/policy.sh" ] || { echo "test: toolbox skills not found under $skills" >&2; exit 2; }
tmp=$(mktemp -d) && tmp=$(cd "$tmp" && { pwd -W 2>/dev/null || pwd; }) || exit 2
trap 'rm -rf "$tmp"' EXIT INT TERM
fails=0
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; sed 's/^/     out: /' "$tmp/out"; sed 's/^/     err: /' "$tmp/err"; fi; }
rc() { [ "$(cat "$tmp/rc")" = "$1" ]; }
out_is() { [ "$(cat "$tmp/out")" = "$1" ]; }
on_remote() { git -C "$r" show "main:$1" 2> /dev/null; }

n=0
# install <folder> <branch> <main-paths text>: scripts, hooks copy, installed skills and settings in a clone
install() {
  mkdir -p "$1/scripts" "$1/docs/agents" "$1/.githooks"
  printf '%s\n' "$3" > "$1/scripts/main-paths"
  for f in policy.sh parse.awk defaults.md; do cp "$repo/templates/.githooks/$f" "$1/.githooks/$f"; done
  printf '%s\n' "- main_branch: $2" '- main_paths_file: scripts/main-paths' > "$1/docs/agents/workflow-settings.md"
}
# mkenv: sets e (folder), r (bare remote), c (clone, on branch feature/x, dirty)
mkenv() {
  n=$((n + 1)); e="$tmp/e$n"; r="$e/remote.git"; c="$e/clone"; mkdir -p "$e"
  git init -q --bare -b main "$r"
  git clone -q "$r" "$c" 2> /dev/null; git -C "$c" config core.autocrlf false
  git -C "$c" checkout -q -b main 2> /dev/null
  install "$c" main "$(printf "# fixture\ninbox/\nmarkers/\nmachines/\ndocs/LOG.md append")"
  echo readme > "$c/README.md"
  git -C "$c" add -A; git -C "$c" commit -qm init; git -C "$c" push -q origin main 2> /dev/null
  git -C "$c" checkout -q -b feature/x
  echo dirty >> "$c/README.md"; echo scratch > "$c/untracked.txt"
}
# mc <args...>: run the body against the clone as its home
mc() { sh "$sdir/main-commit.sh" --home "$c" "$@" > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"; }

mkenv
mc append inbox/a.md 'one' -m 'chore(inbox): one'
check "append: pushed, line on the remote" "rc 0 && out_is pushed && [ \"\$(on_remote inbox/a.md)\" = one ]"
mc append inbox/a.md 'two' -m 'chore(inbox): two'
check "append: second line is added after the first" "[ \"\$(on_remote inbox/a.md | tr '\n' ,)\" = one,two, ]"
check "append: commit message used" "[ \"\$(git -C '$r' log -1 --format=%s main)\" = 'chore(inbox): two' ]"
check "append: working tree and branch untouched" "[ \"\$(git -C '$c' status --porcelain | tr -d '\r')\" = \" M README.md
?? untracked.txt\" ] && [ \"\$(git -C '$c' symbolic-ref --short HEAD)\" = feature/x ] && [ ! -e '$c/inbox' ]"
check "append: remote main equals local main" "[ \"\$(git -C '$r' rev-parse main)\" = \"\$(git -C '$c' rev-parse main)\" ]"
mc append markers/m.md 'x' -m 'chore(markers): x'
check "append: other allowed folder (markers/)" "rc 0 && out_is pushed"
mc append inbox/a.md 'with "quotes" $HOME and /slash' -m 'chore(inbox): odd'
check "append: line kept verbatim" "on_remote inbox/a.md | grep -Fxq 'with \"quotes\" \$HOME and /slash'"

printf 'alpha\nbeta\n' > "$e/in.txt"
mc replace machines/box.md "$e/in.txt" -m 'chore(machines): inventory box'
check "replace: new file pushed" "rc 0 && out_is pushed && [ \"\$(on_remote machines/box.md | tr '\n' ,)\" = alpha,beta, ]"
mc replace machines/box.md "$e/in.txt" -m 'chore(machines): again'
check "replace: identical contents is unchanged, no commit" "rc 0 && out_is unchanged && [ \"\$(git -C '$r' log -1 --format=%s main)\" != 'chore(machines): again' ]"
printf 'gamma\n' > "$e/in.txt"
mc replace machines/box.md "$e/in.txt" -m 'chore(machines): changed'
check "replace: new contents replace the file" "rc 0 && out_is pushed && [ \"\$(on_remote machines/box.md)\" = gamma ]"

before=$(git -C "$r" rev-parse main)
mc append README.md 'nope' -m 'x'
check "refused: path outside the allowed folders" "rc 1 && ! grep -q pushed '$tmp/out' && grep -q 'not under an allowed folder' '$tmp/err'"
mc append inbox/../README.md 'nope' -m 'x'
check "refused: .. in the path" "rc 1"
mc append /inbox/a.md 'nope' -m 'x'
check "refused: absolute path" "rc 1"
mc append inbox/ 'nope' -m 'x'
check "refused: the folder itself" "rc 1"
mc append docs/LOG.md 'nope' -m 'x'
check "refused: docs/LOG.md (an append-only entry, not a folder) does not pass through main-commit" "rc 1 && grep -q 'not under an allowed folder' '$tmp/err'"
mc append inbox/a.md
check "bad use: missing arguments" "rc 1"
mc bogus
check "bad use: unknown mode" "rc 1"
mc replace inbox/a.md "$e/missing.txt" -m 'x'
check "bad use: replace with a missing file" "rc 1"
check "refusals write nothing" "[ \"\$(git -C '$r' rev-parse main)\" = \"$before\" ]"

# remove: drop listed lines from a file, applied to the file as it stands on main
mkenv
for l in a b c b; do mc append inbox/a.md "$l" -m "chore(inbox): $l"; done
printf 'b\nc\n' > "$e/rm.txt"
mc remove inbox/a.md "$e/rm.txt" -m 'chore(inbox): clear'
check "remove: pushed, listed lines gone, one copy per listed line" "rc 0 && out_is pushed && [ \"\$(on_remote inbox/a.md | tr '\n' ,)\" = a,b, ]"
check "remove: commit message used" "[ \"\$(git -C '$r' log -1 --format=%s main)\" = 'chore(inbox): clear' ]"
before=$(git -C "$r" rev-parse main)
printf 'a\nnot there\n' > "$e/rm.txt"
mc remove inbox/a.md "$e/rm.txt" -m 'x'
check "remove: a missing line fails, writes nothing" "rc 1 && grep -q 'not there' '$tmp/err' && [ \"\$(git -C '$r' rev-parse main)\" = \"$before\" ] && [ \"\$(on_remote inbox/a.md | tr '\n' ,)\" = a,b, ]"
mc remove README.md "$e/rm.txt" -m 'x'
check "remove: path outside the allowed folders refused" "rc 1 && grep -q 'not under an allowed folder' '$tmp/err'"
mc remove inbox/a.md "$e/missing.txt" -m 'x'
check "remove: missing lines file is bad use" "rc 1"
: > "$e/rm.txt"
mc remove inbox/a.md "$e/rm.txt" -m 'x'
check "remove: empty lines file is unchanged" "rc 0 && out_is unchanged && [ \"\$(git -C '$r' rev-parse main)\" = \"$before\" ]"
printf 'a\r\n' > "$e/rm.txt"
mc remove inbox/a.md "$e/rm.txt" -m 'chore(inbox): crlf list'
check "remove: CRLF in the lines file is ignored" "rc 0 && [ \"\$(on_remote inbox/a.md | tr '\n' ,)\" = b, ]"
mc remove inbox/a.md
check "remove: missing arguments is bad use" "rc 1"

# offline: queued, then push
mkenv
mv "$r" "$e/away.git"
mc append inbox/a.md 'offline' -m 'chore(inbox): offline'
check "offline: queued with a reason, exit 0" "rc 0 && out_is 'queued: push failed, retries next time' && git -C '$c' show main:inbox/a.md | grep -Fxq offline"
mv "$e/away.git" "$r"
mc push
check "push: pushes the queue" "rc 0 && out_is pushed && [ \"\$(on_remote inbox/a.md)\" = offline ]"
mc push
check "push: nothing queued" "rc 0 && out_is 'nothing queued'"

# main checked out: the worktree follows the ref
mkenv; git -C "$c" checkout -q -f main; rm -f "$c/untracked.txt"
mc append inbox/a.md 'on main' -m 'chore(inbox): on main'
check "main checked out: worktree has the line, status clean" "rc 0 && grep -Fxq 'on main' '$c/inbox/a.md' && [ -z \"\$(git -C '$c' status --porcelain)\" ]"

# sync: fast-forwards local main to origin
mkenv
git clone -q "$r" "$e/other" 2> /dev/null; git -C "$e/other" config core.autocrlf false; git -C "$e/other" checkout -q main
mkdir -p "$e/other/inbox"; echo remote > "$e/other/inbox/z.md"
git -C "$e/other" add -A; git -C "$e/other" commit -qm z; git -C "$e/other" push -q origin main 2> /dev/null
mc sync
check "sync: local main catches up, no output" "rc 0 && [ ! -s '$tmp/out' ] && git -C '$c' show main:inbox/z.md | grep -Fxq remote"

# main_branch from settings, and the folders from main-paths
n=$((n + 1)); e="$tmp/e$n"; r="$e/remote.git"; c="$e/clone"; mkdir -p "$e"
git init -q --bare -b trunk "$r"; git clone -q "$r" "$c" 2> /dev/null; git -C "$c" config core.autocrlf false
git -C "$c" checkout -q -b trunk 2> /dev/null
install "$c" trunk "$(printf '# only\nmine/')"
git -C "$c" add -A; git -C "$c" commit -qm init; git -C "$c" push -q origin trunk 2> /dev/null
mc append mine/a.md 'on trunk' -m 'x'
check "main_branch trunk is used; folder from main-paths" "rc 0 && out_is pushed && git -C '$r' show trunk:mine/a.md | grep -Fxq 'on trunk'"
mc append inbox/a.md 'no' -m 'x'
check "a folder not in this repo's main-paths is refused" "rc 1"

# branch-commit missing beside the kit: a clear message
mkenv; mkdir -p "$e/lone"; cp "$sdir/main-commit.sh" "$e/lone/"
sh "$e/lone/main-commit.sh" --home "$c" append inbox/a.md x -m x > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"
check "branch-commit not installed: refused, says to reinstall" "rc 1 && grep -q 'not installed' '$tmp/err' && [ ! -s '$tmp/out' ]"
sh "$sdir/main-commit.sh" append inbox/a.md x -m x > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"
check "no --home: refused" "rc 1 && grep -q -- '--home' '$tmp/err' && [ ! -s '$tmp/out' ]"
sh "$sdir/main-commit.sh" --home "$e/nope" append inbox/a.md x -m x > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"
check "missing home folder: refused" "rc 1 && grep -q 'no such home' '$tmp/err'"

[ "$fails" -eq 0 ] && echo "all ok" || echo "$fails FAILED"
[ "$fails" -eq 0 ]
