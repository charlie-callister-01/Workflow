#!/bin/sh
# platform: the one place that calls gh (github) or az repos (azure) for a project's PRs.
# Called, not sourced; callers read stdout and the exit code. See README.md.
#
# Usage:
#   sh platform.sh <path> signed_in                                  prints yes or no
#   sh platform.sh <path> open_prs                                   prints "<number><TAB><title><TAB><branch>" rows
#   sh platform.sh <path> pr_state <branch>                          prints "<open|merged|closed> #<n> <head-sha>" or "none"
#   sh platform.sh <path> create <base> <head> <title> <body-file>   prints the PR's URL or id (the first line with a URL, else the first line)
#   sh platform.sh <path> ci_checks <pr>                             prints "<pass|fail|pending><TAB><name><TAB><link>" rows (none = no checks yet)
#   sh platform.sh <path> ci_log <link>                              prints the last 30 lines of the failing run's log
#   sh platform.sh <path> pr_edit <pr> <body-file>                   replaces the PR's body with the file; prints what the CLI prints
#   sh platform.sh <path> pr_automerge <pr> <method>                 turns on auto-merge (method: squash, merge or rebase); prints "set"
# Exit codes: 0 done; 2 usage error; 3 platform problem (stdout: one "? (<why>)" line).
# Operations run in the project folder. Each operation is one line of the table below; a setting
# named in its override column replaces the adapter (see README.md for the environment names).
# Needs POSIX sh, awk and sed.

set -u

usage() {
  echo "usage: sh platform.sh <path> signed_in | open_prs | pr_state <branch> | create <base> <head> <title> <body-file> | ci_checks <pr> | ci_log <link> | pr_edit <pr> <body-file> | pr_automerge <pr> <method>" >&2
  exit 2
}
fail() { echo "? ($*)"; exit 3; }

# --- the table: one line per operation ----------------------------------------------------
# operation | argument count | override setting | environment names (NAME=argument number) |
# placeholders (word=NAME) | filter (normalises, adapter and override output alike) |
# check (judges the filtered answer) | needs sign-in | gh label | az label
# "-" is empty. The labels name the CLI call in "? (<label> failed: ...)" lines.
table='
signed_in|0|-|-|-|cat|cat|no|gh auth status|az account show
open_prs|0|pr_list_command|-|-|norm_open_prs|check_open_prs|yes|gh pr list|az repos pr list
pr_state|1|pr_state_command|PR_BRANCH=1|-|cat|check_pr_state|yes|gh pr list|az repos pr list
create|4|pr_command|PR_BASE=1 PR_TITLE=3 PR_FILE=4|title=PR_TITLE file=PR_FILE base=PR_BASE|pick_create|check_create|yes|gh pr create|az repos pr create
ci_checks|1|ci_command|PR_NUMBER=1|-|norm_ci_checks|check_ci_checks|yes|gh pr checks|az repos pr policy list
ci_log|1|ci_log_command|PR_CHECK_LINK=1|-|last30|cat|yes|gh run view|az ci log
pr_edit|2|pr_edit_command|PR_NUMBER=1 PR_FILE=2|-|cat|cat|yes|gh pr edit|az repos pr update
pr_automerge|2|pr_automerge_command|PR_NUMBER=1 PR_METHOD=2|-|say_set|check_set|yes|gh pr merge|az repos pr update
'

