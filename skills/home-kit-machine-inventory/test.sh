#!/bin/sh
# Fixture test for machine-inventory.sh (the home kit body): a throwaway clone with a local bare origin, a stubbed
# tool folder (fake tools, one missing, one Store-stub python) and a fake HOME with skill folders.
# It never touches this repo or its origin. A mutation check at the end runs the suite against a
# deliberately broken copy.
# Usage: sh skills/home-kit-machine-inventory/test.sh    (one line per check, exit 1 if any fail)
set -u
sdir="$(cd "$(dirname "$0")" && pwd)"
real="$sdir/machine-inventory.sh"
skills="$(cd "$sdir/.." && pwd)"
repo="$(cd "$sdir/../.." && pwd)"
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
# section <heading> <file>: the lines under "## <heading>" up to the next heading
section() { awk -v h="## $1" '$0 == h { on = 1; next } /^## / { on = 0 } on' "$2"; }

# Fake tools in a POSIX-path folder (it goes into a PATH-like variable): git, gh, claude, sh, jq present;
# az, node, npm, dotnet, pwsh missing; python is a Store stub under a WindowsApps folder.
bin=$(mktemp -d); trap 'rm -rf "$tmp" "$bin"' EXIT INT TERM
for t in git gh claude sh jq; do
  printf '#!/bin/sh\necho "%s fakeversion 1.2.3"\n' "$t" > "$bin/$t"; chmod +x "$bin/$t"
done
mkdir -p "$bin/WindowsApps"
printf '#!/bin/sh\necho Python 3.12.0\n' >"$bin/WindowsApps/python"; chmod +x "$bin/WindowsApps/python"
toolpath="$bin:$bin/WindowsApps"

# fake HOME with a user skill carrying the stamp and one without
fakehome="$tmp/home"
mkdir -p "$fakehome/.claude/skills/user-wf" "$fakehome/.claude/skills/user-plain"
printf -- '---\nname: user-wf\ndescription: [wf] does a thing\n---\n' > "$fakehome/.claude/skills/user-wf/SKILL.md"
printf -- '---\nname: user-plain\ndescription: does another thing\n---\n' > "$fakehome/.claude/skills/user-plain/SKILL.md"

# install_kit <clone> <body>: a fixture home: the kit folders (the inventory body under test, main-commit, branch-commit, settings)
# in .agents/skills, the hooks copy, the main-paths file and the settings file
install_kit() {
  mkdir -p "$1/.githooks" "$1/.agents/skills/home-kit-machine-inventory" "$1/docs/agents" "$1/scripts"
  for f in policy.sh parse.awk defaults.md; do cp "$repo/templates/.githooks/$f" "$1/.githooks/$f"; done
  cp -r "$skills/branch-commit" "$skills/settings" "$skills/home-kit-main-commit" "$1/.agents/skills/"
  cp "$2" "$1/.agents/skills/home-kit-machine-inventory/machine-inventory.sh"
  printf "%s\n" "# fixture" "inbox/" "markers/" "machines/" "docs/LOG.md append" > "$1/scripts/main-paths"
  printf '%s\n' '- main_branch: main' '- main_paths_file: scripts/main-paths' > "$1/docs/agents/workflow-settings.md"
}

