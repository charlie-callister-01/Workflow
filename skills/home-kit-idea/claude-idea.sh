#!/bin/sh
# claude-idea: Claude Code UserPromptSubmit hook. Reads the hook JSON on stdin; a prompt that is
# not "/idea <text>" passes through (exit 0, no output); so does "/idea" alone, so the /idea skill runs
# the inbox batch. With text it runs the home's idea script and blocks the prompt with the script's output as
# the reason, so the model never sees it.
# A shared script folder body (home kit): a home keeps a thin caller. --home <home> must come first; the hook runs idea.sh
# beside this file with it. IDEA_SCRIPT overrides the idea body (tests; it then gets no --home).
export MSYS_NO_PATHCONV=1
here=$(cd "$(dirname "$0")" && pwd)
home=
[ "${1:-}" = "--home" ] && [ -n "${2:-}" ] && { home=$2; shift 2; }
if [ -n "${IDEA_SCRIPT:-}" ]; then idea=$IDEA_SCRIPT; set --; else idea=$here/idea.sh; [ -n "$home" ] || { echo "claude-idea: missing --home <home> as the first argument" >&2; exit 2; }; set -- --home "$home"; fi

# field <name>: the top-level string field of the JSON on stdin, unescaped (\" \\ \n \t; \uXXXX stays)
field() {
  printf '%s' "$input" | awk -v want="$1" '
    { s = s $0 "\n" }
    function str_end(p,   d) {
      for (p = p + 1; p <= n; p++) { d = substr(s, p, 1); if (d == "\\") p++; else if (d == "\"") return p }
      return n
    }
    function skip_ws(p) { while (substr(s, p, 1) ~ /[ \t\r\n]/) p++; return p }
    function unescape(r,   out, i, c, d) {
      out = ""
      for (i = 1; i <= length(r); i++) {
        c = substr(r, i, 1)
        if (c != "\\") { out = out c; continue }
        d = substr(r, ++i, 1)
        if (d == "n") out = out "\n"
        else if (d == "t") out = out "\t"
        else if (d == "\"" || d == "\\" || d == "/") out = out d
        else out = out "\\" d
      }
      return out
    }
    END {
      n = length(s); depth = 0; i = 1
      while (i <= n) {
        c = substr(s, i, 1)
        if (c == "{" || c == "[") { depth++; i++ }
        else if (c == "}" || c == "]") { depth--; i++ }
        else if (c == "\"") {
          e = str_end(i); key = substr(s, i + 1, e - i - 1); i = e + 1
          if (depth == 1) {
            k = skip_ws(i)
            if (substr(s, k, 1) == ":") {
              k = skip_ws(k + 1)
              if (key == want && substr(s, k, 1) == "\"") {
                e = str_end(k); printf "%s", unescape(substr(s, k + 1, e - k - 1)); exit
              }
              i = k
            }
          }
        } else i++
      }
    }'
}

# json_string: stdin as the inside of a JSON string
json_string() {
  awk '
    BEGIN { for (i = 1; i < 32; i++) ctl[sprintf("%c", i)] = sprintf("\\u%04x", i); ctl["\t"] = "\\t" }
    { o = ""
      for (i = 1; i <= length($0); i++) {
        c = substr($0, i, 1)
        if (c == "\\") o = o "\\\\"
        else if (c == "\"") o = o "\\\""
        else if (c in ctl) o = o ctl[c]
        else o = o c
      }
      printf "%s%s", (NR > 1 ? "\\n" : ""), o }'
}

input=$(cat)
case $input in */idea*) ;; *) exit 0 ;; esac
prompt=$(field prompt)
case $prompt in
  /idea | /idea[[:space:]]*) ;;
  *) exit 0 ;;
esac
tpath=$(field transcript_path)
text=$(printf '%s' "${prompt#/idea}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')

[ -n "$text" ] || exit 0   # /idea alone: the skill's batch

if [ -n "$tpath" ]; then
  out=$(sh "$idea" "$@" --transcript "$tpath" -- "$text" 2>&1)
else
  out=$(sh "$idea" "$@" -- "$text" 2>&1)
fi

reason=$(printf '%s' "$out" | json_string)
printf '{"decision":"block","reason":"%s","hookSpecificOutput":{"hookEventName":"UserPromptSubmit","suppressOriginalPrompt":true}}\n' "$reason"
exit 0
