#!/bin/sh
# Fixture test for branch-commit.sh: every case builds a throwaway clone plus a bare remote in a
# temp folder and runs the script against it; it never touches this repo or its origin. A mutation
# check at the end runs the suite against deliberately broken copies of the script.
# Usage: sh skills/branch-commit/test.sh [--mutations]    (prints one line per check, exit 1 if any fail)
# The mutation checks are slow (~40 min), so they run only with --mutations or MUTATIONS=1; CI passes the flag.

set -u
run_mutations=0
[ "${MUTATIONS:-}" = 1 ] && run_mutations=1
for a in "$@"; do [ "$a" = --mutations ] && run_mutations=1; done
here="$(cd "$(dirname "$0")" && pwd)"
real="$here/branch-commit.sh"
settings_dir="$(cd "$here/../settings" && pwd)"
. "$(cd "$here/../../tools" && pwd)/test-lib.sh"
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

on_remote() { git -C "$r" show "main:$1" 2> /dev/null; }
out_is() { [ "$(cat "$tmp/out")" = "$1" ]; }
tip() { git -C "$r" rev-parse "${1:-main}"; }
linear() { [ "$(git -C "$r" rev-list --merges "${1:-main}" | wc -l | tr -d ' ')" = 0 ]; }

# install_script <script> <name>: a copy of the script with the settings module beside it
# (the script finds policy.sh at ../settings), so a mutated copy still has its policy.
install_script() {
  mkdir -p "$tmp/sk-$2/branch-commit"; cp "$1" "$tmp/sk-$2/branch-commit/branch-commit.sh"
  [ -d "$tmp/sk-$2/settings" ] || cp -r "$settings_dir" "$tmp/sk-$2/settings"
  S="$tmp/sk-$2/branch-commit/branch-commit.sh"
}

n=0
# mkenv: sets e (folder), r (bare remote), c (clone, on branch feature/x, dirty). main carries the
# settings and an allow-list: inbox/ markers/ machines/ as folders, docs/LOG.md append-only.
mkenv() {
  n=$((n + 1)); e="$tmp/e$n"; r="$e/remote.git"; c="$e/clone"; mkdir -p "$e"
  git init -q --bare -b main "$r"
  git clone -q "$r" "$c" 2> /dev/null; git -C "$c" config core.autocrlf false
  git -C "$c" checkout -q -b main 2> /dev/null
  mkdir -p "$c/scripts" "$c/docs/agents"
  printf '%s\n' '# allowed' 'inbox/' 'markers/' 'machines/' 'docs/LOG.md append' > "$c/scripts/main-paths"
  printf '%s\n' '- main_paths_file: scripts/main-paths' > "$c/docs/agents/workflow-settings.md"
  printf 'l1\nl2\n' > "$c/docs/LOG.md"
  echo readme > "$c/README.md"
  git -C "$c" add -A; git -C "$c" commit -qm init; git -C "$c" push -q origin main 2> /dev/null
  git -C "$c" checkout -q -b feature/x
  echo dirty >> "$c/README.md"; echo scratch > "$c/untracked.txt"
}
# bc <args...>: run the script on the clone, branch main; bcb <branch> <args...> names the branch
bcb() { b=$1; shift; capture sh "$S" "$c" "$b" "$@"; }
bc() { bcb main "$@"; }
clone_other() { # a second clone of the remote, on main
  git clone -q "$r" "$e/other" 2> /dev/null; git -C "$e/other" config core.autocrlf false; git -C "$e/other" checkout -q main
}
other() { sh "$S" "$e/other" main "$@" > /dev/null 2>&1; }
# hand_commit <path> <file|-> <message>: a commit made by hand on local main, outside the script
# (the file's contents, or '-' to delete <path>)
hand_commit() {
  rm -f "$e/idx"
  GIT_INDEX_FILE="$e/idx" git -C "$c" read-tree main
  if [ "$2" = - ]; then
    GIT_INDEX_FILE="$e/idx" git -C "$c" update-index --force-remove -- "$1"
  else
    blob=$(git -C "$c" hash-object -w "$2")
    GIT_INDEX_FILE="$e/idx" git -C "$c" update-index --add --cacheinfo "100644,$blob,$1"
  fi
  git -C "$c" update-ref refs/heads/main "$(git -C "$c" commit-tree -p main -m "$3" "$(GIT_INDEX_FILE="$e/idx" git -C "$c" write-tree)")"
}

