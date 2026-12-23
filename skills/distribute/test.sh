#!/bin/sh
# Fixture test for distribute.sh: builds a throwaway toolbox, a Pocock clone and a home
# in a temp folder, runs the script against them and checks the results.
# Usage: sh skills/distribute/test.sh    (prints one line per check, exit 1 if any fail)

set -u
script="$(cd "$(dirname "$0")" && pwd)/distribute.sh"
. "$(cd "$(dirname "$0")/../../tools" && pwd)/test-lib.sh"

skill() { # skill <dir> <name> <tier> [body]
  mkdir -p "$1"
  printf -- '---\nname: %s\ndescription: "[wf] the %s skill"\ntier: %s\n---\n\n%s\n' "$2" "$2" "$3" "${4:-Body.}" > "$1/SKILL.md"
}

# Pocock's clone, with a plugin.json list.
pk="$tmp/mattpocock-skills"
mkdir -p "$pk/.claude-plugin"
for s in engineering/code-review engineering/research engineering/implement engineering/setup-matt-pocock-skills productivity/grilling; do
  n=$(basename "$s"); mkdir -p "$pk/skills/$s"
  printf -- '---\nname: %s\ndescription: "%s"\n---\n\nUse the `code-review` skill, then /code-review and /research. Not docs/research/x or /code-reviewer.\n' "$n" "$n" > "$pk/skills/$s/SKILL.md"
done
mkdir -p "$pk/skills/in-progress/unlisted"; printf -- '---\nname: unlisted\n---\n' > "$pk/skills/in-progress/unlisted/SKILL.md"
cat > "$pk/.claude-plugin/plugin.json" <<'EOF'
{
  "name": "mattpocock-skills",
  "skills": [
    "./skills/engineering/code-review",
    "./skills/engineering/research",
    "./skills/engineering/implement",
    "./skills/engineering/setup-matt-pocock-skills",
    "./skills/productivity/grilling"
  ]
}
EOF
git_ -C "$pk" init -q . && git_ -C "$pk" add -A && git_ -C "$pk" commit -qm pocock
pin=$(git -C "$pk" rev-parse HEAD)

# The toolbox: a bare origin and a working clone that pushes to it.
tb="$tmp/toolbox"
git_ init -q --bare "$tmp/origin.git"
git_ clone -q "$tmp/origin.git" "$tb" 2>/dev/null
skill "$tb/skills/alpha" alpha core
skill "$tb/skills/bravo" bravo optional
skill "$tb/skills/glob" glob global
mkdir -p "$tb/skills/shared"; echo "#!/bin/sh" > "$tb/skills/shared/shared.sh"; echo "# shared" > "$tb/skills/shared/README.md"
mkdir -p "$tb/skills/distribute"; cp "$script" "$(dirname "$script")/lib.sh" "$(dirname "$script")/project.sh" "$tb/skills/distribute/"
sdir="$(dirname "$script")/../settings"   # home runs read policy.sh from the extracted toolbox, so the fixture carries it
mkdir -p "$tb/skills/settings"; cp "$sdir/policy.sh" "$sdir/parse.awk" "$sdir/defaults.md" "$tb/skills/settings/"
skill "$tb/beta/skills/alpha" alpha core "Beta body."
mkdir -p "$tb/notes"; printf '# Upstream\n\n<!-- pin: mattpocock-skills %s -->\n' "$pin" > "$tb/notes/upstream.md"
git_ -C "$tb" add -A && git_ -C "$tb" commit -qm toolbox && git_ -C "$tb" push -q origin main 2>/dev/null
echo "uncommitted" > "$tb/skills/alpha/WORKTREE-ONLY"

home="$tmp/home"; mkdir -p "$home"
run() { capture sh "$script" --toolbox "$tb" --pocock "$pk" "$@"; }
hasre() { grep -q "$1" "$tmp/out"; }   # a regex, unlike the lib's has
skills="$home/.agents/skills"

# 1. Dry run prints the plan and changes nothing.
run --target home --to "$home" --dry-run
check "dry run exits 0" '[ "$(cat "$tmp/rc")" = 0 ]'
check "dry run plans copy of alpha" 'hasre "^copy: alpha (toolbox)"'
check "dry run plans copy of a shared script folder" 'hasre "^copy: shared (toolbox)"'
check "dry run changes nothing" '[ ! -e "$skills" ] && [ ! -e "$home/.claude" ]'

# 2. First home run.
run --target home --to "$home"
check "home run exits 0" '[ "$(cat "$tmp/rc")" = 0 ] || { cat "$tmp/err"; false; }'
check "core and optional skills copied" '[ -f "$skills/alpha/SKILL.md" ] && [ -f "$skills/bravo/SKILL.md" ]'
check "script folder copied" '[ -f "$skills/shared/shared.sh" ]'
check "global skill not in home" '[ ! -e "$skills/glob" ]'
check "working tree never read" '[ ! -e "$skills/alpha/WORKTREE-ONLY" ]'
check "beta copy renamed" 'grep -q "^name: alpha-beta$" "$skills/alpha-beta/SKILL.md"'
check "beta copy stamped" 'grep -q "^description: \"\[wf [^]]* beta\] the alpha skill\"" "$skills/alpha-beta/SKILL.md"'
check "beta body kept" 'grep -q "Beta body." "$skills/alpha-beta/SKILL.md"'
check "pocock skills copied from plugin list" '[ -f "$skills/grilling/SKILL.md" ] && [ -f "$skills/implement/SKILL.md" ] && [ ! -e "$skills/unlisted" ]'
check "setup-matt-pocock-skills dropped" '[ ! -e "$skills/setup-matt-pocock-skills" ]'
check "clashing pocock skills renamed" 'grep -q "^name: pocock-code-review$" "$skills/pocock-code-review/SKILL.md" && grep -q "^name: pocock-research$" "$skills/pocock-research/SKILL.md" && [ ! -e "$skills/code-review" ]'
check "pocock references rewritten" 'grep -q "/pocock-code-review and /pocock-research" "$skills/implement/SKILL.md" && grep -q "\`pocock-code-review\` skill" "$skills/implement/SKILL.md"'
check "paths and longer names untouched" 'grep -q "docs/research/x or /code-reviewer" "$skills/implement/SKILL.md"'
check "manifest written" 'grep -q "^alpha toolbox " "$skills/.distribute-manifest" && grep -q "^grilling pocock pocock@" "$skills/.distribute-manifest"'
check "junction resolves" '[ -L "$home/.claude/skills" ] && [ -f "$home/.claude/skills/alpha/SKILL.md" ]'

