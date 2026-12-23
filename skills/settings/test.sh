#!/bin/sh
# Fixture test for settings.sh: builds throwaway repos in a temp folder and checks what the
# script prints and its exit codes.
# Usage: sh skills/settings/test.sh    (prints one line per check, exit 1 if any fail)

set -u
script="$(cd "$(dirname "$0")" && pwd)/settings.sh"
. "$(cd "$(dirname "$0")/../../tools" && pwd)/test-lib.sh"
cr=$(printf '\015')

# run <args...>: output in $out (also $tmp/out), exit code in $tmp/rc (see `rc`).
run() { capture sh "$script" "$@"; out=$(cat "$tmp/out"); }
# expect <name> <expected-output> <args...>: exit 0 and exactly that output.
expect() {
  name=$1 want=$2; shift 2
  run "$@"
  check "$name" 'rc 0 && [ "$out" = "$want" ]' || { echo "     want: [$want]"; echo "     got:  [$out] rc=$(cat "$tmp/rc")"; }
}
# expect_rc <name> <exit-code> <args...>
expect_rc() {
  name=$1 want=$2; shift 2
  run "$@"
  check "$name" 'rc "$want"' || echo "     rc=$(cat "$tmp/rc"), want $want"
}

newrepo() { mkdir -p "$tmp/$1/docs/agents"; git -C "$tmp/$1" init -q; }

# --- Checks inline: most specific wins
newrepo a
cat > "$tmp/a/AGENTS.md" <<'X'
# a
## Workflow
- review: nothing-here
## Checks
- review: code-review
- review.small-change: self
verify.evidence: required
- autonomy: `low  # kept` # tail
- note: value   # dropped
- tpl: <fill me>
## Other
- review: wrong-section
X
expect "get: plain key from Checks" "code-review" "$tmp/a" get review
expect "get: flow line beats plain line" "self" "$tmp/a" get review --flow small-change
expect "get: flow with no flow line falls back to plain" "code-review" "$tmp/a" get review --flow big-change
expect "get: flow given but key has only plain line" "required" "$tmp/a" get verify.evidence --flow small-change
expect "get: plain lines (no bullet) are read" "required" "$tmp/a" get verify.evidence
expect "get: backticks taken between first and last backtick" "low  # kept" "$tmp/a" get autonomy
expect "get: trailing comment dropped" "value" "$tmp/a" get note
expect "get: template value counts as unset" "" "$tmp/a" get tpl
expect "get: lines outside ## Checks are ignored" "" "$tmp/a" get nothing
expect "get: --source names checks" "self  (checks)" "$tmp/a" get review --flow small-change --source

# --- A value that is only a comment is unset; a # with no space before it stays
newrepo c
cat > "$tmp/c/AGENTS.md" <<'Y'
## Checks
- verify.evidence: # only a comment here
- vault: # empty = off
- note: x  # c
- frag: a#b
- url: http://h/p#frag  # c
Y
expect "get: a value that is only a comment is unset" "" "$tmp/c" get vault
expect "get: only-a-comment value falls through to the next source" "required  (defaults)" "$tmp/c" get verify.evidence --source
expect "get: a value then a comment keeps the value" "x" "$tmp/c" get note
expect "get: a # with no space before it stays" "a#b" "$tmp/c" get frag
expect "get: a URL fragment stays, trailing comment dropped" "http://h/p#frag" "$tmp/c" get url

# --- Each source wins over the next
newrepo b
cat > "$tmp/b/AGENTS.md" <<'X'
## Checks
- review: from-checks
X
cat > "$tmp/b/docs/agents/workflow-settings.md" <<'X'
- review: from-settings
- autonomy: from-settings
- pr.track: notes
- pr.fast_code_max_lines: <see somewhere>
X
expect "source: Checks beats settings" "from-checks" "$tmp/b" get review
expect "source: settings beats defaults" "from-settings" "$tmp/b" get autonomy
expect "source: defaults used when others lack the key" "required" "$tmp/b" get verify.evidence
expect "source: --source names settings" "from-settings  (settings)" "$tmp/b" get autonomy --source
expect "source: --source names defaults" "required  (defaults)" "$tmp/b" get verify.evidence --source
expect "source: settings value beats an unset defaults value" "notes" "$tmp/b" get pr.track
expect "source: template value in settings falls through to defaults" "300" "$tmp/b" get pr.fast_code_max_lines
# Each source is tried with key.flow then key, so a higher source's plain line beats a
# lower source's flow line.
expect "flow: higher source's plain key beats lower source's flow key" "from-checks" "$tmp/b" get review --flow small-change

# --- unset everywhere
expect "unset: prints nothing, exit 0" "" "$tmp/b" get no.such.key
expect "unset: pr.track in defaults is unset" "" "$tmp/a" get pr.track
expect "defaults: log_file is docs/LOG.md" "docs/LOG.md" "$tmp/a" get log_file
expect "unset: --source prints nothing too" "" "$tmp/b" get no.such.key --source

