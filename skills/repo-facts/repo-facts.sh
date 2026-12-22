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

# Every PR and CI call goes through the platform module (../platform): it picks github or azure,
# applies the pr_list_command, pr_state_command and pr_command overrides and prints normalised
# words. Exit 3 means a platform problem, with one "? (<why>)" line on stdout.
platform_sh="$(cd "$(dirname "$0")" && pwd)/../platform/platform.sh"
[ -f "$platform_sh" ] || die "platform module not found: $platform_sh (install skills/platform next to skills/repo-facts)"

# Run one module operation. On success the output is in $plat_out; on a platform problem $why holds
# the reason (the text inside "? (...)") and the return is 1.
plat() { # plat <op> [args...]
  plat_out=$(sh "$platform_sh" "$repo" "$@") && return 0
  case "$plat_out" in
    "? ("*) why=${plat_out#"? ("}; why=${why%")"} ;;   # exit 3: the one "? (<why>)" line
    *) why="platform module failed" ;;
  esac
  return 1
}

# PRs as "prs: <n>" plus one "pr: #<n> <title> (<branch>)" line each, or "prs: ? (<why>)".
# The module guarantees "number<TAB>title<TAB>branch" rows (branch already without refs/heads/).
format_prs() {
  awk -F '\t' '
    { sub(/\r$/, "") }
    NF == 0 { next }
    { rows[++n] = "pr: #" $1 " " $2 " (" $3 ")" }
    END { print "prs: " n + 0; for (i = 1; i <= n; i++) print rows[i] }
  '
}

first_line() { awk 'NF { sub(/\r$/, ""); print; exit }' "$1"; }

prs() {
  plat open_prs || { echo "prs: ? ($why)"; return; }
  printf '%s\n' "$plat_out" | format_prs
}

# "pr_state: open #<n> | merged #<n> | none", or "pr_state: ? (<why>)". The module answers
# "<open|merged|closed> #<n> <sha>" or none; a closed or abandoned PR counts as none here.
pr_state() {
  [ "$branch" != "(detached)" ] || { echo "pr_state: ? (HEAD is detached)"; return; }
  plat pr_state "$branch" || { echo "pr_state: ? ($why)"; return; }
  case "$plat_out" in
    open\ *|merged\ *) set -- $plat_out; echo "pr_state: $1 $2" ;;
    *) echo "pr_state: none" ;;
  esac
}

pr_create() {
  base=$(default_branch) || exit 1
  head=$(g symbolic-ref --short -q HEAD) || die "pr-create: HEAD is detached; check out a branch first"
  [ "$head" != "$base" ] || die "pr-create: on $base; branch first"
  plat create "$base" "$head" "$title" "$body" || die "pr-create: $why"
  [ -z "$plat_out" ] || printf '%s\n' "$plat_out"
}

# Print the two track lines: "track: <track>" and "why: <why>".
say_track() { echo "track: $1"; echo "why: $2"; }

# track_read <key>: the checked setting into $tr_v; when the settings module refuses (a bad value),
# prints "track: ?" with its reason and returns 1.
track_read() {
  tr_v=$(sh "$settings_sh" "$repo" get "$1" 2>&1) && return 0
  say_track "?" "$tr_v"; return 1
}

# The detail track's third line, "explainer: yes|no (<why>)", from the changed files in $files:
# yes when a code_pattern file outside pr.test_paths changed. A test path is a name glob matched on the
# file's base name, or, when it ends in "/", a directory prefix at any depth.
explainer_line() {
  pattern=$(setting code_pattern)
  tpaths=$(sh "$settings_sh" "$repo" get pr.test_paths) || { echo "explainer: ? ($tpaths)"; return; }
  code=
  if [ -n "$pattern" ]; then
    code=$(printf '%s\n' "$files" | grep -E -e "$pattern" 2>/dev/null)
    [ $? -ne 2 ] || { echo "explainer: ? (code_pattern is not a valid regex: $pattern)"; return; }
  fi
  [ -n "$code" ] || { echo "explainer: no (no code changes)"; return; }
  set -f   # the test paths are words, never globs
  hit=
  while IFS= read -r f; do
    is_test=
    for t in $tpaths; do
      case "$t" in
        */) case "/$f" in "/$t"*|*"/$t"*) is_test=1 ;; esac ;;
        *) case "${f##*/}" in $t) is_test=1 ;; esac ;;
      esac
      [ -z "$is_test" ] || break
    done
    if [ -z "$is_test" ]; then hit=$f; break; fi
  done <<EOF
$code
EOF
  set +f
  if [ -n "$hit" ]; then echo "explainer: yes ($hit is code, not a test file)"
  else echo "explainer: no (code changes are test files only)"; fi
}