# 3. Second run: only replaces.
run --target home --to "$home"
check "second run only replaces" 'hasre "plan: 0 copy, [0-9]* replace, 0 remove, 0 skip"'
check "junction recreated and resolves" '[ -L "$home/.claude/skills" ] && [ -f "$home/.claude/skills/alpha/SKILL.md" ] && [ -f "$skills/alpha/SKILL.md" ]'

# 4. A skill removed from the toolbox is removed; a hand-installed one is left alone.
mkdir -p "$skills/mine"; echo hand > "$skills/mine/SKILL.md"
git_ -C "$tb" rm -rq skills/bravo && git_ -C "$tb" commit -qm "drop bravo" && git_ -C "$tb" push -q origin main 2>/dev/null
run --target home --to "$home"
check "removed when source gone" 'hasre "^remove: bravo (source gone)" && [ ! -e "$skills/bravo" ]'
check "hand-installed skill left alone" '[ -f "$skills/mine/SKILL.md" ]'

# 5. A clash with a folder distribute didn't install is skipped.
home2="$tmp/home2"; mkdir -p "$home2/.agents/skills/alpha"; echo hand > "$home2/.agents/skills/alpha/SKILL.md"
run --target home --to "$home2"
check "clash skipped" 'hasre "^skip: alpha (not installed by distribute; left alone)" && grep -q hand "$home2/.agents/skills/alpha/SKILL.md"'

# 6. --beta <branch>: the branch's changed skills as -beta, and nothing removed.
git_ -C "$tb" checkout -q -b try
skill "$tb/skills/glob" glob global "Branch glob."
skill "$tb/skills/charlie" charlie core "Branch charlie."
git_ -C "$tb" add -A && git_ -C "$tb" commit -qm try && git_ -C "$tb" push -q origin try 2>/dev/null
git_ -C "$tb" checkout -q main
git_ -C "$tb" rm -rq skills/shared && git_ -C "$tb" commit -qm "drop shared" && git_ -C "$tb" push -q origin main 2>/dev/null
run --target home --to "$home" --beta try
check "--beta exits 0" '[ "$(cat "$tmp/rc")" = 0 ] || { cat "$tmp/err"; false; }'
check "--beta installs changed skill as -beta" 'grep -q "^name: charlie-beta$" "$skills/charlie-beta/SKILL.md" && grep -q "Branch charlie." "$skills/charlie-beta/SKILL.md"'
check "--beta stamps the branch version" 'grep -q "\[wf $(git -C "$tb" describe --tags --always origin/try) beta\]" "$skills/charlie-beta/SKILL.md"'
check "--beta respects tier" '[ ! -e "$skills/glob-beta" ]'
check "--beta never removes" '[ -f "$skills/shared/shared.sh" ] && grep -q "^shared " "$skills/.distribute-manifest"'
run --target home --to "$home"
check "next normal run removes branch copies" '[ ! -e "$skills/charlie-beta" ] && [ ! -e "$skills/shared" ]'

# 7. A real .claude/skills folder with files is refused before anything changes.
home3="$tmp/home3"; mkdir -p "$home3/.claude/skills/x"; echo x > "$home3/.claude/skills/x/f"
run --target home --to "$home3"
check "real folder refused" '[ "$(cat "$tmp/rc")" = 1 ] && grep -q "real folder" "$tmp/err" && [ ! -e "$home3/.agents" ]'

# 8. Missing Pocock clone: clone command printed, nothing changed.
home4="$tmp/home4"; mkdir -p "$home4"
capture sh "$script" --toolbox "$tb" --pocock "$tmp/nope" --target home --to "$home4"
check "missing clone refused with command" 'rc 1 && grep -q "git clone https://github.com/mattpocock/skills.git" "$tmp/err" && [ ! -e "$home4/.agents" ]'

# 9. Global target: global tier only, workflow-repo.txt, old installs adopted.
g="$tmp/global"; mkdir -p "$g/glob"; echo old > "$g/glob/workflow-repo.txt"
run --target global --to "$g"
check "global exits 0" '[ "$(cat "$tmp/rc")" = 0 ] || { cat "$tmp/err"; false; }'
check "global takes global tier only" '[ -f "$g/glob/SKILL.md" ] && [ ! -e "$g/alpha" ] && [ ! -e "$g/grilling" ] && [ ! -e "$g/shared" ]'
check "old install adopted" 'hasre "^replace: glob (toolbox, adopted)"'
check "workflow-repo.txt written" '[ -s "$g/glob/workflow-repo.txt" ] && ! grep -q old "$g/glob/workflow-repo.txt"'
check "global needs no Pocock clone" '! grep -q pocock "$g/.distribute-manifest"'

# 10. Lint refusal (decision 09 point 12). First, a source with no tools/lint-skills: skipped with one notice.
git_ -C "$tb" rm -rq beta && git_ -C "$tb" commit -qm "drop beta" && git_ -C "$tb" push -q origin main 2>/dev/null
skill "$tb/skills/badone" other core "Old body."
mkdir -p "$tb/skills/warny"   # a 300-character description: lint warns, never fails
long=$(printf 'x%.0s' $(seq 1 300))
printf -- '---\nname: warny\ndescription: "%s"\ntier: core\n---\n\nBody.\n' "$long" > "$tb/skills/warny/SKILL.md"
git_ -C "$tb" add -A && git_ -C "$tb" commit -qm "badone and warny" && git_ -C "$tb" push -q origin main 2>/dev/null
run --target home --to "$home"
check "no lint script: notice, no refusal" 'hasre "^lint: skipped for origin/main (no tools/lint-skills there)" && [ "$(grep -c "^lint: skipped" "$tmp/out")" = 1 ] && [ "$(cat "$tmp/rc")" = 0 ] && [ -f "$skills/badone/SKILL.md" ]'