# --- Checks behind the pointer line
newrepo c
printf '## Checks\nSee docs/agents/checks.md\n' > "$tmp/c/AGENTS.md"
printf '# Checks\n- review: from-file\n- review.small-change: file-self\n- extra.knob: 1\n' > "$tmp/c/docs/agents/checks.md"
expect "pointer: Checks read from docs/agents/checks.md" "from-file" "$tmp/c" get review
expect "pointer: flow line from the file" "file-self" "$tmp/c" get review --flow small-change
expect "pointer: --source says checks" "from-file  (checks)" "$tmp/c" get review --source
newrepo c2
printf '## Checks\n- review: inline\n- see docs/agents/checks.md\n' > "$tmp/c2/AGENTS.md"
printf -- '- review: from-file\n' > "$tmp/c2/docs/agents/checks.md"
expect "pointer: a section with more lines is inline, not a pointer" "inline" "$tmp/c2" get review
newrepo c3
printf '## Checks\nSee docs/agents/checks.md\n' > "$tmp/c3/AGENTS.md"
expect "pointer: missing checks.md gives defaults" "code-review" "$tmp/c3" get review

# --- CRLF
newrepo d
printf '## Checks\r\n- review: crlf-value\r\n- autonomy: `tick`\r\n' > "$tmp/d/AGENTS.md"
printf -- '- main_branch: main\r\n- platform: <github or azure>\r\n' > "$tmp/d/docs/agents/workflow-settings.md"
expect "crlf: plain value has no carriage return" "crlf-value" "$tmp/d" get review
expect "crlf: backticked value" "tick" "$tmp/d" get autonomy
expect "crlf: settings file value" "main" "$tmp/d" get main_branch
expect "crlf: template value in settings is unset" "" "$tmp/d" get platform
run "$tmp/d" get main_branch
check "crlf: no carriage return in the raw output" '! grep -q "$cr" "$tmp/out"'

# --- in-force
expect "in-force: defaults only, defaults order, no source" "verify.check_line: required
verify.evidence: required
review: code-review
review.small-change: self
autonomy: normal
pr.track.notes_paths: docs/adr/ workspace/
pr.fast_code_max_lines: 300
pr.explainer: ask
pr.test_paths: test.sh *-test.sh *_test.* *.test.* tests/
log_file: docs/LOG.md
ideas_file: workspace/ideas.md
private_terms_check: off
ship.ci_watch: auto
ship.ci_tries: 3
ship.ci_timeout: 20
ship.ci_grace: 90
ship.mode: auto
ship.automerge.docs: off
ship.helper: standard
layout: phases" "$tmp/c3" in-force
run "$tmp/b" in-force --source
want="verify.check_line: required  (defaults)
verify.evidence: required  (defaults)
review: from-checks  (checks)
review.small-change: self  (defaults)
autonomy: from-settings  (settings)
pr.track: notes  (settings)
pr.track.notes_paths: docs/adr/ workspace/  (defaults)
pr.fast_code_max_lines: 300  (defaults)
pr.explainer: ask  (defaults)
pr.test_paths: test.sh *-test.sh *_test.* *.test.* tests/  (defaults)
log_file: docs/LOG.md  (defaults)
ideas_file: workspace/ideas.md  (defaults)
private_terms_check: off  (defaults)
ship.ci_watch: auto  (defaults)
ship.ci_tries: 3  (defaults)
ship.ci_timeout: 20  (defaults)
ship.ci_grace: 90  (defaults)
ship.mode: auto  (defaults)
ship.automerge.docs: off  (defaults)
ship.helper: standard  (defaults)
layout: phases  (defaults)"
check "in-force --source: each line names its source" 'rc 0 && [ "$out" = "$want" ]'
run "$tmp/c" in-force --source
check "in-force: extra Checks keys are listed" 'has "extra.knob: 1  (checks)"'
check "in-force: extra Checks keys come after the defaults keys" '[ "$(tail -1 "$tmp/out")" = "extra.knob: 1  (checks)" ]'
check "in-force: a key is listed once" '[ "$(grep -c "^review:" "$tmp/out")" -eq 1 ]'
newrepo e
printf -- '- pr.custom: 5\n- unrelated: x\n' > "$tmp/e/docs/agents/workflow-settings.md"
run "$tmp/e" in-force
check "in-force: lists pr.* from settings, not other settings keys" 'has "pr.custom: 5" && ! grep -q unrelated "$tmp/out"'

run "$tmp/c3" in-force
check "in-force: an unset pr.track is not listed" '! grep -q "^pr.track:" "$tmp/out"'
run "$tmp/c3" in-force --source
check "in-force --source: an unset pr.track is not listed" '! grep -q "^pr.track:" "$tmp/out"'