suite() {
  install_script "$1" "$2"

  mkenv
  bc append inbox/a.md 'one' -m 'chore(inbox): one'
  check "append: pushed, line on the remote" "rc 0 && out_is pushed && [ \"\$(on_remote inbox/a.md)\" = one ]"
  bc append inbox/a.md 'two' -m 'chore(inbox): two'
  check "append: second line is added after the first" "[ \"\$(on_remote inbox/a.md | tr '\n' ,)\" = one,two, ]"
  check "append: commit message used" "[ \"\$(git -C '$r' log -1 --format=%s main)\" = 'chore(inbox): two' ]"
  check "append: working tree and branch untouched" "[ \"\$(git -C '$c' status --porcelain | tr -d '\r')\" = \" M README.md
?? untracked.txt\" ] && [ \"\$(git -C '$c' symbolic-ref --short HEAD)\" = feature/x ] && [ ! -e '$c/inbox' ]"
  check "append: remote main equals local main" "[ \"\$(tip)\" = \"\$(git -C '$c' rev-parse main)\" ]"
  bc append markers/m.md 'x' -m 'chore(markers): x'
  check "append: other allowed folder (markers/)" "rc 0 && out_is pushed"
  bc append inbox/a.md 'with "quotes" $HOME and /slash' -m 'chore(inbox): odd'
  check "append: line kept verbatim" "on_remote inbox/a.md | grep -Fxq 'with \"quotes\" \$HOME and /slash'"
  bc append docs/LOG.md 'l3' -m 'docs(log): l3'
  check "append-only entry: an appended line is allowed" "rc 0 && out_is pushed && [ \"\$(on_remote docs/LOG.md | tr '\n' ,)\" = l1,l2,l3, ]"

  printf 'alpha\nbeta\n' > "$e/in.txt"
  bc replace machines/box.md "$e/in.txt" -m 'chore(machines): inventory box'
  check "replace: new file pushed" "rc 0 && out_is pushed && [ \"\$(on_remote machines/box.md | tr '\n' ,)\" = alpha,beta, ]"
  bc replace machines/box.md "$e/in.txt" -m 'chore(machines): again'
  check "replace: identical contents is unchanged, no commit" "rc 0 && out_is unchanged && [ \"\$(git -C '$r' log -1 --format=%s main)\" != 'chore(machines): again' ]"
  printf 'gamma\n' > "$e/in.txt"
  bc replace machines/box.md "$e/in.txt" -m 'chore(machines): changed'
  check "replace: new contents replace the file" "rc 0 && out_is pushed && [ \"\$(on_remote machines/box.md)\" = gamma ]"

  # the guarded branch: the allow-list decides
  before=$(tip)
  bc append README.md 'nope' -m 'x'
  check "refused on main: path outside the allow-list, names the path" "rc 1 && ! grep -q pushed '$tmp/out' && grep -q 'README.md' '$tmp/err' && grep -q 'refused on main' '$tmp/err'"
  printf 'l1\nCHANGED\nl3\n' > "$e/in.txt"
  bc replace docs/LOG.md "$e/in.txt" -m 'x'
  check "refused on main: append-only file with a changed line" "rc 1 && grep -q 'append only' '$tmp/err'"
  printf 'l1\nl2\nl3\nl4\n' > "$e/in.txt"
  bc replace docs/LOG.md "$e/in.txt" -m 'docs(log): l4 by replace'
  check "append-only entry: a replace that only adds lines is allowed" "rc 0 && out_is pushed && [ \"\$(on_remote docs/LOG.md | tail -n 1)\" = l4 ]"
  before2=$(tip)
  check "refusals on main write nothing (local ref too)" "[ \"\$(git -C '$c' rev-parse main)\" = \"\$before2\" ] && [ \"\$before\" != \"\$before2\" ]"
  bc append inbox/../README.md 'nope' -m 'x'
  check "refused: .. in the path" "rc 1"
  bc append /inbox/a.md 'nope' -m 'x'
  check "refused: absolute path" "rc 1"
  bc append inbox/ 'nope' -m 'x'
  check "refused: a folder, not a file" "rc 1"
  bc append inbox/a.md
  check "bad use: missing arguments" "rc 2"
  bc bogus
  check "bad use: unknown mode" "rc 2"
  bc replace inbox/a.md "$e/missing.txt" -m 'x'
  check "bad use: replace with a missing file" "rc 1"
  capture sh "$S" "$c"
  check "bad use: no branch or mode" "rc 2"
  capture sh "$S" "$e/nowhere" main push
  check "bad use: not a folder" "rc 1"
  bcb 'bad branch' push
  check "bad use: a branch name with a space" "rc 2"
  bcb nosuch append inbox/a.md 'x' -m 'x'
  check "bad use: a branch that does not exist locally" "rc 1 && grep -q 'no local nosuch' '$tmp/err'"
  check "refusals write nothing" "[ \"\$(tip)\" = \"\$before2\" ]"

  # a branch that is not the guarded one: any safe path
  mkenv
  git -C "$c" branch notes main; git -C "$c" push -q origin notes 2> /dev/null
  bcb notes append README.md 'on notes' -m 'chore(notes): line'
  check "other branch: a path off the allow-list is committed and pushed" "rc 0 && out_is pushed && git -C '$r' show notes:README.md | grep -Fxq 'on notes'"
  check "other branch: main untouched, working tree untouched" "[ \"\$(tip main)\" = \"\$(git -C '$c' rev-parse main)\" ] && ! on_remote README.md | grep -q 'on notes' && [ \"\$(git -C '$c' symbolic-ref --short HEAD)\" = feature/x ] && ! grep -q 'on notes' '$c/README.md'"
  printf 'l1\nCHANGED\n' > "$e/in.txt"
  bcb notes replace docs/LOG.md "$e/in.txt" -m 'chore(notes): rewrite'
  check "other branch: an append-only file may be rewritten" "rc 0 && out_is pushed"
  bcb notes append ../x 'x' -m 'x'
  check "other branch: .. in the path still refused" "rc 1"

  # remove: drop listed lines from a file, applied to the file as it stands on the branch
  mkenv
  for l in a b c b; do bc append inbox/a.md "$l" -m "chore(inbox): $l"; done
  printf 'b\nc\n' > "$e/rm.txt"
  bc remove inbox/a.md "$e/rm.txt" -m 'chore(inbox): clear'
  check "remove: pushed, listed lines gone, one copy per listed line" "rc 0 && out_is pushed && [ \"\$(on_remote inbox/a.md | tr '\n' ,)\" = a,b, ]"
  check "remove: commit message used" "[ \"\$(git -C '$r' log -1 --format=%s main)\" = 'chore(inbox): clear' ]"
  check "remove: working tree and branch untouched" "[ \"\$(git -C '$c' symbolic-ref --short HEAD)\" = feature/x ] && [ ! -e '$c/inbox' ]"
  before=$(tip)
  printf 'a\nnot there\n' > "$e/rm.txt"
  bc remove inbox/a.md "$e/rm.txt" -m 'x'
  check "remove: a missing line fails, writes nothing (the found line stays)" "rc 1 && grep -q 'not there' '$tmp/err' && [ \"\$(tip)\" = \"$before\" ] && [ \"\$(on_remote inbox/a.md | tr '\n' ,)\" = a,b, ]"
  printf 'a\n' > "$e/rm.txt"
  bc remove inbox/none.md "$e/rm.txt" -m 'x'
  check "remove: a missing file fails" "rc 1 && [ \"\$(tip)\" = \"$before\" ]"
  printf 'readme\n' > "$e/rm.txt"
  bc remove README.md "$e/rm.txt" -m 'x'
  check "remove: path outside the allow-list refused on main" "rc 1 && grep -q 'refused on main' '$tmp/err'"
  printf 'l1\n' > "$e/rm.txt"
  bc remove docs/LOG.md "$e/rm.txt" -m 'x'
  check "remove: a removed line from an append-only file is refused" "rc 1 && grep -q 'append only' '$tmp/err' && [ \"\$(tip)\" = \"$before\" ]"
  bc remove inbox/a.md "$e/missing.txt" -m 'x'
  check "remove: missing lines file is bad use" "rc 1"
  : > "$e/rm.txt"
  bc remove inbox/a.md "$e/rm.txt" -m 'x'
  check "remove: empty lines file is unchanged" "rc 0 && out_is unchanged && [ \"\$(tip)\" = \"$before\" ]"
  printf 'a\r\n' > "$e/rm.txt"
  bc remove inbox/a.md "$e/rm.txt" -m 'chore(inbox): crlf list'
  check "remove: CRLF in the lines file is ignored" "rc 0 && [ \"\$(on_remote inbox/a.md | tr '\n' ,)\" = b, ]"
  bc remove inbox/a.md
  check "remove: missing arguments is bad use" "rc 2"

  # remove: a line appended between the read and the commit survives (the branch moves under the commit)
  racy="$tmp/racy-$2"
  sed '/^  commit=\$(mkcommit/a\
[ -n "${RACE_FLAG:-}" ] \&\& [ ! -e "$RACE_FLAG" ] \&\& { : > "$RACE_FLAG"; sh "$RACE_PLAIN" "$top" "$br" append inbox/a.md late -m late > /dev/null 2>\&1; }' "$1" > "$racy"
  if cmp -s "$1" "$racy"; then bad "race seam did not apply"; fi
  plain=$S
  install_script "$racy" "race-$2"
  mkenv
  for l in keep drop1 drop2; do capture sh "$plain" "$c" main append inbox/a.md "$l" -m "chore(inbox): $l"; done
  printf 'drop1\ndrop2\n' > "$e/rm.txt"
  export RACE_FLAG="$e/raced" RACE_PLAIN="$plain"
  bc remove inbox/a.md "$e/rm.txt" -m 'chore(inbox): clear'
  unset RACE_FLAG RACE_PLAIN
  check "remove: line appended during the commit survives" "rc 0 && out_is pushed && [ -e '$e/raced' ] && [ \"\$(on_remote inbox/a.md | tr '\n' ,)\" = keep,late, ]"
  check "remove: history is linear after the retry" "linear"
  S=$plain

  # prepend: a newest-first LOG gets the line above the first "## " entry, under the header
  mkenv
  printf '# Log\n\nOne line per session, newest first.\n\n## 2026-01-02: older\n\n## 2026-01-01: oldest\n' > "$e/log.txt"
  hand_commit docs/LOG.md "$e/log.txt" 'docs(log): header'; git -C "$c" push -q origin main 2> /dev/null
  bc prepend docs/LOG.md '## 2026-01-03: new' -m 'docs(log): new'
  check "prepend: line goes under the header, above the first entry, blank-line separated; append policy accepts it" "rc 0 && out_is pushed && [ \"\$(on_remote docs/LOG.md | tr '\n' '|')\" = '# Log||One line per session, newest first.||## 2026-01-03: new||## 2026-01-02: older||## 2026-01-01: oldest|' ]"
  bc prepend docs/LOG.md 'x\y $HOME' -m 'docs(log): odd'
  check "prepend: backslashes and dollars kept verbatim" "rc 0 && on_remote docs/LOG.md | grep -Fxq 'x\\y \$HOME'"
  bc prepend README.md 'nope' -m 'x'
  check "prepend: refused outside the allow-list" "rc 1 && grep -q 'refused' '$tmp/err'"
  # a file with no "## " line: after the header, blank-line separated
  mkenv
  printf '# Log\n\nIntro.\n' > "$e/log.txt"
  hand_commit docs/LOG.md "$e/log.txt" 'docs(log): header only'; git -C "$c" push -q origin main 2> /dev/null
  bc prepend docs/LOG.md '## 2026-01-01: first' -m 'docs(log): first'
  check "prepend: no entry yet, the line goes after the header" "rc 0 && out_is pushed && [ \"\$(on_remote docs/LOG.md | tr '\n' '|')\" = '# Log||Intro.||## 2026-01-01: first|' ]"
  bc prepend inbox/new.md 'only' -m 'chore(inbox): new'
  check "prepend: missing file is created" "rc 0 && [ \"\$(on_remote inbox/new.md)\" = only ]"

  # prepend: a queued prepend is replayed as an insert at the top of origin's newer file
  mkenv
  clone_other
  printf '# Log\n\n## 2026-01-01: old\n' > "$e/log.txt"
  hand_commit docs/LOG.md "$e/log.txt" 'docs(log): header'; git -C "$c" push -q origin main 2> /dev/null
  git -C "$e/other" pull -q origin main 2> /dev/null
  mv "$r" "$e/away.git"
  bc prepend docs/LOG.md '## 2026-01-02: queued on A' -m 'docs(log): A'
  mv "$e/away.git" "$r"
  other prepend docs/LOG.md '## 2026-01-02: pushed from B' -m 'docs(log): B'
  bc push
  check "diverged: queued prepend rebuilt at the top, B's line kept, none lost or doubled" "rc 0 && out_is pushed && linear && [ \"\$(on_remote docs/LOG.md | tr '\n' '|')\" = '# Log||## 2026-01-02: queued on A||## 2026-01-02: pushed from B||## 2026-01-01: old|' ]"

  # offline: queued, then push
  mkenv
  mv "$r" "$e/away.git"
  bc append inbox/a.md 'offline' -m 'chore(inbox): offline'
  check "offline: queued with a reason, exit 0" "rc 0 && out_is 'queued: push failed, retries next time' && git -C '$c' show main:inbox/a.md | grep -Fxq offline"
  mv "$e/away.git" "$r"
  bc push
  check "push: pushes the queue" "rc 0 && out_is pushed && [ \"\$(on_remote inbox/a.md)\" = offline ]"
  bc push
  check "push: nothing queued" "rc 0 && out_is 'nothing queued'"

  # a push refused by a pre-push hook is reported, with the hook's first lines and a non-zero exit, on every run
  mkenv
  mkdir -p "$c/.git/hooks"
  printf '%s\n' '#!/bin/sh' 'echo "pre-push: private term zorblax found" >&2' 'echo "second hook line" >&2' 'echo "third hook line" >&2' 'echo "fourth hook line" >&2' 'echo "fifth hook line" >&2' 'exit 1' > "$c/.git/hooks/pre-push"
  chmod +x "$c/.git/hooks/pre-push"
  bc append inbox/a.md 'zorblax' -m 'chore(inbox): refused'
  check "hook refusal: exit 1, the hook's first lines on stderr, not 'queued'" "rc 1 && grep -q 'pre-push: private term zorblax found' '$tmp/err' && grep -q 'second hook line' '$tmp/err' && ! grep -q 'fifth hook line' '$tmp/err' && ! grep -q queued '$tmp/out' && git -C '$c' show main:inbox/a.md | grep -Fxq zorblax"
  bc push
  check "hook refusal: a later push is refused again, exit 1" "rc 1 && grep -q 'zorblax' '$tmp/err' && ! grep -q queued '$tmp/out'"

  # a remote that rejects the push (pre-receive) is a refusal too
  mkenv
  mkdir -p "$r/hooks"
  printf '%s\n' '#!/bin/sh' 'echo "pre-receive: not today" >&2' 'exit 1' > "$r/hooks/pre-receive"
  chmod +x "$r/hooks/pre-receive"
  bc append inbox/a.md 'x' -m 'chore(inbox): rejected'
  check "remote rejection: exit 1 with the remote's message" "rc 1 && grep -q 'not today' '$tmp/err' && ! grep -q queued '$tmp/out'"

  # an https 403 (text contains "unable to access") is a refusal, not a connection failure
  mkenv
  mkdir -p "$c/.git/hooks"
  printf '%s\n' '#!/bin/sh' "echo \"fatal: unable to access 'https://example.invalid/x.git/': The requested URL returned error: 403\" >&2" 'exit 1' > "$c/.git/hooks/pre-push"
  chmod +x "$c/.git/hooks/pre-push"
  bc append inbox/a.md 'x' -m 'chore(inbox): 403'
  check "403 text: refused, exit 1, not queued" "rc 1 && grep -q 'error: 403' '$tmp/err' && ! grep -q queued '$tmp/out'"

  # a connection failure stays queued with exit 0 (an unresolvable host)
  mkenv
  git -C "$c" remote set-url origin https://no-such-host.invalid/x.git
  bc append inbox/a.md 'net' -m 'chore(inbox): net'
  check "connection failure (unresolvable host): queued, exit 0" "rc 0 && out_is 'queued: push failed, retries next time'"

  # diverged: queued append and queued replace rebuilt onto another clone's commit
  mkenv
  clone_other
  printf 'one\n' > "$e/in.txt"
  bc replace machines/box.md "$e/in.txt" -m 'chore(machines): seed'
  mv "$r" "$e/away.git"
  bc append inbox/a.md 'queued on A' -m 'chore(inbox): A'
  printf 'two\n' > "$e/in.txt"
  bc replace machines/box.md "$e/in.txt" -m 'chore(machines): replaced on A'
  mv "$e/away.git" "$r"
  git -C "$e/other" pull -q origin main 2> /dev/null
  other append inbox/a.md 'pushed from B' -m 'chore(inbox): B'
  bc push
  check "diverged: rebuilt, both inbox lines on the remote" "rc 0 && out_is pushed && on_remote inbox/a.md | grep -Fxq 'queued on A' && on_remote inbox/a.md | grep -Fxq 'pushed from B'"
  check "diverged: queued replace keeps its contents" "[ \"\$(on_remote machines/box.md)\" = two ]"
  check "diverged: history is linear, local equals remote" "linear && [ \"\$(tip)\" = \"\$(git -C '$c' rev-parse main)\" ]"

  # diverged: queued replace that created a file origin has since created too
  mkenv
  clone_other
  mv "$r" "$e/away.git"
  printf 'mine\n' > "$e/in.txt"
  bc replace machines/new.md "$e/in.txt" -m 'chore(machines): new on A'
  mv "$e/away.git" "$r"
  git -C "$e/other" pull -q origin main 2> /dev/null
  printf 'theirs\n' > "$e/in2.txt"
  sh "$S" "$e/other" main replace machines/new.md "$e/in2.txt" -m 'chore(machines): new on B' > /dev/null 2>&1
  bc push
  check "diverged: replayed replace of a new file replaces, not appends" "rc 0 && out_is pushed && [ \"\$(on_remote machines/new.md)\" = mine ]"

  # diverged: a queued remove is replayed as a removal, so a line origin gained meanwhile survives
  mkenv
  clone_other
  for l in a b c; do bc append inbox/a.md "$l" -m "chore(inbox): $l"; done
  git -C "$e/other" pull -q origin main 2> /dev/null
  mv "$r" "$e/away.git"
  printf 'b\n' > "$e/rm.txt"
  bc remove inbox/a.md "$e/rm.txt" -m 'chore(inbox): clear b'
  mv "$e/away.git" "$r"
  other append inbox/a.md 'from B' -m 'chore(inbox): B'
  bc push
  check "diverged: queued remove rebuilt, B's line kept and b gone" "rc 0 && out_is pushed && [ \"\$(on_remote inbox/a.md | tr '\n' ,)\" = a,c,'from B', ]"

  # diverged on a branch that is not the guarded one
  mkenv
  git -C "$c" branch notes main; git -C "$c" push -q origin notes 2> /dev/null
  clone_other; git -C "$e/other" checkout -q notes 2> /dev/null
  mv "$r" "$e/away.git"
  bcb notes append x.md 'queued' -m 'chore(notes): A'
  mv "$e/away.git" "$r"
  sh "$S" "$e/other" notes append y.md 'theirs' -m 'chore(notes): B' > /dev/null 2>&1
  bcb notes push
  check "diverged: another branch is rebuilt and pushed" "rc 0 && out_is pushed && git -C '$r' show notes:x.md | grep -Fxq queued && git -C '$r' show notes:y.md | grep -Fxq theirs && linear notes"

  # diverged: a queued commit the allow-list refuses is not rebuilt onto main (a push would be refused)
  mkenv
  clone_other
  mv "$r" "$e/away.git"
  bc append inbox/a.md 'ok on A' -m 'chore(inbox): A'
  # a commit made by hand outside the script, off the allow-list
  printf 'zzz\n' > "$e/in.txt"
  hand_commit README.md "$e/in.txt" 'edit readme'
  mv "$e/away.git" "$r"
  other append inbox/a.md 'pushed from B' -m 'chore(inbox): B'
  local_before=$(git -C "$c" rev-parse main)
  bc push
  check "diverged: queued commit off the allow-list is refused, nothing pushed, local ref not rebuilt" "rc 1 && grep -q 'README.md' '$tmp/err' && ! on_remote README.md | grep -q zzz && [ \"\$(git -C '$c' rev-parse main)\" = \"$local_before\" ]"

  # not diverged: local ahead of an unmoved origin with an off-list hand commit; nothing may push it
  mkenv
  printf 'zzz\n' > "$e/in.txt"
  hand_commit README.md "$e/in.txt" 'edit readme'
  before=$(tip)
  bc append inbox/a.md 'fine' -m 'chore(inbox): fine'
  check "ahead, origin unmoved: an append is refused for the queued off-list commit" "rc 1 && grep -q 'refused on main' '$tmp/err' && grep -q 'README.md' '$tmp/err' && [ \"\$(tip)\" = \"$before\" ]"
  bc push
  check "ahead, origin unmoved: push is refused for the queued off-list commit" "rc 1 && grep -q 'README.md' '$tmp/err' && [ \"\$(tip)\" = \"$before\" ] && ! on_remote README.md | grep -q zzz"

  # diverged: each queued commit is checked against its own parent (a drop and a later re-add of an append-only line)
  mkenv
  clone_other
  printf 'l2\n' > "$e/in.txt"
  hand_commit docs/LOG.md "$e/in.txt" 'drop l1'
  printf 'l1\nl2\n' > "$e/in.txt"
  hand_commit docs/LOG.md "$e/in.txt" 'put l1 back'
  other append inbox/a.md 'pushed from B' -m 'chore(inbox): B'
  bc push
  check "diverged: a queued drop and re-add of an append-only line is refused per commit" "rc 1 && grep -q 'append only' '$tmp/err' && [ \"\$(on_remote docs/LOG.md | tr '\n' ,)\" = l1,l2, ]"

  # diverged: a queued commit that deleted a file replays as a deletion
  mkenv
  clone_other
  bc append inbox/gone.md 'x' -m 'chore(inbox): gone'
  bc append inbox/keep.md 'k' -m 'chore(inbox): keep'
  git -C "$e/other" pull -q origin main 2> /dev/null
  hand_commit inbox/gone.md - 'chore(inbox): delete gone'
  other append inbox/a.md 'pushed from B' -m 'chore(inbox): B'
  bc push
  check "diverged: a queued file deletion is replayed as a deletion" "rc 0 && out_is pushed && ! on_remote inbox/gone.md | grep -q . && on_remote inbox/a.md | grep -Fxq 'pushed from B' && on_remote inbox/keep.md | grep -Fxq k"

  # diverged: the trailer counts only as the message's last line, and home's older trailers count too
  mkenv
  clone_other
  for l in a b c; do bc append inbox/a.md "$l" -m "chore(inbox): $l"; done
  git -C "$e/other" pull -q origin main 2> /dev/null
  printf 'a\nb\nc\nq\n' > "$e/in.txt"
  hand_commit inbox/a.md "$e/in.txt" 'chore(inbox): q

The line "branch-commit: replace" is only discussed here.

more text'
  other append inbox/a.md 'from B' -m 'chore(inbox): B'
  bc push
  check "diverged: a trailer inside the message body does not make a replace" "rc 0 && out_is pushed && [ \"\$(on_remote inbox/a.md | tr '\n' ,)\" = a,b,c,'from B',q, ]"
  mkenv
  clone_other
  for l in a b c; do bc append inbox/a.md "$l" -m "chore(inbox): $l"; done
  git -C "$e/other" pull -q origin main 2> /dev/null
  printf 'a\nc\n' > "$e/in.txt"
  hand_commit inbox/a.md "$e/in.txt" 'chore(inbox): clear b

main-commit: remove'
  other append inbox/a.md 'from B' -m 'chore(inbox): B'
  bc push
  check "diverged: a queued commit with home's legacy main-commit: remove trailer replays as a removal" "rc 0 && out_is pushed && [ \"\$(on_remote inbox/a.md | tr '\n' ,)\" = a,c,'from B', ]"

  # path names: .. only as a whole component is refused
  mkenv
  bc append inbox/a..b.md 'x' -m 'chore(inbox): dots'
  check "path: inbox/a..b.md accepted" "rc 0 && out_is pushed"
  bc append inbox/../x 'x' -m 'bad'
  check "path: inbox/../x refused" "rc 1"

  # parallel runs both land
  mkenv
  (sh "$S" "$c" main append inbox/a.md 'p1' -m 'one' > /dev/null 2>&1) &
  (sh "$S" "$c" main append inbox/a.md 'p2' -m 'two' > /dev/null 2>&1) &
  wait
  bc push
  check "parallel runs both land" "git -C '$c' show main:inbox/a.md | grep -Fxq p1 && git -C '$c' show main:inbox/a.md | grep -Fxq p2"

  # the branch checked out: the worktree follows the ref
  mkenv; git -C "$c" checkout -q -f main; rm -f "$c/untracked.txt"
  bc append inbox/a.md 'on main' -m 'chore(inbox): on main'
  check "branch checked out: worktree has the line, status clean" "rc 0 && grep -Fxq 'on main' '$c/inbox/a.md' && [ -z \"\$(git -C '$c' status --porcelain)\" ]"

  # sync: fast-forwards the local branch to origin
  mkenv; clone_other
  other append inbox/z.md 'remote' -m 'chore(inbox): z'
  bc sync
  check "sync: local main catches up, no output" "rc 0 && [ ! -s '$tmp/out' ] && git -C '$c' show main:inbox/z.md | grep -Fxq remote"

  # main_branch from the settings when origin has no HEAD: the guarded branch is trunk
  n=$((n + 1)); e="$tmp/e$n"; r="$e/remote.git"; c="$e/clone"; mkdir -p "$e"
  git init -q --bare -b trunk "$r"; git clone -q "$r" "$c" 2> /dev/null; git -C "$c" config core.autocrlf false
  git -C "$c" checkout -q -b trunk 2> /dev/null
  mkdir -p "$c/scripts" "$c/docs/agents"; printf '# only\nmine/\n' > "$c/scripts/main-paths"
  printf '%s\n' '- main_paths_file: scripts/main-paths' '- main_branch: trunk   # the trunk' > "$c/docs/agents/workflow-settings.md"
  git -C "$c" add -A; git -C "$c" commit -qm init; git -C "$c" push -q origin trunk 2> /dev/null
  bcb trunk append mine/a.md 'on trunk' -m 'x'
  check "main_branch trunk is the guarded branch; folder from the allow-list" "rc 0 && out_is pushed && git -C '$r' show trunk:mine/a.md | grep -Fxq 'on trunk'"
  bcb trunk append inbox/a.md 'no' -m 'x'
  check "a folder not in this repo's allow-list is refused on trunk" "rc 1"

  # no guarded branch: no origin/HEAD, no main_branch, no main or master. Writers refuse.
  n=$((n + 1)); e="$tmp/e$n"; r="$e/remote.git"; c="$e/clone"; mkdir -p "$e"
  git init -q --bare -b dev "$r"; git clone -q "$r" "$c" 2> /dev/null; git -C "$c" config core.autocrlf false
  git -C "$c" checkout -q -b dev 2> /dev/null
  echo readme > "$c/README.md"; git -C "$c" add -A; git -C "$c" commit -qm init; git -C "$c" push -q origin dev 2> /dev/null
  before=$(git -C "$r" rev-parse dev)
  bcb dev append README.md 'x' -m 'x'
  check "no guarded branch: a commit is refused, nothing written" "rc 1 && grep -q 'no main branch found' '$tmp/err' && [ \"\$(git -C '$r' rev-parse dev)\" = \"$before\" ] && [ \"\$(git -C '$c' rev-parse dev)\" = \"$before\" ]"
  printf 'x\n' > "$e/in.txt"
  bcb dev replace README.md "$e/in.txt" -m 'x'
  check "no guarded branch: replace is refused too" "rc 1 && grep -q 'no main branch found' '$tmp/err'"
  bcb dev push
  check "no guarded branch: push (not a commit) still works" "rc 0 && out_is 'nothing queued'"

  # a refused call moves nothing: no opt-in for docs/LOG.md, local main behind origin and checked out
  mkenv; clone_other
  git -C "$c" checkout -q main 2> /dev/null; printf '%s\n' 'inbox/' > "$c/scripts/main-paths"; git -C "$c" add scripts/main-paths; git -C "$c" commit -qm 'no opt-in'; git -C "$c" push -q origin main 2> /dev/null
  git -C "$e/other" fetch -q origin; git -C "$e/other" reset -q --hard origin/main
  echo more >> "$e/other/inbox-note.txt"; git -C "$e/other" add -A; git -C "$e/other" commit -qm 'remote moves'; git -C "$e/other" push -q origin main 2> /dev/null
  git -C "$c" checkout -q main 2> /dev/null; git -C "$c" fetch -q origin
  before=$(git -C "$c" rev-parse main); wt_before=$(git -C "$c" status --porcelain; cat "$c/README.md"; ls "$c")
  bc prepend docs/LOG.md 'line' -m 'docs(log): x'
  check "refused, main behind and checked out: rc 1, refused message" "rc 1 && grep -q 'refused on main' '$tmp/err'"
  check "refused, main behind and checked out: ref and worktree unchanged" "[ \"\$(git -C '$c' rev-parse main)\" = \"$before\" ] && [ \"\$(git -C '$c' status --porcelain; cat '$c/README.md'; ls '$c')\" = \"\$wt_before\" ]"

  # the same with a local edit that conflicts with what origin changed: ref, index and file stay as they were
  mkenv; clone_other
  git -C "$c" checkout -q main 2> /dev/null; printf '%s\n' 'inbox/' > "$c/scripts/main-paths"; git -C "$c" add scripts/main-paths; git -C "$c" commit -qm 'no opt-in'; git -C "$c" push -q origin main 2> /dev/null
  git -C "$e/other" fetch -q origin; git -C "$e/other" reset -q --hard origin/main
  echo theirs >> "$e/other/README.md"; git -C "$e/other" commit -qam 'remote edits README'; git -C "$e/other" push -q origin main 2> /dev/null
  git -C "$c" checkout -q main 2> /dev/null; git -C "$c" fetch -q origin
  echo mine >> "$c/README.md"
  before=$(git -C "$c" rev-parse main); idx_before=$(git -C "$c" diff --cached); wt_before=$(cat "$c/README.md")
  bc append docs/LOG.md 'line' -m 'docs(log): x'
  check "refused, conflicting local edit: rc 1" "rc 1 && grep -q 'refused on main' '$tmp/err'"
  check "refused, conflicting local edit: ref, index and file untouched" "[ \"\$(git -C '$c' rev-parse main)\" = \"$before\" ] && [ \"\$(git -C '$c' diff --cached)\" = \"\$idx_before\" ] && [ \"\$(cat '$c/README.md')\" = \"\$wt_before\" ]"
}