# Now the lint script arrives; badone changes and now fails (name does not match its folder).
mkdir -p "$tb/tools"; cp "$(dirname "$script")/../../tools/lint-skills" "$tb/tools/lint-skills"
skill "$tb/skills/badone" other core "New body."
git_ -C "$tb" add -A && git_ -C "$tb" commit -qm lint && git_ -C "$tb" push -q origin main 2>/dev/null
run --target home --to "$home" --dry-run
check "dry run shows the refuse line, exits 1" 'hasre "^refuse: badone (name .other. does not match folder .badone.)" && hasre "^plan: .*, 1 refuse$" && [ "$(cat "$tmp/rc")" = 1 ]'
run --target home --to "$home"
check "lint failure refused, run exits 1" 'hasre "^refuse: badone (" && [ "$(cat "$tmp/rc")" = 1 ] && grep -q "refused" "$tmp/err" && ! hasre "^lint: skipped"'
check "installed copy of a refused skill untouched" 'grep -q "Old body." "$skills/badone/SKILL.md" && grep -q "^badone toolbox " "$skills/.distribute-manifest"'
check "others still installed after a refusal" 'grep -q "^done" "$tmp/out" && [ -f "$skills/alpha/SKILL.md" ] && [ -L "$home/.claude/skills" ]'
check "warning-only skill installed" '[ -f "$skills/warny/SKILL.md" ] && ! hasre "^refuse: warny"'
home5="$tmp/home5"; mkdir -p "$home5"
run --target home --to "$home5"
check "refused skill not copied on a fresh home" '[ ! -e "$home5/.agents/skills/badone" ] && [ -f "$home5/.agents/skills/alpha/SKILL.md" ] && ! grep -q "^badone " "$home5/.agents/skills/.distribute-manifest"'
check "pocock skills are not linted" '[ -f "$home5/.agents/skills/grilling/SKILL.md" ]'

# The lint gate reads lint's --tsv mode and its exit status, not its display text. A stub lint script
# stands in for the real one, committed to the toolbox like any other change.
real_lint="$(dirname "$script")/../../tools/lint-skills"
stub() { printf '%s\n' "$1" > "$tb/tools/lint-skills"; git_ -C "$tb" add -A && git_ -C "$tb" commit -qm "stub lint" && git_ -C "$tb" push -q origin main 2>/dev/null; }
home6="$tmp/home6"; mkdir -p "$home6"
stub '[ "$1" = --tsv ] || exit 0
printf "skills/badone\terror\ta wholly reworded complaint\n"
printf "skills/warny\twarning\tjust a warning\n"
exit 1'
run --target home --to "$home6"
check "reworded lint message still refuses the skill (exit 1, warning ignored)" 'hasre "^refuse: badone (a wholly reworded complaint)" && ! hasre "^refuse: warny" && [ "$(cat "$tmp/rc")" = 1 ]'
stub 'echo "lint blew up" >&2; exit 2'
home7="$tmp/home7"; mkdir -p "$home7"
run --target home --to "$home7"
check "lint exiting 2 fails the run, nothing installed" '[ "$(cat "$tmp/rc")" != 0 ] && grep -q "lint-skills failed for origin/main (exit 2)" "$tmp/err" && ! hasre "^done" && [ ! -e "$home7/.agents/skills/alpha" ]'
cp "$real_lint" "$tb/tools/lint-skills"; git_ -C "$tb" add -A && git_ -C "$tb" commit -qm "real lint" && git_ -C "$tb" push -q origin main 2>/dev/null
git_ -C "$tb" rm -rq skills/badone && git_ -C "$tb" commit -qm "drop badone" && git_ -C "$tb" push -q origin main 2>/dev/null
run --target home --to "$home"
check "clean toolbox: exit 0, no refuse count" '[ "$(cat "$tmp/rc")" = 0 ] && hasre "^plan: [0-9]* copy, [0-9]* replace, [0-9]* remove, [0-9]* skip$"'

