#!/bin/sh
# platform: the one place that calls gh (github) or az repos (azure) for a project's PRs.
# Called, not sourced; callers read stdout and the exit code. See README.md.
#
# Usage:
#   sh platform.sh <path> signed_in                                  prints yes or no
#   sh platform.sh <path> open_prs                                   prints "<number><TAB><title><TAB><branch>" rows
#   sh platform.sh <path> pr_state <branch>                          prints "<open|merged|closed> #<n> <head-sha>" or "none"
#   sh platform.sh <path> create <base> <head> <title> <body-file>   prints what the CLI prints (the PR's URL or id)
#   sh platform.sh <path> ci_checks <pr>                             prints "<pass|fail|pending><TAB><name><TAB><link>" rows (none = no checks yet)
#   sh platform.sh <path> ci_log <link>                              prints the last 30 lines of the failing run's log
#   sh platform.sh <path> pr_edit <pr> <body-file>                   replaces the PR's body with the file; prints what the CLI prints
# Exit codes: 0 done; 2 usage error; 3 platform problem (stdout: one "? (<why>)" line).
# Operations run in the project folder. A setting <op>_command replaces an operation:
# pr_list_command (open_prs), pr_state_command (pr_state), pr_command (create), ci_command (ci_checks),
# pr_edit_command (pr_edit; the PR number is in $PR_NUMBER, the body file in $PR_FILE).
# Needs POSIX sh, awk and sed.

set -u

usage() {
  echo "usage: sh platform.sh <path> signed_in | open_prs | pr_state <branch> | create <base> <head> <title> <body-file> | ci_checks <pr> | ci_log <link> | pr_edit <pr> <body-file>" >&2
  exit 2
}
fail() { echo "? ($*)"; exit 3; }

[ $# -ge 2 ] || usage
repo=$1 op=$2; shift 2
case "$op" in
  signed_in|open_prs) [ $# -eq 0 ] || usage ;;
  pr_state|ci_checks|ci_log) [ $# -eq 1 ] || usage ;;
  create) [ $# -eq 4 ] || usage ;;
  pr_edit) [ $# -eq 2 ] || usage ;;
  *) usage ;;
esac
[ -d "$repo" ] || usage
repo=$(cd "$repo" && pwd)
cd "$repo" || usage

settings_sh="$(cd "$(dirname "$0")" && pwd)/../settings/settings.sh"
[ -f "$settings_sh" ] || fail "settings module not found: $settings_sh"
setting() { sh "$settings_sh" "$repo" get "$1"; }

first_line() { awk 'NF { sub(/\r$/, ""); print; exit }' "$1"; }

# Sets $platform (github or azure), $cli and $label_* for the messages, or fails with exit 3.
resolve() {
  [ -f "$repo/docs/agents/workflow-settings.md" ] || fail "no docs/agents/workflow-settings.md"
  platform=$(setting platform)
  case "$platform" in
    "") fail "no platform: line in workflow-settings.md" ;;
    github) cli=gh list_label="gh pr list" create_label="gh pr create" edit_label="gh pr edit" ;;
    azure) cli=az list_label="az repos pr list" create_label="az repos pr create" edit_label="az repos pr update" ;;
    *) fail "unknown platform: $platform" ;;
  esac
  command -v "$cli" >/dev/null 2>&1 || fail "$cli not installed"
}

need_signed_in() { "${platform}_signed_in" || fail "$cli not signed in"; }

# Run one command; print its stdout (through <filter>, a function or "cat"), or exit 3 with
# "? (<label> failed: <first error line>)".
run() { # run <label> <filter> <command...>
  label=$1 filter=$2; shift 2
  out=$(mktemp) err=$(mktemp)
  if "$@" > "$out" 2> "$err"; then
    "$filter" < "$out"
    rm -f "$out" "$err"
  else
    why=$(first_line "$err")
    rm -f "$out" "$err"
    fail "$label failed${why:+: $why}"
  fi
}

# --- github -------------------------------------------------------------------------------
github_signed_in() { gh auth status >/dev/null 2>&1; }
# github_open_prs: no inputs.
github_open_prs() { gh pr list --state open --json number,title,headRefName --jq '.[] | [.number,.title,.headRefName] | @tsv'; }
# github_branch_prs <branch>: "number<TAB>state<TAB>head-sha" rows, newest first, every state.
github_branch_prs() { gh pr list --head "$1" --state all --json number,state,headRefOid --jq '.[] | [.number,.state,.headRefOid] | @tsv'; }
# github_pr_state <branch>: the state line.
github_pr_state() { run "$list_label" norm_pr_state github_branch_prs "$1"; }
# github_create <base> <head> <title> <body-file>
github_create() { gh pr create --base "$1" --head "$2" --title "$3" --body-file "$4"; }

