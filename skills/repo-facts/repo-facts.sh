#!/bin/sh
# repo-facts: ask git and the platform about one repo, the session project.
# See README.md for the interface, the summary lines and the failure rules.
#
# Usage:
#   sh repo-facts.sh <path> [summary] [--no-fetch]
#   sh repo-facts.sh <path> default-branch
#   sh repo-facts.sh <path> prs
#   sh repo-facts.sh <path> track [--small]
#   sh repo-facts.sh <path> pr [--no-fetch]
#   sh repo-facts.sh <path> pr-create --title <t> --body-file <f>    (the only command that writes)
# Exit codes: 0 done (a platform or fetch problem is a line in the output, not a failure);
#             1 not a git repo, no default branch, or pr-create failed; 2 usage error.
# Needs POSIX sh, git, awk and sed (Git for Windows ships all of them).

# No set -e: a failing git or platform call is reported as a line (decision 2), not an exit.
set -u

usage() {
  echo "usage: sh repo-facts.sh <path> [summary [--no-fetch] | default-branch | prs | track [--small] | pr [--no-fetch] | pr-create --title <t> --body-file <f>]" >&2
  exit 2
}

die() { echo "repo-facts: $*" >&2; exit 1; }

[ $# -ge 1 ] || usage
case "$1" in -*) usage ;; esac
arg_path=$1; shift

small= cmd= fetch=yes no_fetch= title= body= have_title= have_body=
while [ $# -gt 0 ]; do
  case "$1" in
    summary|default-branch|prs|track|pr|pr-create) [ -z "$cmd" ] || usage; cmd=$1 ;;
    --no-fetch) no_fetch=1; fetch=no ;;
    --small) small=1 ;;
    --title) [ $# -ge 2 ] || usage; title=$2; have_title=1; shift ;;
    --body-file) [ $# -ge 2 ] || usage; body=$2; have_body=1; shift ;;
    *) usage ;;
  esac
  shift