# 11. skills.agent_callable (P3-j): home unlocks the listed skills in the installed copy only.
lockskill() { # lockskill <name> <body...>: a core skill with the flag, body given as printf format
  mkdir -p "$tb/skills/$1"
  printf -- '---\nname: %s\ndescription: "[wf] the %s skill"\ntier: core\ndisable-model-invocation: true\n---%b' "$1" "$1" "$2" > "$tb/skills/$1/SKILL.md"
}
lockskill locka '\n\n# Locka\n\nDo the locka thing.\n'
lockskill lockb '\n\nDo the lockb thing.\n'
lockskill lockc '\n\n# Lockc\n\nRun this only when the owner asked for this step in this conversation.\n\nDo the lockc thing.\n'
lockskill lockd '\n\nDo the lockd thing.\n'
mkdir -p "$tb/skills/globlock"
printf -- '---\nname: globlock\ndescription: "[wf] the globlock skill"\ntier: global\ndisable-model-invocation: true\n---\n\nBody.\n' > "$tb/skills/globlock/SKILL.md"
git_ -C "$tb" add -A && git_ -C "$tb" commit -qm "locked skills" && git_ -C "$tb" push -q origin main 2>/dev/null
owner_line="Run this only when the owner asked for this step in this conversation."
homeu="$tmp/homeu"; mkdir -p "$homeu"
printf '# Home\n\n## Checks\n- skills.agent_callable: locka, lockb, lockc, grilling, ghost\n\n## Other\n' > "$homeu/AGENTS.md"
run --target home --to "$homeu" --dry-run
check "dry run shows unlock: lines and changes nothing" 'hasre "^unlock: locka$" && hasre "^unlock: lockb$" && hasre "^unlock: grilling$" && ! hasre "^unlock: lockd" && [ ! -e "$homeu/.agents" ]'
check "listed name not installed is a warning, exit 0" '[ "$(cat "$tmp/rc")" = 0 ] && grep -q "warning: skills.agent_callable lists ghost, which is not installed" "$tmp/err" && ! hasre "^unlock: ghost"'
run --target home --to "$homeu"
us="$homeu/.agents/skills"
check "unlock run exits 0" '[ "$(cat "$tmp/rc")" = 0 ] || { cat "$tmp/err"; false; }'
check "unlock: flag removed from the listed copy" '! grep -q "^disable-model-invocation" "$us/locka/SKILL.md" && ! grep -q "^disable-model-invocation" "$us/lockb/SKILL.md" && grep -q "^tier: core$" "$us/locka/SKILL.md"'
check "unlock: line goes right under the H1" '[ "$(sed -n "/^# Locka$/,+3p" "$us/locka/SKILL.md" | tr "\n" "|")" = "# Locka||$owner_line||" ] && grep -q "^Do the locka thing.$" "$us/locka/SKILL.md"'
check "unlock: no H1, line goes first in the body" '[ "$(sed -n "5,7p" "$us/lockb/SKILL.md" | tr "\n" "|")" = "---||$owner_line|" ] && grep -q "^Do the lockb thing.$" "$us/lockb/SKILL.md"'
check "unlock: line already there is not added twice" '[ "$(grep -cxF "$owner_line" "$us/lockc/SKILL.md")" = 1 ] && ! grep -q "^disable-model-invocation" "$us/lockc/SKILL.md"'
check "unlock: a pocock skill can be listed" '[ "$(grep -cxF "$owner_line" "$us/grilling/SKILL.md")" = 1 ]'
check "unlock: a skill not listed keeps its flag" 'grep -q "^disable-model-invocation: true$" "$us/lockd/SKILL.md" && ! grep -qxF "$owner_line" "$us/lockd/SKILL.md"'
check "unlock: the toolbox source is untouched" '[ "$(git -C "$tb" show origin/main:skills/locka/SKILL.md | grep -c "^disable-model-invocation: true$")" = 1 ] && ! git -C "$tb" show origin/main:skills/locka/SKILL.md | grep -qxF "$owner_line" && grep -q "^disable-model-invocation: true$" "$tb/skills/locka/SKILL.md" && ! grep -qxF "$owner_line" "$tb/skills/locka/SKILL.md"'
run --target home --to "$homeu"
check "second run unlocks again without doubling the line" '[ "$(grep -cxF "$owner_line" "$us/locka/SKILL.md")" = 1 ] && [ "$(grep -cxF "$owner_line" "$us/lockb/SKILL.md")" = 1 ] && ! grep -q "^disable-model-invocation" "$us/locka/SKILL.md"'
homee="$tmp/homee"; mkdir -p "$homee"
run --target home --to "$homee"
check "empty setting changes nothing" '! hasre "^unlock:" && ! grep -q "warning:" "$tmp/err" && grep -q "^disable-model-invocation: true$" "$homee/.agents/skills/locka/SKILL.md" && ! grep -qxF "$owner_line" "$homee/.agents/skills/locka/SKILL.md"'
gu="$tmp/globalu"
run --target global --to "$gu"
check "global ignores the setting" '! hasre "^unlock:" && [ "$(cat "$tmp/rc")" = 0 ] && grep -q "^disable-model-invocation: true$" "$gu/globlock/SKILL.md" && ! grep -qxF "$owner_line" "$gu/globlock/SKILL.md"'

# 11b. Run from a temp copy of the script (how home's copy-skills runs it): policy.sh comes from the
# extracted toolbox, not from beside the script.
tcopy="$tmp/distribute-copy.sh"; cp "$script" "$tcopy"
homet="$tmp/homet"; mkdir -p "$homet"
printf '# Home\n\n## Checks\n- skills.agent_callable: locka\n\n## Other\n' > "$homet/AGENTS.md"
capture sh "$tcopy" --toolbox "$tb" --pocock "$pk" --target home --to "$homet"
check "temp copy of the script: unlock still runs" '[ "$(cat "$tmp/rc")" = 0 ] && hasre "^unlock: locka$" && ! grep -q "^disable-model-invocation" "$homet/.agents/skills/locka/SKILL.md" && grep -qxF "$owner_line" "$homet/.agents/skills/locka/SKILL.md" && grep -q "^disable-model-invocation: true$" "$homet/.agents/skills/lockb/SKILL.md"'

# 13. Project target: templates/files.txt drives owned (replaced) and seeded (copied once) files.
root="$(cd "$(dirname "$script")/../.." && pwd)"
mkdir -p "$tb/templates" "$tb/platforms" "$tb/tools"
cp -R "$root/seeds" "$tb/seeds"
cp -R "$root/templates/." "$tb/templates/"; cp -R "$root/platforms/." "$tb/platforms/"
cp "$root/tools/New-AzurePr.ps1" "$root/tools/Export-StandaloneHtml.ps1" "$tb/tools/"
mv "$tb/templates/files.txt" "$tmp/files.txt.keep"   # a commit from before files.txt existed (--base uses the fixed table there)
git_ -C "$tb" add -A && git_ -C "$tb" commit -qm "templates before files.txt" && git_ -C "$tb" push -q origin main 2>/dev/null
oldbase=$(git -C "$tb" rev-parse --short HEAD)
mv "$tmp/files.txt.keep" "$tb/templates/files.txt"
git_ -C "$tb" add -A && git_ -C "$tb" commit -qm "project templates" && git_ -C "$tb" push -q origin main 2>/dev/null
base1=$(git -C "$tb" rev-parse --short HEAD)
git_ -C "$tb" checkout -q -b elsewhere   # the toolbox clone sits on another branch, with a commit origin/main lacks
echo x > "$tb/NOT-ON-MAIN"; git_ -C "$tb" add -A && git_ -C "$tb" commit -qm "local only"
omain=$(git -C "$tb" rev-parse --short origin/main)
proj() { capture sh "$script" --toolbox "$tb" --target project "$@"; }
pm="docs/agents/.distribute-manifest"

