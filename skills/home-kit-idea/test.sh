#!/bin/sh
# Fixture test for idea.sh (the home kit body): every case builds a throwaway clone plus a bare remote in a temp
# folder and runs the script there; it never touches this repo or its origin. A mutation check
# at the end (skipped with IDEA_TEST_NO_MUTATIONS=1) runs the suite against deliberately broken copies of the script.
# Usage: sh skills/home-kit-idea/test.sh    (one line per check, exit 1 if any fail)
set -u
sdir="$(cd "$(dirname "$0")" && pwd)"
real="$sdir/idea.sh"
skills="$(cd "$sdir/.." && pwd)"
repo="$(cd "$sdir/../.." && pwd)"
[ -f "$skills/branch-commit/branch-commit.sh" ] && [ -f "$skills/settings/policy.sh" ] || { echo "test: toolbox skills not found under $skills" >&2; exit 2; }
tmp=$(mktemp -d) && tmp=$(cd "$tmp" && { pwd -W 2>/dev/null || pwd; }) || exit 2
trap 'rm -rf "$tmp"' EXIT INT TERM
fails=0
T=$(printf '\t')
d=$(date +%Y-%m-%d)
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; sed 's/^/     out: /' "$tmp/out"; sed 's/^/     err: /' "$tmp/err"; fi; }
rc() { [ "$(cat "$tmp/rc")" = "$1" ]; }
out_is() { [ "$(cat "$tmp/out")" = "$1" ]; }
file_has() { git -C "$r" show "main:inbox/box.md" 2> /dev/null | grep -Fxq -- "$1"; }

# Made-up registry: name, path, url, kind, what, short (six columns), and a five-column copy.
reg6="$tmp/reg6.tsv"; reg5="$tmp/reg5.tsv"
printf '%s\t%s\t%s\t%s\t%s\t%s\n' \
  homebase /x/homebase https://example.invalid/h.git personal 'the registry repo' hb \
  Toolbox /x/toolbox https://example.invalid/t.git personal 'shared tools' tb \
  Garden /x/garden https://example.invalid/g.git personal 'plants' - > "$reg6"
cut -f1-5 "$reg6" > "$reg5"

# install_kit <clone> <idea body>: a fixture home: the kit folders (the idea body under test, main-commit, branch-commit, settings) in
# .agents/skills, the hooks copy, the main-paths file and the settings file
install_kit() {
  mkdir -p "$1/.githooks" "$1/.agents/skills/home-kit-idea" "$1/docs/agents" "$1/scripts"
  for f in policy.sh parse.awk defaults.md; do cp "$repo/templates/.githooks/$f" "$1/.githooks/$f"; done
  cp -r "$skills/branch-commit" "$skills/settings" "$skills/home-kit-main-commit" "$1/.agents/skills/"
  cp "$2" "$1/.agents/skills/home-kit-idea/idea.sh"
  printf "%s\n" "# fixture" "inbox/" "markers/" "machines/" "docs/LOG.md append" > "$1/scripts/main-paths"
  printf "%s\n" "- main_branch: main" "- main_paths_file: scripts/main-paths" > "$1/docs/agents/workflow-settings.md"
}

