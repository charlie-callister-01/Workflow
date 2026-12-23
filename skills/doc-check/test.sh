#!/bin/sh
# Fixture test for doc-check.sh: builds a throwaway git repo and checks stdout and the exit code.
# Usage: sh skills/doc-check/test.sh    (prints one line per check, exit 1 if any fail)

set -u
script="$(cd "$(dirname "$0")" && pwd)/doc-check.sh"
. "$(cd "$(dirname "$0")/../../tools" && pwd)/test-lib.sh"
run() { capture sh "$script" "$@"; }
noout() { [ ! -s "$tmp/out" ]; }

r="$tmp/repo"
mkdir -p "$r/docs/archive" "$r/notes/archive" "$r/sub" "$r/docs/agents"
git_ init -q "$r"
printf '# Index\n\n[ok](docs/real.md) and [missing](docs/gone.md) and [anchor](docs/real.md#top)\n[web](https://example.invalid/x.md) [self](#here)\nSyntax in a code span: `[span](nope2.md)` is text.\nOld .scratch note here.\n```\n[fenced](nope.md)\n```\n' > "$r/README.md"
printf '# Real\n\n[up](../README.md) [dir](../sub) [abs](/README.md)\n' > "$r/docs/real.md"
printf '# Log\n\n[gone](lost.md) mentions STATUS.md\n' > "$r/docs/LOG.md"
printf '# Old\n\n[gone](lost.md) .scratch\n' > "$r/docs/archive/old.md"
printf '# Old\n\n[gone](lost.md) STATUS.md\n' > "$r/notes/archive/old.md"
printf '# Sub\n\n[bad](nothere.md)\nSee STATUS.md\n' > "$r/sub/page.md"
echo x > "$r/untracked.md"
git_ -C "$r" add README.md docs sub notes
git_ -C "$r" commit -qm c1
cd "$r" || exit 1

run links
check "links: exits 1 on broken links" 'rc 1'
check "links: reports the broken link in the root doc" 'has "README.md:3: broken link: docs/gone.md"'
check "links: reports a broken link in a subfolder, relative to that doc" 'has "sub/page.md:3: broken link: nothere.md"'
check "links: two findings only (LOG, archive, fence, URL, anchor, untracked ignored)" '[ "$(wc -l < "$tmp/out" | tr -d " ")" = 2 ]'

run links sub
check "links <path>: limits the check to that path" 'rc 1 && has "sub/page.md:3: broken link: nothere.md" && [ "$(wc -l < "$tmp/out" | tr -d " ")" = 1 ]'

run links docs
check "links <path>: a clean path exits 0 with no output" 'rc 0 && noout'

cd "$r/sub" && run links; cd "$r" || exit 1
check "links: works from a subfolder, paths from the repo root" 'rc 1 && has "README.md:3: broken link: docs/gone.md"'

printf '# Index\n\n[ok](docs/real.md)\n' > README.md
printf '# Sub\n\n[ok](../README.md)\nSee STATUS.md\n' > sub/page.md
run links
check "links: exits 0 once fixed" 'rc 0 && noout'

run names .scratch STATUS.md
check "names: exits 1 when a term is found" 'rc 1'
check "names: lists the live-doc line with file:line" 'has "sub/page.md:4: See STATUS.md"'
check "names: ignores the LOG, archive folders and untracked files" '[ "$(wc -l < "$tmp/out" | tr -d " ")" = 1 ]'

printf '# Index\n\nOld .scratch note here.\n' > README.md
run names .scratch STATUS.md
check "names: either term matches" 'rc 1 && has "README.md:3: Old .scratch note here." && has "sub/page.md:4: See STATUS.md"'

run names .scratch
check "names: one term lists only its own lines" 'rc 1 && has "README.md:3: Old .scratch note here." && [ "$(wc -l < "$tmp/out" | tr -d " ")" = 1 ]'

printf '# Index\n' > README.md
printf '# Sub\n' > sub/page.md
run names .scratch STATUS.md
check "names: exits 0 when none are left" 'rc 0 && noout'

printf -- '- log_file: notes/JOURNAL.md\n' > docs/agents/workflow-settings.md
printf '# J\n\n[gone](lost.md) STATUS.md\n' > notes/JOURNAL.md
git_ add -A . >/dev/null; git_ commit -qm c2
run names STATUS.md
check "log_file setting: the configured LOG is skipped" 'rc 1 && has "docs/LOG.md:3: [gone](lost.md) mentions STATUS.md" && [ "$(wc -l < "$tmp/out" | tr -d " ")" = 1 ]'
run links
check "log_file setting: a configured LOG is skipped for links" 'rc 1 && has "docs/LOG.md:3: broken link: lost.md" && [ "$(wc -l < "$tmp/out" | tr -d " ")" = 1 ]'

printf '# A\n\nName: {{project}} and <base> here\nTwo: {{a}} {{b_c}}\n' > pa.md
printf 'run: <base>\nkey: {{owner}}\n' > pb.yml
printf '# Clean\n\nOnly <base> and <other> text.\n' > pclean.md
run placeholders pa.md pb.yml
check "placeholders: exits 1 and prints file:line: {{name}} per placeholder" 'rc 1 && has "pa.md:3: {{project}}" && has "pa.md:4: {{a}}" && has "pa.md:4: {{b_c}}" && has "pb.yml:2: {{owner}}"'
check "placeholders: ignores <base> and other <...> text" '[ "$(wc -l < "$tmp/out" | tr -d " ")" = 4 ]'
run placeholders pclean.md
check "placeholders: clean file exits 0 with no output" 'rc 0 && noout'
run placeholders
check "placeholders: no file exits 2" 'rc 2'
run placeholders pa.md nope.md
check "placeholders: missing file exits 2" 'rc 2'
mkdir "$tmp/nogit" && cd "$tmp/nogit" || exit 1
printf '{{x}}\n' > f.txt
run placeholders f.txt
check "placeholders: works outside a git repo" 'rc 1 && has "f.txt:1: {{x}}"'
cd "$r" || exit 1

run
check "usage: no subcommand exits 2" 'rc 2'
run bogus
check "usage: unknown subcommand exits 2" 'rc 2'
run names
check "usage: names with no term exits 2" 'rc 2'
run links a b
check "usage: links with two paths exits 2" 'rc 2'
cd "$tmp" && mkdir plain && cd plain && run links
check "usage: outside a git repo exits 2" 'rc 2'

finish