pa="$tmp/projA"; mkdir -p "$pa"; git_ -C "$pa" init -q .
proj --to "$pa" --stakes everyday --platform azure --dry-run
check "project dry run: copy lines from files.txt, nothing written" '[ "$(cat "$tmp/rc")" = 0 ] && hasre "^copy: .githooks/pre-commit (owned)" && hasre "^copy: AGENTS.md (seeded)" && [ ! -e "$pa/AGENTS.md" ] && [ ! -e "$pa/.githooks" ]'
check "project: last line is workflow_version = origin/main sha, not the toolbox HEAD" '[ "$(tail -n 1 "$tmp/out")" = "workflow_version: $omain" ] && [ "$omain" != "$(git -C "$tb" rev-parse --short HEAD)" ]'
check "project: no STATUS or HANDOFF rows" '! grep -qi "status\|handoff" "$tmp/out"'
proj --to "$pa" --stakes everyday --platform azure
check "project apply exits 0" '[ "$(cat "$tmp/rc")" = 0 ] || { cat "$tmp/err"; false; }'
check "project: owned and seeded files written" '[ -f "$pa/.githooks/pre-push" ] && [ -f "$pa/AGENTS.md" ] && [ -f "$pa/docs/LOG.md" ] && [ -f "$pa/.gitattributes" ] && [ -f "$pa/docs/agents/workflow-settings.md" ]'
check "project: azure row only on azure" '[ -f "$pa/tools/New-AzurePr.ps1" ] && grep -qi "azure" "$pa/docs/agents/platform.md" && ! [ -e "$pa/platforms" ]'
check "project: no PLAN, phase or ADR template is written" '[ ! -e "$pa/docs/PLAN.md" ] && [ ! -e "$pa/docs/phases" ] && [ ! -e "$pa/docs/adr" ]'
check "project: .githooks policy module byte-identical to skills/settings" 'cmp -s "$sdir/policy.sh" "$pa/.githooks/policy.sh" && cmp -s "$sdir/parse.awk" "$pa/.githooks/parse.awk" && cmp -s "$sdir/defaults.md" "$pa/.githooks/defaults.md"'
check "project: manifest lists owned files only" 'grep -q "^.githooks/pre-commit owned $omain$" "$pa/$pm" && ! grep -q "AGENTS.md" "$pa/$pm"'
check "project: hooks staged executable, core.hooksPath set" 'git -C "$pa" ls-files -s .githooks/pre-commit | grep -q "^100755" && [ "$(git -C "$pa" config core.hooksPath)" = .githooks ]'
check "project: no skill copied in" '[ ! -e "$pa/.claude" ] && [ ! -e "$pa/.agents" ]'

echo "edited by the project" > "$pa/AGENTS.md"; echo "tampered" > "$pa/.githooks/parse.awk"
proj --to "$pa" --stakes everyday --platform azure
check "second run: owned replaced, edited seeded file skipped" 'hasre "^replace: .githooks/parse.awk (owned)" && hasre "^skip: AGENTS.md (exists)" && [ "$(cat "$pa/AGENTS.md")" = "edited by the project" ] && cmp -s "$sdir/parse.awk" "$pa/.githooks/parse.awk"'
check "second run: no seeded copy, no owned copy" '! hasre "^copy:"'

pb="$tmp/projB"; mkdir -p "$pb"
proj --to "$pb" --stakes spike --platform github
check "project: github has no azure tool, spike has no hooks" '[ "$(cat "$tmp/rc")" = 0 ] && [ ! -e "$pb/tools/New-AzurePr.ps1" ] && [ ! -e "$pb/.githooks" ] && [ -f "$pb/AGENTS.md" ] && ! grep -qi azure "$pb/docs/agents/platform.md"'
check "project: CLAUDE.md is no longer seeded" '[ ! -e "$pb/CLAUDE.md" ] && ! hasre "CLAUDE.md"'
pn="$tmp/projNG"; mkdir -p "$pn"
proj --to "$pn" --stakes everyday --platform github
check "project: not a git repo gets a note, no hooksPath" 'hasre "^note: not a git repo"'

pc="$tmp/projC"; mkdir -p "$pc"; echo "old" > "$pc/CLAUDE.md"
proj --to "$pc" --stakes everyday --platform github
check "CLAUDE.md without AGENTS.md: both skipped for refit" 'hasre "^skip: AGENTS.md (CLAUDE.md exists" && [ ! -e "$pc/AGENTS.md" ] && [ "$(cat "$pc/CLAUDE.md")" = old ]'

pd="$tmp/projD"; mkdir -p "$pd/.githooks"; echo mine > "$pd/.githooks/pre-commit"
proj --to "$pd" --stakes everyday --platform github
check "foreign repo (not primed): its own file at an owned path is a conflict, not written" 'hasre "^conflict: .githooks/pre-commit" && hasre "^plan: .*1 conflict" && [ "$(cat "$pd/.githooks/pre-commit")" = mine ] && ! grep -q "^.githooks/pre-commit " "$pd/$pm"'
pdp="$tmp/projDP"; mkdir -p "$pdp/.githooks" "$pdp/docs/agents"; echo mine > "$pdp/.githooks/pre-commit"; echo "- platform: github" > "$pdp/docs/agents/workflow-settings.md"
proj --to "$pdp" --stakes everyday --platform github
check "primed project (pre-v2, no manifest): its owned file is replaced" 'hasre "^replace: .githooks/pre-commit" && cmp -s "$tb/templates/.githooks/pre-commit" "$pdp/.githooks/pre-commit"'
pde="$tmp/projDE"; mkdir -p "$pde/.githooks"; cp "$tb/templates/.githooks/pre-commit" "$pde/.githooks/pre-commit"
proj --to "$pde" --stakes everyday --platform github
check "foreign repo with a file equal to the toolbox version: replaced, no conflict" 'hasre "^replace: .githooks/pre-commit" && ! hasre "^conflict:"'
proj --to "$pd" --stakes everyday --platform azure
check "platform change: old owned file removed from manifest rows only when row gone" 'grep -qi azure "$pd/docs/agents/platform.md" && [ -f "$pd/tools/New-AzurePr.ps1" ]'
proj --to "$pd" --stakes everyday --platform github
check "platform back: azure-only owned file removed" 'hasre "^remove: tools/New-AzurePr.ps1" && [ ! -e "$pd/tools/New-AzurePr.ps1" ]'
capture sh "$script" --toolbox "$tb" --target project --to "$tmp/nope" --stakes everyday --platform github
check "missing project folder is an error" 'rc 1'
capture sh "$script" --toolbox "$tb" --target project --to "$pd" --stakes bogus --platform github
check "bad stakes is a usage error" 'rc 2'
old=pre; old="${old}set"
capture sh "$script" --toolbox "$tb" --target project --to "$pd" --${old} full --platform github
check "the removed profile option is gone: usage error" 'rc 2'
capture sh "$script" --toolbox "$tb" --target project --to "$pd" --audience everyone
check "bad audience is a usage error" 'rc 2'
capture sh "$script" --toolbox "$tb" --target project --to "$pd" --working-rules maybe
check "bad --working-rules is a usage error" 'rc 2'

