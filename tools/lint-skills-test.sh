#!/bin/sh
# Fixture test for tools/lint-skills: builds throwaway toolbox trees in a temp folder and checks
# the exit code and output for good and bad skills.
# Usage: sh tools/lint-skills-test.sh    (one line per check, exit 1 if any fail)

set -u
lint="$(cd "$(dirname "$0")" && pwd)/lint-skills"
unset CI  # tests that want CI set it themselves with env CI=true; an inherited CI must not change the rest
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


# --- word budgets (tools/skill-budgets.txt) ---
words() { awk -v n="$1" 'BEGIN { for (i = 0; i < n; i++) printf "w "; }'; }
bskill() { skill "$1" skills "$2" "$2" "$good"; words "$3" >> "$1/skills/$2/SKILL.md"; }   # body is 1 word + $3
budgetfile() { mkdir -p "$1/tools"; printf '%b' "$2" > "$1/tools/skill-budgets.txt"; }

r=$tmp/b1; bskill "$r" big 900; budgetfile "$r" '# c\n\nskills/big 900\n'; run "$r"
check "budget: over 800 warns even when recorded higher, exit 0" 'rc 0 && echo "$out" | grep -q "skills/big/SKILL.md: warning: 9[0-9][0-9] words, over its budget of 800"'
check "budget: comment and blank lines kept, file unchanged at the same count" 'head -1 "$r/tools/skill-budgets.txt" | grep -q "^# c$" && [ "$(sed -n 3p "$r/tools/skill-budgets.txt")" = "skills/big 900" ]'

r=$tmp/b2; bskill "$r" mid 120; n=$(wc -w < "$r/skills/mid/SKILL.md" | tr -d ' '); budgetfile "$r" "skills/mid $((n - 10))\n"; run "$r"
check "budget: over the recorded count (below 800) warns, exit 0" 'rc 0 && echo "$out" | grep -q "warning: $n words, over its budget of $((n - 10))"'
check "budget: a raised count is never written back" '[ "$(cat "$r/tools/skill-budgets.txt")" = "skills/mid $((n - 10))" ]'

r=$tmp/b3; bskill "$r" low 50; n=$(wc -w < "$r/skills/low/SKILL.md" | tr -d ' '); budgetfile "$r" "# keep\nskills/low 300\n"; run "$r"
check "budget: below the recorded count rewrites the line and says so" 'rc 0 && echo "$out" | grep -q "^budget: skills/low 300 -> $n$" && [ "$(sed -n 2p "$r/tools/skill-budgets.txt")" = "skills/low $n" ] && [ "$(sed -n 1p "$r/tools/skill-budgets.txt")" = "# keep" ]'
run "$r"
check "budget: second run is quiet (the ratchet settled)" 'rc 0 && [ -z "$out" ]'

r=$tmp/b4; bskill "$r" old 40; bskill "$r" fresh 30; n=$(wc -w < "$r/skills/fresh/SKILL.md" | tr -d ' '); m=$(wc -w < "$r/skills/old/SKILL.md" | tr -d ' '); budgetfile "$r" "skills/old $m\n"; run "$r"
check "budget: a missing skill is added at its current count, no warning under 800" 'rc 0 && echo "$out" | grep -q "^budget: skills/fresh added at $n$" && grep -q "^skills/fresh $n$" "$r/tools/skill-budgets.txt" && ! echo "$out" | grep -q warning'

r=$tmp/b5; bskill "$r" huge 850; budgetfile "$r" "# empty\n"; run "$r"
check "budget: a missing skill over 800 is added and warns" 'rc 0 && echo "$out" | grep -q "warning: 8[0-9][0-9] words, over the cap of 800" && grep -q "^skills/huge 8" "$r/tools/skill-budgets.txt"'

r=$tmp/b6; bskill "$r" big 900; budgetfile "$r" 'skills/big 900\n'; capture sh "$lint" --tsv "$r"; out=$(cat "$tmp/out")
check "budget: --tsv reports the warning as a warning row, exit 0" 'rc 0 && echo "$out" | grep -q "^skills/big	warning	"'

r=$tmp/b7; bskill "$r" big 900; run "$r"
check "budget: no budget file means no budget check" 'rc 0 && [ -z "$out" ] && [ ! -f "$r/tools/skill-budgets.txt" ]'

# Ceiling check: min(800, recorded).
r=$tmp/b8; bskill "$r" big 900; budgetfile "$r" 'skills/big 100\n'; run "$r"
check "budget: ceiling is min(800, recorded): recorded 100 warns at 905 with ceiling 100" 'rc 0 && echo "$out" | grep -q "over its budget of 100"'

r=$tmp/b9; bskill "$r" low 50; n=$(wc -w < "$r/skills/low/SKILL.md" | tr -d ' '); budgetfile "$r" "skills/low 300\n"; capture env CI=true sh "$lint" "$r"; out=$(cat "$tmp/out")
check "budget: under CI the file is not rewritten and a warning says so" 'rc 0 && echo "$out" | grep -q "warning: budget: skills/low 300 -> $n not committed" && [ "$(cat "$r/tools/skill-budgets.txt")" = "skills/low 300" ]'
r=$tmp/b10; bskill "$r" low 50; budgetfile "$r" ""; capture env CI=true sh "$lint" "$r"; out=$(cat "$tmp/out")
check "budget: under CI a missing entry is a warning, nothing written" 'rc 0 && echo "$out" | grep -q "warning: budget: skills/low missing" && [ ! -s "$r/tools/skill-budgets.txt" ]'

r=$tmp/b11; bskill "$r" nb 20; printf 'a\302\240b c\n' >> "$r/skills/nb/SKILL.md"; n=$(LC_ALL=C wc -w < "$r/skills/nb/SKILL.md" | tr -d ' '); budgetfile "$r" "skills/nb $n\n"
capture env LC_ALL=C.UTF-8 sh "$lint" "$r"; out=$(cat "$tmp/out")
check "budget: counts are byte-locale, the same under LC_ALL=C.UTF-8 (no warning, no rewrite)" 'rc 0 && [ -z "$out" ] && [ "$(cat "$r/tools/skill-budgets.txt")" = "skills/nb $n" ]'

r=$tmp/b12; bskill "$r" ok 20; budgetfile "$r" "skills/ok abc\nskills/ok2\n"; run "$r"
check "budget: a non-numeric or missing count is a warning, not a shell error" 'rc 0 && echo "$out" | grep -q "warning: line for .skills/ok. has no numeric word count" && echo "$out" | grep -q "line for .skills/ok2. has no numeric" && ! echo "$out" | grep -qi "illegal\|integer expression"'

capture sh "$lint" "$tmp/nonexistent"
check "bad root exits 2" 'rc 2'

finish
