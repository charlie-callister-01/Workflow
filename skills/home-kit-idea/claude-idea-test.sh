#!/bin/sh
# Fixture test for claude-idea: feeds hook JSON on stdin with the idea script stubbed
# (IDEA_SCRIPT), and checks stdout and the exit code.
# Usage: sh skills/home-kit-idea/claude-idea-test.sh    (one line per check, exit 1 if any fail)
set -u
hook="$(cd "$(dirname "$0")" && pwd)/claude-idea.sh"
tmp=$(mktemp -d) && tmp=$(cd "$tmp" && pwd) || exit 2
trap 'rm -rf "$tmp"' EXIT INT TERM
fails=0

ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; sed 's/^/     out: /' "$tmp/out"; fi; }

# The stub prints each argument in brackets on one line; "--count" prints a fixed line;
# STUB_FAIL=1 prints an error and exits 2.
cat > "$tmp/stub" <<'STUB'
if [ "${STUB_FAIL:-}" = 1 ]; then echo "idea: git failed"; exit 2; fi
if [ "$1" = --count ]; then echo "inbox: stub 1"; exit 0; fi
for a in "$@"; do printf '[%s]' "$a"; done; echo
STUB
export IDEA_SCRIPT="$tmp/stub"

# run <json>: the hook on that stdin
run() { printf '%s' "$1" | sh "$hook" > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"; }
rc0() { [ "$(cat "$tmp/rc")" = 0 ]; }
silent() { [ ! -s "$tmp/out" ]; }
# blocked <reason>: the exact output line, reason already JSON-escaped
blocked() {
  [ "$(cat "$tmp/out")" = "{\"decision\":\"block\",\"reason\":\"$1\",\"hookSpecificOutput\":{\"hookEventName\":\"UserPromptSubmit\",\"suppressOriginalPrompt\":true}}" ]
}
TP='C:\\Users\\u\\t.jsonl'

run '{"session_id":"s","transcript_path":"'"$TP"'","cwd":"x","hook_event_name":"UserPromptSubmit","prompt":"/idea wf: plain text"}'
check "plain /idea: script gets transcript, -- and the text" "rc0 && blocked '[--transcript][C:\\\\Users\\\\u\\\\t.jsonl][--][wf: plain text]'"

run '{"transcript_path":"'"$TP"'","prompt":"/idea say \"hi\" there"}'
check "escaped quotes in the prompt" "rc0 && blocked '[--transcript][C:\\\\Users\\\\u\\\\t.jsonl][--][say \\\"hi\\\" there]'"

run '{"transcript_path":"'"$TP"'","prompt":"/idea line1\nline2\ttabbed \\ back"}'
check "embedded \\n, \\t and \\\\" "rc0 && blocked '[--transcript][C:\\\\Users\\\\u\\\\t.jsonl][--][line1\\nline2\\ttabbed \\\\ back]'"

run '{"prompt":"/idea caf\u00e9 stays","transcript_path":"'"$TP"'"}'
check "\\uXXXX left as written, key order free" "rc0 && blocked '[--transcript][C:\\\\Users\\\\u\\\\t.jsonl][--][caf\\\\u00e9 stays]'"

run '{"prompt":"/idea mentions \"transcript_path\":\"fake\" inside","transcript_path":"'"$TP"'"}'
check "a field name inside the prompt is not read as a field" "rc0 && blocked '[--transcript][C:\\\\Users\\\\u\\\\t.jsonl][--][mentions \\\"transcript_path\\\":\\\"fake\\\" inside]'"

run '{"prompt":"/idea no transcript"}'
check "no transcript_path: flag left out" "rc0 && blocked '[--][no transcript]'"

run '{"transcript_path":"x","prompt":"fix the bug please"}'
check "non-/idea prompt passes through silently" "rc0 && silent"

run '{"transcript_path":"x","prompt":"/ideas are nice"}'
check "/ideas (not /idea) passes through" "rc0 && silent"

run '{"transcript_path":"x","prompt":"please /idea this"}'
check "/idea not at the start passes through" "rc0 && silent"

run '{"transcript_path":"x","prompt":"/idea"}'
check "/idea alone passes through to the skill (batch)" "rc0 && silent"

run '{"transcript_path":"x","prompt":"/idea   "}'
check "/idea with only spaces counts as alone" "rc0 && silent"

STUB_FAIL=1 run '{"transcript_path":"x","prompt":"/idea oops"}'
check "script failure: still blocks, error as the reason, exit 0" "rc0 && blocked 'idea: git failed'"

run ''
check "empty stdin passes through" "rc0 && silent"

[ "$fails" -eq 0 ] && echo "all ok" || echo "$fails FAILED"
[ "$fails" -eq 0 ]
