#!/bin/sh
# log-lines: write one LOG line into one other repo's docs/LOG.md without touching any working tree.
# Usage: sh log-lines.sh <repo-path> "<words>" [<pr-number>]   (one repo per call; /end-session loops over the repos)
# <words> is the sentence incl. its "(from a <project> session, <project> PR #n)" tail; the script adds "## <today>: ".
# Order: no docs/LOG.md on the target branch -> skipped (file never created); else prepend to the guarded branch
# (branch-commit; the repo opts in when its main_paths_file allows docs/LOG.md, any entry form the policy accepts); if that refuses for
# policy and <pr-number> (THIS repo's PR, given by the caller, never read from <words>) is an open PR whose local branch has
# no unpushed commits, prepend to that PR's branch; else skipped. Never opens a PR.
# Prints one line: "log: <repo> ok <branch>" | "log: <repo> skipped (<why>)" | "log: <repo> failed <why>".
# Exit: 0 ok, 3 skipped, 1 failed, 2 usage error. A failed push keeps the commit (failed line, exit 1).
# Needs POSIX sh, git, awk, sed; the sibling folders branch-commit, repo-facts and settings. See README.md.
set -u
export MSYS_NO_PATHCONV=1 GIT_TERMINAL_PROMPT=0
winpwd() { pwd -W 2> /dev/null || pwd; }

[ $# -ge 2 ] && [ $# -le 3 ] && [ -n "$2" ] || { echo "usage: log-lines.sh <repo-path> \"<words>\" [<pr-number>]" >&2; exit 2; }
words=$2; prnum=${3:-}
case $prnum in *[!0-9]*) echo "usage: <pr-number> is digits only" >&2; exit 2 ;; esac
[ -d "$1" ] || { echo "log: $1 failed (not a folder)"; exit 1; }
dir=$(cd "$1" && winpwd) || { echo "log: $1 failed (not a folder)"; exit 1; }
top=$(git -C "$dir" rev-parse --show-toplevel 2> /dev/null) || { echo "log: $1 failed (not a git repo)"; exit 1; }
name=$(git -C "$top" remote get-url origin 2> /dev/null | sed "s,[/\]*$,,; s,[.]git$,,; s,.*[/:\],,; s,%20, ,g")
[ -n "$name" ] || name=$(basename "$top")
here=$(cd "$(dirname "$0")" && winpwd)
bc="$here/../branch-commit/branch-commit.sh"
rf="$here/../repo-facts/repo-facts.sh"
policy="$here/../settings/policy.sh"
for f in "$bc" "$rf" "$policy"; do
  [ -f "$f" ] || { echo "log: $name failed (missing sibling script $f)"; exit 1; }
done

tmpd=$(mktemp -d) || { echo "log: $name failed (no temporary folder)"; exit 1; }
trap 'rm -rf "$tmpd"' EXIT
trap 'exit 130' INT TERM
g() { git -C "$top" "$@"; }
skip() { echo "log: $name skipped ($*)"; exit 3; }
fail() { echo "log: $name failed $*"; exit 1; }

line="## $(date +%Y-%m-%d): $words"

main=$(sh "$policy" "$top" guarded-branch 2> /dev/null) || skip "no main branch found"
g fetch --quiet origin "$main" > /dev/null 2>&1
if g rev-parse -q --verify "refs/remotes/origin/$main" > /dev/null; then ref=refs/remotes/origin/$main; else ref=refs/heads/$main; fi
g cat-file -e "$ref:docs/LOG.md" 2> /dev/null || skip "no docs/LOG.md"

# report <branch>: read branch-commit's answer in $tmpd/out; its warnings (stderr) are passed on even on success
report() {
  [ -s "$tmpd/err" ] && cat "$tmpd/err" >&2
  case $(cat "$tmpd/out") in
  pushed | unchanged) echo "log: $name ok $1"; exit 0 ;;
  queued*) fail "push failed (commit kept on $1, not pushed)" ;;
  *) fail "unexpected answer from branch-commit: $(cat "$tmpd/out")" ;;
  esac
}
msg="docs(log): session line from another repo"

# 1. the guarded branch, when the repo opted in (no local main yet: make it from origin's, as the PR path does)
# The opt-in is read here, before branch-commit runs, so a repo that has not opted in is never touched (no branch
# made, no ref or worktree moved). One rule with the policy: docs/LOG.md is opted in when policy_match_paths gives no
# "X" line for it (a plain entry or an append-only one holds it: a prepend only adds a line), so every entry form the
# policy allows counts ("docs/", "docs/LOG.md", "docs/LOG.md append", ...). "ran" guards against a policy that failed to load.
optin=$( (POLICY_DIR=$(dirname "$policy"); . "$policy"; policy_load "$top"; echo ran
    printf '%s\n' docs/LOG.md | policy_match_paths "$(policy_allow_entries "$top" | tr -d '\015')") 2> /dev/null \
  | awk -F '\t' '$1 == "ran" { ran = 1 } $1 == "X" { bad = 1 } END { if (ran && !bad) print "yes" }')
if [ -n "$optin" ]; then
  if ! g rev-parse -q --verify "refs/heads/$main" > /dev/null && [ "$ref" = "refs/remotes/origin/$main" ]; then
    g branch "$main" "$ref" > /dev/null 2>&1
  fi
fi
if [ -n "$optin" ] && g rev-parse -q --verify "refs/heads/$main" > /dev/null; then
  sh "$bc" "$top" "$main" prepend docs/LOG.md "$line" -m "$msg" > "$tmpd/out" 2> "$tmpd/err"; rc=$?
  if [ $rc -eq 0 ]; then report "$main"; fi
  # a policy refusal shows its full stderr and falls through; any other failure is reported once, as its first line
  if grep -q "refused on" "$tmpd/err"; then cat "$tmpd/err" >&2; else fail "($(head -n 1 "$tmpd/err"))"; fi
fi

# 2. not opted in: the open PR the caller named for THIS repo (never a number scanned out of the words)
[ -n "$prnum" ] || skip "no main opt-in, no PR number given"
prs_out=$(unset MSYS_NO_PATHCONV; sh "$rf" "$top" prs 2> /dev/null | tr -d '\015')
pr_branch=$(printf '%s\n' "$prs_out" | awk -v n="$prnum" '$1 == "pr:" && $2 == "#" n { sub(/^pr: #[0-9]+ /, ""); if (match($0, /\([^()]*\)$/)) print substr($0, RSTART + 1, RLENGTH - 2); exit }')
[ -n "$pr_branch" ] || skip "no main opt-in, no open PR"

g fetch --quiet origin "$pr_branch" > /dev/null 2>&1
g rev-parse -q --verify "refs/heads/$pr_branch" > /dev/null || g branch "$pr_branch" "refs/remotes/origin/$pr_branch" > /dev/null 2>&1 \
  || skip "no main opt-in, PR branch $pr_branch not found"
# never push someone's unpushed work: the local branch must not be ahead of origin
if g rev-parse -q --verify "refs/remotes/origin/$pr_branch" > /dev/null; then
  [ "$(g rev-list --count "refs/remotes/origin/$pr_branch..refs/heads/$pr_branch")" = 0 ] \
    || skip "PR branch $pr_branch has unpushed local commits"
else
  skip "PR branch $pr_branch not on origin"
fi
sh "$bc" "$top" "$pr_branch" prepend docs/LOG.md "$line" -m "$msg" > "$tmpd/out" 2> "$tmpd/err" || fail "($(head -n 1 "$tmpd/err"))"
report "$pr_branch"