# --- Line matching as repo-facts had it: no space needed after the colon, first line decides, key case as written
newrepo f
printf -- '- platform:github\n- First: <x>\n- First: real\n- MyKey: Upper\n- other: <x>\n' > "$tmp/f/docs/agents/workflow-settings.md"
printf '## Checks\n- autonomy: <x>\n- autonomy: later\n' > "$tmp/f/AGENTS.md"
expect "match: no space after the colon" "github" "$tmp/f" get platform
expect "match: first <x> line in a file gives unset from that file" "" "$tmp/f" get First
expect "match: first <x> line, then a real one, falls through to the next source" "normal" "$tmp/f" get autonomy
expect "match: upper-case key as written" "Upper" "$tmp/f" get MyKey
expect "match: the key is case-sensitive" "" "$tmp/f" get mykey

# --- A subfolder of the repo works, with a space in its name
mkdir -p "$tmp/a/sub dir"
expect "repo: any folder inside the repo" "code-review" "$tmp/a/sub dir" get review

# --- Exit codes
mkdir -p "$tmp/plain"
run "$tmp/plain" get review
check "exit 1: not a git repo, stderr says why" 'rc 1 && grep -q "not a git repo" "$tmp/err"'
expect_rc "exit 1: not a folder" 1 "$tmp/nope" get review
expect_rc "exit 2: no command" 2 "$tmp/a"
expect_rc "exit 2: unknown command" 2 "$tmp/a" frobnicate
expect_rc "exit 2: get without a key" 2 "$tmp/a" get
expect_rc "exit 2: --flow without a name" 2 "$tmp/a" get review --flow
expect_rc "exit 2: in-force with a key" 2 "$tmp/a" in-force review
expect_rc "exit 2: unknown option" 2 "$tmp/a" get review --bogus
expect_rc "exit 2: no arguments" 2

# --- policy.sh get: run, sourced, and as an installed copy (policy.sh + parse.awk [+ defaults.md])
sdir="$(cd "$(dirname "$script")" && pwd)"
prun() { capture sh "$sdir/policy.sh" "$@"; out=$(cat "$tmp/out"); }
pexpect() {
  name=$1 want=$2; shift 2
  prun "$@"
  check "$name" 'rc 0 && [ "$out" = "$want" ]' || { echo "     want: [$want]"; echo "     got:  [$out] rc=$(cat "$tmp/rc")"; }
}
pexpect "policy run: plain key from Checks" "code-review" "$tmp/a" get review
pexpect "policy run: flow line beats plain line" "self" "$tmp/a" get review small-change
pexpect "policy run: settings beats defaults" "from-settings" "$tmp/b" get autonomy
pexpect "policy run: defaults used when others lack the key" "required" "$tmp/b" get verify.evidence
pexpect "policy run: unset key prints nothing" "" "$tmp/a" get nothing
pexpect "policy run: a subfolder of the repo is accepted" "code-review" "$tmp/a/docs" get review
prun "$tmp/a" get; check "policy run: missing key is exit 2" 'rc 2'
prun "$tmp/a" put review; check "policy run: unknown operation is exit 2" 'rc 2'
prun "$tmp/nope" get review; check "policy run: not a folder is exit 1" 'rc 1'
mkdir "$tmp/norepo"
prun "$tmp/norepo" get review; check "policy run: not a git repo is exit 1" 'rc 1'
check "settings.sh get and policy.sh get agree" '[ "$(sh "$script" "$tmp/b" get autonomy)" = "$(sh "$sdir/policy.sh" "$tmp/b" get autonomy)" ]'

# Sourced: a wrapper in another folder (POLICY_DIR names the source), and one beside a copy.
cat > "$tmp/wrap.sh" <<'W'
POLICY_DIR=$1
. "$1/policy.sh"
echo "loaded:$?"
policy_get "$2" "$3" "${4:-}"
W
capture sh "$tmp/wrap.sh" "$sdir" "$tmp/a" review small-change
check "policy sourced: does nothing on load, get answers" '[ "$(cat "$tmp/out")" = "loaded:0
self" ]'
mkdir "$tmp/inst"
cp "$sdir/policy.sh" "$sdir/parse.awk" "$tmp/inst/"
cat > "$tmp/inst/hook" <<'W'
. "$(dirname "$0")/policy.sh"
policy_get "$1" "$2"
W
capture sh "$tmp/inst/hook" "$tmp/a" review
check "installed copy sourced by a sibling script: Checks value" '[ "$(cat "$tmp/out")" = "code-review" ]'
capture sh "$tmp/inst/hook" "$tmp/b" autonomy
check "installed copy: settings value" '[ "$(cat "$tmp/out")" = "from-settings" ]'
capture sh "$tmp/inst/hook" "$tmp/b" verify.evidence
check "installed copy without defaults.md: defaults skipped" '[ "$(cat "$tmp/out")" = "" ]'
cp "$sdir/defaults.md" "$tmp/inst/"
capture sh "$tmp/inst/hook" "$tmp/b" verify.evidence
check "installed copy with defaults.md: defaults used" '[ "$(cat "$tmp/out")" = "required" ]'
capture sh "$tmp/inst/policy.sh" "$tmp/a" get review
check "installed copy run as a command" '[ "$(cat "$tmp/out")" = "code-review" ]'