n=0
# mkenv <script>: sets e (folder), r (bare remote), c (clone, on branch feature/x, dirty)
mkenv() {
  n=$((n + 1)); e="$tmp/e$n"; r="$e/remote.git"; c="$e/clone"; mkdir -p "$e"
  git init -q --bare -b main "$r"
  git clone -q "$r" "$c" 2> /dev/null; git -C "$c" config core.autocrlf false
  git -C "$c" checkout -q -b main 2> /dev/null
  install_kit "$c" "$1"
  echo readme > "$c/README.md"
  git -C "$c" add -A; git -C "$c" commit -qm init; git -C "$c" push -q origin main 2> /dev/null
  git -C "$c" checkout -q -b feature/x
  echo dirty >> "$c/README.md"; echo scratch > "$c/untracked.txt"
}
# idea <args...>: run the clone's script with the stub registry and machine name "box"
idea() { IDEA_MACHINE=box IDEA_REGISTRY_FILE="$reg" sh "$c/.agents/skills/home-kit-idea/idea.sh" --home "$c" "$@" > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"; }
remote_tip() { git -C "$r" rev-parse main; }
local_main() { git -C "$c" rev-parse main; }

suite() {
  S=$1; reg=$reg6

  mkenv "$S"
  idea 'Toolbox: fix the thing'
  check "target by name: output line" "rc 0 && out_is 'noted · Toolbox · inbox/box.md · pushed'"
  check "target by name: line written and on the remote" "file_has '- $d · Toolbox · fix the thing'"

  idea 'tb: by short'
  check "target by short records the name" "rc 0 && file_has '- $d · Toolbox · by short'"
  idea 'TB: upper short'
  check "case-mismatched short" "rc 0 && file_has '- $d · Toolbox · upper short'"
  idea 'toolbox: lower name'
  check "case-mismatched name" "rc 0 && file_has '- $d · Toolbox · lower name'"
  idea tb no colon here
  check "no colon: first word is text, target ?" "rc 0 && file_has '- $d · ? · tb no colon here'"
  idea 'zzz: unknown target'
  check "unmatched word with colon is text" "rc 0 && file_has '- $d · ? · zzz: unknown target'"
  idea 'hb:'
  check "target with no text is bad use" "rc 1"

  printf '%s\n' '{"text":"Session project: Toolbox\nrest"}' '{"text":"Session project: Garden\nrest"}' > "$e/tr.jsonl"
  idea --transcript "$e/tr.jsonl" 'from transcript'
  check "transcript fallback uses the last session project" "rc 0 && file_has '- $d · Garden · from transcript'"
  idea --transcript "$e/tr.jsonl" 'hb: explicit wins'
  check "explicit target beats the transcript" "file_has '- $d · homebase · explicit wins'"
  printf '%s\n' 'Session project: Nowhere' > "$e/tr2.jsonl"
  idea --transcript "$e/tr2.jsonl" 'unknown project'
  check "transcript project not in the registry gives ?" "file_has '- $d · ? · unknown project'"
  idea --transcript "$e/missing.jsonl" 'no transcript file'
  check "missing transcript file gives ?" "rc 0 && file_has '- $d · ? · no transcript file'"

  idea 'line one
line two
  three  '
  check "newlines fold to spaces, trimmed" "file_has '- $d · ? · line one line two   three'"
  idea 'keep   inner  spacing and "quotes" $HOME `x` * \n /slash'
  check "text kept verbatim (no shell or git interpretation)" "rc 0 && file_has '- $d · ? · keep   inner  spacing and \"quotes\" \$HOME \`x\` * \\n /slash'"
  idea '/leading slash first'
  check "text starting with a slash is not path-converted" "file_has '- $d · ? · /leading slash first'"
  idea 'tb:' 'joined' 'args'
  check "several arguments are joined" "file_has '- $d · Toolbox · joined args'"

  before=$(remote_tip)
  idea ''
  check "empty text: exit 1, no noted" "rc 1 && ! grep -q noted '$tmp/out'"
  idea '   '
  check "blank text: exit 1" "rc 1"
  idea --bogus x
  check "unknown flag: exit 1" "rc 1"
  check "bad use writes nothing" "[ \"\$(remote_tip)\" = \"$before\" ]"

  check "push ok: remote main equals local main" "[ \"\$(remote_tip)\" = \"\$(local_main)\" ]"

  # working tree and branch untouched
  check "working tree untouched" "[ \"\$(git -C '$c' status --porcelain | tr -d '\r')\" = \" M README.md
?? untracked.txt\" ] && [ ! -e '$c/inbox' ]"
  check "current branch untouched" "[ \"\$(git -C '$c' symbolic-ref --short HEAD)\" = feature/x ]"

  # fresh clone: offline, then --push
  mkenv "$S"
  mv "$r" "$e/away.git"
  idea 'tb: offline idea'
  check "offline: queued, exit 0" "rc 0 && out_is 'noted · Toolbox · inbox/box.md · queued (push failed, retries next time)'"
  check "offline: commit is on local main" "git -C '$c' show main:inbox/box.md | grep -Fxq -- '- $d · Toolbox · offline idea'"
  mv "$e/away.git" "$r"
  idea --push
  check "--push pushes the queue" "rc 0 && out_is pushed && [ \"\$(remote_tip)\" = \"\$(local_main)\" ] && file_has '- $d · Toolbox · offline idea'"
  idea --push
  check "--push with nothing queued adds nothing" "rc 0 && out_is 'nothing queued'"

  # diverged: same machine file on two clones
  mkenv "$S"
  git clone -q "$r" "$e/other" 2> /dev/null; git -C "$e/other" config core.autocrlf false; git -C "$e/other" checkout -q main; install_kit "$e/other" "$S"
  mv "$r" "$e/away.git"
  idea 'tb: queued on A'
  mv "$e/away.git" "$r"
  IDEA_MACHINE=box IDEA_REGISTRY_FILE="$reg" sh "$e/other/.agents/skills/home-kit-idea/idea.sh" --home "$e/other" 'tb: pushed from B' > /dev/null 2>&1
  idea --push
  check "diverged main rebuilt: both lines on the remote" "rc 0 && out_is pushed && file_has '- $d · Toolbox · queued on A' && file_has '- $d · Toolbox · pushed from B'"
  check "diverged main rebuilt: history is linear" "[ \"\$(git -C '$r' rev-list --merges main | wc -l | tr -d ' ')\" = 0 ] && [ \"\$(git -C '$r' rev-list --count main)\" = 3 ]"
  check "diverged main rebuilt: local equals remote" "[ \"\$(remote_tip)\" = \"\$(local_main)\" ]"

  # diverged with an idea run (not --push), other machine file
  mkenv "$S"
  git clone -q "$r" "$e/other" 2> /dev/null; git -C "$e/other" config core.autocrlf false; git -C "$e/other" checkout -q main; install_kit "$e/other" "$S"
  mv "$r" "$e/away.git"; idea 'tb: queued on A'; mv "$e/away.git" "$r"
  IDEA_MACHINE=elsewhere IDEA_REGISTRY_FILE="$reg" sh "$e/other/.agents/skills/home-kit-idea/idea.sh" --home "$e/other" 'tb: from elsewhere' > /dev/null 2>&1
  idea 'tb: new on A'
  check "idea run on diverged main rebuilds and pushes" "rc 0 && out_is 'noted · Toolbox · inbox/box.md · pushed' && file_has '- $d · Toolbox · queued on A' && git -C '$r' show main:inbox/elsewhere.md | grep -Fq 'from elsewhere'"

  # two parallel runs both land (compare-and-swap retries)
  mkenv "$S"
  (IDEA_MACHINE=box IDEA_REGISTRY_FILE="$reg" sh "$c/.agents/skills/home-kit-idea/idea.sh" --home "$c" 'tb: parallel one' > /dev/null 2>&1) &
  (IDEA_MACHINE=box IDEA_REGISTRY_FILE="$reg" sh "$c/.agents/skills/home-kit-idea/idea.sh" --home "$c" 'tb: parallel two' > /dev/null 2>&1) &
  wait
  idea --push
  check "parallel runs both land" "git -C '$c' show main:inbox/box.md | grep -Fxq -- '- $d · Toolbox · parallel one' && git -C '$c' show main:inbox/box.md | grep -Fxq -- '- $d · Toolbox · parallel two'"

  # main checked out: the worktree follows the ref
  mkenv "$S"; git -C "$c" checkout -q -f main; rm -f "$c/untracked.txt"
  idea 'tb: on main'
  check "main checked out: worktree has the new line, status clean" "rc 0 && grep -Fxq -- '- $d · Toolbox · on main' '$c/inbox/box.md' && [ -z \"\$(git -C '$c' status --porcelain)\" ]"
  git clone -q "$r" "$e/other" 2> /dev/null; git -C "$e/other" config core.autocrlf false; git -C "$e/other" checkout -q main; install_kit "$e/other" "$S"
  IDEA_MACHINE=elsewhere IDEA_REGISTRY_FILE="$reg" sh "$e/other/.agents/skills/home-kit-idea/idea.sh" --home "$e/other" 'tb: remote one' > /dev/null 2>&1
  idea --count
  check "main checked out: sync fast-forward updates the worktree" "rc 0 && [ -f '$c/inbox/elsewhere.md' ] && [ -z \"\$(git -C '$c' status --porcelain)\" ]"
  echo 'local edit' >> "$c/inbox/box.md"
  idea 'tb: conflicts with edit'
  check "conflicting edit: noted, exit 0, warning on stderr" "rc 0 && out_is 'noted · Toolbox · inbox/box.md · pushed' && grep -Fq 'main worktree not updated: run git reset --keep main there' '$tmp/err'"
  check "conflicting edit: ref stays moved, local edit kept" "file_has '- $d · Toolbox · conflicts with edit' && grep -Fxq 'local edit' '$c/inbox/box.md'"

  # CRLF pair is one space; machine name is sanitized
  mkenv "$S"
  idea "$(printf 'crlf one\r\ncrlf two')"
  check "CRLF becomes one space" "rc 0 && file_has '- $d · ? · crlf one crlf two'"
  IDEA_MACHINE='../Evil Box' IDEA_REGISTRY_FILE="$reg" sh "$c/.agents/skills/home-kit-idea/idea.sh" --home "$c" 'sanitize me' > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"
  check "machine name: unsafe characters become -, no path escape" "rc 0 && out_is 'noted · ? · inbox/---evil-box.md · pushed' && git -C '$r' show 'main:inbox/---evil-box.md' | grep -Fq 'sanitize me' && [ ! -e '$e/evil box.md' ]"

  # main_branch from settings (trailing comment ignored)
  n=$((n + 1)); e="$tmp/e$n"; r="$e/remote.git"; c="$e/clone"; mkdir -p "$e"
  git init -q --bare -b trunk "$r"; git clone -q "$r" "$c" 2> /dev/null; git -C "$c" config core.autocrlf false
  git -C "$c" checkout -q -b trunk 2> /dev/null
  install_kit "$c" "$S"
  printf '%s\n' '- main_branch: trunk   # the trunk' '- main_paths_file: scripts/main-paths' > "$c/docs/agents/workflow-settings.md"
  git -C "$c" add -A; git -C "$c" commit -qm init; git -C "$c" push -q origin trunk 2> /dev/null
  idea 'tb: on trunk'
  check "main_branch: trunk is used for refs and push" "rc 0 && out_is 'noted · Toolbox · inbox/box.md · pushed' && git -C '$r' show trunk:inbox/box.md | grep -Fq 'on trunk' && ! git -C '$r' rev-parse -q --verify refs/heads/main > /dev/null"

  # --count
  mkenv "$S"
  idea --count
  check "--count on an empty inbox" "rc 0 && out_is 'inbox: empty'"
  idea 'tb: a'; idea 'tb: b'; idea 'hb: c'; idea 'garden: d'; idea 'loose e'
  IDEA_MACHINE=other IDEA_REGISTRY_FILE="$reg" sh "$c/.agents/skills/home-kit-idea/idea.sh" --home "$c" 'tb: f' > /dev/null 2>&1
  before=$(local_main)
  idea --count
  check "--count groups by target in short form, ? last" "rc 0 && out_is 'inbox: Garden 1 · hb 1 · tb 3 · ? 1'"
  check "--count makes no commit" "[ \"\$(local_main)\" = \"$before\" ]"
  idea --count extra
  check "--count with text is bad use" "rc 1"

  # --list and --clear
  mkenv "$S"
  idea --list
  check "--list on an empty inbox prints nothing" "rc 0 && [ ! -s '$tmp/out' ]"
  idea 'tb: one'; idea 'tb: two'; idea 'hb: three'
  IDEA_MACHINE=other IDEA_REGISTRY_FILE="$reg" sh "$c/.agents/skills/home-kit-idea/idea.sh" --home "$c" 'tb: four' > /dev/null 2>&1
  before=$(local_main)
  idea --list
  check "--list: <inbox file><TAB><line>, every file, one per line" "rc 0 && [ \"\$(cat '$tmp/out')\" = \"inbox/box.md${T}- $d · Toolbox · one
inbox/box.md${T}- $d · Toolbox · two
inbox/box.md${T}- $d · homebase · three
inbox/other.md${T}- $d · Toolbox · four\" ]"
  check "--list makes no commit" "[ \"\$(local_main)\" = \"$before\" ]"
  idea --list extra
  check "--list with text is bad use" "rc 1"

  # a main that is behind origin is read at its origin state
  git clone -q "$r" "$e/other" 2> /dev/null; git -C "$e/other" config core.autocrlf false; git -C "$e/other" checkout -q main; install_kit "$e/other" "$S"
  IDEA_MACHINE=elsewhere IDEA_REGISTRY_FILE="$reg" sh "$e/other/.agents/skills/home-kit-idea/idea.sh" --home "$e/other" 'tb: pushed elsewhere' > /dev/null 2>&1
  idea --list
  check "--list syncs first: a line pushed from another clone shows" "grep -Fq 'inbox/elsewhere.md${T}- $d · Toolbox · pushed elsewhere' '$tmp/out'"

  # clear: two machine files, list format, held lines stay
  idea --list; cp "$tmp/out" "$e/all.tsv"
  grep -F -e "· one" -e "· four" -e "· three" "$e/all.tsv" > "$e/routed.tsv"
  idea --clear "$e/routed.tsv"
  check "--clear across two machine files: summary line" "rc 0 && out_is 'cleared · 3 lines · 2 files · pushed'"
  check "--clear: routed lines gone, held lines stay, remote equals local" "[ \"\$(git -C '$r' show main:inbox/box.md | tr '\n' ,)\" = \"- $d · Toolbox · two,\" ] && [ -z \"\$(git -C '$r' show main:inbox/other.md)\" ] && [ \"\$(remote_tip)\" = \"\$(local_main)\" ]"
  check "--clear: one commit per inbox file" "[ \"\$(git -C '$r' log --format=%s main | grep -c 'chore(inbox): clear routed ideas')\" = 2 ]"

  # clear: bare lines (no file column) are found in whichever file holds them
  printf '%s\n' "- $d · Toolbox · two" > "$e/bare.txt"
  idea --clear "$e/bare.txt"
  check "--clear: a bare line is removed from the file that holds it" "rc 0 && out_is 'cleared · 1 lines · 1 files · pushed' && ! file_has '- $d · Toolbox · two'"

  # clear: a missing line fails before anything is written
  idea 'tb: stays'; idea 'tb: also stays'
  before=$(remote_tip)
  printf '%s\n' "inbox/box.md${T}- $d · Toolbox · stays" "inbox/box.md${T}- $d · Toolbox · never captured" > "$e/bad.tsv"
  idea --clear "$e/bad.tsv"
  check "--clear: a line not found exits 1, names it, writes nothing" "rc 1 && grep -Fq 'never captured' '$tmp/err' && [ \"\$(remote_tip)\" = \"$before\" ] && file_has '- $d · Toolbox · stays'"
  printf '%s\n' "inbox/other.md${T}- $d · Toolbox · stays" > "$e/bad2.tsv"
  idea --clear "$e/bad2.tsv"
  check "--clear: a line listed under the wrong file is not found" "rc 1 && [ \"\$(remote_tip)\" = \"$before\" ]"
  idea --clear "$e/missing.tsv"
  check "--clear: a missing list file is bad use" "rc 1"
  idea --clear
  check "--clear without a file is bad use" "rc 1"
  printf '%s\n' "- $d · Toolbox · stays" "- $d · Toolbox · stays" > "$e/dup.txt"
  idea --clear "$e/dup.txt"
  check "--clear: a line listed more often than it is held is not found" "rc 1 && [ \"\$(remote_tip)\" = \"$before\" ]"

  # clear: main moves between resolve and commit (seam: a script runs once right after branch-commit builds its commit)
  mkenv "$S"
  bcf="$c/.agents/skills/branch-commit/branch-commit.sh"; cp "$bcf" "$tmp/bc-orig"
  sed '/^  commit=\$(mkcommit/a\
[ -n "${RACE_SCRIPT:-}" ] \&\& [ ! -e "$RACE_SCRIPT.done" ] \&\& { : > "$RACE_SCRIPT.done"; sh "$RACE_SCRIPT" > /dev/null 2>\&1; }' "$tmp/bc-orig" > "$bcf"
  if cmp -s "$tmp/bc-orig" "$bcf"; then bad "race seam did not apply"; fi
  idea 'tb: keep'; idea 'tb: drop'
  IDEA_MACHINE=other IDEA_REGISTRY_FILE="$reg" sh "$c/.agents/skills/home-kit-idea/idea.sh" --home "$c" 'tb: other drop' > /dev/null 2>&1
  printf '%s\n' "- $d · Toolbox · drop" > "$e/race.txt"
  printf '%s\n' "sh '$c/.agents/skills/home-kit-main-commit/main-commit.sh' --home '$c' append inbox/box.md '- $d · Toolbox · late' -m late" > "$e/racer.sh"
  export RACE_SCRIPT="$e/racer.sh"
  idea --clear "$e/race.txt"
  unset RACE_SCRIPT
  check "--clear: a line appended between resolve and commit survives" "rc 0 && out_is 'cleared · 1 lines · 1 files · pushed' && [ -e '$e/racer.sh.done' ] && [ \"\$(git -C '$r' show main:inbox/box.md | tr '\n' ,)\" = \"- $d · Toolbox · keep,- $d · Toolbox · late,\" ]"

  # clear: a line removed elsewhere after resolve fails the later file; the earlier file stays cleared and is named
  printf '%s\n' "inbox/box.md${T}- $d · Toolbox · keep" "inbox/other.md${T}- $d · Toolbox · other drop" > "$e/two.tsv"
  printf '%s\n' "printf '%s\n' '- $d · Toolbox · other drop' > '$e/gone.txt'; sh '$c/.agents/skills/home-kit-main-commit/main-commit.sh' --home '$c' remove inbox/other.md '$e/gone.txt' -m gone" > "$e/racer2.sh"
  export RACE_SCRIPT="$e/racer2.sh"
  idea --clear "$e/two.tsv"
  unset RACE_SCRIPT
  check "--clear: a later file failing names the files already cleared" "rc 2 && grep -Fq 'already cleared before this failure: inbox/box.md' '$tmp/err' && grep -Fq 'line not found' '$tmp/err' && [ \"\$(git -C '$r' show main:inbox/box.md | tr '\n' ,)\" = \"- $d · Toolbox · late,\" ]"

  # --check
  mkenv "$S"
  ck="$e/ck"; mkdir -p "$ck"
  printf '# Notes\n\n## Ideas\n' > "$ck/dest.md"
  good() { # the clean file; $1 overrides the backlog line, $2 the dropped line, $3 the log destination
    printf '%s\n' '# Ideas' '' '## Ideas' \
      "${1:-- Add retries to sync (idea 2026-12-01 · home)}" \
      '- An older line with no origin at all, the log never names it' '' \
      '## Log' \
      "2026-12-03 · Add retries · inbox -> ${3:-ideas.md#Ideas} · new backlog line" \
      '2026-12-03 · Rewrite everything · inbox -> ideas.md#Dropped · dropped: too big' '' \
      '## Dropped' \
      "${2:-- Rewrite everything (idea 2026-11-30 · home) · too big for now}"
  }
  good > "$ck/ideas.md"
  idea --check "$ck/ideas.md"
  check "--check: a clean file passes, grandfathered line included" "rc 0 && out_is 'check ok · 1 file(s)'"
  good '- Add retries to sync' > "$ck/ideas.md"
  idea --check "$ck/ideas.md"
  check "--check: a named backlog line without an origin fails and is named" "rc 1 && grep -Fq 'ideas.md:4: no origin' '$tmp/err' && grep -Fq -- '- Add retries to sync' '$tmp/err'"
  good '' '- Rewrite everything · too big for now' > "$ck/ideas.md"
  idea --check "$ck/ideas.md"
  check "--check: a named dropped line without an origin fails" "rc 1 && grep -Fq 'no origin' '$tmp/err' && grep -Fq 'Rewrite everything' '$tmp/err'"
  good '' '' 'nofile.md#Ideas' > "$ck/ideas.md"
  idea --check "$ck/ideas.md"
  check "--check: a log destination file that does not exist fails" "rc 1 && grep -Fq 'destination file does not exist (nofile.md)' '$tmp/err'"
  good '' '' 'dest.md#Missing heading' > "$ck/ideas.md"
  idea --check "$ck/ideas.md"
  check "--check: a log destination heading that does not exist fails" "rc 1 && grep -Fq 'destination heading does not exist (dest.md#Missing heading)' '$tmp/err'"
  good '' '' 'dest.md#Ideas' > "$ck/ideas.md"
  idea --check "$ck/ideas.md"
  check "--check: a destination file and heading that exist pass" "rc 0"
  good '' '- Rewrite everything (idea 2026-11-30 · home)' > "$ck/ideas.md"
  idea --check "$ck/ideas.md"
  check "--check: a named dropped line without a reason fails" "rc 1 && grep -Fq 'dropped line has no reason' '$tmp/err' && ! grep -Fq 'no origin' '$tmp/err'"
  good '' '- Rewrite everything (idea 2026-11-30 · home; idea 2026-12-01 · other) — merged, too big' > "$ck/ideas.md"
  idea --check "$ck/ideas.md"
  check "--check: merged origins and a dash reason pass" "rc 0"
  # grandfathered: a file with no log, and a file whose log names other lines
  printf '%s\n' '## Ideas' '- old line, no origin' '## Dropped' '- old drop, no reason' > "$ck/old.md"
  idea --check "$ck/old.md"
  check "--check: lines the log does not name are grandfathered (no log)" "rc 0"
  printf '%s\n' '## Ideas' '- old line, no origin' '## Log' '2026-12-03 · Something else · inbox -> old2.md#Ideas · filed' '## Dropped' '- old drop, no reason' > "$ck/old2.md"
  idea --check "$ck/old2.md"
  check "--check: grandfathered with a log that names other lines" "rc 0"
  printf '%s\n' '## Ideas' '## Log' '2026-12-03 · Something · placed somewhere' > "$ck/mal.md"
  idea --check "$ck/mal.md"
  check "--check: a malformed log line fails" "rc 1 && grep -Fq 'malformed log line' '$tmp/err'"
  printf '%s\n' '## Ideas' '- Tidy a · b (idea 2026-12-01 · home)' '## Log' '2026-12-03 · Tidy a · b · inbox -> ideas.md#Ideas · filed' > "$ck/dot.md"
  idea --check "$ck/dot.md"
  check "--check: an idea containing ' · ' is parsed by its anchors" "rc 0"
  printf '%s\n' '## Ideas' '- Tidy a · b' '## Log' '2026-12-03 · Tidy a · b · inbox -> ideas.md#Ideas · filed' > "$ck/dot2.md"
  idea --check "$ck/dot2.md"
  check "--check: an idea containing ' · ' is still matched to its line (no origin fails)" "rc 1 && grep -Fq 'no origin' '$tmp/err'"
  printf '%s\n' '## Ideas' '- Keep it (idea 2026-12-01 · home)' '## Log' '2026-12-03 · Old one · fsrc.md -> fsrc.md#Dropped · outdated' '2026-12-03 · Keep it · fsrc.md -> fsrc.md#Ideas · tidied · changed' '## Dropped' '- Old one (idea 2026-11-01 · home) · outdated' > "$ck/fsrc.md"
  idea --check "$ck/fsrc.md"
  check "--check: a log line whose source is the ideas file passes" "rc 0"
  printf '%s\n' '## Ideas' '## Log' '2026-12-03 · Old one · fsrc2.md -> fsrc2.md#Dropped · outdated' '## Dropped' '- Old one · outdated' > "$ck/fsrc2.md"
  idea --check "$ck/fsrc2.md"
  check "--check: a file-sourced log line still checks its named line (no origin fails)" "rc 1 && grep -Fq 'no origin' '$tmp/err'"
  printf '%s\n' '## Ideas' '## Log' '2026-12-03 · Old one ·  -> fsrc3.md#Dropped · outdated' > "$ck/fsrc3.md"
  idea --check "$ck/fsrc3.md"
  check "--check: a log line with an empty source is malformed" "rc 1 && grep -Fq 'malformed log line' '$tmp/err'"
  good '- Add retries to sync' > "$ck/bad.md"; good > "$ck/ok.md"
  idea --check "$ck/ok.md" "$ck/bad.md"
  check "--check: several files, one bad: exit 1, the bad one named" "rc 1 && grep -Fq 'bad.md:' '$tmp/err' && ! grep -Fq 'ok.md' '$tmp/err'"
  idea --check "$ck/none.md"
  check "--check: a missing file fails" "rc 1"
  idea --check
  check "--check without a file is bad use" "rc 1"
  git init -q "$ck/root" 2> /dev/null; mkdir -p "$ck/root/docs" "$ck/root/notes"; printf '## Ideas\n' > "$ck/root/notes/t.md"
  printf '%s\n' '## Ideas' '- Place it (idea 2026-12-01 · home)' '## Log' '2026-12-03 · Place it · inbox -> notes/t.md#Ideas · filed' > "$ck/root/docs/i.md"
  idea --check "$ck/root/docs/i.md"
  check "--check: a destination is read from the repo root holding the ideas file" "rc 0"

  # five-column registry (installed today): names work, no short is read
  reg=$reg5
  mkenv "$S"
  idea 'Toolbox: five column name'
  check "5-column registry: name works" "file_has '- $d · Toolbox · five column name'"
  idea 'tb: five column short'
  check "5-column registry: no short is read" "file_has '- $d · ? · tb: five column short'"
  idea --count
  check "5-column registry: --count uses names" "out_is 'inbox: Toolbox 1 · ? 1'"
}

echo "== suite"
suite "$real"
real_fails=$fails

# Mutation check: run the suite against broken copies, expect failures in each; the real script is not edited.
mutate() { # <label> <sed expr>
  cp "$real" "$tmp/mut"; sed "$2" "$real" > "$tmp/mut"
  if cmp -s "$real" "$tmp/mut"; then bad "mutation '$1' did not apply"; return; fi
  saved_fails=$fails; fails=0; suite "$tmp/mut" > "$tmp/mutlog" 2>&1; caught=$fails
  fails=$saved_fails
  if [ "$caught" -gt 0 ]; then ok "mutation caught: $1 ($caught checks failed)"; else bad "mutation survived: $1"; fi
}
[ -n "${IDEA_TEST_NO_MUTATIONS:-}" ] && { echo "== mutations skipped (IDEA_TEST_NO_MUTATIONS)"; [ "$fails" -eq 0 ] && echo "all ok" || echo "$fails FAILED"; [ "$fails" -eq 0 ]; exit; }
echo "== mutations"
mutate "case-insensitive target match removed" 's/tolower(\$1) == k || (\$2 != "-" \&\& tolower(\$2) == k)/$1 == k || ($2 != "-" \&\& $2 == k)/'
mutate "newline folding removed" "s/tr '\\\\n\\\\r' '  '/cat/"
mutate "check: origin rule removed" 's/if (match(text\[j\], origin) == 0)/if (0)/'
mutate "check: destination file rule removed" 's/if (!dest_exists) fail/if (0) fail/'
mutate "check: destination heading rule removed" 's/else if (head != "" \&\& !heading_in(path, head))/else if (0)/'
mutate "check: dropped-reason rule removed" 's/if (trim(reason) == "") fail/if (0) fail/'
mutate "clear: not-found guard removed" 's/if \[ -s "\$tmpd\/missing" \]; then cat/if false; then cat/'
mutate "clear: no report of files already cleared" 's/\[ -z "\$cleared" \] || echo/true || echo/'

[ "$fails" -eq 0 ] && echo "all ok" || echo "$fails FAILED"
[ "$fails" -eq 0 ]
