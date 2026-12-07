#!/bin/sh
# log-lines: write one LOG line into one other repo's docs/LOG.md without touching any working tree.
# Usage: sh log-lines.sh <repo-path> "<words>"   (one repo per call; /end-session loops over the repos)
# <words> is the sentence incl. its "(from a <project> session, <project> PR #n)" tail; the script adds "## <today>: ".
# Order: no docs/LOG.md on the target branch -> skipped (file never created); else append to the guarded branch
# (branch-commit, which refuses unless the repo's main_paths_file has "docs/LOG.md append"); if that refuses for
# policy and the repo has an open PR named in <words>, append to that PR's branch; else skipped. Never opens a PR.
# Prints one line: "log: <repo> ok <branch>" | "log: <repo> skipped (<why>)" | "log: <repo> failed <why>".
# Exit: 0 ok, 3 skipped, 1 failed, 2 usage error. A failed push keeps the commit (failed line, exit 1).
# Needs POSIX sh, git, awk, sed; the sibling folders branch-commit, repo-facts and settings. See README.md.
set -u
export MSYS_NO_PATHCONV=1 GIT_TERMINAL_PROMPT=0
winpwd() { pwd -W 2> /dev/null || pwd; }

[ $# -eq 2 ] && [ -n "$2" ] || { echo "usage: log-lines.sh <repo-path> \"<words>\"" >&2; exit 2; }
words=$2
[ -d "$1" ] || { echo "log: $1 failed (not a folder)"; exit 1; }
dir=$(cd "$1" && winpwd) || { echo "log: $1 failed (not a folder)"; exit 1; }
top=$(git -C "$dir" rev-parse --show-toplevel 2> /dev/null) || { echo "log: $1 failed (not a git repo)"; exit 1; }
name=$(basename "$top")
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

# result_of <branch>: read branch-commit's output in $tmpd/out and report
report() {
  case $(cat "$tmpd/out") in
  pushed | unchanged) echo "log: $name ok $1"; exit 0 ;;
  queued*) fail "push failed (commit kept on $1, not pushed)" ;;
  *) fail "unexpected answer from branch-commit: $(cat "$tmpd/out")" ;;
  esac
}
msg="docs(log): session line from another repo"

# 1. the guarded branch, when the repo opted in
if [ -n "$(g rev-parse -q --verify "refs/heads/$main")" ]; then
  sh "$bc" "$top" "$main" append docs/LOG.md "$line" -m "$msg" > "$tmpd/out" 2> "$tmpd/err"; rc=$?
  if [ $rc -eq 0 ]; then report "$main"; fi
  grep -q "refused on" "$tmpd/err" || fail "($(head -n 1 "$tmpd/err"))"
else
  # no local main branch: nothing to write to, treat like a refusal and try the PR branch
  :
fi

# 2. not opted in: the open PR named in the words
pr_branch=
for n in $(printf '%s\n' "$words" | grep -o '#[0-9][0-9]*' | tr -d '#'); do
  b=$(unset MSYS_NO_PATHCONV; sh "$rf" "$top" prs 2> /dev/null | tr -d '\015' | awk -v n="$n" '$1 == "pr:" && $2 == "#" n { sub(/^pr: #[0-9]+ /, ""); if (match($0, /\([^()]*\)$/)) print substr($0, RSTART + 1, RLENGTH - 2); exit }')
  if [ -n "$b" ]; then pr_branch=$b; break; fi
done
[ -n "$pr_branch" ] || skip "no main opt-in, no open PR"

g fetch --quiet origin "$pr_branch" > /dev/null 2>&1
g rev-parse -q --verify "refs/heads/$pr_branch" > /dev/null || g branch "$pr_branch" "refs/remotes/origin/$pr_branch" > /dev/null 2>&1 \
  || skip "no main opt-in, PR branch $pr_branch not found"
sh "$bc" "$top" "$pr_branch" append docs/LOG.md "$line" -m "$msg" > "$tmpd/out" 2> "$tmpd/err" || fail "($(head -n 1 "$tmpd/err"))"
report "$pr_branch"