# --- guarded-branch: one fixture repo set up four ways (the same fixtures the hooks, repo-facts
# and session-facts tests build): origin/HEAD, the setting only, main only, nothing.
gb_commit() { echo x > "$1/f"; git_ -C "$1" add -A; git_ -C "$1" commit -qm c; }
gbrepo() { # gbrepo <name> <first-branch> [settings line]
  mkdir -p "$tmp/$1/docs/agents"; git_ -C "$tmp/$1" init -q -b "$2"
  [ -z "${3:-}" ] || printf '%s\n' "$3" > "$tmp/$1/docs/agents/workflow-settings.md"
  gb_commit "$tmp/$1"
}
gbrepo gh-seed trunk; git_ init -q --bare "$tmp/gh.git"; git_ -C "$tmp/gh-seed" push -q "$tmp/gh.git" trunk 2> /dev/null
git_ clone -q "$tmp/gh.git" "$tmp/gb-head" 2> /dev/null
git_ -C "$tmp/gb-head" checkout -q trunk; git_ -C "$tmp/gb-head" remote set-head origin trunk
git_ -C "$tmp/gb-head" branch -q main
mkdir -p "$tmp/gb-head/docs/agents"; echo "- main_branch: develop" > "$tmp/gb-head/docs/agents/workflow-settings.md"
gbrepo gb-setting trunk "- main_branch: develop"; git_ -C "$tmp/gb-setting" branch -q main; git_ -C "$tmp/gb-setting" branch -q develop
gbrepo gb-missing trunk "- main_branch: develop"; git_ -C "$tmp/gb-missing" branch -q main
gbrepo gb-main main
gbrepo gb-master master
gbrepo gb-none trunk
gb() { capture sh "$sdir/policy.sh" "$tmp/$1" guarded-branch; }
gb gb-head;    check "guarded-branch: origin/HEAD wins over the setting and main" 'rc 0 && has trunk'
gb gb-setting; check "guarded-branch: the setting when there is no origin/HEAD and its branch exists" 'rc 0 && has develop'
gb gb-missing;  check "guarded-branch: a setting naming a missing branch falls through to main" 'rc 0 && has main'
gb gb-main;    check "guarded-branch: main when there is no origin/HEAD or setting" 'rc 0 && has main'
gb gb-master;  check "guarded-branch: master when there is no main" 'rc 0 && has master'
mkdir -p "$tmp/gb-new"; git_ init -q -b feature/x "$tmp/gb-new"
gb gb-new;     check "guarded-branch: a new repo with no commits guards main" 'rc 0 && has main'
mkdir -p "$tmp/gb-new2/docs/agents"; git_ init -q -b feature/x "$tmp/gb-new2"; echo "- main_branch: develop" > "$tmp/gb-new2/docs/agents/workflow-settings.md"
gb gb-new2;    check "guarded-branch: a new repo with no commits guards the main_branch setting" 'rc 0 && has develop'
gb gb-none;    check "guarded-branch: nothing found refuses (exit 3, nothing printed, stderr says why)" 'rc 3 && [ ! -s "$tmp/out" ] && grep -q "no main branch" "$tmp/err"'
mkdir "$tmp/gb-unborn"; git_ -C "$tmp/gb-unborn" init -q -b main
gb gb-unborn;  check "guarded-branch: an unborn main counts (first commit in a new repo)" 'rc 0 && has main'
gb gb-head/docs; check "guarded-branch: a subfolder of the repo is accepted" 'rc 0 && has trunk'
git_ clone -q "$tmp/gh.git" "$tmp/gb-amb" 2> /dev/null
git_ -C "$tmp/gb-amb" checkout -q trunk; git_ -C "$tmp/gb-amb" remote set-head origin trunk; git_ -C "$tmp/gb-amb" branch -q origin/trunk
gb gb-amb; check "guarded-branch: a local branch named origin/trunk does not break origin/HEAD" 'rc 0 && has trunk'
prun "$tmp/nope" guarded-branch; check "guarded-branch: not a folder is exit 1" 'rc 1'
prun "$tmp/norepo" guarded-branch; check "guarded-branch: not a git repo is exit 1" 'rc 1'
cat > "$tmp/wrap2.sh" <<'W'
POLICY_DIR=$1
. "$1/policy.sh"
policy_guarded_branch "$2" || echo "refused:$?"
W
capture sh "$tmp/wrap2.sh" "$sdir" "$tmp/gb-setting"
check "guarded-branch sourced: policy_guarded_branch answers" '[ "$(cat "$tmp/out")" = develop ]'
capture sh "$tmp/wrap2.sh" "$sdir" "$tmp/gb-none"
check "guarded-branch sourced: nothing found returns 1" '[ "$(cat "$tmp/out")" = "refused:1" ]'
cp "$sdir/policy.sh" "$sdir/parse.awk" "$tmp/inst/"
capture sh "$tmp/inst/policy.sh" "$tmp/gb-head" guarded-branch
check "guarded-branch: the installed copy answers the same" 'rc 0 && has trunk'

