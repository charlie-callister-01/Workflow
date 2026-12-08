#!/bin/sh
# Fixture test for ci-watch.sh: a throwaway project folder with a fake gh and az first on the PATH.
# The poll interval is 0 (CI_WATCH_INTERVAL), and the grace and timeout are set to 0 where a run
# must end after the first poll.
# Usage: sh skills/ci-watch/test.sh    (prints one line per check, exit 1 if any fail)

set -u
script="$(cd "$(dirname "$0")" && pwd)/ci-watch.sh"
. "$(cd "$(dirname "$0")/../../tools" && pwd)/test-lib.sh"

fake="$tmp/fakebin"; mkdir -p "$fake"
log="$tmp/calls.log"

# Fake gh and az: log the arguments; FAKE_CHECKS holds the rows a checks call prints (gh states,
# azure policy states), FAKE_FAIL=yes makes it fail, FAKE_HEAD the rows of a per-branch PR list.
cat > "$fake/gh" <<'EOF'
#!/bin/sh
echo "gh $*" >> "$FAKE_LOG"
case "$1 $2" in
  "auth status") ;;
  "pr list") printf '%b' "${FAKE_HEAD:-}" ;;
  "pr checks") [ "${FAKE_FAIL:-}" = yes ] && { echo "HTTP 502" >&2; exit 1; }
    [ -n "${FAKE_CHECKS:-}" ] || { echo "no checks reported on the 'x' branch" >&2; exit 1; }
    printf '%b' "$FAKE_CHECKS"; exit 8 ;;
  "run view") for i in $(seq 1 40); do echo "log $i"; done ;;
esac
EOF
cat > "$fake/az" <<'EOF'
#!/bin/sh
echo "az $*" >> "$FAKE_LOG"
case "$1 $2 $3" in
  "account show "*) ;;
  "repos pr show") echo "https://dev.azure.com/org/proj/_git/repo" ;;
  "repos pr policy") printf '%b' "${FAKE_CHECKS:-}" ;;
esac
EOF
chmod +x "$fake/gh" "$fake/az"
export FAKE_LOG="$log" CI_WATCH_INTERVAL=0

run() { : > "$log"; ( PATH="$fake:$PATH"; capture sh "$script" "$@" ); }
logged() { grep -qF -- "$1" "$log"; }

proj="$tmp/my-project"; mkdir -p "$proj/docs/agents"; git_ init -q "$proj"
settings() { # settings <lines...>
  printf '# Workflow settings\n\n## Repo\n\n' > "$proj/docs/agents/workflow-settings.md"
  for l in "$@"; do printf -- '- %s\n' "$l" >> "$proj/docs/agents/workflow-settings.md"; done
}

run; check "no arguments is usage" 'rc 2'

settings "platform: github" "ship.ci_watch: sometimes"
run "$proj" 12
check "bad ship.ci_watch exits 2 naming key and value" 'rc 2 && grep -q "ship.ci_watch" "$tmp/err" && grep -q "sometimes" "$tmp/err"'
settings "platform: github" "ship.ci_grace: soon"
run "$proj" 12
check "bad ship.ci_grace exits 2 naming key and value" 'rc 2 && grep -q "ship.ci_grace" "$tmp/err" && grep -q "soon" "$tmp/err"'
settings "platform: github" "ship.ci_timeout: 5m"
run "$proj" 12
check "bad ship.ci_timeout exits 2 naming key and value" 'rc 2 && grep -q "ship.ci_timeout" "$tmp/err" && grep -q "5m" "$tmp/err"'
settings "platform: github"
CI_WATCH_INTERVAL=fast run "$proj" 12
check "bad CI_WATCH_INTERVAL exits 2 naming key and value" 'rc 2 && grep -q "CI_WATCH_INTERVAL" "$tmp/err" && grep -q "fast" "$tmp/err"'

# Without defaults.md (an incomplete install) a ship.* value comes back empty.
cwd="$(dirname "$script")"
mkdir -p "$tmp/tb/skills"; cp -R "$cwd/../settings" "$cwd/../platform" "$cwd" "$tmp/tb/skills/"; rm "$tmp/tb/skills/settings/defaults.md"
settings "platform: github"
( PATH="$fake:$PATH"; capture sh "$tmp/tb/skills/ci-watch/ci-watch.sh" "$proj" 12 )
check "empty ship.* value says the defaults were not found" 'rc 2 && grep -q "no value for ship.ci_watch" "$tmp/err" && grep -q "defaults.md" "$tmp/err"'