# 13b. Stakes and audience pick the seeded parts (spec P4-d, slice 2 point 1).
block() { sed -n '/<!-- seed:checks -->/,/<!-- \/seed:checks -->/p' "$root/seeds/$1.md" | sed '1d;$d'; }
for st in spike everyday production; do
  ps="$tmp/seed-$st"; mkdir -p "$ps"
  proj --to "$ps" --stakes "$st" --platform github
  block "$st" > "$tmp/want.checks"
  check "$st: its seed's Checks block is pasted into a fresh AGENTS.md" 'rc 0 && grep -qxF -f "$tmp/want.checks" "$ps/AGENTS.md" && [ "$(sed -n "/^## Checks\$/,/^## Context discipline\$/p" "$ps/AGENTS.md" | grep -c "^- ")" = "$(wc -l < "$tmp/want.checks" | tr -d " ")" ] && ! grep -q "{{checks}}\|seed:checks" "$ps/AGENTS.md"'
done
check "githooks only for everyday and production" '[ ! -e "$tmp/seed-spike/.githooks" ] && [ -f "$tmp/seed-everyday/.githooks/pre-commit" ] && [ -f "$tmp/seed-production/.githooks/pre-push" ]'
check "no deploy line without --deploy yes" '! grep -q "^- deploy:" "$tmp/seed-everyday/AGENTS.md"'
pdy="$tmp/seed-deploy"; mkdir -p "$pdy"
proj --to "$pdy" --stakes everyday --deploy yes
check "deploy yes adds deploy: on to the Checks" 'rc 0 && [ "$(sed -n "/^## Checks\$/,/^## Context discipline\$/p" "$pdy/AGENTS.md" | grep -c "^- deploy: on\$")" = 1 ]'
check "personal drops the shared-only block, its markers and the marker comment" '! grep -q "Shared rules\|shared-only\|working-rules\|Working rules\|Marker names" "$tmp/seed-everyday/AGENTS.md"'
psh="$tmp/seed-shared"; mkdir -p "$psh"
proj --to "$psh" --stakes everyday --audience shared --platform azure
check "shared keeps the shared block with no markers left; Working rules off by default" 'rc 0 && grep -q "^## Shared rules" "$psh/AGENTS.md" && ! grep -q "shared-only\|working-rules\|Working rules\|Marker names\|-->" "$psh/AGENTS.md"'
pwr="$tmp/seed-wr"; mkdir -p "$pwr"
proj --to "$pwr" --stakes everyday --audience shared --working-rules yes
check "--working-rules yes on shared keeps the rules, no markers" 'rc 0 && grep -q "^### Working rules" "$pwr/AGENTS.md" && grep -q "^4. Prefer boring" "$pwr/AGENTS.md" && ! grep -q "shared-only\|working-rules:\|Marker names" "$pwr/AGENTS.md"'
pwp="$tmp/seed-wrp"; mkdir -p "$pwp"
proj --to "$pwp" --stakes everyday --audience personal --working-rules yes
check "--working-rules yes on personal still writes none" '! grep -q "Working rules\|Shared rules" "$pwp/AGENTS.md"'
check "PR template only for shared, on its platform" '[ -f "$psh/.azuredevops/pull_request_template.md" ] && [ ! -e "$psh/.github" ] && [ -f "$pwr/.github/pull_request_template.md" ] && [ ! -e "$pwr/.azuredevops" ] && [ ! -e "$tmp/seed-everyday/.github" ] && [ ! -e "$tmp/seed-everyday/.azuredevops" ]'
check "no PLAN, phases or ADR written for any stakes" '[ ! -e "$psh/docs/PLAN.md" ] && [ ! -e "$psh/docs/phases" ] && [ ! -e "$psh/docs/adr" ] && [ ! -e "$tmp/seed-production/docs/PLAN.md" ]'
check "## Seeded from filled: audience, stakes, date, toolbox commit" 's="$psh/docs/agents/workflow-settings.md" && grep -q "^- audience: shared " "$s" && grep -q "^- stakes: everyday " "$s" && grep -q "^- seeded: $(date +%F) " "$s" && grep -q "^- seed_version: $omain " "$s" && ! grep -q "{{audience}}\|{{stakes}}\|{{seeded}}\|{{seed_version}}" "$s" && grep -q "{{owner}}" "$s"'
check "settings-file placeholders other than the seeded ones are left for setup" 'grep -q "{{project_name}}" "$psh/AGENTS.md"'

# The printed seeded: list is the seeded files written (dry run the same list, nothing written).
pl="$tmp/seed-list"; mkdir -p "$pl"
proj --to "$pl" --stakes production --audience shared --platform azure --dry-run
grep '^seeded: ' "$tmp/out" | sort > "$tmp/seeded.dry"
check "dry run prints seeded: lines and writes nothing" 'rc 0 && [ -s "$tmp/seeded.dry" ] && grep -q "^seeded: AGENTS.md$" "$tmp/seeded.dry" && [ -z "$(ls -A "$pl")" ]'
proj --to "$pl" --stakes production --audience shared --platform azure
grep '^seeded: ' "$tmp/out" | sort > "$tmp/seeded.run"
( cd "$pl" && find . -type f ! -path './.git/*' | sed 's#^\./##' | sort ) > "$tmp/written"
awk '$2 == "owned" { print $1 }' "$pl/$pm" > "$tmp/owned.written"
{ cat "$tmp/owned.written"; echo "$pm"; } | sort > "$tmp/notseeded"
comm -23 "$tmp/written" "$tmp/notseeded" | sed 's/^/seeded: /' | sort > "$tmp/seeded.expect"
check "seeded: lines match the seeded files written, dry run and real run" '[ -s "$tmp/seeded.expect" ] && cmp -s "$tmp/seeded.run" "$tmp/seeded.expect" && cmp -s "$tmp/seeded.dry" "$tmp/seeded.run"'
echo "edited by the project" > "$pl/AGENTS.md"
proj --to "$pl" --stakes spike --audience personal
check "an existing AGENTS.md is untouched and not listed as seeded" 'rc 0 && [ "$(cat "$pl/AGENTS.md")" = "edited by the project" ] && ! hasre "^seeded:"'

