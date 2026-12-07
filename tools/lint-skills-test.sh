#!/bin/sh
# Fixture test for tools/lint-skills: builds throwaway toolbox trees in a temp folder and checks
# the exit code and output for good and bad skills.
# Usage: sh tools/lint-skills-test.sh    (one line per check, exit 1 if any fail)

set -u
lint="$(cd "$(dirname "$0")" && pwd)/lint-skills"
. "$(cd "$(dirname "$0")" && pwd)/test-lib.sh"

# skill <root> <subdir> <folder> <name> <description>   (name empty = omit the line)
skill() {
  mkdir -p "$1/$2/$3"
  { printf -- '---\n'
    [ -n "$4" ] && printf 'name: %s\n' "$4"
    [ -n "$5" ] && printf 'description: "%s"\n' "$5"
    printf 'tier: core\n---\n\nBody.\n'; } > "$1/$2/$3/SKILL.md"
}
# run <root>: output in $out (also $tmp/out), exit code via `rc`.
run() { capture sh "$lint" "$1"; out=$(cat "$tmp/out"); }
good="a short description of the skill"

r=$tmp/good; skill "$r" skills alpha alpha "$good"; skill "$r" beta/skills alpha alpha "$good"
mkdir -p "$r/skills/scripts-only"; : > "$r/skills/scripts-only/run.sh"
run "$r"
check "clean tree: exit 0, no output (script-only folder skipped)" 'rc 0 && [ -z "$out" ]'

r=$tmp/nofm; mkdir -p "$r/skills/x"; printf 'no frontmatter\n' > "$r/skills/x/SKILL.md"; run "$r"
check "missing frontmatter fails" 'rc 1 && echo "$out" | grep -q "^skills/x/SKILL.md: frontmatter missing"'

r=$tmp/noclose; mkdir -p "$r/skills/x"; printf -- '---\nname: x\ndescription: d\n\nBody\n' > "$r/skills/x/SKILL.md"; run "$r"
check "unclosed frontmatter fails" 'rc 1 && echo "$out" | grep -q "not closed"'

r=$tmp/noname; skill "$r" skills x "" "$good"; run "$r"
check "missing name fails" 'rc 1 && echo "$out" | grep -q "no name"'

r=$tmp/nodesc; skill "$r" skills x x ""; run "$r"
check "missing description fails" 'rc 1 && echo "$out" | grep -q "no description"'

r=$tmp/mismatch; skill "$r" skills x y "$good"; run "$r"
check "name not matching folder fails" 'rc 1 && echo "$out" | grep -q "does not match folder"'

r=$tmp/builtin; skill "$r" skills review review "$good"; run "$r"
check "built-in command name fails" 'rc 1 && echo "$out" | grep -q "clashes with the built-in /review"'

r=$tmp/betaorphan; skill "$r" skills other other "$good"; skill "$r" beta/skills alpha alpha "$good"; run "$r"
check "beta folder with no matching skills/<x> fails (one problem)" 'rc 1 && [ $(echo "$out" | wc -l) -eq 1 ] && echo "$out" | grep -q "no matching skills/alpha"'

r=$tmp/betaname; skill "$r" skills alpha alpha "$good"; skill "$r" skills alpha-beta alpha-beta "$good"; skill "$r" beta/skills alpha-beta alpha-beta "$good"; run "$r"
check "beta folder and name ending in -beta fail (two problems)" 'rc 1 && [ $(echo "$out" | grep -c "must not end in -beta") -eq 2 ]'

mk() { awk -v n="$1" 'BEGIN { for (i = 0; i < n; i++) printf "x"; }'; }
r=$tmp/warn; skill "$r" skills x x "$(mk 300)"; run "$r"
check "description over 250 warns, exit 0" 'rc 0 && echo "$out" | grep -q "warning: description is 300"'

r=$tmp/long; skill "$r" skills x x "$(mk 450)"; run "$r"
check "description over 400 fails" 'rc 1 && echo "$out" | grep -q "description is 450"'

r=$tmp/edge; skill "$r" skills x x "$(mk 250)"; run "$r"
check "description of exactly 250 is clean" 'rc 0 && [ -z "$out" ]'

r=$tmp/folded; mkdir -p "$r/skills/x"; printf -- '---\nname: x\ndescription: >\n  first line\n  second line\n---\nBody\n' > "$r/skills/x/SKILL.md"; run "$r"
check "folded multi-line description is read" 'rc 0 && [ -z "$out" ]'

r=$tmp/crlf; mkdir -p "$r/skills/x"; printf -- '---\r\nname: x\r\ndescription: "d"\r\n---\r\nBody\r\n' > "$r/skills/x/SKILL.md"; run "$r"
check "Windows line endings tolerated" 'rc 0 && [ -z "$out" ]'

r=$tmp/para; for s in save-session end-session open-pr; do skill "$r" skills $s $s "$good"; printf '**Session project:** same. Every git command is `git -C <path>`. Tail %s.\n' "$s" >> "$r/skills/$s/SKILL.md"; done; run "$r"
check "identical session-project paragraphs pass" 'rc 0 && [ -z "$out" ]'
printf '**Session project:** drift. Every git command is `git -C <path>`.\n' >> "$r/skills/open-pr/SKILL.md"; sed -i 's/same\./drift./' "$r/skills/open-pr/SKILL.md"; run "$r"
check "a differing session-project paragraph fails" 'rc 1 && echo "$out" | grep -q "open-pr/SKILL.md: session-project paragraph differs"'

r=$tmp/tsv; skill "$r" skills bad other "$good"; skill "$r" skills wide wide "$(mk 300)"; skill "$r" skills fine fine "$good"
capture sh "$lint" --tsv "$r"; out=$(cat "$tmp/out")
check "--tsv: one folder<TAB>error<TAB>message line, exit 1" 'rc 1 && [ "$(echo "$out" | grep -c "^skills/bad	error	name .other. does not match folder .bad.$")" = 1 ]'
check "--tsv: a warning is a warning line; clean skills print nothing" '[ "$(echo "$out" | grep -c "^skills/wide	warning	description is 300")" = 1 ] && ! echo "$out" | grep -q "fine"'
r=$tmp/tsvwarn; skill "$r" skills wide wide "$(mk 300)"; capture sh "$lint" --tsv "$r"; out=$(cat "$tmp/out")
check "--tsv: warnings alone keep exit 0" 'rc 0 && echo "$out" | grep -q "^skills/wide	warning	"'
capture sh "$lint" --tsv "$tmp/nonexistent"
check "--tsv: bad root still exits 2" 'rc 2'

capture sh "$lint" "$tmp/nonexistent"
check "bad root exits 2" 'rc 2'

finish