settings "platform: github"
FAKE_CHECKS='SUCCESS\tbuild\thttps://x/runs/5/job/1\nSKIPPING\tdocs\t\n' run "$proj" 12
check "pass: one line" 'rc 0 && [ "$(cat "$tmp/out")" = "ci: pass" ] && logged "gh pr checks 12"'

FAKE_CHECKS='SUCCESS\tbuild\thttps://x/runs/5/job/1\nFAILURE\tlint\thttps://x/runs/6/job/2\nCANCELLED\ttest\thttps://x/runs/6/job/3\n' run "$proj" 12
check "fail: failing checks and the last 30 log lines" 'rc 0 && [ "$(sed -n 1p "$tmp/out")" = "ci: fail" ] && has "check: lint" && has "check: test" && ! has "check: build" && has "log 40" && has "log 11" && ! has "log 10" && logged "gh run view 6 --log-failed"'

settings "platform: azure"
FAKE_CHECKS='approved\tBuild\t77\nrejected\tTests\t78\n' run "$proj" 41
check "azure fail: no log, the run URL instead" 'rc 0 && [ "$(cat "$tmp/out")" = "$(printf "ci: fail\ncheck: Tests\nlog: https://dev.azure.com/org/proj/_build/results?buildId=78")" ]'

settings "platform: github" "ship.ci_timeout: 0"
FAKE_CHECKS='SUCCESS\tbuild\thttps://x/runs/5/job/1\nIN_PROGRESS\ttest\thttps://x/runs/5/job/2\n' run "$proj" 12
check "pending past the timeout" 'rc 0 && [ "$(cat "$tmp/out")" = "ci: pending (timed out after 0m)" ]'

settings "platform: github" "ship.ci_grace: 0"
run "$proj" 12
check "auto with no checks after the grace is none" 'rc 0 && [ "$(cat "$tmp/out")" = "ci: none" ]'

settings "platform: github" "ship.ci_watch: on" "ship.ci_timeout: 0"
run "$proj" 12
check "on with no checks keeps waiting until the timeout, and says none registered" 'rc 0 && [ "$(cat "$tmp/out")" = "ci: pending (timed out after 0m, no checks registered)" ]'
FAKE_CHECKS='SUCCESS\tbuild\thttps://x/runs/5/job/1\n' run "$proj" 12
check "on with passing checks is pass" 'rc 0 && [ "$(cat "$tmp/out")" = "ci: pass" ]'

settings "platform: github" "ship.ci_watch: off"
FAKE_CHECKS='FAILURE\tlint\thttps://x/runs/6/job/2\n' run "$proj" 12
check "off never calls the platform" 'rc 0 && [ "$(cat "$tmp/out")" = "ci: none" ] && [ ! -s "$log" ]'

settings "platform: github" "ci_command: printf 'pending\tunit\thttp://ci/1\n'; test \"\$PR_NUMBER\" = 12" "ship.ci_timeout: 0"
run "$proj" 12
check "ci_command rows are read" 'rc 0 && [ "$(cat "$tmp/out")" = "ci: pending (timed out after 0m)" ] && [ ! -s "$log" ]'
settings "platform: github" "ci_command: printf 'failure\te2e\thttp://ci/1\n'"
run "$proj" 12
check "ci_command fail without a github run id prints the link" 'rc 0 && [ "$(cat "$tmp/out")" = "$(printf "ci: fail\ncheck: e2e\nlog: http://ci/1")" ]'

# The PR number comes from the current branch when it is not given.
settings "platform: github"
git_ -C "$proj" checkout -q -b feature/x
FAKE_HEAD='9\tOPEN\taaa\n' FAKE_CHECKS='SUCCESS\tbuild\thttps://x/runs/5/job/1\n' run "$proj"
check "PR from the branch" 'rc 0 && [ "$(cat "$tmp/out")" = "ci: pass" ] && logged "gh pr checks 9"'
run "$proj"
check "no open PR for the branch" 'rc 3 && has "? (no open PR for feature/x)"'

settings "platform: github" "pr_state_command: echo garbage"
run "$proj"
check "a malformed pr_state answer is exit 3 with the platform's reason" 'rc 3 && [ "$(cat "$tmp/out")" = "? (pr_state_command printed: garbage)" ]'
settings "platform: github" "ci_command: echo garbage"
run "$proj" 12
check "a malformed ci_checks answer is exit 3 with the platform's reason" 'rc 3 && [ "$(cat "$tmp/out")" = "? (ci_command printed: garbage)" ]'
settings "platform: github"

FAKE_FAIL=yes run "$proj" 12
check "platform trouble passes its line on" 'rc 3 && has "? (gh pr checks failed: HTTP 502)"'

finish