# --- azure --------------------------------------------------------------------------------
azure_signed_in() { az account show >/dev/null 2>&1; }
# azure_open_prs: no inputs.
azure_open_prs() { az repos pr list --status active --query '[].[pullRequestId,title,sourceRefName]' --output tsv; }
# azure_branch_prs <branch>: "number<TAB>status" rows. The head sha is read per PR (azure_head_sha).
azure_branch_prs() { az repos pr list --source-branch "$1" --status all --query '[].[pullRequestId,status]' --output tsv; }
# azure_head_sha <pr-number>: the PR's source commit, empty when unknown.
azure_head_sha() { az repos pr show --id "$1" --query lastMergeSourceCommit.commitId --output tsv 2>/dev/null; }
# azure_pr_state <branch>: the state line, with the picked PR's head sha filled in (rows carry none).
azure_pr_state() {
  state=$(run "$list_label" norm_pr_state azure_branch_prs "$1") || { echo "$state"; return 1; }
  case "$state" in
    none) ;;
    *" -")
      num=${state#* #}; num=${num%% *}
      sha=$(azure_head_sha "$num")
      [ -z "$sha" ] || state="${state% -} $sha"
      ;;
  esac
  echo "$state"
}
# azure_create <base> <head> <title> <body-file>
azure_create() {
  az repos pr create --source-branch "$2" --target-branch "$1" --title "$3" \
    --description "$(cat "$4")" --query pullRequestId --output tsv
}

# github_pr_edit <pr> <body-file>
github_pr_edit() { gh pr edit "$1" --body-file "$2"; }
# azure_pr_edit <pr> <body-file>
azure_pr_edit() { az repos pr update --id "$1" --description "$(cat "$2")" --query pullRequestId --output tsv; }

# github_ci_checks <pr>: "state<TAB>name<TAB>link" rows in gh's words. gh exits non-zero while checks
# are pending or failed (rows still print), and when there are none ("no checks reported": no rows).
# Prints its own "? (<why>)" line and returns 1 on trouble (the caller redirects stdout).
github_ci_checks() {
  out=$(mktemp) err=$(mktemp)
  gh pr checks "$1" --json name,state,link --jq '.[] | [.state,.name,.link] | @tsv' > "$out" 2> "$err"
  code=$?
  if [ -s "$out" ] || [ $code -eq 0 ] || grep -qi "no checks" "$err"; then
    cat "$out"; rm -f "$out" "$err"; return 0
  fi
  why=$(first_line "$err"); rm -f "$out" "$err"
  echo "? (gh pr checks failed${why:+: $why})"; return 1
}
# github_ci_log <link>: the run id comes from the link (.../runs/<id>/...).
github_ci_log() {
  id=$(printf '%s\n' "$1" | sed -n 's|.*/runs/\([0-9][0-9]*\).*|\1|p')
  [ -n "$id" ] || fail "no run id in link: $1"
  run "gh run view" last30 gh run view "$id" --log-failed
}
# azure_ci_checks <pr>: the PR's build policies as "status<TAB>name<TAB>build-url" rows (azure words).
azure_ci_checks() {
  base=$(az repos pr show --id "$1" --query repository.webUrl --output tsv 2>/dev/null)
  base=$(printf '%s\n' "$base" | sed 's|/_git/.*||')
  raw=$(run "az repos pr policy list" cat az repos pr policy list --id "$1" \
    --query "[?configuration.type.displayName=='Build'].[status,configuration.settings.displayName,context.buildId]" \
    --output tsv) || { echo "$raw"; return 1; }
  printf '%s\n' "$raw" | awk -F '\t' -v base="$base" '
    { sub(/\r$/, "") } NF == 0 { next }
    { n = ($2 == "" || $2 == "None") ? "build" : $2
      l = ($3 == "" || $3 == "None" || base == "") ? "" : base "/_build/results?buildId=" $3
      print $1 "\t" n "\t" l }'
}
last30() { tail -n 30; }

