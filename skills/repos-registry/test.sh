#!/bin/sh
# Fixture test for repos-registry.sh: builds throwaway git repos, a toolbox clone and made-up
# registry files in a temp folder, and checks stdout, stderr and the exit code.
# Usage: sh skills/repos-registry/test.sh    (prints one line per check, exit 1 if any fail)

set -u
script="$(cd "$(dirname "$0")" && pwd)/repos-registry.sh"
tmp=$(cd "$(mktemp -d)" && pwd)
trap 'rm -rf "$tmp"' EXIT INT TERM
fails=0
T=$(printf '\t')

ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; sed 's/^/     out: /' "$tmp/out"; sed 's/^/     err: /' "$tmp/err"; fi; }

git_() { git -c core.autocrlf=false -c user.name=test -c user.email=test@example.invalid -c init.defaultBranch=main "$@"; }

run() { sh "$script" "$@" > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"; }
rc() { [ "$(cat "$tmp/rc")" = "$1" ]; }
want() { grep -Fxq -- "$1" "$tmp/out"; }
lines() { [ "$(awk 'END { print NR }' "$tmp/out")" = "$1" ]; }
errhas() { grep -Fq -- "$1" "$tmp/err"; }
noout() { [ ! -s "$tmp/out" ]; }

n=0
# mk <dir> <branch> <settings lines...>: a repo with a bare origin, the lines committed and
# pushed as docs/agents/workflow-settings.md. (No origin/HEAD is set.)
mk() {
  d=$1; br=$2; shift 2; n=$((n + 1))
  git_ -c init.defaultBranch="$br" init -q --bare "$tmp/o$n.git"
  git_ clone -q "$tmp/o$n.git" "$d" 2>/dev/null
  git_ -C "$d" symbolic-ref HEAD "refs/heads/$br"
  mkdir -p "$d/docs/agents"; printf '%s\n' "$@" > "$d/docs/agents/workflow-settings.md"
  git_ -C "$d" add -A; git_ -C "$d" commit -qm settings; git_ -C "$d" push -q origin "$br" 2>/dev/null
}

# The toolbox: c1, then c2 changes templates/, platforms/, beta/templates/ and docs/.
tbo="$tmp/tb.git"; tbr="$tmp/toolbox"
git_ init -q --bare "$tbo"; git_ clone -q "$tbo" "$tbr" 2>/dev/null
mkdir -p "$tbr/templates" "$tbr/platforms" "$tbr/beta/templates" "$tbr/docs"
echo a > "$tbr/templates/a.txt"; echo p > "$tbr/platforms/p.txt"; echo b > "$tbr/beta/templates/b.txt"
git_ -C "$tbr" add -A; git_ -C "$tbr" commit -qm c1; c1=$(git_ -C "$tbr" rev-parse --short HEAD)
echo a2 > "$tbr/templates/a.txt"; echo q > "$tbr/platforms/q.txt"; echo b2 > "$tbr/beta/templates/b.txt"; echo d > "$tbr/docs/x.md"
git_ -C "$tbr" add -A; git_ -C "$tbr" commit -qm c2; git_ -C "$tbr" push -q origin main 2>/dev/null

# The registry's own repo: a local-only main branch (no origin/main), an origin URL, AGENTS.md.
home="$tmp/home"; mkdir -p "$home/docs/agents"; git_ init -q "$home"
git_ -C "$home" remote add origin https://example.invalid/home.git
printf '%s\n' '# Workflow settings' '' "- workflow_version: $c1" '- workflow_repo: ../toolbox (the toolbox)' > "$home/docs/agents/workflow-settings.md"
git_ -C "$home" add -A; git_ -C "$home" commit -qm settings

# Other repos.
mk "$tmp/seeded" main '# Workflow settings' '' '- workflow_version: 0000000' '- main_branch: main' '' '## Seeded from' '' "- version: $c1  # seeded" '- date: 2026-12-01'
git_ -C "$tmp/seeded" remote set-head origin main
echo agents > "$tmp/seeded/AGENTS.md"; echo claude > "$tmp/seeded/CLAUDE.md"
printf '%s\n' '## Seeded from' '' '- version: deadbee' > "$tmp/seeded/docs/agents/workflow-settings.md"   # uncommitted: must not be read
mk "$tmp/v1" master '# Workflow settings' '' "- workflow_version: $c1  # old note" '- main_branch: main'
echo claude > "$tmp/v1/CLAUDE.md"
mk "$tmp/betarepo" main '# Workflow settings' '' "- workflow_version: \`$c1\`" '- workflow_track: beta' '- main_branch: main'
git_ -C "$tmp/betarepo" remote set-head origin main
mk "$tmp/unprimed" main '# Workflow settings' '' '- platform: github'
mk "$tmp/badver" main '# Workflow settings' '' '- workflow_version: deadbeef1'
mk "$tmp/headdev" main '# Workflow settings' '' '- workflow_version: deadbeef2'
git_ -C "$tmp/headdev" checkout -q -b dev
printf '%s\n' '# Workflow settings' '' "- workflow_version: $c1" > "$tmp/headdev/docs/agents/workflow-settings.md"
git_ -C "$tmp/headdev" commit -qam dev; git_ -C "$tmp/headdev" push -q origin dev 2>/dev/null
git_ -C "$tmp/headdev" remote set-head origin dev
mk "$tmp/repo with space" main '# Workflow settings' '' "- workflow_version: $c1"
git_ init -q "$tmp/local"; mkdir -p "$tmp/local/docs/agents"
printf '%s\n' '# Workflow settings' '' "- workflow_version: $c1" > "$tmp/local/docs/agents/workflow-settings.md"
git_ -C "$tmp/local" add -A; git_ -C "$tmp/local" commit -qm settings
git_ -c init.defaultBranch=trunk init -q "$tmp/trunk"; mkdir -p "$tmp/trunk/docs/agents"
echo x > "$tmp/trunk/x"; git_ -C "$tmp/trunk" add -A; git_ -C "$tmp/trunk" commit -qm x
printf '%s\n' '# Workflow settings' '' "- workflow_version: $c1" > "$tmp/trunk/docs/agents/workflow-settings.md"   # not committed

cat > "$home/AGENTS.md" <<'EOF'
# Home

## Other repos

Intro text that is not part of the table.

| name | path | clone URL | kind | what it is |
|---|---|---|---|---|
| seeded | ../x/../seeded | `https://example.invalid/seeded.git` | personal | seeded repo |
| v1 | ../v1 | https://example.invalid/v1.git | shared | v1 repo |
| `betarepo` | ../betarepo | https://example.invalid/beta.git | personal | on the beta track |
| unprimed | ../unprimed | https://example.invalid/u.git | personal | not primed |
| badver | ../badver | https://example.invalid/b.git | personal | unknown version |
| headdev | ../headdev | https://example.invalid/h.git | personal | origin/HEAD is dev |
| spaced | ../repo with space | https://example.invalid/s.git | personal | path with spaces |
| local | ../local | - | personal | no remote |
| trunk | ../trunk | - | personal | no main or master |
| gone | ../gone |  | shared | missing |

## Next section

| name | path | clone URL | kind | what it is |
|---|---|---|---|---|
| ignored | ../ignored | - | personal | not read |
EOF

reg="$home/AGENTS.md"
h6="name${T}path${T}url${T}kind${T}what${T}short"
h13="name${T}path${T}url${T}kind${T}what${T}present${T}instructions${T}branch${T}settings${T}version${T}track${T}behind${T}note${T}short"
row() { printf '%s\t%s\t%s\t%s\t%s' "$1" "$2" "$3" "$4" "$5"; }
st() { printf '\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s' "$1" "$2" "$3" "$4" "$5" "$6" "$7" "$8" "${9:--}"; }

# 1. list.
run list --header "$reg"
check "list exits 0, header plus 11 rows" 'rc 0 && lines 12 && [ "$(head -1 "$tmp/out")" = "$h6" ]'
check "list: own row first, derived" '[ "$(sed -n 2p "$tmp/out")" = "$(row home "$home" https://example.invalid/home.git personal "home repo (this registry)")${T}-" ]'
check "list: path collapsed, backticks removed" 'want "$(row seeded "$tmp/seeded" https://example.invalid/seeded.git personal "seeded repo")${T}-" && want "$(row betarepo "$tmp/betarepo" https://example.invalid/beta.git personal "on the beta track")${T}-"'
check "list: spaces in a path, - for no url, empty url becomes -" 'want "$(row spaced "$tmp/repo with space" https://example.invalid/s.git personal "path with spaces")${T}-" && want "$(row gone "$tmp/gone" - shared missing)${T}-"'
check "list: next section not read" '! grep -q "^ignored" "$tmp/out"'
run list "$reg"
check "list without --header has no header" 'rc 0 && lines 11'

# 2. status rows.
run status --header "$reg"
check "status exits 0, header plus 11 rows" 'rc 0 && lines 12 && [ "$(head -1 "$tmp/out")" = "$h13" ]'
check "own row: local main, version from workflow_repo with a (comment)" 'want "$(row home "$home" https://example.invalid/home.git personal "home repo (this registry)")$(st yes AGENTS.md main main "$c1" production 2 -)"'
check "seeded: origin/HEAD, origin/main settings, Seeded from beats v1, AGENTS.md over CLAUDE.md, worktree ignored" 'want "$(row seeded "$tmp/seeded" https://example.invalid/seeded.git personal "seeded repo")$(st yes AGENTS.md main origin/main "$c1" production 2 -)"'
check "v1: master, no origin/HEAD, CLAUDE.md, comment ignored, main_branch mismatch noted" 'want "$(row v1 "$tmp/v1" https://example.invalid/v1.git shared "v1 repo")$(st yes CLAUDE.md master origin/master "$c1" production 2 main_branch=main)"'
check "beta track counts beta/templates" 'want "$(row betarepo "$tmp/betarepo" https://example.invalid/beta.git personal "on the beta track")$(st yes - main origin/main "$c1" beta 3 -)"'
check "unprimed: no version, no instructions" 'want "$(row unprimed "$tmp/unprimed" https://example.invalid/u.git personal "not primed")$(st yes - main origin/main - production - -)"'
check "unresolvable version: ? and ?" 'want "$(row badver "$tmp/badver" https://example.invalid/b.git personal "unknown version")$(st yes - main origin/main "?" production "?" -)"'
check "origin/HEAD names the branch (dev, not main)" 'want "$(row headdev "$tmp/headdev" https://example.invalid/h.git personal "origin/HEAD is dev")$(st yes - dev origin/dev "$c1" production 2 -)"'
check "path with spaces works" 'want "$(row spaced "$tmp/repo with space" https://example.invalid/s.git personal "path with spaces")$(st yes - main origin/main "$c1" production 2 -)"'
check "no remote: local branch settings" 'want "$(row local "$tmp/local" - personal "no remote")$(st yes - main main "$c1" production 2 -)"'
check "no main or master: branch -, settings from worktree" 'want "$(row trunk "$tmp/trunk" - personal "no main or master")$(st yes - - worktree "$c1" production 2 -)"'
check "missing path: dashes after present" 'want "$(row gone "$tmp/gone" - shared missing)$(st missing - - - - - - -)"'

# 3. --only, --toolbox.
run status --only v1 "$reg"
check "--only prints just that row" 'rc 0 && lines 1 && want "$(row v1 "$tmp/v1" https://example.invalid/v1.git shared "v1 repo")$(st yes CLAUDE.md master origin/master "$c1" production 2 main_branch=main)"'
run status --header --only home "$reg"
check "--only works for the registry's own repo, with --header" 'rc 0 && lines 2 && [ "$(sed -n 2p "$tmp/out")" = "$(row home "$home" https://example.invalid/home.git personal "home repo (this registry)")$(st yes AGENTS.md main main "$c1" production 2 -)" ]'
run list --only nope "$reg"
check "--only unknown name: exit 1, empty stdout" 'rc 1 && noout && errhas "nope"'
run status --only seeded --toolbox "$tmp/nowhere" "$reg"
check "--toolbox not a repo: version kept, behind ?" 'rc 0 && want "$(row seeded "$tmp/seeded" https://example.invalid/seeded.git personal "seeded repo")$(st yes AGENTS.md main origin/main "$c1" production "?" -)"'
nh="$tmp/nohome"; mkdir -p "$nh"
printf '%s\n' '## Other repos' '| name | path | clone URL | kind | what it is |' '|---|---|---|---|---|' '| seeded | ../seeded | - | personal | s |' > "$nh/AGENTS.md"
run status --only seeded "$nh/AGENTS.md"
check "no toolbox found (no workflow_repo): behind ?" 'rc 0 && want "$(row seeded "$tmp/seeded" - personal s)$(st yes AGENTS.md main origin/main "$c1" production "?" -)"'
run status --only seeded --toolbox "$tbr" "$nh/AGENTS.md"
check "--toolbox gives the clone to compare against" 'rc 0 && want "$(row seeded "$tmp/seeded" - personal s)$(st yes AGENTS.md main origin/main "$c1" production 2 -)"'
mk "$tmp/stray" main '# Workflow settings' '' "- workflow_version: $c1" '- version: deadbee'
nh2="$tmp/nohome2"; mkdir -p "$nh2"
printf '%s\n' '## Other repos' '| name | path | clone URL | kind | what it is |' '|---|---|---|---|---|' '| stray | ../stray | - | personal | s |' > "$nh2/AGENTS.md"
run status --only stray --toolbox "$tbr" "$nh2/AGENTS.md"
check "a version: line outside ## Seeded from is ignored" 'rc 0 && want "$(row stray "$tmp/stray" - personal s)$(st yes - main origin/main "$c1" production 2 -)"'
run status --only nohome "$nh/AGENTS.md"
check "registry repo that is not a git repo: no url, missing" 'rc 0 && want "$(row nohome "$nh" - personal "home repo (this registry)")$(st missing - - - - - - -)"'

# 4. A toolbox with migrations/: added files count too.
mkdir -p "$tbr/migrations"; echo m > "$tbr/migrations/001.md"
git_ -C "$tbr" add -A; git_ -C "$tbr" commit -qm c3; git_ -C "$tbr" push -q origin main 2>/dev/null
run status --only seeded "$reg"
check "migrations added since version are added to behind" 'rc 0 && want "$(row seeded "$tmp/seeded" https://example.invalid/seeded.git personal "seeded repo")$(st yes AGENTS.md main origin/main "$c1" production 3 -)"'

# 5. Table errors: exit 1, empty stdout, one stderr line naming the line number.
HDR='| name | path | clone URL | kind | what it is |'
SEP='|---|---|---|---|---|'
# etable <dir-name> <lines...>: a registry file under an own folder name.
etable() { d="$tmp/regs/$1"; shift; mkdir -p "$d"; printf '%s\n' "$@" > "$d/AGENTS.md"; ereg="$d/AGENTS.md"; }
etest() { # etest <label> <expected stderr fragment>
  run list "$ereg"; l1=$?
  run status "$ereg"
  want_err=$2; check "$1" 'rc 1 && noout && errhas "$want_err"'
}
etable e1 '## Other repos' '| name | path | url | kind | what |' "$SEP" '| a | ../a | - | personal | x |'
etest "error: header cells wrong" "line 2: header cells must be exactly"
etable e2 '## Other repos' "$HDR" "$SEP" '| a | ../a | - | personal |'
etest "error: four cells" "line 4: row has 4 cells"
etable e3 '## Other repos' "$HDR" "$SEP" '| a | ../a | - | personal | x | extra |'
etest "error: six cells" "line 4: row has 6 cells"
etable e4 '## Other repos' "$HDR" "$SEP" '|  | ../a | - | personal | x |'
etest "error: empty name" "line 4: name is empty"
etable e5 '## Other repos' "$HDR" "$SEP" '| a | ../a | - | personal | x |' '| a | ../b | - | shared | y |'
etest "error: duplicate name" "line 5: name \"a\" is not unique (also on line 4)"
etable e6 '## Other repos' "$HDR" "$SEP" '| e6 | ../a | - | personal | x |'
etest "error: name equals the registry repo's own" "line 4: name \"e6\" is the registry repo itself"
etable e7 '## Other repos' "$HDR" "$SEP" '| a |  | - | personal | x |'
etest "error: empty path" "line 4: path is empty"
etable e8 '## Other repos' "$HDR" "$SEP" '| a | /abs/a | - | personal | x |'
etest "error: absolute path (POSIX)" "line 4: path \"/abs/a\" is absolute"
etable e9 '## Other repos' "$HDR" "$SEP" '| a | C:\a | - | personal | x |'
etest "error: absolute path (drive letter)" "line 4: path \"C:\\a\" is absolute"
etable e10 '## Other repos' "$HDR" "$SEP" '| a | ../a | - | team | x |'
etest "error: kind not personal or shared" "line 4: kind \"team\""
etable e11 '# Home' 'no section here'
etest "error: section missing" "section \"## Other repos\" is missing"
etable e12 '## Other repos' 'only prose' '## Later'
etest "error: header row missing" "header row missing"
etable e13 '## Other repos' "$HDR" 'prose, no separator'
etest "error: separator row missing" "line 3: separator row missing"
etable e14 '## Other repos' "$HDR"
etest "error: separator row missing at end of file" "separator row missing"
etable e15 '## Other repos' "$HDR" "$SEP" "| a | ../a | - | personal | x${T}y |"
etest "error: tab inside a cell" "line 4: a tab inside a row"
etable e16 '## Other repos' "$HDR" "$SEP" '| a | ../a | - | team | x |' '|  | ../b | - | personal | x |'
run list "$ereg"
check "every problem gets its own stderr line" 'rc 1 && noout && [ "$(awk "END { print NR }" "$tmp/err")" = 2 ]'
etable e17 '## Other repos' "$HDR" "$SEP" '| a | ../a | - | personal | x |'
run list "$ereg"
check "a valid minimal table passes" 'rc 0 && lines 2'

# 5b. The optional sixth column, short.
H6='| name | path | clone URL | kind | what it is | short |'
S6='|---|---|---|---|---|---|'
six="$tmp/six"; mkdir -p "$six/docs/agents"; git_ init -q "$six"
printf '%s\n' '# Workflow settings' '' "- workflow_version: $c1" '- registry_short: sx  # my short' > "$six/docs/agents/workflow-settings.md"
git_ -C "$six" add -A; git_ -C "$six" commit -qm settings
printf '%s\n' '## Other repos' '' "$H6" "$S6" \
  '| seeded | ../seeded | https://example.invalid/seeded.git | personal | seeded repo | sd |' \
  '| v1 | ../v1 | - | shared | v1 repo |  |' \
  '| gone | ../gone | - | shared | missing | gn-1 |' > "$six/AGENTS.md"
s6="$six/AGENTS.md"
run list --header "$s6"
check "six columns, list: short last, empty cell is -, own short from registry_short (comment ignored)" 'rc 0 && lines 5 && [ "$(head -1 "$tmp/out")" = "$h6" ] && want "$(row six "$six" - personal "home repo (this registry)")${T}sx" && want "$(row seeded "$tmp/seeded" https://example.invalid/seeded.git personal "seeded repo")${T}sd" && want "$(row v1 "$tmp/v1" - shared "v1 repo")${T}-" && want "$(row gone "$tmp/gone" - shared missing)${T}gn-1"'
run status --header --toolbox "$tbr" "$s6"
check "six columns, status: short after the note column" 'rc 0 && lines 5 && [ "$(head -1 "$tmp/out")" = "$h13" ] && want "$(row seeded "$tmp/seeded" https://example.invalid/seeded.git personal "seeded repo")$(st yes AGENTS.md main origin/main "$c1" production 3 - sd)" && want "$(row gone "$tmp/gone" - shared missing)$(st missing - - - - - - - gn-1)"'
run list --only SD "$s6"
check "--only by short, upper case" 'rc 0 && lines 1 && want "$(row seeded "$tmp/seeded" https://example.invalid/seeded.git personal "seeded repo")${T}sd"'
run list --only SiX "$s6"
check "--only by name in mixed case; the own short works too" 'rc 0 && lines 1 && want "$(row six "$six" - personal "home repo (this registry)")${T}sx"'
run list --only sx "$s6"
check "--only by the registry's own short" 'rc 0 && lines 1 && want "$(row six "$six" - personal "home repo (this registry)")${T}sx"'
run list --only - "$s6"
check "--only - does not match the empty shorts" 'rc 1 && noout'
run list --only zz "$s6"
check "--only unknown short: exit 1" 'rc 1 && noout && errhas "zz"'
etable six2 '## Other repos' "$H6" "$S6" '| a | ../a | - | personal | x | ab |'
run list "$ereg"
check "six columns, registry_short absent: own short is -" 'rc 0 && want "$(row six2 "$tmp/regs/six2" - personal "home repo (this registry)")${T}-" && want "$(row a "$tmp/regs/a" - personal x)${T}ab"'
etable e20 '## Other repos' "$H6" "$S6" '| a | ../a | - | personal | x | Up |'
etest "error: short with upper case" "line 4: short \"Up\" must be lowercase"
etable e21 '## Other repos' "$H6" "$S6" '| a | ../a | - | personal | x | a_b |'
etest "error: short with a bad character" "line 4: short \"a_b\" must be lowercase"
etable e22 '## Other repos' "$H6" "$S6" '| a | ../a | - | personal | x | q |' '| b | ../b | - | personal | x | Q |'
etest "error: an upper-case short is invalid" "line 5: short \"Q\" must be lowercase"
etable e23 '## Other repos' "$H6" "$S6" '| a | ../a | - | personal | x | q |' '| b | ../b | - | personal | x | q |'
etest "error: two rows with the same short" "line 4: short \"q\" clashes with the short on line 5"
etable e24 '## Other repos' "$H6" "$S6" '| a | ../a | - | personal | x | bb |' '| bb | ../b | - | personal | x | ok |'
etest "error: short equal to another row's name" "line 4: short \"bb\" clashes with the name \"bb\" on line 5"
etable e31 '## Other repos' "$H6" "$S6" '| a | ../a | - | personal | x | bb |' '| BB | ../b | - | personal | x | - |'
etest "error: short clashes with a name in a different case" "line 4: short \"bb\" clashes with the name \"BB\" on line 5"
etable e25 '## Other repos' "$H6" "$S6" '| a | ../a | - | personal | x | e25 |'
etest "error: short equal to the registry repo's own name" "line 4: short \"e25\" clashes with the registry repo's own name"
etable e26 '## Other repos' "$H6" "$S6" '| a | ../a | - | personal | x | sx |'
mkdir -p "$tmp/regs/e26/docs/agents"; printf '%s\n' '- registry_short: sx' > "$tmp/regs/e26/docs/agents/workflow-settings.md"
etest "error: short equal to the registry's own short" "line 4: short \"sx\" clashes with the registry repo's own short"
etable e32 '## Other repos' "$H6" "$S6" '| Aa | ../a | - | personal | x | - |'
mkdir -p "$tmp/regs/e32/docs/agents"; printf '%s\n' '- registry_short: aa' > "$tmp/regs/e32/docs/agents/workflow-settings.md"
etest "error: a table name equals the registry's own short, case ignored" "line 4: name \"Aa\" clashes with the registry repo's own short"
etable e27 '## Other repos' "$H6" "$S6" '| a | ../a | - | personal | x |'
etest "error: six-column header but a five-cell row" "line 4: row has 5 cells, needs exactly 6"
etable e28 '## Other repos' "$HDR" "$SEP" '| a | ../a | - | personal | x | ab |'
etest "error: five-column header but a six-cell row" "line 4: row has 6 cells, needs exactly 5"
etable e29 '## Other repos' "$H6" "$SEP" '| a | ../a | - | personal | x | ab |'
etest "error: six-column header with a five-column separator" "line 3: second row must be the separator"
etable e30 '## Other repos' "$HDR" "$SEP" '| a | ../a | - | personal | x |'
mkdir -p "$tmp/regs/e30/docs/agents"; printf '%s\n' '- registry_short: Bad_One' > "$tmp/regs/e30/docs/agents/workflow-settings.md"
etest "error: registry_short with bad characters" "registry_short \"Bad_One\""

# 6. Usage errors.
run list "$tmp/no-such-file.md"
check "registry file not found: exit 2" 'rc 2 && noout'
run
check "no arguments: exit 2" 'rc 2'
run bogus "$reg"
check "unknown command: exit 2" 'rc 2'
run list
check "no registry file: exit 2" 'rc 2'
run list --toolbox "$tbr" "$reg"
check "--toolbox is for status only: exit 2" 'rc 2'
run list --bogus "$reg"
check "unknown flag: exit 2" 'rc 2'
run list --only
check "--only without a name: exit 2" 'rc 2'

# 7. Reads only: no fetch, no writes in a fixture repo.
before=$(git_ -C "$tmp/seeded" for-each-ref; git_ -C "$tmp/seeded" status --porcelain)
run status "$reg"
after=$(git_ -C "$tmp/seeded" for-each-ref; git_ -C "$tmp/seeded" status --porcelain)
check "reads only: refs and worktree unchanged" '[ "$before" = "$after" ]'

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
