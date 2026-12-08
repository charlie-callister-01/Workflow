#!/bin/sh
# Fixture test for ci-watch.sh: a throwaway project folder whose settings carry <op>_command lines that
# print normalised platform answers (or garbage), so the test sees ci-watch's own behaviour (branching,
# wording, waiting) and never a gh or az flag; the adapters are tested in skills/platform/test.sh.
# The poll interval is 0 (CI_WATCH_INTERVAL), and the grace and timeout are set to 0 where a run
# must end after the first poll.
# Usage: sh skills/ci-watch/test.sh    (prints one line per check, exit 1 if any fail)

set -u
script="$(cd "$(dirname "$0")" && pwd)/ci-watch.sh"
. "$(cd "$(dirname "$0")/../../tools" && pwd)/test-lib.sh"

fake="$tmp/nofake"; mkdir -p "$fake"   # an empty folder: no CLI is faked (the PATH prefix below keeps the defaults case as it was)
export CI_WATCH_INTERVAL=0

run() { ( PATH="$fake:$PATH"; capture sh "$script" "$@" ); }

proj="$tmp/my-project"; mkdir -p "$proj/docs/agents"; git_ init -q "$proj"
settings() { # settings <lines...>
  printf '# Workflow settings\n\n## Repo\n\n' > "$proj/docs/agents/workflow-settings.md"
  for l in "$@"; do printf -- '- %s\n' "$l" >> "$proj/docs/agents/workflow-settings.md"; done
}
# The overrides: what the platform answers is set per call in the environment (FAKE_STATE: the
# pr_state line; FAKE_CI: the ci_checks rows, printf %b escapes), and the log tail is three lines.
O_STATE="pr_state_command: printf '%s\n' \"\${FAKE_STATE:-none}\""
O_CI="ci_command: printf '%b' \"\${FAKE_CI:-}\""
O_LOG="ci_log_command: echo \"link=\$PR_CHECK_LINK\"; echo log 1; echo log 2"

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
settings "platform: github" "ship.ci_tries: lots"
run "$proj" 12
check "bad ship.ci_tries exits 2 with the settings module's bad setting line" 'rc 2 && grep -qxF "bad setting: ship.ci_tries must be a whole number from 1 to 10, got '"'lots'"' (from settings)" "$tmp/err"'
settings "platform: github"
CI_WATCH_INTERVAL=fast run "$proj" 12
check "bad CI_WATCH_INTERVAL exits 2 naming key and value" 'rc 2 && grep -q "CI_WATCH_INTERVAL" "$tmp/err" && grep -q "fast" "$tmp/err"'

# Without defaults.md (an incomplete install) a ship.* value comes back empty.
cwd="$(dirname "$script")"
mkdir -p "$tmp/tb/skills"; cp -R "$cwd/../settings" "$cwd/../platform" "$cwd" "$tmp/tb/skills/"; rm "$tmp/tb/skills/settings/defaults.md"
settings "platform: github"
( PATH="$fake:$PATH"; capture sh "$tmp/tb/skills/ci-watch/ci-watch.sh" "$proj" 12 )
check "empty ship.* value says the defaults were not found" 'rc 2 && grep -q "no value for ship.ci_watch" "$tmp/err" && grep -q "defaults.md" "$tmp/err"'

# An older defaults.md without ship.ci_grace: the key has no kind, comes back empty, ci-watch refuses it.
mkdir -p "$tmp/tb2/skills"; cp -R "$cwd/../settings" "$cwd/../platform" "$cwd" "$tmp/tb2/skills/"
sed -i '/^- ship\.ci_grace:/d' "$tmp/tb2/skills/settings/defaults.md"
settings "platform: github"
( PATH="$fake:$PATH"; capture sh "$tmp/tb2/skills/ci-watch/ci-watch.sh" "$proj" 12 )
check "empty ship.ci_grace (key missing from an older defaults.md) exits 2 with the no value line" 'rc 2 && grep -qxF "no value for ship.ci_grace; is skills/settings/defaults.md installed?" "$tmp/err"'

settings "platform: github" "$O_CI" "$O_LOG"
FAKE_CI='pass\tbuild\thttps://x/runs/5/job/1\npass\tdocs\t\n' run "$proj" 12
check "pass: one line" 'rc 0 && [ "$(cat "$tmp/out")" = "ci: pass" ]'

FAKE_CI='pass\tbuild\thttps://x/runs/5/job/1\nfail\tlint\thttps://x/runs/6/job/2\nfail\ttest\thttps://x/runs/6/job/3\n' run "$proj" 12
check "fail: the failing checks, then the log of the first failing check" 'rc 0 && [ "$(cat "$tmp/out")" = "$(printf "ci: fail\ncheck: lint\ncheck: test\nlink=https://x/runs/6/job/2\nlog 1\nlog 2")" ]'