# --- check: a git failure refuses the commit instead of reading as an empty (allowed) list
capture sh "$sdir/policy.sh" "$tmp/gb-main" check HEAD 1111111111111111111111111111111111111111
check "check: a bad new sha refuses (non-zero, git's error on stderr)" '! rc 0 && grep -q "fatal" "$tmp/err"'
capture sh "$sdir/policy.sh" "$tmp/gb-main" check HEAD HEAD
check "check: a valid empty change still passes" 'rc 0 && [ ! -s "$tmp/out" ]'

# --- check: the allow-list (folder, exact file, append-only entry) and merges read with --cc
mkdir -p "$tmp/ck/docs/agents" "$tmp/ck/inbox" "$tmp/ck/other" "$tmp/ck/notes"
git_ -C "$tmp/ck" init -q -b main
printf '%s\n' '- main_paths_file: paths.txt' > "$tmp/ck/docs/agents/workflow-settings.md"
printf '# allowed\r\ninbox/\nnotes  # no slash: a folder\nexact.txt\ndocs/LOG.md append\r\n' > "$tmp/ck/paths.txt"
printf 'one\ntwo\n' > "$tmp/ck/docs/LOG.md"; echo a > "$tmp/ck/exact.txt"; echo a > "$tmp/ck/other/x"
git_ -C "$tmp/ck" add -A; git_ -C "$tmp/ck" commit -qm base
ck() { capture sh "$sdir/policy.sh" "$tmp/ck" check "$@"; }
echo n > "$tmp/ck/inbox/a"; echo n > "$tmp/ck/notes/b"; echo b >> "$tmp/ck/exact.txt"; printf 'one\ntwo\nthree\n' > "$tmp/ck/docs/LOG.md"
git_ -C "$tmp/ck" add -A
ck --staged; check "check --staged: folder, folder without slash, exact file and appended line all pass" 'rc 0 && [ ! -s "$tmp/out" ]'
echo n > "$tmp/ck/other/y"; echo n > "$tmp/ck/exact.txt.bak"; git_ -C "$tmp/ck" add -A
ck --staged; check "check --staged: one line per refused path (a sibling of an exact entry is not allowed)" 'rc 1 && [ "$(cat "$tmp/out")" = "exact.txt.bak
other/y" ]'
git_ -C "$tmp/ck" reset -q; rm "$tmp/ck/other/y" "$tmp/ck/exact.txt.bak"
printf 'one\nTWO\nthree\n' > "$tmp/ck/docs/LOG.md"; git_ -C "$tmp/ck" add -A
ck --staged; check "check --staged: a changed line in an append-only file is refused" 'rc 1 && has "docs/LOG.md (append only: a line was changed or removed)"'
printf 'one\nthree\n' > "$tmp/ck/docs/LOG.md"; git_ -C "$tmp/ck" add -A
ck --staged; check "check --staged: a removed line in an append-only file is refused" 'rc 1 && grep -q "^docs/LOG.md" "$tmp/out"'
git_ -C "$tmp/ck" commit -qm "range"
ck HEAD~1 HEAD; check "check <old> <new>: reads the commit pair" 'rc 1 && grep -q "^docs/LOG.md" "$tmp/out" && ! grep -q "inbox" "$tmp/out"'
ck 0000000000000000000000000000000000000000 HEAD; check "check <old> <new>: an old that is no commit means the empty tree (a new append-only file is all added lines)" 'rc 1 && has other/x && ! grep -q "^docs/LOG.md" "$tmp/out"'
ck HEAD HEAD; check "check <old> <new>: no change is allowed" 'rc 0 && [ ! -s "$tmp/out" ]'
capture sh "$sdir/policy.sh" "$tmp/ck" check; check "check: no arguments is exit 2" 'rc 2'
# append-only wins over a plain folder entry that also matches the path
mkdir -p "$tmp/ck2/docs/agents"; git_ -C "$tmp/ck2" init -q -b main
printf '%s\n' '- main_paths_file: paths.txt' > "$tmp/ck2/docs/agents/workflow-settings.md"
printf 'docs/\ndocs/LOG.md append\n' > "$tmp/ck2/paths.txt"
printf 'one\ntwo\n' > "$tmp/ck2/docs/LOG.md"; echo a > "$tmp/ck2/docs/other.md"
git_ -C "$tmp/ck2" add -A; git_ -C "$tmp/ck2" commit -qm base
ck2() { capture sh "$sdir/policy.sh" "$tmp/ck2" check "$@"; }
printf 'one\ntwo\nthree\n' > "$tmp/ck2/docs/LOG.md"; echo b >> "$tmp/ck2/docs/other.md"; git_ -C "$tmp/ck2" add -A
ck2 --staged; check "check: folder plus append-only entry: an appended line and a free edit in the folder pass" 'rc 0 && [ ! -s "$tmp/out" ]'
printf 'ONE\ntwo\nthree\n' > "$tmp/ck2/docs/LOG.md"; git_ -C "$tmp/ck2" add -A
ck2 --staged; check "check: folder plus append-only entry: a rewrite of the append-only file is refused (the append-only entry wins)" 'rc 1 && has "docs/LOG.md (append only: a line was changed or removed)" && ! has docs/other.md'
# merges: --cc shows only what differs from every parent
git_ -C "$tmp/ck" checkout -q -b mside HEAD~1
mkdir -p "$tmp/ck/inbox"; echo s > "$tmp/ck/inbox/s"; echo s > "$tmp/ck/conflict"; git_ -C "$tmp/ck" add -A; git_ -C "$tmp/ck" commit -qm side
git_ -C "$tmp/ck" checkout -q main
echo m > "$tmp/ck/conflict"; git_ -C "$tmp/ck" add -A; git_ -C "$tmp/ck" commit -qm mainside
git_ -C "$tmp/ck" merge -q mside > /dev/null 2>&1
echo both > "$tmp/ck/conflict"; git_ -C "$tmp/ck" add -A; git_ -C "$tmp/ck" commit -qm merged
ck HEAD^ HEAD; check "check: a merge is read with --cc (the resolved path is refused, the merged-in inbox/s is not shown)" 'rc 1 && [ "$(cat "$tmp/out")" = conflict ]'
git_ -C "$tmp/ck" checkout -q -b mside2
echo t > "$tmp/ck/inbox/t"; git_ -C "$tmp/ck" add -A; git_ -C "$tmp/ck" commit -qm side2
git_ -C "$tmp/ck" checkout -q main
echo u > "$tmp/ck/inbox/u"; git_ -C "$tmp/ck" add -A; git_ -C "$tmp/ck" commit -qm mainside2
git_ -C "$tmp/ck" merge -q --no-ff -m clean mside2 > /dev/null 2>&1
ck HEAD^ HEAD; check "check: a merge with no conflict resolution prints nothing" 'rc 0 && [ ! -s "$tmp/out" ]'
# no allow-list: everything refused; the installed copy answers the same
mkdir -p "$tmp/ck2"; git_ -C "$tmp/ck2" init -q -b main; echo x > "$tmp/ck2/f"; git_ -C "$tmp/ck2" add -A
capture sh "$tmp/inst/policy.sh" "$tmp/ck2" check --staged
check "check: no main_paths_file means no exceptions (installed copy)" 'rc 1 && has f'
cat > "$tmp/wrap3.sh" <<'W'
POLICY_DIR=$1
. "$1/policy.sh"
git -C "$2" diff --cached --quiet
policy_check "$2" --staged; echo "rc:$?"
policy_allowed_list "$2"
W
capture sh "$tmp/wrap3.sh" "$sdir" "$tmp/ck"
check "check sourced: policy_check and policy_allowed_list answer" 'has "rc:0" && has "inbox/, notes, exact.txt, docs/LOG.md (append only)"'