[ $# -ge 2 ] || usage
repo=$1 op=$2; shift 2
entry=$(printf '%s\n' "$table" | awk -F '|' -v op="$op" '$1 == op')
[ -n "$entry" ] || usage
IFS='|' read -r _ nargs ovr_setting envs placeholders filter check signin label_gh label_az <<EOF
$entry
EOF
[ "$ovr_setting" != - ] || ovr_setting=
[ "$envs" != - ] || envs=
[ "$placeholders" != - ] || placeholders=
[ $# -eq "$nargs" ] || usage
[ -d "$repo" ] || usage
repo=$(cd "$repo" && pwd)
cd "$repo" || usage

settings_sh="$(cd "$(dirname "$0")" && pwd)/../settings/settings.sh"
[ -f "$settings_sh" ] || fail "settings module not found: $settings_sh"

first_line() { awk 'NF { sub(/\r$/, ""); print; exit }' "$1"; }

# One call to the settings module reads the platform and the override (checked there); a refusal is exit 3.
settings_err=$(mktemp) || fail "no temp file"
if [ -n "$ovr_setting" ]; then
  both=$(sh "$settings_sh" "$repo" get platform "$ovr_setting" 2> "$settings_err") || fail "$(first_line "$settings_err")"
  platform=$(printf '%s\n' "$both" | sed -n 's/^platform: \{0,1\}//p')
  override=$(printf '%s\n' "$both" | sed -n "s/^$ovr_setting: \{0,1\}//p")
else
  platform=$(sh "$settings_sh" "$repo" get platform 2> "$settings_err") || fail "$(first_line "$settings_err")"
  override=
fi
rm -f "$settings_err"


# Sets $platform (github or azure) and $cli, or fails with exit 3.
resolve() {
  [ -f "$repo/docs/agents/workflow-settings.md" ] || fail "no docs/agents/workflow-settings.md"
  case "$platform" in
    "") fail "no platform: line in workflow-settings.md" ;;
    github) cli=gh ;;
    azure) cli=az ;;
    *) fail "unknown platform: $platform" ;;
  esac
  command -v "$cli" >/dev/null 2>&1 || fail "$cli not installed"
}

# --- output filters (named in the table) ---------------------------------------------------
last30() { tail -n 30; }
# pr_automerge: the CLI's own words are dropped; success is the one word "set".
say_set() { cat > /dev/null; echo set; }

# ci_checks rows: state words of both platforms become pass, fail or pending; a 2-field row (status, name) gets an empty link.
norm_ci_checks() {
  awk -F '\t' '
    { sub(/\r$/, "") } NF == 0 { next }
    NF == 2 { $3 = "" }
    NF != 3 { print; next }
    { s = tolower($1)
      if (s ~ /^(success|skipped|skipping|neutral|stale|approved|notapplicable|pass)$/) w = "pass"
      else if (s ~ /^(failure|error|cancelled|canceled|timed_out|action_required|startup_failure|rejected|expired|broken|fail)$/) w = "fail"
      else w = "pending"
      print w "\t" $2 "\t" $3 }'
}

# open_prs rows: "number<TAB>title<TAB>branch" (the first three fields of a row with three or more), refs/heads/ stripped (here, once); other lines pass as-is.
norm_open_prs() {
  awk -F '\t' '{ sub(/\r$/, "") } NF == 0 { next } NF >= 3 { sub(/^refs\/heads\//, "", $3); print $1 "\t" $2 "\t" $3; next } { print }'
}

