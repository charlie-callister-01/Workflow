#!/bin/sh
# Fixture test for refit.sh: a toolbox with migrations on origin/main and a fixture project.
# Usage: sh skills/refit/test.sh    (prints one line per check, exit 1 if any fail)

set -u
script="$(cd "$(dirname "$0")" && pwd)/refit.sh"
. "$(cd "$(dirname "$0")/../../tools" && pwd)/test-lib.sh"
run() { capture sh "$script" "$@"; }
noout() { [ ! -s "$tmp/out" ]; }
errhas() { grep -Fq -- "$1" "$tmp/err"; }

# mig <file> <check line>: a migration file with that Check line.
mig() { printf '%s\n' "# $2" '' '## What and why' '' 'Text.' '' "$3" '' '## Rollback' '' 'Undo.' > "$1"; }

tbo="$tmp/tb.git"; tbr="$tmp/toolbox"
git_ init -q --bare "$tbo"; git_ clone -q "$tbo" "$tbr" 2>/dev/null
mkdir -p "$tbr/migrations"
mig "$tbr/migrations/0000-template.md" "0000: template" 'Check: `false`'
mig "$tbr/migrations/0001-marker.md" "0001: marker" 'Check: `test -f marker.txt`'
mig "$tbr/migrations/0002-done.md" "0002: done" 'Check: test -d .'
git_ -C "$tbr" add -A; git_ -C "$tbr" commit -qm m; git_ -C "$tbr" push -q origin main 2>/dev/null
# A later local commit that is not on origin/main must not be read.
mig "$tbr/migrations/0003-unpushed.md" "0003: unpushed" 'Check: `false`'
git_ -C "$tbr" add -A; git_ -C "$tbr" commit -qm local

proj="$tmp/project"; mkdir -p "$proj"

run pending --toolbox "$tbr" "$proj"
check "pending lists exactly the failing Check" 'rc 0 && has "pending: 0001-marker" && [ "$(wc -l < "$tmp/out" | tr -d " ")" = 1 ]'

run check 0001 --toolbox "$tbr" "$proj"
check "check fails (exit 1) before the step" 'rc 1'
run check 0002 --toolbox "$tbr" "$proj"
check "check passes (exit 0) for an applied one" 'rc 0'

echo done > "$proj/marker.txt"
run check 0001 --toolbox "$tbr" "$proj"
check "check passes after the step is applied" 'rc 0'
run pending --toolbox "$tbr" "$proj"
check "pending is empty after the step" 'rc 0 && noout'

git_ -C "$tbr" reset -q --hard origin/main
# Error cases: a Check that exits 2, a migration with no Check, then ordering.
mig "$tbr/migrations/0004-bad.md" "0004: bad" 'Check: `exit 2`'
printf '%s\n' '# 0005: no check' > "$tbr/migrations/0005-nocheck.md"
mig "$tbr/migrations/0006-late.md" "0006: late" 'Check: `false`'
mig "$tbr/migrations/0003-early.md" "0003: early" 'Check: `false`'
git_ -C "$tbr" add -A; git_ -C "$tbr" commit -qm more; git_ -C "$tbr" push -q origin main 2>/dev/null
run pending --toolbox "$tbr" "$proj"
check "errors are reported, never as done, and pending is in order" \
  'rc 1 && [ "$(cat "$tmp/out")" = "pending: 0003-early
error: 0004 (check exited 2)
error: 0005 (no Check: line)
pending: 0006-late" ]'
run check 0004 --toolbox "$tbr" "$proj"
check "check on an erroring Check exits 2" 'rc 2 && errhas "error: 0004"'
run check 0009 --toolbox "$tbr" "$proj"
check "check on an unknown number exits 2" 'rc 2 && errhas "error: 0009"'
run check 0000 --toolbox "$tbr" "$proj"
check "the template is not a migration" 'rc 2'

run pending --toolbox "$tmp/nope" "$proj"
check "missing toolbox exits 2" 'rc 2 && noout'
run pending --toolbox "$tbr" "$tmp/nope"
check "missing project exits 2" 'rc 2'
run bogus
check "usage error exits 2" 'rc 2 && errhas usage'

finish
