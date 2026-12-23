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

# The real migrations (0001-0010) against a pre-v2 and an already-v2 fixture project.
real="$(cd "$(dirname "$0")/../../migrations" && pwd)"
vbo="$tmp/v2.git"; vtb="$tmp/v2-toolbox"
git_ init -q --bare "$vbo"; git_ clone -q "$vbo" "$vtb" 2>/dev/null
mkdir -p "$vtb/migrations"; cp "$real"/*.md "$vtb/migrations/"
git_ -C "$vtb" add -A; git_ -C "$vtb" commit -qm real; git_ -C "$vtb" push -q origin main 2>/dev/null

# Pre-v2: toolbox skill copies (one retired, one stamped), a project-only skill, the CLAUDE.md shim,
# STATUS and HANDOFF with their settings, .scratch/ with an archive, no merge=union, no agents line,
# private_terms_check on without private_terms_file.
pre="$tmp/pre-v2"; mkdir -p "$pre/.claude/skills/ship" "$pre/.claude/skills/open-pr" "$pre/.claude/skills/stamped" \
  "$pre/.claude/skills/mine" "$pre/docs/agents" "$pre/.scratch/archive"
printf '%s\n' '---' 'name: ship' 'description: old' '---' > "$pre/.claude/skills/ship/SKILL.md"
printf '%s\n' '---' 'name: open-pr' 'description: [wf] open a PR' '---' > "$pre/.claude/skills/open-pr/SKILL.md"
printf '%s\n' '---' 'name: stamped' 'description: [wf] something new' '---' > "$pre/.claude/skills/stamped/SKILL.md"
printf '%s\n' '---' 'name: mine' 'description: project only' '---' > "$pre/.claude/skills/mine/SKILL.md"
printf '%s\n' '@AGENTS.md' > "$pre/CLAUDE.md"
printf '%s\n' '# Status' '' '## Next action' '' 'Do the thing.' > "$pre/STATUS.md"
printf '%s\n' '# Handoff' > "$pre/HANDOFF.md"
printf '%s\n' '# Workflow settings' '' '## Who and how' '' '- owner: me' '- preset: full' '' '## State files' '' \
  '- status_file: STATUS.md' '- handoff_file: HANDOFF.md' '- private_terms_check: on' > "$pre/docs/agents/workflow-settings.md"
echo plan > "$pre/.scratch/plan.md"; echo old > "$pre/.scratch/archive/old.md"
printf '%s\n' '*.png binary' > "$pre/.gitattributes"
git_ init -q "$pre"; git_ -C "$pre" add -A; git_ -C "$pre" commit -qm pre

run pending --toolbox "$vtb" "$pre"
check "pre-v2 project: pending lists the nine that apply, in order" 'rc 0 && [ "$(cat "$tmp/out")" = "pending: 0001-drop-toolbox-skill-copies
pending: 0002-drop-claude-md-shim
pending: 0003-agents-setting
pending: 0004-drop-status-and-handoff
pending: 0005-scratch-to-workspace
pending: 0006-log-merge-union
pending: 0007-private-terms-file
pending: 0008-phase-layout
pending: 0010-preset-to-seed" ]'

# Apply the steps the way an agent would (each migration's Steps), then re-check.
git_ -C "$pre" rm -rq .claude/skills/ship .claude/skills/open-pr .claude/skills/stamped
git_ -C "$pre" rm -q CLAUDE.md
printf '%s\n' '- agents: claude' >> "$pre/docs/agents/workflow-settings.md"
mkdir -p "$pre/workspace/sessions"; printf '%s\n' '## Next action' '' 'Do the thing.' > "$pre/workspace/sessions/chore-refit.md"
git_ -C "$pre" rm -q STATUS.md HANDOFF.md
grep -v '^- \(status_file\|handoff_file\):' "$pre/docs/agents/workflow-settings.md" > "$tmp/s" && cp "$tmp/s" "$pre/docs/agents/workflow-settings.md"
mkdir -p "$pre/workspace/archive"; git_ -C "$pre" mv .scratch/plan.md workspace/plan.md
git_ -C "$pre" mv .scratch/archive/old.md workspace/archive/old.md; rm -rf "$pre/.scratch"
printf '%s\n' 'docs/LOG.md merge=union' >> "$pre/.gitattributes"
printf '%s\n' '- private_terms_file: ../home/private-terms.txt' >> "$pre/docs/agents/workflow-settings.md"
mkdir -p "$pre/docs/phases"; echo '# Plan' > "$pre/docs/PLAN.md"; echo '# P-01' > "$pre/docs/phases/P-01.md"
grep -v '^- preset:' "$pre/docs/agents/workflow-settings.md" > "$tmp/s" && cp "$tmp/s" "$pre/docs/agents/workflow-settings.md"
printf '%s\n' '' '## Seeded from' '' '- audience: personal' '- stakes: everyday' '- seeded: 2026-12-23' '- seed_version: abc1234' >> "$pre/docs/agents/workflow-settings.md"
git_ -C "$pre" add -A
for n in 0001 0002 0003 0004 0005 0006 0007 0008 0009 0010; do
  run check $n --toolbox "$vtb" "$pre"
  check "pre-v2 project: check $n passes after the steps" 'rc 0'
done
run pending --toolbox "$vtb" "$pre"
check "pre-v2 project: pending is empty once applied" 'rc 0 && noout'
check "pre-v2 project: the project-only skill stayed" 'test -f "$pre/.claude/skills/mine/SKILL.md"'

# Each Check fails on the pre-v2 shape on its own (a migration is not "applied" by accident).
for n in 0001 0002 0003 0004 0005 0006 0007 0008 0010; do
  git_ -C "$pre" checkout -q HEAD -- . 2>/dev/null; git_ -C "$pre" reset -q --hard HEAD; git_ -C "$pre" clean -qfd
  run check $n --toolbox "$vtb" "$pre"
  check "pre-v2 project: check $n fails before the steps" 'rc 1'
done

# Already v2: nothing pending (a settings file with no old lines, no shim, no .scratch).
v2="$tmp/v2-project"; mkdir -p "$v2/docs/agents" "$v2/.claude/skills/mine" "$v2/workspace"
printf '%s\n' '---' 'name: mine' 'description: project only' '---' > "$v2/.claude/skills/mine/SKILL.md"
printf '%s\n' '## Seeded from' '' '- audience: personal' '- stakes: everyday' '- seeded: 2026-12-23' '- seed_version: abc1234' '' '## Who and how' '' '- agents: claude' '- private_terms_check: off' > "$v2/docs/agents/workflow-settings.md"
printf '%s\n' 'docs/LOG.md merge=union' > "$v2/.gitattributes"
mkdir -p "$v2/docs/phases"; echo '# Plan' > "$v2/docs/PLAN.md"; echo '# P-01' > "$v2/docs/phases/P-01.md"
git_ init -q "$v2"; git_ -C "$v2" add -A
run pending --toolbox "$vtb" "$v2"
check "already-v2 project: pending lists none" 'rc 0 && noout'

# Old installs kept STATUS and HANDOFF in docs/: 0004 sees them and its Check fails until they are gone.
dd="$tmp/docs-status"; mkdir -p "$dd/docs"; echo s > "$dd/docs/STATUS.md"
git_ init -q "$dd"
run check 0004 --toolbox "$vtb" "$dd"
check "0004: docs/STATUS.md alone fails the Check" 'rc 1'
echo h > "$dd/docs/HANDOFF.md"; rm "$dd/docs/STATUS.md"
run check 0004 --toolbox "$vtb" "$dd"
check "0004: docs/HANDOFF.md alone fails the Check" 'rc 1'
rm "$dd/docs/HANDOFF.md"
run check 0004 --toolbox "$vtb" "$dd"
check "0004: neither file in docs/ or root passes" 'rc 0'

# Settings still naming .scratch fail 0005 even when the folder and .gitignore are clean.
sc="$tmp/scratch-setting"; mkdir -p "$sc/docs/agents"; git_ init -q "$sc"
printf '%s\n' '- spec_folder: .scratch/pNN-<slug>/' > "$sc/docs/agents/workflow-settings.md"
run check 0005 --toolbox "$vtb" "$sc"
check "0005: spec_folder still on .scratch fails the Check" 'rc 1'
printf '%s\n' '- spec_folder: workspace/pNN-<slug>/' > "$sc/docs/agents/workflow-settings.md"
run check 0005 --toolbox "$vtb" "$sc"
check "0005: spec_folder on workspace passes" 'rc 0'

# 0003: exactly one agents line (the template has one already, a duplicate fails).
ag="$tmp/agents-twice"; mkdir -p "$ag/docs/agents"
printf '%s\n' '## Who and how' '' '- platform: github' '- agents: <claude>' '- agents: claude' > "$ag/docs/agents/workflow-settings.md"
run check 0003 --toolbox "$vtb" "$ag"
check "0003: two agents lines fail the Check" 'rc 1'

# CRLF files: the Checks read through tr -d '\r'.
cr="$tmp/crlf"; mkdir -p "$cr/docs/agents"; git_ init -q "$cr"
printf 'docs/LOG.md merge=union\r\n' > "$cr/.gitattributes"
printf '## Who and how\r\n\r\n- private_terms_check: on\r\n' > "$cr/docs/agents/workflow-settings.md"
run check 0006 --toolbox "$vtb" "$cr"
check "CRLF: 0006 passes on a CRLF .gitattributes" 'rc 0'
run check 0007 --toolbox "$vtb" "$cr"
check "CRLF: 0007 fails on a CRLF 'on' line without a terms file" 'rc 1'
printf -- '- private_terms_file: ../home/private-terms.txt\r\n' >> "$cr/docs/agents/workflow-settings.md"
run check 0007 --toolbox "$vtb" "$cr"
check "CRLF: 0007 passes once the terms file line is there" 'rc 0'
printf -- '- status_file: STATUS.md\r\n- spec_folder: .scratch/x/\r\n' >> "$cr/docs/agents/workflow-settings.md"
run check 0004 --toolbox "$vtb" "$cr"
check "CRLF: 0004 fails on a CRLF status_file line" 'rc 1'
run check 0005 --toolbox "$vtb" "$cr"
check "CRLF: 0005 fails on a CRLF .scratch setting" 'rc 1'

# 0004 and 0005 also fail while a live doc names the old files; LOG and archive mentions are history.
nm="$tmp/names"; mkdir -p "$nm/docs/agents" "$nm/workspace/archive"; git_ init -q "$nm"
printf '%s\n' '- spec_folder: workspace/pNN-<slug>/' > "$nm/docs/agents/workflow-settings.md"
printf '%s\n' '## 2026-01-01: moved STATUS.md and HANDOFF.md, .scratch/ too' > "$nm/docs/LOG.md"
printf '%s\n' 'old STATUS.md and HANDOFF.md and .scratch/ notes' > "$nm/workspace/archive/old.md"
git_ -C "$nm" add -A
run check 0004 --toolbox "$vtb" "$nm"
check "0004: LOG and archive mentions of STATUS are ignored" 'rc 0'
run check 0005 --toolbox "$vtb" "$nm"
check "0005: LOG and archive mentions of .scratch are ignored" 'rc 0'
printf '%s\n' 'Read STATUS.md first, then HANDOFF.md.' > "$nm/README.md"
printf '%s\n' 'Plans live in .scratch/.' > "$nm/docs/guide.md"
git_ -C "$nm" add -A
run check 0004 --toolbox "$vtb" "$nm"
check "0004: a live doc naming STATUS.md fails the Check" 'rc 1'
run check 0005 --toolbox "$vtb" "$nm"
check "0005: a live doc naming .scratch fails the Check" 'rc 1'
printf '%s\n' 'Read the session note first.' > "$nm/README.md"
printf '%s\n' 'Plans live in workspace/.' > "$nm/docs/guide.md"
git_ -C "$nm" add -A
run check 0004 --toolbox "$vtb" "$nm"
check "0004: passes once the docs are reworded" 'rc 0'
run check 0005 --toolbox "$vtb" "$nm"
check "0005: passes once the docs are reworded" 'rc 0'

# 0008: pending without the phase layout, passes with it, and passes with layout: own.
ph="$tmp/phases"; mkdir -p "$ph/docs/agents"; git_ init -q "$ph"
printf '%s\n' '- agents: claude' > "$ph/docs/agents/workflow-settings.md"
git_ -C "$ph" add -A
run check 0008 --toolbox "$vtb" "$ph"
check "0008: a project without the phase layout is pending" 'rc 1'
printf '%s\n' '- layout: own' >> "$ph/docs/agents/workflow-settings.md"
run check 0008 --toolbox "$vtb" "$ph"
check "0008: layout: own passes" 'rc 0'
printf '%s\n' '- agents: claude' > "$ph/docs/agents/workflow-settings.md"
mkdir -p "$ph/docs/phases"; echo '# Plan' > "$ph/docs/PLAN.md"
run check 0008 --toolbox "$vtb" "$ph"
check "0008: a plan file without phase files is pending" 'rc 1'
echo '# P-01' > "$ph/docs/phases/P-01.md"
run check 0008 --toolbox "$vtb" "$ph"
check "0008: plan file and phase files pass" 'rc 0'
printf '%s\n' '- layout: nonsense' >> "$ph/docs/agents/workflow-settings.md"
rm -r "$ph/docs/phases"
run check 0008 --toolbox "$vtb" "$ph"
check "0008: a bad layout value is no pass" 'rc 1'

# 0008 on an unprimed project (no settings file): the check stays pending, creates nothing, and
# passes once the seeded file carries the layout line.
up="$tmp/unprimed"; mkdir -p "$up"; git_ init -q "$up"; echo '# P' > "$up/AGENTS.md"; git_ -C "$up" add -A
run check 0008 --toolbox "$vtb" "$up"
check "0008: unprimed project with no settings file is pending" 'rc 1'
check "0008: the check creates no settings file" '[ ! -e "$up/docs/agents/workflow-settings.md" ]'
mkdir -p "$up/docs/agents"; printf '%s\n' '- agents: claude' '- layout: own' > "$up/docs/agents/workflow-settings.md"
run check 0008 --toolbox "$vtb" "$up"
check "0008: seeded settings with layout: own pass" 'rc 0'

# 0009: pending while a retired setting is present (by key only), passes once removed.
rt="$tmp/retired"; mkdir -p "$rt/docs/agents"; git_ init -q "$rt"
printf '%s\n' '- agents: claude' '- workflow_track: fast' > "$rt/docs/agents/workflow-settings.md"
run check 0009 --toolbox "$vtb" "$rt"
check "0009: workflow_track set is pending" 'rc 1'
printf '%s\n' '- agents: claude' > "$rt/docs/agents/workflow-settings.md"
run check 0009 --toolbox "$vtb" "$rt"
check "0009: passes once the retired setting is removed" 'rc 0'
nogit="$tmp/not-a-repo"; mkdir -p "$nogit"
run check 0009 --toolbox "$vtb" "$nogit"
check "0009: not a git repo is an error, never done" 'rc 2'

# 0010: a v1 project (a preset line, no Seeded from) is pending; a complete Seeded from and no
# preset line passes; the Checks lines the owner already has are never rewritten.
sd="$tmp/seed"; mkdir -p "$sd/docs/agents"; git_ init -q "$sd"
printf '%s\n' '## Who and how' '' '- owner: me' '- preset: lite' '- agents: claude' > "$sd/docs/agents/workflow-settings.md"
printf '%s\n' '# Project' '' '## Checks' '' '- verify.check_line: required' '- review: self' '- autonomy: normal' > "$sd/AGENTS.md"
git_ -C "$sd" add -A
run check 0010 --toolbox "$vtb" "$sd"
check "0010: a v1 project (preset line, no Seeded from) is pending" 'rc 1'
run check 0009 --toolbox "$vtb" "$sd"
check "0009: leaves the preset line to 0010 (not pending for it)" 'rc 0'
# The Checks diff the steps print: seed lines whose key the project lacks. Existing lines stay as they are.
cp "$sd/AGENTS.md" "$tmp/agents-before"
sed -n '/<!-- seed:checks -->/,/<!-- \/seed:checks -->/p' "$real/../seeds/everyday.md" | grep '^- ' > "$tmp/seed-lines"
awk 'NR==FNR { split($0, a, ":"); have[a[1]] = 1; next } { split($0, a, ":"); if (!(a[1] in have)) print }' "$sd/AGENTS.md" "$tmp/seed-lines" > "$tmp/proposed"
check "0010: the Checks diff proposes only the missing lines" '[ "$(cat "$tmp/proposed")" = "- verify.evidence: required
- review.small-change: self" ]'
cat "$tmp/proposed" >> "$sd/AGENTS.md"
check "0010: existing Checks lines are byte-for-byte unchanged" 'head -n 7 "$sd/AGENTS.md" | cmp -s - "$tmp/agents-before"'
check "0010: the owner's own value is kept over the seed's" 'grep -qxF -- "- review: self" "$sd/AGENTS.md" && ! grep -qF "review: code-review" "$sd/AGENTS.md"'
grep -v '^- preset:' "$sd/docs/agents/workflow-settings.md" > "$tmp/s" && cp "$tmp/s" "$sd/docs/agents/workflow-settings.md"
run check 0010 --toolbox "$vtb" "$sd"
check "0010: no preset line but no Seeded from is still pending" 'rc 1'
printf '%s\n' '' '## Seeded from' '' '- audience: personal   # personal | shared' '- stakes: {{stakes}}' '- seeded: 2026-12-23' '- seed_version: abc1234' >> "$sd/docs/agents/workflow-settings.md"
run check 0010 --toolbox "$vtb" "$sd"
check "0010: a placeholder left in Seeded from is pending" 'rc 1'
sed -i 's/{{stakes}}/everyday/' "$sd/docs/agents/workflow-settings.md"
git_ -C "$sd" add -A
run check 0010 --toolbox "$vtb" "$sd"
check "0010: complete Seeded from and no preset line passes (comments ignored)" 'rc 0'
sed -i 's/^- stakes: everyday/- stakes: lite/' "$sd/docs/agents/workflow-settings.md"
run check 0010 --toolbox "$vtb" "$sd"
check "0010: a stakes value that is not a stakes is pending" 'rc 1'
sed -i 's/^- stakes: lite/- stakes: everyday/; /^- seed_version:/d' "$sd/docs/agents/workflow-settings.md"
run check 0010 --toolbox "$vtb" "$sd"
check "0010: a missing seed_version is pending" 'rc 1'
printf '%s\n' '- seed_version: abc1234' >> "$sd/docs/agents/workflow-settings.md"
printf '%s\n' 'Set up with the full preset.' > "$sd/README.md"
git_ -C "$sd" add -A
run check 0010 --toolbox "$vtb" "$sd"
check "0010: a live doc naming preset is pending" 'rc 1'
printf '%s\n' 'Set up from a seed.' > "$sd/README.md"
git_ -C "$sd" add -A
run check 0010 --toolbox "$vtb" "$sd"
check "0010: passes once the docs are reworded" 'rc 0'
sdn="$tmp/seed-none"; mkdir -p "$sdn"; git_ init -q "$sdn"
run check 0010 --toolbox "$vtb" "$sdn"
check "0010: no settings file is pending, never done" 'rc 1'

# Checks reach doc-check and settings through the variables refit.sh exports.
vb="$tmp/vars.git"; vt="$tmp/vars-toolbox"
git_ init -q --bare "$vb"; git_ clone -q "$vb" "$vt" 2>/dev/null; mkdir -p "$vt/migrations"
mig "$vt/migrations/0001-vars.md" "0001: vars" 'Check: `test -f "$DOC_CHECK" && test -f "$SETTINGS_SH" && sh "$DOC_CHECK" names zzzz-not-there`'
git_ -C "$vt" add -A; git_ -C "$vt" commit -qm v; git_ -C "$vt" push -q origin main 2>/dev/null
run check 0001 --toolbox "$vt" "$nm"
check "Checks get DOC_CHECK and SETTINGS_SH (and run from the project root)" 'rc 0'

finish
