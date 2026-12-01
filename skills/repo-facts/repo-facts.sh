#!/bin/sh
# repo-facts: ask git and the platform about one repo, the session project.
# See README.md for the interface, the summary lines and the failure rules.
#
# Usage:
#   sh repo-facts.sh <path> [summary] [--no-fetch]
#   sh repo-facts.sh <path> default-branch
#   sh repo-facts.sh <path> prs
#   sh repo-facts.sh <path> pr-create --title <t> --body-file <f>    (the only command that writes)
# Exit codes: 0 done (a platform or fetch problem is a line in the output, not a failure);
#             1 not a git repo, no default branch, or pr-create failed; 2 usage error.
# Needs POSIX sh, git, awk and sed (Git for Windows ships all of them).

set -u

usage() {
  echo "usage: sh repo-facts.sh <path> [summary [--no-fetch] | default-branch | prs | pr-create --title <t> --body-file <f>]" >&2
  exit 2
}

die() { echo "repo-facts: $*" >&2; exit 1; }

[ $# -ge 1 ] || usage
case "$1" in -*) usage ;; esac
arg_path=$1; shift
cmd=summary
case "${1:-}" in summary|default-branch|prs|pr-create) cmd=$1; shift ;; esac

fetch=yes title= body= have_title= have_body=
while [ $# -gt 0 ]; do
  case "$1" in
    --no-fetch) [ "$cmd" = summary ] || usage; fetch=no ;;
    --title) [ "$cmd" = pr-create ] && [ $# -ge 2 ] || usage; title=$2; have_title=1; shift ;;
    --body-file) [ "$cmd" = pr-create ] && [ $# -ge 2 ] || usage; body=$2; have_body=1; shift ;;
    *) usage ;;
  esac
  shift