# --- output checks (named in the table): read the filtered answer, return 1 when it is malformed ---
check_pr_state() {
  awk '{ sub(/\r$/, "") } NR == 1 && ($0 == "none" || $0 ~ /^(open|merged|closed) #[0-9]+ [^ ]+$/) { ok = 1 } END { exit !(ok && NR == 1) }'
}
check_set() { awk '{ sub(/\r$/, "") } NR == 1 && $0 == "set" { ok = 1 } END { exit !(ok && NR == 1) }'; }
check_open_prs() {
  awk -F '\t' '{ sub(/\r$/, "") } !($1 ~ /^[0-9]+$/ && NF == 3 && $3 != "") { bad = 1 } END { exit bad }'
}
check_ci_checks() {
  awk -F '\t' '{ sub(/\r$/, "") } !(NF == 3 && $1 ~ /^(pass|fail|pending)$/ && $2 != "") { bad = 1 } END { exit bad }'
}
# create has side effects: the PR exists once the CLI exits 0, so only "no answer at all" fails.
check_create() {
  awk 'NF { n++ } END { exit !n }'
}
# create answer: the first line holding a URL, else the first non-empty line (azure's pr_command prints several).
pick_create() {
  awk '{ sub(/\r$/, "") } NF == 0 { next } !f { f = $0 } !u && index($0, "://") { u = $0 } END { if (u != "") print u; else if (f != "") print f }'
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

# --- adapters: <platform>_<op> -------------------------------------------------------------
# They call gh or az and turn platform words into normalised ones. A CLI failure is a non-zero
# exit with the reason on stderr; the runner words it. A refusal (nothing to ask the CLI) is
# exit 3 with one "? (<why>)" line on stdout, which the runner passes through.

# --- github
github_signed_in() { if gh auth status >/dev/null 2>&1; then echo yes; else echo no; fi; }
github_open_prs() { gh pr list --state open --json number,title,headRefName --jq '.[] | [.number,.title,.headRefName] | @tsv'; }
# github_branch_prs <branch>: "number<TAB>state<TAB>head-sha" rows, newest first, every state.
github_branch_prs() { gh pr list --head "$1" --state all --json number,state,headRefOid --jq '.[] | [.number,.state,.headRefOid] | @tsv'; }
github_pr_state() {
  rows=$(github_branch_prs "$1") || return 1
  printf '%s\n' "$rows" | norm_pr_state
}
# github_create <base> <head> <title> <body-file>
github_create() { gh pr create --base "$1" --head "$2" --title "$3" --body-file "$4"; }
# github_pr_edit <pr> <body-file>
github_pr_edit() { gh pr edit "$1" --body-file "$2"; }
# github_ci_checks <pr>: "state<TAB>name<TAB>link" rows in gh's words. gh exits non-zero while checks
# are pending or failed (rows still print), and when there are none ("no checks reported": no rows).
github_ci_checks() {
  rows_f=$(mktemp) err_f=$(mktemp)
  gh pr checks "$1" --json name,state,link --jq '.[] | [.state,.name,.link] | @tsv' > "$rows_f" 2> "$err_f"
  code=$?
  if [ -s "$rows_f" ] || [ $code -eq 0 ] || grep -qi "no checks" "$err_f"; then
    cat "$rows_f"; rm -f "$rows_f" "$err_f"; return 0
  fi
  cat "$err_f" >&2; rm -f "$rows_f" "$err_f"; return 1
}
# github_ci_log <link>: the run id comes from the link (.../runs/<id>/...).
github_ci_log() {
  id=$(printf '%s\n' "$1" | sed -n 's|.*/runs/\([0-9][0-9]*\).*|\1|p')
  [ -n "$id" ] || { echo "? (no run id in link: $1)"; return 3; }
  gh run view "$id" --log-failed
}

# github_pr_automerge <pr> <method>: method is squash, merge or rebase.
github_pr_automerge() {
  case "$2" in squash|merge|rebase) ;; *) echo "? (unknown merge method: $2)"; return 3 ;; esac
  gh pr merge "$1" --auto "--$2"
}

