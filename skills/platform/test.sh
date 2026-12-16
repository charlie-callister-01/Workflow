#!/bin/sh
# Fixture test for platform.sh: a throwaway project folder with the shared fake gh and az (tools/fakes/) first on the
# PATH (the real ones are left off it). Checks each operation on both platforms, each override
# and the failure lines.
# Usage: sh skills/platform/test.sh    (prints one line per check, exit 1 if any fail)

set -u
script="$(cd "$(dirname "$0")" && pwd)/platform.sh"
. "$(cd "$(dirname "$0")/../../tools" && pwd)/test-lib.sh"

# A PATH with sh and the core tools but not the real gh or az.
base=
for t in git sh awk sed mktemp cat basename dirname grep cut tr chmod rm env; do
  d=$(dirname "$(command -v "$t")")
  case ":$base:" in *":$d:"*) ;; *) base="$base${base:+:}$d" ;; esac
done
fake="$(cd "$(dirname "$0")/../../tools/fakes" && pwd)"; nobin="$tmp/nobin"; mkdir -p "$nobin"
log="$tmp/calls.log"

# For the not-installed case: a folder of wrappers that exec the real tools by absolute path, so
# the PATH holds no folder that might also hold gh or az (on ubuntu runners they sit in /usr/bin).
wrap="$tmp/wrapbin"; mkdir -p "$wrap"
for t in git sh awk sed mktemp cat basename dirname grep cut tr chmod rm env head tail sort wc mkdir ls tee; do
  p=$(command -v "$t") || continue
  case "$p" in /*|[A-Za-z]:*) ;; *) continue ;; esac
  printf '#!/bin/sh\nexec "%s" "$@"\n' "$p" > "$wrap/$t"
  chmod +x "$wrap/$t"
done

# The shared fake gh and az (tools/fakes/); their header says which FAKE_* names drive them.
export FAKE_LOG="$log"

run() { : > "$log"; ( PATH="$fake:$base"; capture sh "$script" "$@" ); }
run_nobin() { : > "$log"; ( PATH="$nobin:$wrap"; capture sh "$script" "$@" ); }
logged() { grep -qF -- "$1" "$log"; }

proj="$tmp/my-project"; mkdir -p "$proj/docs/agents"; git_ init -q "$proj"
settings() { # settings <lines...>
  printf '# Workflow settings\n\n## Repo\n\n' > "$proj/docs/agents/workflow-settings.md"
  for l in "$@"; do printf -- '- %s\n' "$l" >> "$proj/docs/agents/workflow-settings.md"; done
}
printf 'body\n' > "$tmp/body.md"

# 1. Usage.
run; check "no arguments is usage" 'rc 2'
run "$proj" nope; check "unknown operation is usage" 'rc 2'
run "$proj" pr_state; check "pr_state without a branch is usage" 'rc 2'
run "$tmp/missing" signed_in; check "missing folder is usage" 'rc 2'

# 2. github.
settings "platform: github"
run "$proj" signed_in
check "github signed_in yes" 'rc 0 && has yes && logged "gh [my-project] auth status"'
FAKE_AUTH=no run "$proj" signed_in
check "github signed_in no" 'rc 0 && has no'
run "$proj" open_prs
check "github open_prs rows" 'rc 0 && has "$(printf "12\tFix the thing\tfix/thing")" && logged "gh [my-project] pr list --state open --json number,title,headRefName"'
FAKE_AUTH=no run "$proj" open_prs
check "open_prs not signed in" 'rc 3 && has "? (gh not signed in)"'
FAKE_FAIL=yes run "$proj" open_prs
check "open_prs CLI failure names the first error line" 'rc 3 && has "? (gh pr list failed: HTTP 502)"'
FAKE_HEAD='9\tOPEN\taaa\n7\tMERGED\tbbb\n' run "$proj" pr_state feature/x
check "github pr_state open wins" 'rc 0 && has "open #9 aaa" && logged "gh [my-project] pr list --head feature/x --state all"'
FAKE_HEAD='8\tCLOSED\tccc\n5\tMERGED\tddd\n' run "$proj" pr_state feature/x
check "github pr_state merged beats closed" 'rc 0 && has "merged #5 ddd"'
FAKE_HEAD='6\tCLOSED\teee\n' run "$proj" pr_state feature/x
check "github pr_state closed" 'rc 0 && has "closed #6 eee"'
run "$proj" pr_state feature/x
check "github pr_state none" 'rc 0 && has none'
run "$proj" create main feature/x "A title" "$tmp/body.md"
check "github create" 'rc 0 && has "https://example.invalid/pull/13" && logged "gh [my-project] pr create --base main --head feature/x --title A title --body-file $tmp/body.md"'
FAKE_FAIL=yes run "$proj" create main feature/x "A title" "$tmp/body.md"
check "github create failure keeps only the reason line, with the first error line" 'rc 3 && [ "$(cat "$tmp/out")" = "? (gh pr create failed: boom)" ]'

# 3. azure.
settings "platform: azure"
run "$proj" signed_in
check "azure signed_in yes" 'rc 0 && has yes && logged "az [my-project] account show"'
FAKE_AUTH=no run "$proj" signed_in
check "azure signed_in no" 'rc 0 && has no'
run "$proj" open_prs
check "azure open_prs strips refs/heads/" 'rc 0 && has "$(printf "41\tAzure change\tfeature/az")" && logged "az [my-project] repos pr list --status active --query [].[pullRequestId,title,sourceRefName] --output tsv"'
FAKE_HEAD='44\tactive\n43\tcompleted\n' run "$proj" pr_state feature/x
check "azure pr_state active is open, with the PR's sha" 'rc 0 && has "open #44 cafe0001" && logged "az [my-project] repos pr show --id 44"'
FAKE_HEAD='45\tabandoned\n43\tcompleted\n' run "$proj" pr_state feature/x
check "azure pr_state completed is merged" 'rc 0 && has "merged #43 cafe0001"'
FAKE_HEAD='45\tabandoned\n' run "$proj" pr_state feature/x
check "azure pr_state abandoned is closed" 'rc 0 && has "closed #45 cafe0001"'
run "$proj" pr_state feature/x
check "azure pr_state none, no sha call" 'rc 0 && has none && ! logged "pr show"'
run "$proj" create main feature/x "Az title" "$tmp/body.md"
check "azure create" 'rc 0 && has 42 && logged "az [my-project] repos pr create --source-branch feature/x --target-branch main --title Az title --description body"'

run "$proj" pr_edit 12; check "pr_edit without a body file is usage" 'rc 2'

# 3b. CI checks and logs.
run "$proj" ci_checks; check "ci_checks without a pr is usage" 'rc 2'
settings "platform: github"
FAKE_CHECKS='SUCCESS\tbuild\thttps://x/runs/5/job/1\nSKIPPING\tdocs\t\nCANCELLED\tlint\thttps://x/runs/6/job/2\nIN_PROGRESS\ttest\thttps://x/runs/7/job/3\n' run "$proj" ci_checks 12
check "github ci_checks maps gh states to pass, fail, pending" 'rc 0 && has "$(printf "pass\tbuild\thttps://x/runs/5/job/1")" && has "$(printf "pass\tdocs\t")" && has "$(printf "fail\tlint\thttps://x/runs/6/job/2")" && has "$(printf "pending\ttest\thttps://x/runs/7/job/3")" && logged "gh [my-project] pr checks 12 --json name,state,link"'
FAKE_CHECKS='STALE\told\thttps://x/runs/8/job/1\n' run "$proj" ci_checks 12
check "github STALE is pass" 'rc 0 && has "$(printf "pass\told\thttps://x/runs/8/job/1")"'
run "$proj" ci_checks 12
check "github ci_checks with no checks prints no rows" 'rc 0 && [ ! -s "$tmp/out" ]'
FAKE_FAIL=yes run "$proj" ci_checks 12
check "github ci_checks CLI failure" 'rc 3 && has "? (gh pr checks failed: HTTP 502)"'
run "$proj" ci_log "https://github.com/o/r/actions/runs/987/job/55"
check "github ci_log is the last 30 lines of the run's failed log" 'rc 0 && [ "$(wc -l < "$tmp/out" | tr -d " ")" = 30 ] && has "line 40" && ! has "line 10" && logged "gh [my-project] run view 987 --log-failed"'
run "$proj" ci_log "https://example.invalid/none"
check "github ci_log without a run id" 'rc 3 && has "? (no run id in link: https://example.invalid/none)"'
settings "platform: github"
run "$proj" pr_edit 12 "$tmp/body.md"
check "github pr_edit" 'rc 0 && logged "gh [my-project] pr edit 12 --body-file $tmp/body.md"'
FAKE_AUTH=no run "$proj" pr_edit 12 "$tmp/body.md"
check "pr_edit not signed in" 'rc 3 && has "? (gh not signed in)"'
FAKE_FAIL=yes run "$proj" pr_edit 12 "$tmp/body.md"
check "github pr_edit failure" 'rc 3 && has "? (gh pr edit failed: boom)"'
settings "platform: azure"
run "$proj" pr_edit 41 "$tmp/body.md"
check "azure pr_edit reads the body file into --description" 'rc 0 && logged "az [my-project] repos pr update --id 41 --description body"'
settings "platform: azure"
FAKE_CHECKS='approved\tBuild\t77\nrejected\t\t78\nqueued\tSlow\t\n' run "$proj" ci_checks 41
check "azure ci_checks maps policy states and builds the run URL" 'rc 0 && has "$(printf "pass\tBuild\thttps://dev.azure.com/org/proj/_build/results?buildId=77")" && has "$(printf "fail\tbuild\thttps://dev.azure.com/org/proj/_build/results?buildId=78")" && has "$(printf "pending\tSlow\t")" && logged "az [my-project] repos pr policy list --id 41"'
FAKE_CHECKS='expired\tOld\t79\n' run "$proj" ci_checks 41
check "azure expired is fail" 'rc 0 && has "$(printf "fail\tOld\thttps://dev.azure.com/org/proj/_build/results?buildId=79")"'
FAKE_WEB=fail FAKE_CHECKS='approved\tBuild\t77\n' run "$proj" ci_checks 41
check "azure run URL is empty when the PR lookup fails" 'rc 0 && [ "$(cat "$tmp/out")" = "$(printf "pass\tBuild\t")" ]'
FAKE_WEB=none FAKE_CHECKS='approved\tBuild\t77\n' run "$proj" ci_checks 41
check "azure run URL is empty when the PR has no web URL" 'rc 0 && [ "$(cat "$tmp/out")" = "$(printf "pass\tBuild\t")" ]'
run "$proj" ci_log "https://dev.azure.com/org/proj/_build/results?buildId=77"
check "azure ci_log has no log" 'rc 3 && has "? (no log on azure)"'

# 4. Overrides run in the project folder and replace the platform call.
settings "platform: github" "pr_list_command: printf '7\tOverride PR\trefs/heads/feat/o\n'  # a note" \
  "pr_state_command: printf 'merged %s abc123\n' '#3'" \
  "pr_command: printf '%s|%s|%s|%s\n' \"<title>\" <file> <base> \"\$(basename \"\$(pwd)\")\" > \"$tmp/created\"; echo https://x/pull/9"
FAKE_AUTH=no run "$proj" open_prs
check "pr_list_command replaces open_prs (no sign-in, no gh)" 'rc 0 && has "$(printf "7\tOverride PR\tfeat/o")" && [ ! -s "$log" ]'
FAKE_AUTH=no run "$proj" pr_state feature/x
check "pr_state_command replaces pr_state" 'rc 0 && has "merged #3 abc123" && [ ! -s "$log" ]'
run "$proj" create main feature/x 'Say "hi" & $HOME' "$tmp/body.md"
check "pr_command fills title, file and base safely" 'rc 0 && [ "$(cat "$tmp/created")" = "Say \"hi\" & \$HOME|$tmp/body.md|main|my-project" ]'
settings "platform: github" "ci_command: printf 'SUCCESS\tunit\thttp://ci/1\nfailure\te2e\t\n'; echo \"pr=\$PR_NUMBER\" >&2"
FAKE_AUTH=no run "$proj" ci_checks 12
check "ci_command replaces ci_checks and its rows are normalised" 'rc 0 && has "$(printf "pass\tunit\thttp://ci/1")" && has "$(printf "fail\te2e\t")" && [ ! -s "$log" ]'
settings "platform: github" "ci_command: exit 1"
run "$proj" ci_checks 12; check "failing ci_command" 'rc 3 && has "? (ci_command failed)"'
settings "platform: github" "pr_list_command: exit 1" "pr_state_command: echo oops >&2; exit 1" "pr_command: exit 1"
run "$proj" open_prs; check "failing pr_list_command" 'rc 3 && has "? (pr_list_command failed)"'
run "$proj" pr_state feature/x; check "failing pr_state_command" 'rc 3 && has "? (pr_state_command failed: oops)"'
run "$proj" create main feature/x t "$tmp/body.md"; check "failing pr_command" 'rc 3 && has "? (pr_command failed)"'
settings "platform: github" "pr_command: echo partial; echo nope >&2; exit 1"
run "$proj" create main feature/x t "$tmp/body.md"
check "pr_command failing after output: one reason line with the first error line" 'rc 3 && [ "$(cat "$tmp/out")" = "? (pr_command failed: nope)" ]'
settings "platform: github" "pr_command: true"
run "$proj" create main feature/x t "$tmp/body.md"
check "pr_command printing nothing fails the create check" 'rc 3 && [ "$(cat "$tmp/out")" = "? (pr_command printed: nothing)" ]'
settings "platform: github" "pr_command: printf 'one\ntwo\n'"
run "$proj" create main feature/x t "$tmp/body.md"
check "create with several lines and no URL prints the first non-empty line (the PR exists: no shape failure)" 'rc 0 && [ "$(cat "$tmp/out")" = "one" ]'
settings "platform: azure" "pr_command: printf 'Creating PR\nhttps://dev.azure.com/o/p/_git/r/pullrequest/42\n42\n'"
run "$proj" create main feature/x t "$tmp/body.md"
check "create with three lines prints the first line with a URL" 'rc 0 && [ "$(cat "$tmp/out")" = "https://dev.azure.com/o/p/_git/r/pullrequest/42" ]'
settings "platform: github" "pr_command: printf '\n\n'"
run "$proj" create main feature/x t "$tmp/body.md"
check "create with only blank lines fails the check" 'rc 3 && [ "$(cat "$tmp/out")" = "? (pr_command printed: nothing)" ]'
check "azure ci_log label is az ci log" 'grep -q "^ci_log|.*|az ci log$" "$script"'
settings "platform: github" "pr_command: echo partial; printf 'x\n' >&2; exit 3"
run "$proj" create main feature/x t "$tmp/body.md"
check "exit 3 without a ? line is a failure with its reason" 'rc 3 && [ "$(cat "$tmp/out")" = "? (pr_command failed: x)" ]'
settings "platform: github" "pr_command: echo noise; echo '? (second)'; echo '? (third)'; exit 3"
run "$proj" create main feature/x t "$tmp/body.md"
check "a pass-through refusal prints the first ? line, not the first line" 'rc 3 && [ "$(cat "$tmp/out")" = "? (second)" ]'
settings "platform: github" "ci_command: printf 'SUCCESS\tunit\nfailure\te2e\n'"
run "$proj" ci_checks 12
check "ci_checks rows of two fields (status, name) get an empty link" 'rc 0 && has "$(printf "pass\tunit\t")" && has "$(printf "fail\te2e\t")"'
settings "platform: github" "pr_list_command: printf '5\tTitle\trefs/heads/a\textra\n'"
run "$proj" open_prs
check "open_prs keeps the first three fields of a longer row" 'rc 0 && [ "$(cat "$tmp/out")" = "$(printf "5\tTitle\ta")" ]'

# 4b. Output checks: one malformed-answer case per check; a failed check is exit 3 with the source and the first line.
settings "platform: github" "pr_state_command: echo garbage"
run "$proj" pr_state feature/x
check "pr_state check: garbage" 'rc 3 && [ "$(cat "$tmp/out")" = "? (pr_state_command printed: garbage)" ]'
settings "platform: github" "pr_state_command: printf 'open %s abc\n' '#x'"
run "$proj" pr_state feature/x
check "pr_state check: bad number" 'rc 3 && has "? (pr_state_command printed: open #x abc)"'
settings "platform: github" "pr_state_command: printf 'open %s abc\nnone\n' '#4'"
run "$proj" pr_state feature/x
check "pr_state check: two lines" 'rc 3 && has "? (pr_state_command printed: open #4 abc)"'
settings "platform: github" "pr_state_command: true"
run "$proj" pr_state feature/x
check "pr_state check: nothing" 'rc 3 && has "? (pr_state_command printed: nothing)"'
settings "platform: github" "pr_state_command: printf 'closed %s -\n' '#7'"
run "$proj" pr_state feature/x
check "pr_state check: a good answer passes" 'rc 0 && has "closed #7 -"'
settings "platform: github" "pr_state_command: echo 'a very long garbage line that goes on and on past sixty characters for sure'"
run "$proj" pr_state feature/x
check "failed check cuts the printed line to 60 characters" 'rc 3 && [ "$(cat "$tmp/out")" = "? (pr_state_command printed: a very long garbage line that goes on and on past sixty char)" ]'
settings "platform: github" "pr_list_command: echo garbage"
run "$proj" open_prs
check "open_prs check: garbage" 'rc 3 && has "? (pr_list_command printed: garbage)"'
settings "platform: github" "pr_list_command: printf 'x\tTitle\tbranch\n'"
run "$proj" open_prs
check "open_prs check: non-numeric number" 'rc 3 && has "$(printf "? (pr_list_command printed: x	Title	branch)")"'
settings "platform: github" "pr_list_command: printf '5\tTitle\trefs/heads/a/b\n6\tTwo\tc\n'"
run "$proj" open_prs
check "open_prs strips refs/heads/ once" 'rc 0 && has "$(printf "5\tTitle\ta/b")" && has "$(printf "6\tTwo\tc")"'
settings "platform: github" "pr_list_command: true"
run "$proj" open_prs
check "open_prs with no rows is an empty answer" 'rc 0 && [ ! -s "$tmp/out" ]'
settings "platform: github" "ci_command: echo garbage"
run "$proj" ci_checks 12
check "ci_checks check: garbage" 'rc 3 && has "? (ci_command printed: garbage)"'
settings "platform: github" "ci_command: printf 'pass\t\thttp://x\n'"
run "$proj" ci_checks 12
check "ci_checks check: empty name" 'rc 3 && has "$(printf "? (ci_command printed: pass		http://x)")"'
settings "platform: github" "pr_edit_command: echo whatever; echo more"
run "$proj" pr_edit 12 "$tmp/body.md"
check "pr_edit has no output check, exit code only" 'rc 0 && has whatever && has more'
settings "platform: github" "pr_edit_command: printf '%s|%s|%s\n' \"\$PR_NUMBER\" \"\$PR_FILE\" \"\$(basename \"\$(pwd)\")\" > \"$tmp/edited\""
FAKE_AUTH=no run "$proj" pr_edit 12 "$tmp/body.md"
check "pr_edit_command replaces pr_edit and gets PR_NUMBER and PR_FILE" 'rc 0 && [ "$(cat "$tmp/edited")" = "12|$tmp/body.md|my-project" ] && [ ! -s "$log" ]'
settings "platform: github" "pr_edit_command: echo nope >&2; exit 1"
run "$proj" pr_edit 12 "$tmp/body.md"; check "failing pr_edit_command" 'rc 3 && has "? (pr_edit_command failed: nope)"'

settings "platform: github" "ci_log_command: echo \"link=\$PR_CHECK_LINK\"; for i in \$(seq 1 40); do echo \"o\$i\"; done"
FAKE_AUTH=no run "$proj" ci_log "https://x/runs/5/job/1"
check "ci_log_command replaces ci_log, skips sign-in, gets PR_CHECK_LINK, output cut to the last 30 lines" 'rc 0 && [ "$(wc -l < "$tmp/out" | tr -d " ")" = 30 ] && has "o40" && ! has "link=" && [ ! -s "$log" ]'
settings "platform: github" "ci_log_command: echo \"link=\$PR_CHECK_LINK\""
run "$proj" ci_log "https://x/runs/5/job/1"
check "ci_log_command sees the link" 'rc 0 && has "link=https://x/runs/5/job/1"'
settings "platform: github" "ci_log_command: exit 1"
run "$proj" ci_log "https://x/runs/5/job/1"; check "failing ci_log_command" 'rc 3 && has "? (ci_log_command failed)"'
settings "platform: github"
FAKE_AUTH=no run "$proj" create main feature/x t "$tmp/body.md"
check "create signed out is a ? line, no PR call" 'rc 3 && has "? (gh not signed in)" && ! logged "pr create"'
settings "platform: azure"
FAKE_AUTH=no run "$proj" create main feature/x t "$tmp/body.md"
check "azure create signed out" 'rc 3 && has "? (az not signed in)" && ! logged "repos pr create"'
FAKE_AUTH=no run "$proj" pr_edit 41 "$tmp/body.md"
check "azure pr_edit signed out" 'rc 3 && has "? (az not signed in)" && ! logged "pr update"'
settings "platform: github"
FAKE_AUTH=no run "$proj" ci_log "https://x/runs/5/job/1"
check "ci_log signed out" 'rc 3 && has "? (gh not signed in)"'

# 4c. pr_automerge <pr> <method>: github --auto, azure auto-complete, one "set" answer, override.
run "$proj" pr_automerge 12; check "pr_automerge without a method is usage" 'rc 2'
settings "platform: github"
run "$proj" pr_automerge 12 squash
check "github pr_automerge squash" 'rc 0 && [ "$(cat "$tmp/out")" = set ] && logged "gh [my-project] pr merge 12 --auto --squash"'
run "$proj" pr_automerge 12 rebase
check "github pr_automerge rebase" 'rc 0 && logged "gh [my-project] pr merge 12 --auto --rebase"'
run "$proj" pr_automerge 12 merge
check "github pr_automerge merge" 'rc 0 && logged "gh [my-project] pr merge 12 --auto --merge"'
run "$proj" pr_automerge 12 fast
check "github pr_automerge unknown method is refused, no CLI call" 'rc 3 && has "? (unknown merge method: fast)" && ! logged "pr merge"'
FAKE_AUTH=no run "$proj" pr_automerge 12 squash
check "pr_automerge not signed in" 'rc 3 && has "? (gh not signed in)" && ! logged "pr merge"'
settings "platform: azure"
run "$proj" pr_automerge 41 squash
check "azure pr_automerge squash sets auto-complete" 'rc 0 && has set && logged "az [my-project] repos pr update --id 41 --auto-complete true --squash true --output none"'
run "$proj" pr_automerge 41 merge
check "azure pr_automerge merge" 'rc 0 && logged "--auto-complete true --squash false"'
run "$proj" pr_automerge 41 rebase
check "azure pr_automerge rebase is refused, no CLI call" 'rc 3 && has "? (azure auto-complete cannot rebase: az repos pr update has only --squash true|false)" && ! logged "repos pr update"'
( PATH="$fake:$base"; az repos pr update --id 41 --auto-complete true --merge-strategy Squash > /dev/null 2>&1 ); azrc=$?
check "strict az fake exits 2 on a flag it does not list (--merge-strategy)" '[ "$azrc" = 2 ]'
( PATH="$fake:$base"; gh pr merge 12 --auto --merge-strategy Squash > /dev/null 2>&1 ); ghrc=$?
check "strict gh fake exits 2 on a flag it does not list (--merge-strategy)" '[ "$ghrc" = 2 ]'
( PATH="$fake:$base"; gh pr list --state open --bogus > /dev/null 2>&1 ); ghrc2=$?
check "strict gh fake exits 2 on a bogus flag of pr list" '[ "$ghrc2" = 2 ]'
( PATH="$fake:$base"; gh pr merge 12 --auto --squash -R o/r > /dev/null 2>&1 ); ghrc3=$?
check "strict gh fake accepts a listed long flag, a short flag and --flag=value" '[ "$ghrc3" = 0 ] && ( PATH="$fake:$base"; gh pr list --state=open -L 5 > /dev/null 2>&1 )'
( PATH="$fake:$base"; gh auth status --repo o/r > /dev/null 2>&1 ); ghrc4=$?
check "strict gh fake exits 2 on gh auth status --repo (no such flag)" '[ "$ghrc4" = 2 ]'
run "$proj" pr_automerge 41 fast
check "azure pr_automerge unknown method is refused" 'rc 3 && has "? (unknown merge method: fast)"'
settings "platform: github" "pr_automerge_command: echo whatever; printf '%s|%s|%s\n' \"\$PR_NUMBER\" \"\$PR_METHOD\" \"\$(basename \"\$(pwd)\")\" > \"$tmp/merged\""
FAKE_AUTH=no run "$proj" pr_automerge 12 squash
check "pr_automerge_command replaces the adapter, gets PR_NUMBER and PR_METHOD, answer is set" 'rc 0 && [ "$(cat "$tmp/out")" = set ] && [ "$(cat "$tmp/merged")" = "12|squash|my-project" ] && [ ! -s "$log" ]'
settings "platform: github" "pr_automerge_command: echo nope >&2; exit 1"
run "$proj" pr_automerge 12 squash; check "failing pr_automerge_command" 'rc 3 && has "? (pr_automerge_command failed: nope)"'
settings "platform: github" "pr_automerge_command: printf 'set\r\n'"
run "$proj" pr_automerge 12 squash; check "pr_automerge_command answering set with CRLF is accepted" 'rc 0 && [ "$(tr -d "\r" < "$tmp/out")" = set ]'

# 5. Platform problems.
rm "$proj/docs/agents/workflow-settings.md"
run "$proj" open_prs; check "no settings file" 'rc 3 && has "? (no docs/agents/workflow-settings.md)"'
settings "main_branch: main"
run "$proj" open_prs; check "no platform line" 'rc 3 && has "? (no platform: line in workflow-settings.md)"'
settings "platform: gitlab"
run "$proj" open_prs; check "unknown platform" 'rc 3 && has "? (unknown platform: gitlab)"'
settings "platform: github"
run_nobin "$proj" open_prs; check "CLI not installed" 'rc 3 && has "? (gh not installed)"'

finish