done
if [ "$cmd" = pr-create ]; then
  [ -n "$have_title" ] && [ -n "$have_body" ] || usage
  [ -n "$title" ] || die "pr-create: --title is empty"
  [ -f "$body" ] || die "pr-create: body file not found: $body"
  case "$body" in /*|[A-Za-z]:*) ;; *) body="$(pwd)/$body" ;; esac
fi

[ -d "$arg_path" ] || die "not a folder: $arg_path"
repo=$(git -C "$arg_path" rev-parse --show-toplevel 2>/dev/null) || die "not a git repo: $arg_path"
g() { git -C "$repo" "$@"; }

settings_file="$repo/docs/agents/workflow-settings.md"

# One value from the settings file: a "- key: value" line. A value in backticks is taken
# between the first and last backtick; otherwise a trailing "  # comment" is dropped.
setting() {
  [ -f "$settings_file" ] || return 0
  awk -v key="$1" '
    { line = $0; sub(/\r$/, "", line); sub(/^[-*] +/, "", line) }
    index(line, key ":") == 1 {
      v = substr(line, length(key) + 2); sub(/^[ \t]+/, "", v)
      if (substr(v, 1, 1) == "`") { v = substr(v, 2); sub(/`[^`]*$/, "", v) }
      else { sub(/[ \t]+#.*$/, "", v); sub(/[ \t]+$/, "", v) }
      print v; exit
    }
  ' "$settings_file"
}

has_ref() { g show-ref --verify --quiet "$1"; }

# The default branch: origin/HEAD, else main, else master (remote-tracking or local).
# The settings file's main_branch never chooses it.
default_branch() {
  b=$(g symbolic-ref --short -q refs/remotes/origin/HEAD 2>/dev/null) && [ -n "$b" ] && { echo "${b#origin/}"; return 0; }
  for c in main master; do
    if has_ref "refs/remotes/origin/$c" || has_ref "refs/heads/$c"; then echo "$c"; return 0; fi
  done
  return 1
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

prs() {
  out=$(mktemp) err=$(mktemp)
  override=$(setting pr_list_command)
  if [ -n "$override" ]; then
    if (cd "$repo" && sh -c "$override") > "$out" 2> "$err"; then format_prs < "$out"
    else echo "prs: ? (pr_list_command failed: $(first_line "$err"))"; fi
  elif [ ! -f "$settings_file" ]; then
    echo "prs: ? (no docs/agents/workflow-settings.md)"
  else
    platform=$(setting platform)
    case "$platform" in
      "") echo "prs: ? (no platform: line in workflow-settings.md)" ;;
      github)
        if ! command -v gh >/dev/null 2>&1; then echo "prs: ? (gh not installed)"
        elif ! (cd "$repo" && gh auth status) >/dev/null 2>&1; then echo "prs: ? (gh not signed in)"
        elif (cd "$repo" && gh pr list --state open --json number,title,headRefName --jq '.[] | [.number,.title,.headRefName] | @tsv') > "$out" 2> "$err"; then
          format_prs < "$out"
        else echo "prs: ? (gh pr list failed: $(first_line "$err"))"; fi ;;
      azure)
        if ! command -v az >/dev/null 2>&1; then echo "prs: ? (az not installed)"
        elif ! az account show >/dev/null 2>&1; then echo "prs: ? (az not signed in)"
        elif (cd "$repo" && az repos pr list --status active --query '[].[pullRequestId,title,sourceRefName]' --output tsv) > "$out" 2> "$err"; then
          format_prs < "$out"
        else echo "prs: ? (az repos pr list failed: $(first_line "$err"))"; fi ;;
      *) echo "prs: ? (unknown platform: $platform)" ;;
    esac
  fi
  rm -f "$out" "$err"
}

pr_create() {
  base=$(default_branch) || die "pr-create: no default branch (no origin/HEAD, main or master)"
  head=$(g symbolic-ref --short -q HEAD) || die "pr-create: HEAD is detached; check out a branch first"
  [ "$head" != "$base" ] || die "pr-create: on $base; branch first"
  override=$(setting pr_command)
  if [ -n "$override" ]; then
    # Placeholders become quoted variables, so a title with quotes or $ is passed safely.
    run=$(printf '%s\n' "$override" | sed -e 's/"<title>"/<title>/g' -e 's/"<file>"/<file>/g' \
      -e 's/<title>/"$PR_TITLE"/g' -e 's/<file>/"$PR_FILE"/g')
    (cd "$repo" && PR_TITLE=$title PR_FILE=$body sh -c "$run") || die "pr-create: pr_command failed"
    return 0
  fi
  [ -f "$settings_file" ] || die "pr-create: no docs/agents/workflow-settings.md in $repo"
  platform=$(setting platform)
  case "$platform" in
    "") die "pr-create: no platform: line in workflow-settings.md" ;;
    github)
      command -v gh >/dev/null 2>&1 || die "pr-create: gh not installed"
      (cd "$repo" && gh pr create --base "$base" --head "$head" --title "$title" --body-file "$body") || die "pr-create: gh pr create failed" ;;
    azure)
      command -v az >/dev/null 2>&1 || die "pr-create: az not installed"
      (cd "$repo" && az repos pr create --source-branch "$head" --target-branch "$base" --title "$title" \
        --description "$(cat "$body")" --query pullRequestId --output tsv) || die "pr-create: az repos pr create failed" ;;
    *) die "pr-create: unknown platform: $platform" ;;
  esac
}

summary() {
  remote=$(g remote get-url origin 2>/dev/null) || remote=
  fetch_line=
  if [ "$fetch" = yes ] && [ -n "$remote" ]; then
    ferr=$(mktemp)
    g fetch --quiet origin 2> "$ferr" || fetch_line="fetch: failed ($(first_line "$ferr"))"
    rm -f "$ferr"
  fi
  branch=$(g symbolic-ref --short -q HEAD) || branch="(detached)"
  main=$(default_branch) || main=-
  behind='?' ahead='?'
  if [ "$main" != - ] && has_ref "refs/remotes/origin/$main" && g rev-parse -q --verify HEAD >/dev/null; then
    set -- $(g rev-list --left-right --count "origin/$main...HEAD")
    behind=$1 ahead=$2
  fi
  dirty=$(g status --porcelain | awk 'END { print NR }')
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
  said=$(setting main_branch)
  if [ -n "$said" ] && [ "$said" != "$main" ]; then
    echo "note: workflow-settings.md says main_branch: $said; git says $main (git wins)"
  fi
  prs
}

case "$cmd" in
  summary) summary ;;
  default-branch) default_branch || die "no default branch (no origin/HEAD, main or master)" ;;
  prs) prs ;;
  pr-create) pr_create ;;
esac
