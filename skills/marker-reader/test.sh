#!/bin/sh
# Fixture test for marker-reader.sh: builds tiny transcripts in a temp folder and checks the
# time columns (wall_min, active_min), the header and the n/a cases.
# Usage: sh skills/marker-reader/test.sh    (prints one line per check, exit 1 if any fail)

set -u
script="$(cd "$(dirname "$0")" && pwd)/marker-reader.sh"
. "$(cd "$(dirname "$0")/../../tools" && pwd)/test-lib.sh"

# line <iso time>: one transcript line carrying a timestamp
line() { printf '{"type":"user","timestamp":"%s","version":"2.1.0"}\n' "$1"; }
# field <n> <transcript>: the nth column of the reader's row
field() { sh "$script" "$2" | awk -F'\t' -v n="$1" '{ print $n }'; }

# 10:00, 10:02 (gap 2), 10:04 (gap 2), 10:34 (idle 30), 10:36 (gap 2): wall 36, active 6
{ line 2026-12-03T10:00:00.000Z; line 2026-12-03T10:02:00.500Z; line 2026-12-03T10:04:00.000Z
  line 2026-12-03T10:34:00.000Z; line 2026-12-03T10:36:00.000Z; } > "$tmp/idle.jsonl"
# crosses midnight and a month end: 23:58 on 12-31 to 00:03 on 01-01, gaps 2 and 3: wall 5, active 5
{ line 2026-12-31T23:58:00.000Z; line 2026-12-31T23:59:59.000Z; line 2027-01-01T00:03:00.000Z; } > "$tmp/midnight.jsonl"
# a gap of exactly 5 minutes is idle
{ line 2026-12-03T10:00:00.000Z; line 2026-12-03T10:05:00.000Z; } > "$tmp/five.jsonl"
# no timestamps at all, and a single one
printf '{"type":"user"}\n{"type":"assistant"}\n' > "$tmp/none.jsonl"
line 2026-12-03T10:00:00.000Z > "$tmp/one.jsonl"
: > "$tmp/empty.jsonl"

check "header ends with wall_min, active_min" \
  "sh '$script' --header '$tmp/idle.jsonl' | sed -n 1p | awk -F'\t' '{ exit !(NF == 19 && \$18 == \"wall_min\" && \$19 == \"active_min\") }'"
check "row has the same 19 columns" "[ \"\$(sh '$script' '$tmp/idle.jsonl' | awk -F'\t' '{ print NF }')\" = 19 ]"
check "wall_min counts the idle gap" "[ \"\$(field 18 '$tmp/idle.jsonl')\" = 36 ]"
check "active_min skips the idle gap" "[ \"\$(field 19 '$tmp/idle.jsonl')\" = 6 ]"
check "wall_min across midnight and year end" "[ \"\$(field 18 '$tmp/midnight.jsonl')\" = 5 ]"
check "active_min across midnight and year end" "[ \"\$(field 19 '$tmp/midnight.jsonl')\" = 5 ]"
check "a 5-minute gap is idle" "[ \"\$(field 18 '$tmp/five.jsonl')\" = 5 ] && [ \"\$(field 19 '$tmp/five.jsonl')\" = 0 ]"
check "no timestamps: n/a, n/a" "[ \"\$(field 18 '$tmp/none.jsonl')\" = n/a ] && [ \"\$(field 19 '$tmp/none.jsonl')\" = n/a ]"
check "one timestamp: 0, 0" "[ \"\$(field 18 '$tmp/one.jsonl')\" = 0 ] && [ \"\$(field 19 '$tmp/one.jsonl')\" = 0 ]"
check "empty transcript: n/a, n/a and 19 columns" \
  "[ \"\$(field 18 '$tmp/empty.jsonl')\" = n/a ] && [ \"\$(sh '$script' '$tmp/empty.jsonl' | awk -F'\t' '{ print NF }')\" = 19 ]"
check "earlier columns unchanged (subagents, sub_tokens)" \
  "[ \"\$(field 16 '$tmp/idle.jsonl')\" = 0 ] && [ \"\$(field 17 '$tmp/idle.jsonl')\" = 0 ]"

finish