# --- Typed settings: the kind in defaults.md is checked on read
newrepo t
tset() { printf '# Workflow settings\n\n' > "$tmp/t/docs/agents/workflow-settings.md"; for l in "$@"; do printf -- '- %s\n' "$l" >> "$tmp/t/docs/agents/workflow-settings.md"; done; }
tbad() { # tbad <name> <key> <what the message says> <value>   (the setting line is already written)
  tk=$2 tw=$3 tv=$4
  run "$tmp/t" get "$tk"
  twant="bad setting: $tk must be $tw, got '$tv' (from settings)"
  check "typed: $1" 'rc 2 && grep -qxF "$twant" "$tmp/err" && [ ! -s "$tmp/out" ]'
}
tset "ship.ci_watch: sometimes"; tbad "list kind rejects a word outside the list" ship.ci_watch "auto, on or off" sometimes
tset "ship.ci_grace: soon";      tbad "number kind rejects a word" ship.ci_grace "a whole number" soon
tset "ship.ci_tries: lots";      tbad "bounded number kind rejects a word" ship.ci_tries "a whole number from 1 to 10" lots
tset "ship.ci_tries: 0";         tbad "bounded number kind rejects a value under the bound" ship.ci_tries "a whole number from 1 to 10" 0
tset "ship.ci_tries: 11";        tbad "bounded number kind rejects a value over the bound" ship.ci_tries "a whole number from 1 to 10" 11
tset "pr.track.notes_paths: docs/ /etc"; tbad "paths kind rejects an absolute path" pr.track.notes_paths "space-separated relative paths" "docs/ /etc"
tset "pr.track.notes_paths: ../up";      tbad "paths kind rejects a path that climbs out" pr.track.notes_paths "space-separated relative paths" "../up"
tset "pr.track: bogus"; tbad "pr.track must be one of the four tracks" pr.track "fast, notes, code-fast or detail" bogus
tset "ship.ci_tries: 7" "log_file: any thing at all"
expect "typed: a good value of a bounded number kind passes" "7" "$tmp/t" get ship.ci_tries
expect "typed: a text kind accepts anything" "any thing at all" "$tmp/t" get log_file
printf '# a\n## Checks\n- ship.ci_watch: never\n' > "$tmp/t/AGENTS.md"; tset
run "$tmp/t" get ship.ci_watch
check "typed: the source named is the one that won (checks)" 'rc 2 && grep -qF "got '"'never'"' (from checks)" "$tmp/err"'
rm "$tmp/t/AGENTS.md"
tset
expect "typed: unset (empty) passes" "" "$tmp/t" get pr.track
tset "pr.track: <fill in>"
expect "typed: a placeholder passes as unset" "" "$tmp/t" get pr.track
tset "platform: github"
expect "typed: a key defaults.md does not declare has no check" "github" "$tmp/t" get platform
expect "typed: an undeclared key that is unset prints nothing" "" "$tmp/t" get main_branch