done
cmd=${cmd:-summary}
[ -z "$no_fetch" ] || [ "$cmd" = summary ] || [ "$cmd" = pr ] || usage
[ -z "$small" ] || [ "$cmd" = track ] || usage
if [ "$cmd" = pr-create ]; then
  [ -n "$have_title" ] && [ -n "$have_body" ] || usage
  [ -n "$title" ] || die "pr-create: --title is empty"
  [ -f "$body" ] || die "pr-create: body file not found: $body"
  case "$body" in /*|[A-Za-z]:*) ;; *) body="$(pwd)/$body" ;; esac
else
  [ -z "$have_title$have_body" ] || usage
fi

[ -d "$arg_path" ] || die "not a folder: $arg_path"
repo=$(git -C "$arg_path" rev-parse --show-toplevel 2>/dev/null) || die "not a git repo: $arg_path"
g() { git -C "$repo" "$@"; }
in_repo() { (cd "$repo" && "$@"); }

settings_file="$repo/docs/agents/workflow-settings.md"   # existence only, for the wording of messages
settings_sh="$(cd "$(dirname "$0")" && pwd)/../settings/settings.sh"

# Every setting is read through the shared settings module (../settings), one value per call.
# A missing module is an installation fault, not a session problem: stop with exit 1 (every command,
# default-branch included: it asks policy.sh).
policy_sh="$(cd "$(dirname "$0")" && pwd)/../settings/policy.sh"
for module_file in "$settings_sh" "$policy_sh"; do
  [ -f "$module_file" ] || die "settings module not found: $module_file (install skills/settings next to skills/repo-facts)"
done
setting() { sh "$settings_sh" "$repo" get "$1"; }

has_ref() { g show-ref --verify --quiet "$1"; }

# The default branch is the policy module's guarded branch (origin/HEAD, else the main_branch
# setting if that branch exists, else main, else master). Prints it, or returns 1 when none is found;
# policy.sh's stderr then says why (the one wording of "no main branch found").
default_branch() { sh "$policy_sh" "$repo" guarded-branch; }

# Choose the platform adapter once. Sets $platform (github or azure), $cli and the two labels, or
# $why and returns 1. With "signed-in" it also checks the CLI is signed in (the read commands
# do; pr-create lets the CLI report its own failure). Adapter operations are then the functions
# <platform>_open_prs, <platform>_branch_prs and <platform>_create, called as "${platform}_...".
resolve_platform() { # resolve_platform [signed-in]
  why= platform= cli= list_label= create_label=
  [ -f "$settings_file" ] || { why="no docs/agents/workflow-settings.md"; return 1; }
  platform=$(setting platform)
  case "$platform" in
    "") why="no platform: line in workflow-settings.md" ;;
    github) cli=gh list_label="gh pr list" create_label="gh pr create" ;;
    azure) cli=az list_label="az repos pr list" create_label="az repos pr create" ;;
    *) why="unknown platform: $platform" ;;
  esac
  [ -z "$why" ] || return 1
  command -v "$cli" >/dev/null 2>&1 || { why="$cli not installed"; return 1; }
  [ "${1:-}" = signed-in ] || return 0
  in_repo "${platform}_signed_in" || { why="$cli not signed in"; return 1; }
}

# The adapters: each holds only the CLI call. They run in the project folder.
github_signed_in() { gh auth status >/dev/null 2>&1; }
github_open_prs() { gh pr list --state open --json number,title,headRefName --jq '.[] | [.number,.title,.headRefName] | @tsv'; }
github_branch_prs() { gh pr list --head "$branch" --state all --json number,state --jq '.[] | [.number,.state] | @tsv'; }
github_create() { gh pr create --base "$base" --head "$head" --title "$title" --body-file "$body"; }

azure_signed_in() { az account show >/dev/null 2>&1; }
azure_open_prs() { az repos pr list --status active --query '[].[pullRequestId,title,sourceRefName]' --output tsv; }
azure_branch_prs() { az repos pr list --source-branch "$branch" --status all --query '[].[pullRequestId,status]' --output tsv; }
azure_create() {
  az repos pr create --source-branch "$head" --target-branch "$base" --title "$title" \
    --description "$(cat "$body")" --query pullRequestId --output tsv
}

# PRs as "prs: <n>" plus one "pr: #<n> <title> (<branch>)" line each, or "prs: ? (<why>)".
# Tab-separated "number title branch" rows are formatted; any other line is passed on as-is.
format_prs() {
  awk -F '\t' '
    { sub(/\r$/, "") }
    NF == 0 { next }
    NF >= 3 { b = $3; sub(/^refs\/heads\//, "", b); rows[++n] = "pr: #" $1 " " $2 " (" b ")"; next }
    { rows[++n] = "pr: " $0 }
    END { print "prs: " n + 0; for (i = 1; i <= n; i++) print rows[i] }
  '
}

first_line() { awk 'NF { sub(/\r$/, ""); print; exit }' "$1"; }

# Run one listing command in the project folder and print the lines <formatter> makes of its
# output, or "<name>: ? (<label> failed: <first error line>)".
run_listing() { # run_listing <name> <label> <formatter> <command...>
  name=$1 label=$2 formatter=$3; shift 3
  out=$(mktemp) err=$(mktemp)
  if in_repo "$@" > "$out" 2> "$err"; then "$formatter" < "$out"
  else echo "$name: ? ($label failed: $(first_line "$err"))"; fi
  rm -f "$out" "$err"
}

prs() {
  override=$(setting pr_list_command)
  if [ -n "$override" ]; then run_listing prs pr_list_command format_prs sh -c "$override"; return; fi
  resolve_platform signed-in || { echo "prs: ? ($why)"; return; }
  run_listing prs "$list_label" format_prs "${platform}_open_prs"
}

# The current branch's PR from "number<TAB>state" rows, newest first: the first open one,
# else the first merged one, else none. Closed or abandoned PRs count as none.
format_pr_state() {
  awk -F '\t' '
    { sub(/\r$/, ""); s = tolower($2) }
    s == "open" || s == "active" { if (!open) open = $1 }
    s == "merged" || s == "completed" { if (!merged) merged = $1 }
    END {
      if (open) print "pr_state: open #" open
      else if (merged) print "pr_state: merged #" merged
      else print "pr_state: none"
    }
  '
}

# "pr_state: open #<n> | merged #<n> | none", or "pr_state: ? (<why>)". Always the adapter:
# pr_list_command overrides prs only.
pr_state() {
  [ "$branch" != "(detached)" ] || { echo "pr_state: ? (HEAD is detached)"; return; }
  resolve_platform signed-in || { echo "pr_state: ? ($why)"; return; }
  run_listing pr_state "$list_label" format_pr_state "${platform}_branch_prs"
}

pr_create() {
  base=$(default_branch) || exit 1
  head=$(g symbolic-ref --short -q HEAD) || die "pr-create: HEAD is detached; check out a branch first"
  [ "$head" != "$base" ] || die "pr-create: on $base; branch first"
  override=$(setting pr_command)
  if [ -n "$override" ]; then
    # Placeholders become quoted variables, so a title with quotes or $ is passed safely.
    run=$(printf '%s\n' "$override" | sed \
      -e 's/"<title>"/<title>/g' -e 's/"<file>"/<file>/g' -e 's/"<base>"/<base>/g' \
      -e 's/<title>/"$PR_TITLE"/g' -e 's/<file>/"$PR_FILE"/g' -e 's/<base>/"$PR_BASE"/g')
    (cd "$repo" && PR_TITLE=$title PR_FILE=$body PR_BASE=$base sh -c "$run") || die "pr-create: pr_command failed"
    return 0
  fi
  resolve_platform || die "pr-create: $why"
  in_repo "${platform}_create" || die "pr-create: $create_label failed"
}

# Print the two track lines: "track: <track>" and "why: <why>".
say_track() { echo "track: $1"; echo "why: $2"; }

# The PR track from the branch's committed diff against origin/<main_branch>: two lines,
# "track: <fast|notes|code-fast|detail|none|?>" and "why: <reason>". Read-only, no fetch.
track() {
  tmain=$(default_branch) || exit 1
  forced=$(setting pr.track)
  case "$forced" in
    "") ;;
    fast|notes|code-fast|detail) say_track "$forced" "forced by pr.track"; return ;;
    *) say_track "?" "pr.track is '$forced' (want fast, notes, code-fast or detail)"; return ;;
  esac
  has_ref "refs/remotes/origin/$tmain" || { say_track "?" "no origin/$tmain"; return; }
  files=$(g diff --no-renames --name-only "origin/$tmain...HEAD" 2>/dev/null) || { say_track "?" "git diff against origin/$tmain failed"; return; }
  [ -n "$files" ] || { say_track none "no changes against origin/$tmain"; return; }
  pattern=$(setting code_pattern)
  codefile=
  if [ -n "$pattern" ]; then
    matches=$(printf '%s\n' "$files" | grep -E -e "$pattern" 2>/dev/null)
    [ $? -ne 2 ] || { say_track "?" "code_pattern is not a valid regex: $pattern"; return; }
    codefile=$(printf '%s\n' "$matches" | head -n 1)
  fi
  if [ -n "$codefile" ]; then
    max=$(setting pr.fast_code_max_lines)
    case "$max" in ""|*[!0-9]*) say_track "?" "pr.fast_code_max_lines is '$max' (want a number)"; return ;; esac
    lines=$(g diff --no-renames --numstat "origin/$tmain...HEAD" | awk '{ if ($1 != "-") n += $1; if ($2 != "-") n += $2 } END { print n + 0 }')
    if [ -n "$small" ]; then say_track code-fast "code, --small"
    elif [ "$lines" -lt "$max" ]; then say_track code-fast "code, $lines lines < $max"
    else say_track detail "code, $lines lines >= $max"; fi
    return
  fi
  set -f   # the notes paths are words, never globs
  notes_hit= notes_path=
  for p in $(setting pr.track.notes_paths); do
    hit=$(printf '%s\n' "$files" | awk -v p="$p" 'index($0, p) == 1 { print; exit }')
    if [ -n "$hit" ]; then notes_hit=$hit notes_path=$p; break; fi
  done
  set +f
  if [ -n "$notes_hit" ]; then say_track notes "docs only, $notes_hit is under $notes_path"; return; fi
  fast_why="docs only, no notes path"
  [ -n "$pattern" ] || fast_why="no code_pattern set, all changes counted as docs"
  say_track fast "$fast_why"
}

# Fetch origin unless --no-fetch or there is no remote. Sets $remote and $fetch_line
# (empty, or "fetch: failed (<why>)"). The one fetch rule, shared by summary and pr.
fetch_origin() {
  remote=$(g remote get-url origin 2>/dev/null) || remote=
  fetch_line=
  if [ "$fetch" = yes ] && [ -n "$remote" ]; then
    ferr=$(mktemp)
    g fetch --quiet origin 2> "$ferr" || fetch_line="fetch: failed ($(first_line "$ferr"))"
    rm -f "$ferr"
  fi
}

# Sets $branch (or "(detached)") and $dirty (changed-file count). Shared by summary and pr.
branch_and_dirty() {
  branch=$(g symbolic-ref --short -q HEAD) || branch="(detached)"
  dirty=$(g status --porcelain | awk 'END { print NR }')
}

# The lines /open-pr needs, in one call: branch, dirty, pushed, track, why, pr_state.
# Read-only; fetches like summary (--no-fetch skips). A fetch failure adds a fetch: line first.
pr() {
  default_branch >/dev/null || exit 1   # track would exit 1 too; do it before printing anything
  fetch_origin
  branch_and_dirty
  if ! g rev-parse -q --verify '@{upstream}' >/dev/null 2>&1; then pushed="no (no upstream)"
  else
    up_ahead=$(g rev-list --count '@{upstream}..HEAD')
    if [ "$up_ahead" = 0 ]; then pushed=yes; else pushed="no (ahead $up_ahead)"; fi
  fi
  [ -z "$fetch_line" ] || echo "$fetch_line"
  echo "branch: $branch"
  echo "dirty: $dirty"
  echo "pushed: $pushed"
  track
  pr_state
}

summary() {
  fetch_origin
  branch_and_dirty
  main=$(default_branch 2>/dev/null) || main=-
  behind='?' ahead='?'
  if [ "$main" != - ] && has_ref "refs/remotes/origin/$main" && g rev-parse -q --verify HEAD >/dev/null; then
    set -- $(g rev-list --left-right --count "origin/$main...HEAD")
    behind=$1 ahead=$2
  fi
  newer=-
  if tip=$(g log -1 --format=%ct 2>/dev/null); then
    newer=$(g for-each-ref --sort=-committerdate --format='%(committerdate:unix) %(refname)' refs/remotes |
      awk -v tip="$tip" -v own="refs/remotes/origin/$branch" '
        $2 ~ /\/HEAD$/ || $2 == own || $1 <= tip { next }
        { r = $2; sub(/^refs\/remotes\//, "", r); list = list (list ? ", " : "") r }
        END { print list ? list : "-" }')
  fi
  echo "project: $(basename "$repo")"
  echo "path: $repo"
  echo "remote: ${remote:--}"
  [ -z "$fetch_line" ] || echo "$fetch_line"
  echo "branch: $branch"
  echo "main_branch: $main"
  echo "behind: $behind"
  echo "ahead: $ahead"
  echo "dirty: $dirty"
  echo "newer_branches: $newer"
  settings_main=$(setting main_branch)
  if [ -n "$settings_main" ] && [ "$settings_main" != "$main" ]; then
    echo "main_branch_note: workflow-settings.md says main_branch: $settings_main; git says $main (git wins)"
  fi
  # core.hooksPath does not travel with a clone: say so when the repo has hooks it is not using.
  if [ -d "$repo/.githooks" ] && [ "$(g config core.hooksPath)" != .githooks ]; then echo "hooks: off"; fi
  pr_state
  prs
}

case "$cmd" in
  summary) summary ;;
  default-branch) default_branch || exit 1 ;;
  prs) prs ;;
  track) track ;;
  pr) pr ;;
  pr-create) pr_create ;;
esac