settings "platform: github" "$O_CI" "ci_log_command: exit 1"
FAKE_CI='fail\tTests\thttps://dev.azure.com/org/proj/_build/results?buildId=78\n' run "$proj" 41
check "fail with no readable log: the link instead" 'rc 0 && [ "$(cat "$tmp/out")" = "$(printf "ci: fail\ncheck: Tests\nlog: https://dev.azure.com/org/proj/_build/results?buildId=78")" ]'
settings "platform: github" "$O_CI" "ci_log_command: true"
FAKE_CI='fail\te2e\thttp://ci/1\n' run "$proj" 12
check "fail with an empty log: the link instead" 'rc 0 && [ "$(cat "$tmp/out")" = "$(printf "ci: fail\ncheck: e2e\nlog: http://ci/1")" ]'
settings "platform: github" "$O_CI" "$O_LOG"
FAKE_CI='fail\tlint\t\n' run "$proj" 12
check "fail with no link: the checks only" 'rc 0 && [ "$(cat "$tmp/out")" = "$(printf "ci: fail\ncheck: lint")" ]'

settings "platform: github" "$O_CI" "ship.ci_timeout: 0"
FAKE_CI='pass\tbuild\thttps://x/runs/5/job/1\npending\ttest\thttps://x/runs/5/job/2\n' run "$proj" 12
check "pending past the timeout" 'rc 0 && [ "$(cat "$tmp/out")" = "ci: pending (timed out after 0m)" ]'

settings "platform: github" "$O_CI" "ship.ci_grace: 0"
run "$proj" 12
check "auto with no checks after the grace is none" 'rc 0 && [ "$(cat "$tmp/out")" = "ci: none" ]'

settings "platform: github" "$O_CI" "ship.ci_watch: on" "ship.ci_timeout: 0"
run "$proj" 12
check "on with no checks keeps waiting until the timeout, and says none registered" 'rc 0 && [ "$(cat "$tmp/out")" = "ci: pending (timed out after 0m, no checks registered)" ]'
FAKE_CI='pass\tbuild\thttps://x/runs/5/job/1\n' run "$proj" 12
check "on with passing checks is pass" 'rc 0 && [ "$(cat "$tmp/out")" = "ci: pass" ]'

settings "platform: github" "ci_command: echo called > \"$tmp/called\"; printf 'fail\tlint\t\n'" "ship.ci_watch: off"
run "$proj" 12
check "off never asks the platform" 'rc 0 && [ "$(cat "$tmp/out")" = "ci: none" ] && [ ! -e "$tmp/called" ]'

settings "platform: github" "ci_command: echo \"pr=\$PR_NUMBER\" > \"$tmp/asked\"; printf 'pending\tunit\thttp://ci/1\n'" "ship.ci_timeout: 0"
run "$proj" 12
check "the given PR number reaches ci_checks" 'rc 0 && [ "$(cat "$tmp/out")" = "ci: pending (timed out after 0m)" ] && [ "$(cat "$tmp/asked")" = "pr=12" ]'

# The PR number comes from the current branch when it is not given.
settings "platform: github" "$O_STATE" "ci_command: echo \"pr=\$PR_NUMBER\" > \"$tmp/asked\"; printf 'pass\tbuild\thttps://x/runs/5/job/1\n'"
git_ -C "$proj" checkout -q -b feature/x
FAKE_STATE='open #9 aaa' run "$proj"
check "PR from the branch" 'rc 0 && [ "$(cat "$tmp/out")" = "ci: pass" ] && [ "$(cat "$tmp/asked")" = "pr=9" ]'
run "$proj"
check "no PR for the branch" 'rc 3 && has "? (no open PR for feature/x)"'
FAKE_STATE='merged #7 abc' run "$proj"
check "a merged PR is not open" 'rc 3 && has "? (no open PR for feature/x)"'
settings "platform: github" "pr_state_command: echo oops >&2; exit 1"
run "$proj"
check "platform trouble on the PR lookup passes its line on" 'rc 3 && [ "$(cat "$tmp/out")" = "? (pr_state_command failed: oops)" ]'

settings "platform: github" "pr_state_command: echo garbage"
run "$proj"
check "a malformed pr_state answer is exit 3 with the platform's reason" 'rc 3 && [ "$(cat "$tmp/out")" = "? (pr_state_command printed: garbage)" ]'
settings "platform: github" "ci_command: echo garbage"
run "$proj" 12
check "a malformed ci_checks answer is exit 3 with the platform's reason" 'rc 3 && [ "$(cat "$tmp/out")" = "? (ci_command printed: garbage)" ]'

settings "platform: github" "ci_command: echo 'HTTP 502' >&2; exit 1"
run "$proj" 12
check "platform trouble passes its line on" 'rc 3 && has "? (ci_command failed: HTTP 502)"'

finish