# 14. --base: a primed project updated against the toolbox as it was (three-way merges of seeded files).
pe="$tmp/projE"; mkdir -p "$pe"; git_ -C "$pe" init -q .
proj --to "$pe" --stakes everyday --platform github --base "$base1"   # nothing changed since base1: a plain install
check "--base with no change: nothing merged or retired" '[ "$(cat "$tmp/rc")" = 0 ] && ! hasre "^merge-clean:\|^conflict:\|^retired:" && [ ! -e "$pe/workspace" ]'
pg="$tmp/projG"; mkdir -p "$pg"; git_ -C "$pg" init -q .   # primed at the pre-files.txt commit, STATUS and HANDOFF are in it
proj --to "$pg" --stakes everyday --platform github
mkdir -p "$pg/docs"; echo status > "$pg/docs/STATUS.md"; echo handoff > "$pg/docs/HANDOFF.md"
printf 'mine\n' > "$tmp/mine"; cat "$pe/docs/agents/briefs.md" >> "$tmp/mine"; cp "$tmp/mine" "$pe/docs/agents/briefs.md"   # project line on top
printf 'ours\n' > "$pe/docs/agents/domain.md"
cp "$pe/docs/agents/briefs.md" "$tmp/briefs.before"; cp "$pe/docs/agents/domain.md" "$tmp/domain.before"; cp "$pe/AGENTS.md" "$tmp/agents.before"
git_ -C "$tb" checkout -q main
printf 'new last line\n' >> "$tb/templates/docs/agents/briefs.md"
printf 'theirs\n' > "$tb/templates/docs/agents/domain.md"
printf '# v2\n' >> "$tb/templates/.githooks/pre-commit"
grep -v 'triage-labels' "$tb/templates/files.txt" > "$tmp/files.new" && cp "$tmp/files.new" "$tb/templates/files.txt"
git_ -C "$tb" add -A && git_ -C "$tb" commit -qm "templates change" && git_ -C "$tb" push -q origin main 2>/dev/null
git_ -C "$tb" checkout -q elsewhere
upd="workspace/refit/update"
proj --to "$pe" --stakes everyday --platform github --base "$base1" --dry-run
check "--base dry run: plan shows merge-clean, conflict and retired, nothing written" '[ "$(cat "$tmp/rc")" = 0 ] && hasre "^merge-clean: docs/agents/briefs.md" && hasre "^conflict: docs/agents/domain.md" && hasre "^retired: docs/agents/triage-labels.md" && [ ! -e "$pe/workspace" ] && cmp -s "$pe/docs/agents/domain.md" "$tmp/domain.before"'
proj --to "$pe" --stakes everyday --platform github --base "$base1"
check "--base exits 0, one merge-clean, one conflict, one retired" '[ "$(cat "$tmp/rc")" = 0 ] && [ "$(grep -c "^merge-clean:" "$tmp/out")" = 1 ] && [ "$(grep -c "^conflict:" "$tmp/out")" = 1 ] && [ "$(grep -c "^retired:" "$tmp/out")" = 1 ]'
check "--base: clean merge keeps the project line and takes the toolbox change" 'grep -q "^mine$" "$pe/$upd/docs/agents/briefs.md" && grep -q "^new last line$" "$pe/$upd/docs/agents/briefs.md"'
check "--base: conflict file carries markers" 'grep -q "^<<<<<<<" "$pe/$upd/docs/agents/domain.md"'
check "--base: seeded files in the project are never written" 'cmp -s "$pe/docs/agents/briefs.md" "$tmp/briefs.before" && cmp -s "$pe/docs/agents/domain.md" "$tmp/domain.before" && cmp -s "$pe/AGENTS.md" "$tmp/agents.before" && [ ! -e "$pe/$upd/docs/agents/triage-labels.md" ]'
check "--base: owned file replaced" 'hasre "^replace: .githooks/pre-commit" && tail -n 1 "$pe/.githooks/pre-commit" | grep -q "^# v2$"'
check "--base: unchanged seeded templates are not merged" '[ ! -e "$pe/$upd/AGENTS.md" ] && [ ! -e "$pe/$upd/docs/LOG.md" ]'
proj --to "$pg" --stakes everyday --platform github --base "$oldbase"
check "--base before files.txt: fixed table gives retired STATUS and HANDOFF" '[ "$(cat "$tmp/rc")" = 0 ] && hasre "^retired: docs/STATUS.md" && hasre "^retired: docs/HANDOFF.md" && hasre "^retired: CLAUDE.md" && hasre "^merge-clean: docs/agents/briefs.md" && [ "$(cat "$pg/docs/STATUS.md")" = status ]'
ph="$tmp/projH"; mkdir -p "$ph"
proj --to "$ph" --stakes spike --platform github --base "$oldbase"
check "--base before files.txt, spike stakes: no STATUS or HANDOFF rows" '[ "$(cat "$tmp/rc")" = 0 ] && ! hasre "^retired: docs/STATUS.md\|^retired: docs/HANDOFF.md"'
pi="$tmp/projI"; mkdir -p "$pi"
proj --to "$pi" --stakes everyday --platform github --base nonsense
check "--base with an unknown version: warns, falls back to the old table, nothing merged" 'rc 0 && grep -q "^warning: --base nonsense is not a toolbox version" "$tmp/err" && [ ! -e "$pi/workspace" ]'
proj --to "$pg" --stakes everyday --platform github --base nonsense
check "--base unknown, everyday stakes: the old table still reports retired STATUS" 'rc 0 && hasre "^retired: docs/STATUS.md" && ! hasre "^merge-clean:\|^conflict:"'
proj --to "$pi" --stakes everyday --platform github --base "$(git -C "$tb" rev-parse --short elsewhere)"
check "--base not an ancestor of origin/main: warns, uses the merge base" 'rc 0 && grep -q "^warning: --base .* is not an ancestor of origin/main; using the merge base" "$tmp/err"'

