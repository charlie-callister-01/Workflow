#!/bin/sh
# Fixture test for tools/lint-skills: builds throwaway toolbox trees in a temp folder and checks
# the exit code and output for good and bad skills.
# Usage: sh tools/lint-skills-test.sh    (one line per check, exit 1 if any fail)

set -u
lint="$(cd "$(dirname "$0")" && pwd)/lint-skills"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT INT TERM
fails=0

ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

# skill <root> <subdir> <folder> <name> <description>   (name empty = omit the line)
skill() {
  mkdir -p "$1/$2/$3"
  { printf -- '---\n'
    [ -n "$4" ] && printf 'name: %s\n' "$4"
    [ -n "$5" ] && printf 'description: "%s"\n' "$5"
    printf 'tier: core\n---\n\nBody.\n'; } > "$1/$2/$3/SKILL.md"
}
# run <root>: sets rc and out
run() { out=$(sh "$lint" "$1" 2>/dev/null); rc=$?; }

good="a short description of the skill"

r=$tmp/good; skill "$r" skills alpha alpha "$good"; skill "$r" beta/skills alpha-beta alpha-beta "$good"
mkdir -p "$r/skills/scripts-only"; : > "$r/skills/scripts-only/run.sh"
run "$r"
check "clean tree: exit 0, no output (script-only folder skipped)" '[ $rc -eq 0 ] && [ -z "$out" ]'

r=$tmp/nofm; mkdir -p "$r/skills/x"; printf 'no frontmatter\n' > "$r/skills/x/SKILL.md"; run "$r"
check "missing frontmatter fails" '[ $rc -eq 1 ] && echo "$out" | grep -q "^skills/x/SKILL.md: frontmatter missing"'

r=$tmp/noclose; mkdir -p "$r/skills/x"; printf -- '---\nname: x\ndescription: d\n\nBody\n' > "$r/skills/x/SKILL.md"; run "$r"
check "unclosed frontmatter fails" '[ $rc -eq 1 ] && echo "$out" | grep -q "not closed"'

r=$tmp/noname; skill "$r" skills x "" "$good"; run "$r"
check "missing name fails" '[ $rc -eq 1 ] && echo "$out" | grep -q "no name"'

r=$tmp/nodesc; skill "$r" skills x x ""; run "$r"
check "missing description fails" '[ $rc -eq 1 ] && echo "$out" | grep -q "no description"'

r=$tmp/mismatch; skill "$r" skills x y "$good"; run "$r"
check "name not matching folder fails" '[ $rc -eq 1 ] && echo "$out" | grep -q "does not match folder"'

r=$tmp/builtin; skill "$r" skills review review "$good"; run "$r"
check "built-in command name fails" '[ $rc -eq 1 ] && echo "$out" | grep -q "clashes with the built-in /review"'

r=$tmp/betaname; skill "$r" beta/skills alpha alpha "$good"; run "$r"
check "beta folder and name without -beta fail (two problems)" '[ $rc -eq 1 ] && [ $(echo "$out" | grep -c "must") -eq 2 ]'

mk() { awk -v n="$1" 'BEGIN { for (i = 0; i < n; i++) printf "x"; }'; }
r=$tmp/warn; skill "$r" skills x x "$(mk 300)"; run "$r"
check "description over 250 warns, exit 0" '[ $rc -eq 0 ] && echo "$out" | grep -q "warning: description is 300"'

r=$tmp/long; skill "$r" skills x x "$(mk 450)"; run "$r"
check "description over 400 fails" '[ $rc -eq 1 ] && echo "$out" | grep -q "description is 450"'

r=$tmp/edge; skill "$r" skills x x "$(mk 250)"; run "$r"
check "description of exactly 250 is clean" '[ $rc -eq 0 ] && [ -z "$out" ]'

r=$tmp/folded; mkdir -p "$r/skills/x"; printf -- '---\nname: x\ndescription: >\n  first line\n  second line\n---\nBody\n' > "$r/skills/x/SKILL.md"; run "$r"
check "folded multi-line description is read" '[ $rc -eq 0 ] && [ -z "$out" ]'

r=$tmp/crlf; mkdir -p "$r/skills/x"; printf -- '---\r\nname: x\r\ndescription: "d"\r\n---\r\nBody\r\n' > "$r/skills/x/SKILL.md"; run "$r"
check "Windows line endings tolerated" '[ $rc -eq 0 ] && [ -z "$out" ]'

r=$tmp/para; for s in save-session end-session open-pr; do skill "$r" skills $s $s "$good"; printf '**Session project:** same. Every git command is `git -C <path>`. Tail %s.\n' "$s" >> "$r/skills/$s/SKILL.md"; done; run "$r"
check "identical session-project paragraphs pass" '[ $rc -eq 0 ] && [ -z "$out" ]'
printf '**Session project:** drift. Every git command is `git -C <path>`.\n' >> "$r/skills/open-pr/SKILL.md"; sed -i 's/same\./drift./' "$r/skills/open-pr/SKILL.md"; run "$r"
check "a differing session-project paragraph fails" '[ $rc -eq 1 ] && echo "$out" | grep -q "open-pr/SKILL.md: session-project paragraph differs"'

sh "$lint" "$tmp/nonexistent" >/dev/null 2>&1; rc=$?
check "bad root exits 2" '[ $rc -eq 2 ]'

echo
if [ "$fails" -eq 0 ]; then echo "all passed"; else echo "$fails failed"; exit 1; fi
