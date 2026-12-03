# Shared harness for the toolbox's fixture tests (skills/*/test.sh, tools/lint-skills-test.sh).
# Sourced, never run: `. "$(cd "$(dirname "$0")/../../tools" && pwd)/test-lib.sh"`.
# Tests only run in the toolbox, so this file is not installed into projects.
#
# Gives the test: $tmp (a throwaway folder, removed on exit), $fails, and
#   ok / bad <name>     print one result line; bad also counts the failure
#   check <name> <cmd>  eval <cmd>; ok if it succeeds, else bad plus the last command's
#                       stdout and stderr ($tmp/out, $tmp/err) when capture wrote them
#   capture <cmd...>    run a command with stdout to $tmp/out, stderr to $tmp/err, exit code to $tmp/rc
#   rc <n>              true if the last capture exited <n>
#   has <line>          true if $tmp/out has exactly that line (fixed string, not a regex)
#   git_ <args...>      git with a fixed identity, no autocrlf, main as the default branch
#   finish              print the summary and exit 1 if any check failed
# A module's own helpers (its `run`, fixtures, extra matchers) stay in its test file.

fails=0
tmp=$(mktemp -d) || exit 1
tmp=$(cd "$tmp" && pwd) || exit 1
[ -d "$tmp" ] || exit 1
trap 'rm -rf "$tmp"' EXIT
trap 'exit 130' INT TERM   # the EXIT trap then removes $tmp, once

ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails + 1)); }
check() {
  if eval "$2"; then ok "$1"; return 0; fi
  bad "$1"
  [ -f "$tmp/out" ] && sed 's/^/     out: /' "$tmp/out"
  [ -f "$tmp/err" ] && sed 's/^/     err: /' "$tmp/err"
  return 1
}

git_() { git -c core.autocrlf=false -c user.name=test -c user.email=test@example.invalid -c init.defaultBranch=main "$@"; }

capture() { "$@" > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"; }
rc() { [ "$(cat "$tmp/rc")" = "$1" ]; }
has() { grep -qxF -- "$1" "$tmp/out"; }

finish() {
  echo
  if [ "$fails" -eq 0 ]; then echo "all checks passed"; else echo "$fails check(s) failed"; exit 1; fi
}