echo "== suite"
suite "$real" real
real_fails=$fails

# Mutation check: run the suite against a broken copy, expect failures; the real script is not edited.
mutate() { # <label> <sed expr>
  sed "$2" "$real" > "$tmp/mut"
  if cmp -s "$real" "$tmp/mut"; then bad "mutation '$1' did not apply"; return; fi
  fails=0; suite "$tmp/mut" "mut$n" > "$tmp/mutlog" 2>&1; caught=$fails
  fails=$real_fails
  if [ "$caught" -gt 0 ]; then ok "mutation caught: $1 ($caught checks failed)"; else bad "mutation survived: $1"; fi
}
if [ "$run_mutations" = 1 ]; then
echo "== mutations"
mutate "guarded-branch policy check removed" 's/^  \[ "\$br" = "\$guarded" \] || return 0$/  return 0/'
mutate "no-guarded-branch refusal removed" 's/^  \[ -n "\$guarded" \] || fail .*$/  :/'
mutate "unchanged check removed" 's/cmp -s "\$tmpd\/cur" "\$tmpd\/want"/false/'
mutate "remove: file read once before the retry loop" 's/^  current_content "\$1" "\$path" "\$tmpd\/rcur"$/  [ "$tries" -gt 1 ] || current_content "$1" "$path" "$tmpd\/rcur"/'
mutate "append/replace: queued commits not checked before the ref moves" 's/^  check_queue "\$commit" "\$base"$/  :/'
mutate "push: queued commits not checked before pushing" 's/^  check_queue "refs\/heads\/\$br"$/  :/'
mutate "rebuild: replayed commits not checked one by one" 's/^      check_commit "\$rebuilt_tip" "\$next_tip"$/      :/'
mutate "legacy trailers not recognised" 's/ | "\$legacy_remove_trailer")/)/'
else
echo "== mutations skipped (slow; pass --mutations or MUTATIONS=1)"
fi

finish
