#!/bin/sh
# marker-reader: turn one Claude Code session transcript into one row of markers.
#
# Usage: sh marker-reader.sh [--header] <session>.jsonl [<session>.jsonl ...]
#   --header   print the column names first
# Output: one tab-separated row per transcript (columns: see README.md).
# Needs only POSIX sh and awk (Git for Windows ships both). Reads; never writes.

set -eu

if [ "${1:-}" = "--header" ]; then
  printf 'session\tdate\tcli\tmodel\tturns\tcalls\tinput\tcache_write\tcache_read\toutput\ttokens\tpeak_context\tstart_calls\tstart_tokens\tsubagents\tsub_tokens\n'
  shift
fi

if [ "$#" -eq 0 ]; then
  echo "usage: sh marker-reader.sh [--header] <session>.jsonl ..." >&2
  exit 2
fi

# Sums the usage of one transcript, counting each API call once (a call's
# content blocks are written as separate lines that repeat the same usage).
# mode=main prints the main-thread fields; mode=sub prints only total tokens.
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

    # A turn starts when the owner types a prompt (or runs a slash command).
    /"type":"user"/ && /"origin":\{"kind":"human"\}/ && !/"isMeta":true/ {
      p = str($0, "promptId")
      if (p != lastprompt) { turns++; lastprompt = p; in_start = 0 }
      if (index($0, "<command-name>/start-session</command-name>") && !seen_start) { in_start = 1; seen_start = 1 }
      next
    }

    /"type":"assistant"/ && /"usage":\{/ {
      if (!match($0, /"id":"msg_[^"]*"/)) next
      id = substr($0, RSTART, RLENGTH)
      if (id in seen) next
      seen[id] = 1
      m = str($0, "model")
      if (model == "" && m != "" && m != "<synthetic>") model = m
      i = num($0, "input_tokens"); cw = num($0, "cache_creation_input_tokens")
      cr = num($0, "cache_read_input_tokens"); o = num($0, "output_tokens")
      calls++; ti += i; tcw += cw; tcr += cr; to += o
      if (i + cw + cr > peak) peak = i + cw + cr
      if (in_start) { scalls++; stok += i + cw + cr + o }
    }

    END {
      tok = ti + tcw + tcr + to
      if (mode == "sub") { print tok + 0; exit }
      if (!seen_start) { scalls = "-"; stok = "-" }
      printf "%s\t%s\t%s\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%s\t%s", \
        date, cli, model, turns, calls, ti, tcw, tcr, to, tok, peak, scalls, stok
    }
  ' "$2"
}

for f in "$@"; do
  if [ ! -f "$f" ]; then
    echo "marker-reader: no such file: $f" >&2
    exit 1
  fi
  session=$(basename "$f" .jsonl)
  main=$(read_usage main "$f")

  subdir="$(dirname "$f")/$session/subagents"
  subs=0
  subtok=0
  if [ -d "$subdir" ]; then
    for s in "$subdir"/agent-*.jsonl; do
      [ -f "$s" ] || continue
      subs=$((subs + 1))
      subtok=$((subtok + $(read_usage sub "$s")))
    done
  fi

  printf '%s\t%s\t%d\t%d\n' "$session" "$main" "$subs" "$subtok"
done
