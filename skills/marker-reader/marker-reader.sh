#!/bin/sh
# marker-reader: turn one Claude Code session transcript into one row of markers.
#
# Usage: sh marker-reader.sh [--header] <session>.jsonl [<session>.jsonl ...]
#   --header   print the column names first
# Output: one tab-separated row per transcript (columns: see README.md).
# A transcript with no API calls in it (empty, or not Claude Code's format)
# gives n/a in every marker column rather than zeros.
# Needs only POSIX sh and awk (Git for Windows ships both). Reads; never writes.

set -eu

if [ "${1:-}" = "--header" ]; then
  printf 'session\tdate\tcli\tmodel\tturns\tcalls\tinput\tcache_write\tcache_read\toutput\ttokens\tpeak_context\tstart_calls\tstart_tokens\tstart_context\tsubagents\tsub_tokens\twall_min\tactive_min\n'
  shift
fi

if [ "$#" -eq 0 ]; then
  echo "usage: sh marker-reader.sh [--header] <session>.jsonl ..." >&2
  exit 2
fi

# Sums the usage of one transcript, counting each API call once (a call's
# content blocks are written as separate lines that repeat the same usage).
# mode=main prints the main-thread columns; mode=sub prints only total tokens.
read_usage() {
  awk -v mode="$1" '
    function num(line, key,   s) {
      if (!match(line, "\"" key "\":[0-9]+")) return 0
      s = substr(line, RSTART, RLENGTH); sub(/.*:/, "", s); return s + 0
    }
    function str(line, key,   s) {
      if (!match(line, "\"" key "\":\"[^\"]*\"")) return ""
      s = substr(line, RSTART, RLENGTH); sub(/^"[^"]*":"/, "", s); sub(/"$/, "", s); return s
    }
    date == "" && /"timestamp":"/ { date = substr(str($0, "timestamp"), 1, 10) }
    cli == "" && /"version":"/ { cli = str($0, "version") }

    # A turn starts when the owner types a prompt or runs a slash command.
    # /clear carries no promptId, so it is not counted.
    /"type":"user"/ && /"origin":\{"kind":"human"\}/ && !/"isMeta":true/ {
      prompt = str($0, "promptId")
      if (prompt != last_prompt) { turns++; last_prompt = prompt; in_start = 0 }
      # The /start-session window: only when it is the first prompt of the session.
      if (turns == 1 && index($0, "<command-name>/start-session</command-name>")) { in_start = 1; has_start = 1 }
      next
    }

    /"type":"assistant"/ && /"usage":\{/ {
      if (!match($0, /"id":"msg_[^"]*"/)) next
      call_id = substr($0, RSTART, RLENGTH)
      if (call_id in counted) next
      counted[call_id] = 1
      call_model = str($0, "model")
      if (model == "" && call_model != "" && call_model != "<synthetic>") model = call_model
      input = num($0, "input_tokens"); cache_write = num($0, "cache_creation_input_tokens")
      cache_read = num($0, "cache_read_input_tokens"); output = num($0, "output_tokens")
      calls++
      sum_input += input; sum_cache_write += cache_write
      sum_cache_read += cache_read; sum_output += output
      if (input + cache_write + cache_read > peak) peak = input + cache_write + cache_read
      if (in_start) {
        start_calls++; start_tokens += input + cache_write + cache_read + output
        start_context = input + cache_write + cache_read
      }
    }

    END {
      total = sum_input + sum_cache_write + sum_cache_read + sum_output
      if (mode == "sub") { printf "%.0f\n", total; exit }
      if (calls == 0) {
        printf "%s\t%s\tn/a\tn/a\tn/a\tn/a\tn/a\tn/a\tn/a\tn/a\tn/a\tn/a\tn/a\tn/a", date, cli
        exit
      }
      if (has_start) {
        start_calls = sprintf("%.0f", start_calls); start_tokens = sprintf("%.0f", start_tokens)
        start_context = sprintf("%.0f", start_context)
      }
      else { start_calls = "-"; start_tokens = "-"; start_context = "-" }
      printf "%s\t%s\t%s\t%.0f\t%.0f\t%.0f\t%.0f\t%.0f\t%.0f\t%.0f\t%.0f\t%s\t%s\t%s", \
        date, cli, model, turns, calls, sum_input, sum_cache_write, sum_cache_read, sum_output, \
        total, peak, start_calls, start_tokens, start_context
    }
  ' "$2"
}

# Minutes between the first and last message timestamp (wall) and the sum of
# the gaps between consecutive messages shorter than 5 minutes (active: idle
# waits left out). Prints "wall<TAB>active", whole minutes, or n/a<TAB>n/a.
read_time() {
  awk '
    function epoch(ts,   y, m, d, h, mi, s, days) {
      if (!match(ts, /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]/)) return -1
      y = substr(ts, 1, 4) + 0; m = substr(ts, 6, 2) + 0; d = substr(ts, 9, 2) + 0
      h = substr(ts, 12, 2) + 0; mi = substr(ts, 15, 2) + 0; s = substr(ts, 18, 2) + 0
      if (m <= 2) { y--; m += 12 }
      days = 365 * y + int(y / 4) - int(y / 100) + int(y / 400) + int((153 * (m - 3) + 2) / 5) + d
      return days * 86400 + h * 3600 + mi * 60 + s
    }
    /"timestamp":"/ {
      if (!match($0, /"timestamp":"[^"]*"/)) next
      t = substr($0, RSTART + 13, RLENGTH - 14)
      t = epoch(t)
      if (t < 0) next
      n++
      if (n == 1) first = t
      else if (t - prev > 0 && t - prev < 300) active += t - prev
      if (t > last || n == 1) last = t
      prev = t
    }
    END {
      if (n < 2) { if (n == 0) printf "n/a\tn/a"; else printf "0\t0"; exit }
      printf "%.0f\t%.0f", (last - first) / 60, active / 60
    }
  ' "$1"
}

for f in "$@"; do
  if [ ! -f "$f" ]; then
    echo "marker-reader: no such file: $f" >&2
    exit 1
  fi
  session=$(basename "$f" .jsonl)
  main=$(read_usage main "$f")

  subdir="$(dirname "$f")/$session/subagents"
  subagents=0
  sub_tokens=0
  if [ -d "$subdir" ]; then
    for s in "$subdir"/agent-*.jsonl; do
      [ -f "$s" ] || continue
      subagents=$((subagents + 1))
      sub_tokens=$((sub_tokens + $(read_usage sub "$s")))
    done
  fi

  printf '%s\t%s\t%s\t%s\t%s\n' "$session" "$main" "$subagents" "$sub_tokens" "$(read_time "$f")"
done