# no value anywhere: a copy of the module without defaults.md
mkdir -p "$tmp/nodef"; cp "$sdir/settings.sh" "$sdir/policy.sh" "$sdir/parse.awk" "$tmp/nodef/"
capture sh "$tmp/nodef/settings.sh" "$tmp/t" get ship.ci_watch
check "typed: no value anywhere is exit 2 naming the key and defaults.md" 'rc 2 && grep -qxF "no value for ship.ci_watch; is skills/settings/defaults.md installed?" "$tmp/err"'

# a declared key that resolves empty everywhere (an older defaults.md): a copy with ship.ci_grace's default blanked
mkdir -p "$tmp/olddef"; cp "$sdir/settings.sh" "$sdir/policy.sh" "$sdir/parse.awk" "$tmp/olddef/"
sed 's/^- ship\.ci_grace: 90 /- ship.ci_grace:  /' "$sdir/defaults.md" > "$tmp/olddef/defaults.md"
tset "platform: github"
capture sh "$tmp/olddef/settings.sh" "$tmp/t" get ship.ci_grace
check "typed: a declared key with no value anywhere is exit 2 naming the key" 'rc 2 && grep -qxF "no value for ship.ci_grace; is skills/settings/defaults.md installed?" "$tmp/err" && [ ! -s "$tmp/out" ]'
capture sh "$tmp/olddef/settings.sh" "$tmp/t" get platform main_branch ci.skip_docs
check "typed: keys without a kind still print empty (unset)" 'rc 0 && grep -qxF "main_branch:" "$tmp/out"'
tset "ship.ci_tries: 99999999999999999999"; tbad "bounded number kind rejects more than 9 digits" ship.ci_tries "a whole number from 1 to 10" 99999999999999999999
tset "ship.ci_grace: 99999999999999999999"; tbad "number kind rejects more than 9 digits" ship.ci_grace "a whole number" 99999999999999999999

# multi-key get
tset "ship.ci_watch: on" "platform: github"
expect "multi: several keys print key: value lines in the order asked" "ship.ci_grace: 90
ship.ci_watch: on
platform: github" "$tmp/t" get ship.ci_grace ship.ci_watch platform
expect "multi: an unset key still prints its line" "pr.track:
ship.ci_grace: 90" "$tmp/t" get pr.track ship.ci_grace
expect "multi: --source follows each line" "ship.ci_watch: on  (settings)
ship.ci_grace: 90  (defaults)" "$tmp/t" get ship.ci_watch ship.ci_grace --source
tset "ship.ci_timeout: soon" "ship.ci_grace: later"
run "$tmp/t" get ship.ci_watch ship.ci_grace ship.ci_timeout
check "multi: a bad key fails the whole call, naming the first bad key asked" 'rc 2 && [ ! -s "$tmp/out" ] && grep -q "bad setting: ship.ci_grace " "$tmp/err" && ! grep -q "ship.ci_timeout" "$tmp/err"'
capture sh "$tmp/nodef/settings.sh" "$tmp/t" get platform ship.ci_watch
check "multi: a missing value fails the whole call" 'rc 2 && [ ! -s "$tmp/out" ] && grep -q "no value for platform;" "$tmp/err"'