# ci_checks rows: state words of both platforms become pass, fail or pending.
norm_ci_checks() {
  awk -F '\t' '
    { sub(/\r$/, "") } NF == 0 { next }
    { s = tolower($1)
      if (s ~ /^(success|skipped|skipping|neutral|stale|approved|notapplicable|pass)$/) w = "pass"
      else if (s ~ /^(failure|error|cancelled|canceled|timed_out|action_required|startup_failure|rejected|expired|broken|fail)$/) w = "fail"
      else w = "pending"
      print w "\t" $2 "\t" $3 }'
}

# open_prs rows: "number<TAB>title<TAB>branch", refs/heads/ stripped; other lines pass as-is.
norm_open_prs() {
  awk -F '\t' '{ sub(/\r$/, "") } NF == 0 { next } NF >= 3 { sub(/^refs\/heads\//, "", $3); print $1 "\t" $2 "\t" $3; next } { print }'
}

# pr_state rows "number<TAB>state[<TAB>sha]" newest first: the first open one, else the first
# merged one, else the first closed one, else "none". Platform words become open, merged, closed.
norm_pr_state() {
  awk -F '\t' '
    { sub(/\r$/, ""); s = tolower($2); n = $1; sha = ($3 == "" ? "-" : $3) }
    n == "" { next }
    s == "open" || s == "active" { if (!o) { o = 1; on = n; osha = sha } }
    s == "merged" || s == "completed" { if (!m) { m = 1; mn = n; msha = sha } }
    s == "closed" || s == "abandoned" { if (!c) { c = 1; cn = n; csha = sha } }
    END {
      if (o) print "open #" on " " osha
      else if (m) print "merged #" mn " " msha
      else if (c) print "closed #" cn " " csha
      else print "none"
    }
  '
}

case "$op" in
  signed_in)
    resolve
    if "${platform}_signed_in"; then echo yes; else echo no; fi
    ;;
  open_prs)
    override=$(setting pr_list_command)
    if [ -n "$override" ]; then run pr_list_command norm_open_prs sh -c "$override"; exit 0; fi
    resolve; need_signed_in
    run "$list_label" norm_open_prs "${platform}_open_prs"
    ;;
  pr_state)
    branch=$1
    override=$(setting pr_state_command)
    if [ -n "$override" ]; then
      run pr_state_command cat env PR_BRANCH="$branch" sh -c "$override"; exit 0
    fi
    resolve; need_signed_in
    "${platform}_pr_state" "$branch" || exit 3
    ;;
  create)
    base=$1 head=$2 title=$3 body=$4
    override=$(setting pr_command)
    if [ -n "$override" ]; then
      # Placeholders become quoted variables, so a title with quotes or $ is passed safely.
      cmd=$(printf '%s\n' "$override" | sed \
        -e 's/"<title>"/<title>/g' -e 's/"<file>"/<file>/g' -e 's/"<base>"/<base>/g' \
        -e 's/<title>/"$PR_TITLE"/g' -e 's/<file>/"$PR_FILE"/g' -e 's/<base>/"$PR_BASE"/g')
      run pr_command cat env PR_TITLE="$title" PR_FILE="$body" PR_BASE="$base" sh -c "$cmd"; exit 0
    fi
    resolve
    run "$create_label" cat "${platform}_create" "$base" "$head" "$title" "$body"
    ;;
  ci_checks)
    pr=$1
    override=$(setting ci_command)
    if [ -n "$override" ]; then
      run ci_command norm_ci_checks env PR_NUMBER="$pr" sh -c "$override"; exit 0
    fi
    resolve; need_signed_in
    rows=$(mktemp)
    "${platform}_ci_checks" "$pr" > "$rows" || { cat "$rows"; rm -f "$rows"; exit 3; }
    norm_ci_checks < "$rows"; rm -f "$rows"
    ;;
  pr_edit)
    pr=$1 body=$2
    override=$(setting pr_edit_command)
    if [ -n "$override" ]; then
      run pr_edit_command cat env PR_NUMBER="$pr" PR_FILE="$body" sh -c "$override"; exit 0
    fi
    resolve; need_signed_in
    run "$edit_label" cat "${platform}_pr_edit" "$pr" "$body"
    ;;
  ci_log)
    resolve; need_signed_in
    case "$platform" in
      azure) fail "no log on azure" ;;
      *) "${platform}_ci_log" "$1" ;;
    esac
    ;;
esac