# The PR track from the branch's committed diff against origin/<main_branch>: two lines,
# "track: <fast|notes|code-fast|detail|none|?>" and "why: <reason>". Read-only, no fetch.
track() {
  tmain=$(default_branch) || exit 1
  track_read pr.track || return 0; forced=$tr_v
  case "$forced" in
    "") ;;
    *) say_track "$forced" "forced by pr.track"
       if [ "$forced" = detail ] && has_ref "refs/remotes/origin/$tmain"; then
         files=$(g diff --no-renames --name-only "origin/$tmain...HEAD" 2>/dev/null); explainer_line
       fi
       return ;;
  esac
  has_ref "refs/remotes/origin/$tmain" || { say_track "?" "no origin/$tmain"; return; }
  files=$(g diff --no-renames --name-only "origin/$tmain...HEAD" 2>/dev/null) || { say_track "?" "git diff against origin/$tmain failed"; return; }
  [ -n "$files" ] || { say_track none "no changes against origin/$tmain"; return; }
  # Left out of every count: files in the project's distribute manifest (owned, reviewed in the
  # toolbox) and pure renames (R100, both paths) whose two paths sit on the same side of code_pattern;
  # a pure rename that crosses it counts as before. They become exclude pathspecs ($@) for the diffs below.
  # The manifest is read from the merge base, so the branch cannot exclude its own change by editing it.
  pattern=$(setting code_pattern)
  mbase=$(g merge-base "origin/$tmain" HEAD 2>/dev/null) || mbase=
  skip=
  [ -z "$mbase" ] || skip=$(g show "$mbase:docs/agents/.distribute-manifest" 2>/dev/null | awk '{ sub(/\r$/, "") } $2 == "owned" { print $1 }')
  pure=
  prenames=$(g -c core.quotePath=false diff -M --name-status "origin/$tmain...HEAD" 2>/dev/null | awk -F '\t' '$1 == "R100" { print $2 "\t" $3 }')
  while IFS="$(printf '\t')" read -r pold pnew; do
    [ -n "$pnew" ] || continue
    if [ -n "$pattern" ]; then
      printf '%s\n' "$pold" | grep -Eq -e "$pattern"; poldin=$?
      printf '%s\n' "$pnew" | grep -Eq -e "$pattern"; pnewin=$?
      [ "$poldin" = "$pnewin" ] || continue
    fi
    pure="$pure$pold
$pnew
"
  done <<EOP
$prenames
EOP
  set -- .
  while IFS= read -r sp; do
    [ -z "$sp" ] || set -- "$@" ":(exclude,literal)$sp"
  done <<EOS
$skip
$pure
EOS
  files=$(g diff --no-renames --name-only "origin/$tmain...HEAD" -- "$@" 2>/dev/null) || { say_track "?" "git diff against origin/$tmain failed"; return; }
  [ -n "$files" ] || { say_track fast "docs only, only owned files and pure renames changed"; return; }
  codefile=
  if [ -n "$pattern" ]; then
    matches=$(printf '%s\n' "$files" | grep -E -e "$pattern" 2>/dev/null)
    [ $? -ne 2 ] || { say_track "?" "code_pattern is not a valid regex: $pattern"; return; }
    codefile=$(printf '%s\n' "$matches" | head -n 1)
  fi
  if [ -n "$codefile" ]; then
    track_read pr.fast_code_max_lines || return 0; max=$tr_v
    # a key an older defaults.md lacks has no kind, so the settings module lets it through empty
    [ -n "$max" ] || { say_track "?" "no value for pr.fast_code_max_lines; is skills/settings/defaults.md installed?"; return 0; }
    # Only files matching code_pattern count. --no-renames lists each path alone, so a rename that
    # crosses code_pattern counts its code side in full; a rename inside code_pattern is then
    # discounted to its edited lines (the -M numstat) below.
    nums=$(g -c core.quotePath=false diff --no-renames --numstat "origin/$tmain...HEAD" -- "$@" 2>/dev/null) || { say_track "?" "git diff --numstat against origin/$tmain failed"; return; }
    lines=0
    while IFS="$(printf '\t')" read -r nadd ndel npath; do
      [ -n "$npath" ] || continue
      printf '%s\n' "$npath" | grep -Eq -e "$pattern" || continue
      [ "$nadd" = - ] || lines=$((lines + nadd))
      [ "$ndel" = - ] || lines=$((lines + ndel))
    done <<EON
$nums
EON
    renames=$(g -c core.quotePath=false diff -M --name-status "origin/$tmain...HEAD" -- "$@" 2>/dev/null) || { say_track "?" "git diff --name-status against origin/$tmain failed"; return; }
    renames=$(printf '%s\n' "$renames" | awk -F '\t' '$1 ~ /^R/ { print $2 "\t" $3 }')
    while IFS="$(printf '\t')" read -r rold rnew; do
      [ -n "$rnew" ] || continue
      printf '%s\n' "$rold" | grep -Eq -e "$pattern"; oldin=$?
      printf '%s\n' "$rnew" | grep -Eq -e "$pattern"; newin=$?
      [ "$oldin" = 0 ] && [ "$newin" = 0 ] || continue
      mnum=$(g --literal-pathspecs diff -M --numstat "origin/$tmain...HEAD" -- "$rold" "$rnew" 2>/dev/null) || { say_track "?" "git diff --numstat for $rnew failed"; return; }
      fnum=$(g --literal-pathspecs diff --no-renames --numstat "origin/$tmain...HEAD" -- "$rold" "$rnew" 2>/dev/null) || { say_track "?" "git diff --numstat for $rnew failed"; return; }
      mn=$(printf '%s\n' "$mnum" | awk '{ if ($1 != "-") n += $1; if ($2 != "-") n += $2 } END { print n + 0 }')
      fn=$(printf '%s\n' "$fnum" | awk '{ if ($1 != "-") n += $1; if ($2 != "-") n += $2 } END { print n + 0 }')
      lines=$((lines - fn + mn))
    done <<EOR
$renames
EOR
    if [ -n "$small" ]; then say_track code-fast "code, --small"
    elif [ "$lines" -lt "$max" ]; then say_track code-fast "code, $lines code lines < $max"
    else say_track detail "code, $lines code lines >= $max"; explainer_line; fi
    return
  fi
  set -f   # the notes paths are words, never globs
  notes_hit= notes_path=
  track_read pr.track.notes_paths || return 0
  for p in $tr_v; do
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

# The lines /open-pr needs, in one call: branch, dirty, pushed, track, why (and explainer on detail), pr_state.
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