# --base with a CRLF project file: the merge is clean against the LF templates and the result stays CRLF.
pcr="$tmp/projCR"; mkdir -p "$pcr/docs/agents"; git_ -C "$pcr" init -q .
{ printf 'mine\n'; git -C "$tb" show "$base1:templates/docs/agents/briefs.md"; } | sed 's/$/\r/' > "$pcr/docs/agents/briefs.md"
proj --to "$pcr" --stakes everyday --platform github --base "$base1"
check "--base CRLF ours: clean merge, the template change arrives, line ending kept" 'rc 0 && hasre "^merge-clean: docs/agents/briefs.md" && ! hasre "^conflict:" && m="$pcr/$upd/docs/agents/briefs.md" && tr -d "\r" < "$m" | grep -q "^new last line$" && [ "$(tr -d "\r" < "$m" | grep -c "^mine$")" = 1 ] && [ "$(tr -cd "\r" < "$m" | wc -c | tr -d " ")" = "$(wc -l < "$m" | tr -d " ")" ]'

# A real conflict in a CRLF project file: the dry run prints the hunk and writes nothing; the real run keeps CRLF.
pcc="$tmp/projCC"; mkdir -p "$pcc/docs/agents"; git_ -C "$pcc" init -q .
{ git -C "$tb" show "$base1:templates/docs/agents/briefs.md"; printf 'project last line\n'; } | sed 's/$/\r/' > "$pcc/docs/agents/briefs.md"
cp "$pcc/docs/agents/briefs.md" "$tmp/cc.before"
proj --to "$pcc" --stakes everyday --platform github --base "$base1" --dry-run
check "--base dry run, CRLF conflict: hunk printed under its line, project untouched, nothing written" 'rc 0 && hasre "^conflict: docs/agents/briefs.md" && hasre "^  <<<<<<< project" && hasre "^  project last line$" && hasre "^  new last line$" && hasre "^  >>>>>>> toolbox" && ! grep -q "$(printf "\r")" "$tmp/out" && [ ! -e "$pcc/workspace" ] && cmp -s "$pcc/docs/agents/briefs.md" "$tmp/cc.before"'
proj --to "$pe" --stakes everyday --platform github --base "$base1" --dry-run
check "--base dry run, LF conflict: hunk printed" 'rc 0 && hasre "^  ours$" && hasre "^  theirs$"'
proj --to "$pcc" --stakes everyday --platform github --base "$base1"
check "--base CRLF conflict, real run: lands in workspace/refit/update with markers and CRLF kept" 'rc 0 && m="$pcc/$upd/docs/agents/briefs.md" && grep -q "^<<<<<<< project" "$m" && [ "$(tr -cd "\r" < "$m" | wc -c | tr -d " ")" = "$(wc -l < "$m" | tr -d " ")" ] && cmp -s "$pcc/docs/agents/briefs.md" "$tmp/cc.before"'
check "--base LF conflict file stays LF" '[ -z "$(tr -cd "\r" < "$pe/$upd/docs/agents/domain.md")" ]'

# Migration 0003 adds the template'"'"'s agents line; the --base merge then keeps exactly one.
git_ -C "$tb" checkout -q main
git_ -C "$tb" pull -q origin main 2>/dev/null || true
sed '/^- agents:/d' "$tb/templates/docs/agents/workflow-settings.md" > "$tmp/ws.old"; cp "$tmp/ws.old" "$tb/templates/docs/agents/workflow-settings.md"
git_ -C "$tb" add -A && git_ -C "$tb" commit -qm "templates without agents" && git_ -C "$tb" push -q origin main 2>/dev/null
base2=$(git -C "$tb" rev-parse --short HEAD)
git_ -C "$tb" revert --no-edit HEAD >/dev/null && git_ -C "$tb" push -q origin main 2>/dev/null
git_ -C "$tb" checkout -q elsewhere
agents_line=$(git -C "$tb" show origin/main:templates/docs/agents/workflow-settings.md | grep '^- agents:')
pj="$tmp/projJ"; mkdir -p "$pj/docs/agents"; git_ -C "$pj" init -q .
git -C "$tb" show "$base2:templates/docs/agents/workflow-settings.md" | awk -v l="$agents_line" '{ print } /^- platform:/ { print l }' > "$pj/docs/agents/workflow-settings.md"
proj --to "$pj" --stakes spike --platform github --base "$base2"
check "--base after migration 0003's edit: settings merge clean, exactly one agents line" 'rc 0 && hasre "^merge-clean: docs/agents/workflow-settings.md" && [ "$(grep -c "^- agents:" "$pj/$upd/docs/agents/workflow-settings.md")" = 1 ]'

# A manifest line naming a folder never removes it.
pq="$tmp/projQ"; mkdir -p "$pq/keepme" "$pq/docs/agents"; echo precious > "$pq/keepme/f.txt"; echo "- platform: github" > "$pq/docs/agents/workflow-settings.md"
printf 'keepme owned abc123\nnotes.txt owned abc123\n' > "$pq/$pm"; echo mine > "$pq/notes.txt"
proj --to "$pq" --stakes spike --platform github
check "manifest naming a folder or a non-owned file: skipped, nothing removed" 'rc 0 && hasre "^skip: keepme (not an owned file" && hasre "^skip: notes.txt (not an owned file" && [ "$(cat "$pq/keepme/f.txt")" = precious ] && [ "$(cat "$pq/notes.txt")" = mine ] && ! grep -q "^keepme\|^notes.txt" "$pq/$pm"'

# 12. Usage errors.
capture sh "$script" --target nowhere
check "bad target is a usage error" 'rc 2'

finish