n=0
# mkenv <script>: sets e, r (bare remote), c (clone on feature/x with scripts and a home skill)
mkenv() {
  n=$((n + 1)); e="$tmp/e$n"; r="$e/remote.git"; c="$e/clone"; mkdir -p "$e"
  git init -q --bare -b main "$r"
  git clone -q "$r" "$c" 2> /dev/null; git -C "$c" config core.autocrlf false
  git -C "$c" checkout -q -b main 2> /dev/null
  mkdir -p "$c/.agents/skills/home-wf" "$c/.agents/skills/home-plain" "$c/.agents/skills/shared-folder"
  install_kit "$c" "$1"
  printf -- '---\nname: home-wf\ndescription: Does it. [wf]\n---\n' > "$c/.agents/skills/home-wf/SKILL.md"
  printf -- '---\nname: home-plain\ndescription: Does it.\n---\n' > "$c/.agents/skills/home-plain/SKILL.md"
  echo readme > "$c/README.md"
  git -C "$c" add -A; git -C "$c" commit -qm init; git -C "$c" push -q origin main 2> /dev/null
  git -C "$c" checkout -q -b feature/x
}
inv() { INVENTORY_MACHINE=Box INVENTORY_PATH="$toolpath" HOME="$fakehome" sh "$c/.agents/skills/home-kit-machine-inventory/machine-inventory.sh" --home "$c" "$@" > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"; }
file_on_main() { git -C "$c" show main:machines/box.md > "$tmp/inv.md" 2> /dev/null; }

suite() {
  S=$1
  mkenv "$S"
  before=$(git -C "$c" rev-parse main)
  inv --no-commit
  check "--no-commit: exit 0, file written in the work tree" "rc 0 && [ -f '$c/machines/box.md' ] && grep -q 'machines/box.md' '$tmp/out'"
  check "--no-commit: no commit made" "[ \"\$(git -C '$c' rev-parse main)\" = \"$before\" ] && [ \"\$(git -C '$r' rev-parse main)\" = \"$before\" ]"
  f=$c/machines/box.md
  check "header: machine name lowercased, date and OS" "head -n 1 '$f' | grep -Fxq '# Machine inventory: box' && grep -Fxq -- '- machine: box' '$f' && grep -Fxq -- \"- date: \$(date +%Y-%m-%d)\" '$f' && grep -q '^- OS: .' '$f'"
  check "Tools: found tools with version and path" "section Tools '$f' | grep -q '^- git: git fakeversion 1.2.3 (.*/git)\$' && section Tools '$f' | grep -q '^- jq: jq fakeversion 1.2.3 (.*/jq)\$' && section Tools '$f' | grep -q '^- claude: '"
  check "Tools: missing tools and the Store stub are not listed" "! section Tools '$f' | grep -Eq '^- (az|node|npm|dotnet|pwsh|python):'"
  check "Not installed: missing tools" "section 'Not installed' '$f' | grep -Fxq -- '- az' && section 'Not installed' '$f' | grep -Fxq -- '- node' && section 'Not installed' '$f' | grep -Fxq -- '- pwsh' && ! section 'Not installed' '$f' | grep -Fxq -- '- git'"
  check "Not installed: python Store stub is named as such" "section 'Not installed' '$f' | grep -Fxq -- '- python (Store stub)' && ! section 'Not installed' '$f' | grep -Fxq -- '- python'"
  check "Skills: home and user skills, [wf] stamp where present" "section Skills '$f' | grep -Fxq -- '- home-wf [wf]' && section Skills '$f' | grep -Fxq -- '- home-plain' && section Skills '$f' | grep -Fxq -- '- user-wf [wf]' && section Skills '$f' | grep -Fxq -- '- user-plain'"
  check "Skills: a folder without SKILL.md is not a skill" "! grep -q 'shared-folder' '$f'"

  mkenv "$S"
  inv
  check "commit: output pushed, file on origin/main" "rc 0 && out_is pushed && git -C '$r' show main:machines/box.md | grep -Fxq '# Machine inventory: box'"
  check "commit: message and work tree untouched" "[ \"\$(git -C '$r' log -1 --format=%s main)\" = 'chore(machines): inventory box' ] && [ ! -e '$c/machines' ]"
  inv
  check "commit again, same contents: unchanged" "rc 0 && out_is unchanged"
  inv --bogus
  check "unknown argument: exit 1" "rc 1"

  # a tool that appears changes the file: replaced, not appended
  printf '#!/bin/sh\necho "node v9.9.9"\n' > "$bin/node"; chmod +x "$bin/node"
  inv
  check "file is replaced on every run (node now found)" "rc 0 && out_is pushed && git -C '$r' show main:machines/box.md > '$tmp/inv.md' && section Tools '$tmp/inv.md' | grep -q '^- node: node v9.9.9' && ! section 'Not installed' '$tmp/inv.md' | grep -Fxq -- '- node'"
  rm -f "$bin/node"

  # --due: read-only reminder; the file is read from main
  mkenv "$S"
  due() { INVENTORY_MACHINE=Box HOME="$fakehome" sh "$c/.agents/skills/home-kit-machine-inventory/machine-inventory.sh" --home "$c" --due > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"; }
  # putinv <date or ->: commit machines/box.md to main (no date line when -), then back to feature/x
  putinv() {
    git -C "$c" checkout -q main; mkdir -p "$c/machines"; printf '# Machine inventory: box\n\n' > "$c/machines/box.md"
    [ "$1" = - ] || printf -- '- date: %s\n' "$1" >> "$c/machines/box.md"
    git -C "$c" add -A; git -C "$c" commit -qm inv; git -C "$c" push -q origin main 2> /dev/null; git -C "$c" checkout -q feature/x
  }
  due
  check "--due, no file: inventory: missing, exit 0" "rc 0 && out_is 'inventory: missing'"
  putinv "$(date -d '45 days ago' +%F)"
  commits=$(git -C "$r" rev-list --count main)
  due
  check "--due, date line 45 days old: stale with the days, exit 0" "rc 0 && out_is 'inventory: stale (45 days)'"
  check "--due never commits" "[ \"\$(git -C '$r' rev-list --count main)\" = $commits ]"
  putinv "$(date -d '5 days ago' +%F)"
  due
  check "--due, date line 5 days old: nothing, exit 0" "rc 0 && [ ! -s '$tmp/out' ]"
  putinv "$(date -d '30 days ago' +%F)"
  due
  check "--due, exactly 30 days old: not stale yet" "rc 0 && [ ! -s '$tmp/out' ]"
  putinv -
  due
  check "--due, no date line: the last commit's date is used (fresh: nothing)" "rc 0 && [ ! -s '$tmp/out' ]"
  # no date line: the last commit's date decides (stale when that commit is old)
  old=$(date -d '45 days ago' +%Y-%m-%dT12:00:00)
  git -C "$c" checkout -q main; printf "# Machine inventory: box

- tools changed
" > "$c/machines/box.md"
  git -C "$c" add -A; GIT_AUTHOR_DATE=$old GIT_COMMITTER_DATE=$old git -C "$c" commit -qm old; git -C "$c" push -q origin main 2> /dev/null; git -C "$c" checkout -q feature/x
  due
  check "--due, no date line, last commit 45 days old: stale from the commit date" "rc 0 && out_is 'inventory: stale (45 days)'"
}

echo "== suite"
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
mutate "Store stub counted as installed" 's/\*WindowsApps\*)/*NoSuchDir*)/'

[ "$fails" -eq 0 ] && echo "all ok" || echo "$fails FAILED"
[ "$fails" -eq 0 ]