# --- Retired settings and the layout key
tset "platform: github" "workflow_track: beta"
expect "retired: a project with workflow_track gets one line naming key and reason" "workflow_track: gone: template trials no longer use a track" "$tmp/t" retired
tset "platform: github"
expect "retired: empty output once the key is removed" "" "$tmp/t" retired
printf '# a\n## Checks\n- workflow_track: <unset>\n' > "$tmp/t/AGENTS.md"
expect "retired: a key in Checks counts, whatever its value" "workflow_track: gone: template trials no longer use a track" "$tmp/t" retired
printf '# a\n## Checks\n- workflow_track: beta\n' > "$tmp/t/AGENTS.md"
run "$tmp/t" in-force
check "in-force: a retired key a project still sets is not listed" 'rc 0 && ! grep -q "workflow_track" "$tmp/out"'
rm "$tmp/t/AGENTS.md"
tset "platform: github" "preset: lite"
expect "retired: a project with a preset line gets one line naming key and reason" "preset: replaced by ## Seeded from (migration 0010 moves it)" "$tmp/t" retired
run "$tmp/t" get preset
check "retired: get preset refuses with the reason" 'rc 2 && [ ! -s "$tmp/out" ] && grep -qF "replaced by ## Seeded from" "$tmp/err"'
tset "platform: github"
expect_rc "retired: exit 0 when none are present" 0 "$tmp/t" retired
expect_rc "retired: an extra word is a usage error" 2 "$tmp/t" retired workflow_track
run "$tmp/t" get workflow_track
check "retired: get refuses with the reason" 'rc 2 && [ ! -s "$tmp/out" ] && grep -qxF "retired setting: workflow_track no longer exists (gone: template trials no longer use a track)" "$tmp/err"'
tset "workflow_track: beta"
run "$tmp/t" get workflow_track
check "retired: get refuses even when the project sets it" 'rc 2 && grep -qF "gone: template trials no longer use a track" "$tmp/err"'
run "$tmp/t" get platform workflow_track
check "retired: a multi-key get fails as a whole" 'rc 2 && [ ! -s "$tmp/out" ]'
tset "platform: github"
expect "layout: defaults to phases" "phases" "$tmp/t" get layout
tset "layout: own"
expect "layout: accepts own" "own" "$tmp/t" get layout
tset "layout: phases"
expect "layout: accepts phases" "phases" "$tmp/t" get layout
tset "platform: github"
expect "align.keep: defaults to empty" "" "$tmp/t" get align.keep
tset "align.keep: agents-md:AGENTS.md, layout:workspace/PLAN.md"
expect "align.keep: reads a list of area:path entries" "agents-md:AGENTS.md, layout:workspace/PLAN.md" "$tmp/t" get align.keep
tset "layout: flat"; tbad "layout: refuses anything else" layout "phases or own" flat
# an older defaults.md without the retired section lists nothing
mkdir -p "$tmp/noret"; cp "$sdir/settings.sh" "$sdir/policy.sh" "$sdir/parse.awk" "$tmp/noret/"
grep -v '^- workflow_track:' "$sdir/defaults.md" > "$tmp/noret/defaults.md"
tset "workflow_track: beta"
capture sh "$tmp/noret/settings.sh" "$tmp/t" retired
check "retired: a defaults.md without the key lists nothing" 'rc 0 && [ ! -s "$tmp/out" ]'

# every key in defaults.md declares a kind in the first bracket of its comment
nokind=$(grep '^- [^: ]*:' "$sdir/defaults.md" | grep -v '# \[[^]]*\]' | sed 's/^- \([^:]*\):.*/\1/' | tr '\n' ' ')
check "kinds: every key in defaults.md starts its comment with a kind" '[ -z "$nokind" ]' || echo "     no kind: $nokind"

# --- Drift: every key in defaults.md is a row in CUSTOMISING.md (the settings list the owner reads)
root="$(cd "$(dirname "$script")/../.." && pwd)"
defaults="$root/skills/settings/defaults.md"
page="$root/CUSTOMISING.md"
n=0 missing=""
for k in $(sed -n 's/^- \([^: ]*\):.*/\1/p' "$defaults"); do
  n=$((n + 1))
  grep -qF "| \`$k\` |" "$page" || missing="$missing $k"
done
if [ "$n" -gt 0 ] && [ -z "$missing" ]; then ok "drift: all $n keys in defaults.md are rows in CUSTOMISING.md"
else bad "drift: keys in defaults.md missing from CUSTOMISING.md:${missing:- (none read from defaults.md)}"; fi

finish