# --- azure
azure_signed_in() { if az account show >/dev/null 2>&1; then echo yes; else echo no; fi; }
azure_open_prs() { az repos pr list --status active --query '[].[pullRequestId,title,sourceRefName]' --output tsv; }
# azure_branch_prs <branch>: "number<TAB>status" rows. The head sha is read per PR (azure_head_sha).
azure_branch_prs() { az repos pr list --source-branch "$1" --status all --query '[].[pullRequestId,status]' --output tsv; }
# azure_head_sha <pr-number>: the PR's source commit, empty when unknown.
azure_head_sha() { az repos pr show --id "$1" --query lastMergeSourceCommit.commitId --output tsv 2>/dev/null; }
# azure_pr_state <branch>: the state line, with the picked PR's head sha filled in (rows carry none).
azure_pr_state() {
  rows=$(azure_branch_prs "$1") || return 1
  state=$(printf '%s\n' "$rows" | norm_pr_state)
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
# azure_pr_edit <pr> <body-file>
azure_pr_edit() { az repos pr update --id "$1" --description "$(cat "$2")" --query pullRequestId --output tsv; }
# azure_ci_checks <pr>: the PR's build policies as "status<TAB>name<TAB>build-url" rows (azure words).
azure_ci_checks() {
  base=$(az repos pr show --id "$1" --query repository.webUrl --output tsv 2>/dev/null)
  base=$(printf '%s\n' "$base" | sed 's|/_git/.*||')
  raw=$(az repos pr policy list --id "$1" \
    --query "[?configuration.type.displayName=='Build'].[status,configuration.settings.displayName,context.buildId]" \
    --output tsv) || return 1
  printf '%s\n' "$raw" | awk -F '\t' -v base="$base" '
    { sub(/\r$/, "") } NF == 0 { next }
    { n = ($2 == "" || $2 == "None") ? "build" : $2
      l = ($3 == "" || $3 == "None" || base == "") ? "" : base "/_build/results?buildId=" $3
      print $1 "\t" n "\t" l }'
}
# azure_pr_automerge <pr> <method>: auto-complete; `az repos pr update` only has --squash true|false
# (squash, or the repo's default merge), so rebase is refused.
azure_pr_automerge() {
  case "$2" in
    squash) az repos pr update --id "$1" --auto-complete true --squash true --output none ;;
    merge) az repos pr update --id "$1" --auto-complete true --squash false --output none ;;
    rebase) echo "? (azure auto-complete cannot rebase: az repos pr update has only --squash true|false)"; return 3 ;;
    *) echo "? (unknown merge method: $2)"; return 3 ;;
  esac
}
azure_ci_log() { echo "? (no log on azure)"; return 3; }

# --- overrides -----------------------------------------------------------------------------
# override_exec <command> <argument>...: runs the setting's command with the table's environment
# names set (and its placeholders turned into quoted variables), in a subshell.
override_exec() (
  cmd=$1; shift
  for pair in $placeholders; do
    w=${pair%%=*} n=${pair#*=}
    cmd=$(printf '%s\n' "$cmd" | sed -e "s/\"<$w>\"/<$w>/g" -e "s/<$w>/\"\$$n\"/g")
  done
  for pair in $envs; do
    n=${pair%%=*} i=${pair#*=}
    eval "v=\${$i}"
    export "$n=$v"
  done
  sh -c "$cmd"
)

# --- the runner ----------------------------------------------------------------------------
# run <label> <command...>: runs it; on success prints its stdout through the table's filter and
# check; on failure exits 3 with "? (<label> failed: <first error line>)", or passes on the
# "? (...)" line of a refusal (exit 3 with a "? (" line on stdout).
run() {
  label=$1; shift
  out=$(mktemp) err=$(mktemp)
  "$@" > "$out" 2> "$err"
  code=$?
  if [ $code -eq 0 ]; then
    tr -d '\r' < "$out" > "$err"
    "$filter" < "$err" > "$out"
    if ! "$check" < "$out" > /dev/null; then
      seen=$(first_line "$out" | cut -c1-60)
      rm -f "$out" "$err"
      fail "$label printed: ${seen:-nothing}"
    fi
    cat "$out"
    rm -f "$out" "$err"
    exit 0
  fi
  if [ $code -eq 3 ] && grep -q '^? (' "$out"; then
    grep -m1 '^? (' "$out" | tr -d '\r'; rm -f "$out" "$err"; exit 3
  fi
  why=$(first_line "$err")
  rm -f "$out" "$err"
  fail "$label failed${why:+: $why}"
}

# Order: usage (above), override, platform, sign-in, adapter or override, check, print or "?".
if [ -n "$override" ]; then
  run "$ovr_setting" override_exec "$override" "$@"
fi
resolve
if [ "$signin" = yes ] && [ "$("${platform}_signed_in")" != yes ]; then fail "$cli not signed in"; fi
eval "label=\$label_$cli"
run "$label" "${platform}_$op" "$@"
