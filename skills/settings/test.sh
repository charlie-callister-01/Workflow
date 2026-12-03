#!/bin/sh
# Fixture test for settings.sh: builds throwaway repos in a temp folder and checks what the
# script prints and its exit codes.
# Usage: sh skills/settings/test.sh    (prints one line per check, exit 1 if any fail)

set -u
script="$(cd "$(dirname "$0")" && pwd)/settings.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT INT TERM
fails=0
cr=$(printf '\015')

ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails + 1)); }
# run <args...>: output in $out, exit code in $rc.
run() { sh "$script" "$@" >"$tmp/raw" 2>"$tmp/err"; rc=$?; out=$(cat "$tmp/raw"); }
# expect <name> <expected-output> <args...>: exit 0 and exactly that output.
expect() {
  name=$1 want=$2; shift 2
  run "$@"
  if [ "$rc" -eq 0 ] && [ "$out" = "$want" ]; then ok "$name"
  else bad "$name"; echo "     want: [$want]"; echo "     got:  [$out] rc=$rc"; sed 's/^/     err: /' "$tmp/err"; fi
}
expect_rc() {
  name=$1 want=$2; shift 2
  run "$@"
  if [ "$rc" -eq "$want" ]; then ok "$name"; else bad "$name (rc=$rc, want $want)"; fi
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
expect "get: flow line beats plain line" "self" "$tmp/a" get review small-change
expect "get: flow with no flow line falls back to plain" "code-review" "$tmp/a" get review big-change
expect "get: flow given but key has only plain line" "required" "$tmp/a" get verify.evidence small-change
expect "get: plain lines (no bullet) are read" "required" "$tmp/a" get verify.evidence
expect "get: backticks taken between first and last backtick" "low  # kept" "$tmp/a" get autonomy
expect "get: trailing comment dropped" "value" "$tmp/a" get note
expect "get: template value counts as unset" "" "$tmp/a" get tpl
expect "get: lines outside ## Checks are ignored" "" "$tmp/a" get nothing
expect "get: --source names checks" "self  (checks)" "$tmp/a" get review small-change --source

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
- pr.track: from-settings
- pr.fast_code_max_lines: <see somewhere>
X
expect "source: Checks beats settings" "from-checks" "$tmp/b" get review
expect "source: settings beats defaults" "from-settings" "$tmp/b" get autonomy
expect "source: defaults used when others lack the key" "required" "$tmp/b" get verify.evidence
expect "source: --source names settings" "from-settings  (settings)" "$tmp/b" get autonomy --source
expect "source: --source names defaults" "required  (defaults)" "$tmp/b" get verify.evidence --source
expect "source: settings value beats an unset defaults value" "from-settings" "$tmp/b" get pr.track
expect "source: template value in settings falls through to defaults" "100" "$tmp/b" get pr.fast_code_max_lines
# Each source is tried with key.flow then key, so a higher source's plain line beats a
# lower source's flow line.
expect "flow: higher source's plain key beats lower source's flow key" "from-checks" "$tmp/b" get review small-change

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
expect "pointer: flow line from the file" "file-self" "$tmp/c" get review small-change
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
if ! grep -q "$cr" "$tmp/raw"; then ok "crlf: no carriage return in the raw output"; else bad "crlf: no carriage return in the raw output"; fi

# --- in-force
expect "in-force: defaults only, defaults order, no source" "verify.check_line: required
verify.evidence: required
review: code-review
review.small-change: self
autonomy: normal
pr.track.notes_paths: docs/adr/ workspace/specs/ workspace/research/
pr.fast_code_max_lines: 100
log_file: docs/LOG.md" "$tmp/c3" in-force
run "$tmp/b" in-force --source
want="verify.check_line: required  (defaults)
verify.evidence: required  (defaults)
review: from-checks  (checks)
review.small-change: self  (defaults)
autonomy: from-settings  (settings)
pr.track: from-settings  (settings)
pr.track.notes_paths: docs/adr/ workspace/specs/ workspace/research/  (defaults)
pr.fast_code_max_lines: 100  (defaults)
log_file: docs/LOG.md  (defaults)"
if [ "$rc" -eq 0 ] && [ "$out" = "$want" ]; then ok "in-force --source: each line names its source"; else bad "in-force --source: each line names its source"; echo "$out"; fi
run "$tmp/c" in-force --source
if printf '%s\n' "$out" | grep -qx 'extra.knob: 1  (checks)'; then ok "in-force: extra Checks keys are listed"; else bad "in-force: extra Checks keys are listed"; echo "$out"; fi
if [ "$(printf '%s\n' "$out" | tail -1)" = "extra.knob: 1  (checks)" ]; then ok "in-force: extra Checks keys come after the defaults keys"; else bad "in-force: extra Checks keys come after defaults"; fi
if [ "$(printf '%s\n' "$out" | grep -c '^review:')" -eq 1 ]; then ok "in-force: a key is listed once"; else bad "in-force: a key is listed once"; fi
newrepo e
printf -- '- pr.custom: 5\n- unrelated: x\n' > "$tmp/e/docs/agents/workflow-settings.md"
run "$tmp/e" in-force
if printf '%s\n' "$out" | grep -qx 'pr.custom: 5' && ! printf '%s\n' "$out" | grep -q unrelated; then ok "in-force: lists pr.* from settings, not other settings keys"; else bad "in-force: pr.* from settings"; echo "$out"; fi

run "$tmp/c3" in-force
if ! printf '%s\n' "$out" | grep -q '^pr.track:'; then ok "in-force: an unset pr.track is not listed"; else bad "in-force: an unset pr.track is not listed"; fi
run "$tmp/c3" in-force --source
if ! printf '%s\n' "$out" | grep -q '^pr.track:'; then ok "in-force --source: an unset pr.track is not listed"; else bad "in-force --source: an unset pr.track is not listed"; fi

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
if [ "$rc" -eq 1 ] && grep -q "not a git repo" "$tmp/err"; then ok "exit 1: not a git repo, stderr says why"; else bad "exit 1: not a git repo"; fi
expect_rc "exit 1: not a folder" 1 "$tmp/nope" get review
expect_rc "exit 2: no command" 2 "$tmp/a"
expect_rc "exit 2: unknown command" 2 "$tmp/a" frobnicate
expect_rc "exit 2: get without a key" 2 "$tmp/a" get
expect_rc "exit 2: get with too many arguments" 2 "$tmp/a" get review small-change extra
expect_rc "exit 2: in-force with a key" 2 "$tmp/a" in-force review
expect_rc "exit 2: unknown option" 2 "$tmp/a" get review --bogus
expect_rc "exit 2: no arguments" 2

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

echo
if [ "$fails" -eq 0 ]; then echo "all checks passed"; else echo "$fails check(s) failed"; exit 1; fi
