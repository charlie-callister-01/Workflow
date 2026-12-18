#!/bin/sh
# Fixture test for templates/.githooks (pre-commit, pre-push): throwaway repos with a bare
# remote, real `git commit` and `git push` with core.hooksPath on the template, so the hooks
# run as they do in a project.
# Usage: sh tools/githooks-test.sh    (one line per check, exit 1 if any fail)
# HOOKS_DIR=<folder> tests another copy of the hooks (a mutation check points it at a damaged copy).

set -u
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/test-lib.sh"
HOOKS=${HOOKS_DIR:-"$here/../templates/.githooks"}
HOOKS=$(cd "$HOOKS" && pwd)
errhas() { grep -Fq -- "$1" "$tmp/err"; }

printf 'secretword\n# a comment\n' > "$tmp/terms.txt"
PRIVATE_TERMS="$tmp/terms.txt"; export PRIVATE_TERMS

# mk <name> [settings lines...]: <name> is a clone of <name>.git, main pushed with one commit that
# holds the settings file (when lines are given) and scripts/main-paths (inbox/, machines/), origin/HEAD
# set to main, hooks on. Commits that must slip past the hooks use --no-verify (see slip).
mk() {
  d="$tmp/$1"; shift
  mkdir -p "$(dirname "$d")"
  git_ init -q --bare "$d.git"
  git_ clone -q "$d.git" "$d" 2> /dev/null
  git_ -C "$d" checkout -q -b main 2> /dev/null
  mkdir -p "$d/scripts" "$d/docs/agents"
  printf '# folders that may change on main\ninbox/\n\nmachines/  # per machine\n' > "$d/scripts/main-paths"
  [ $# -gt 0 ] && printf '%s\n' "$@" > "$d/docs/agents/workflow-settings.md"
  git_ -C "$d" add -A
  git_ -C "$d" commit -qm init
  git_ -C "$d" push -q origin main 2> /dev/null
  git_ -C "$d" remote set-head origin main
  git_ -C "$d" config core.hooksPath "$HOOKS"
}
# put <repo> <path> [text]: write and stage a file.
put() { mkdir -p "$(dirname "$tmp/$1/$2")"; printf '%s\n' "${3:-x}" > "$tmp/$1/$2"; git_ -C "$tmp/$1" add -A; }
commit() { capture git_ -C "$tmp/$1" commit -qm "${2:-change}"; }
slip() { git_ -C "$tmp/$1" commit -q --no-verify -m "${2:-slip}"; }   # a commit the hooks never saw
push() { capture git_ -C "$tmp/$1" push -q origin "$2"; }
ALLOW='- main_paths_file: scripts/main-paths'

# --- pre-commit
mk a "- main_branch: main"
put a f.txt
commit a
check "commit on the guarded branch is refused, naming the fix" 'rc 1 && errhas "refusing to commit to main" && errhas "feature/, fix/ or chore/ branch"'
check "the refusal lists the staged path" 'errhas "  f.txt"'
git_ -C "$tmp/a" checkout -q -b feature/x
commit a
check "commit on a feature branch passes" 'rc 0'

mk b "$ALLOW"
put b inbox/idea.md
commit b
check "allow-listed path on the guarded branch passes" 'rc 0'
put b machines/m.md
put b scripts/other.sh
commit b
check "mixed commit (allow-listed and not) is refused" 'rc 1 && errhas "  scripts/other.sh" && ! errhas "  machines/m.md"'
check "the refusal names the allowed folders" 'errhas "only inbox/, machines/ may change"'

mk c
put c inbox/idea.md
commit c
check "no main_paths_file setting: even inbox/ is refused (no exceptions)" 'rc 1 && errhas "refusing to commit to main"'

mk c2 "- main_paths_file: scripts/missing-file"
put c2 inbox/idea.md
commit c2
check "main_paths_file naming a missing file: no exceptions" 'rc 1'

mk d "$ALLOW"
git_ -C "$tmp/d" checkout -q --detach
put d scripts/other.sh
commit d
check "detached HEAD is not checked" 'rc 0'

mk e "- main_branch: main"
git_ -C "$tmp/e" checkout -q -b trunk
git_ -C "$tmp/e" push -q origin trunk 2> /dev/null
git_ -C "$tmp/e" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/trunk
put e f.txt
commit e
check "guarded branch comes from origin/HEAD over main_branch (trunk refused)" 'rc 1 && errhas "refusing to commit to trunk"'
git_ -C "$tmp/e" checkout -q main
put e g.txt
commit e
check "...and main, named by the setting, is then not guarded" 'rc 0'

mk f "- main_branch: develop"
git_ -C "$tmp/f" remote set-head origin -d > /dev/null
git_ -C "$tmp/f" checkout -q -b develop
put f f.txt
commit f
check "no origin/HEAD: guarded branch is main_branch (develop refused)" 'rc 1 && errhas "refusing to commit to develop"'
git_ -C "$tmp/f" checkout -q main
put f g.txt
commit f
check "...and main is then not guarded" 'rc 0'

# An ambiguous short name: a local branch `origin/main` makes git print the origin/HEAD target as
# `remotes/origin/main`; a tag `main` makes the current branch print as `heads/main`. Both must
# still guard main.
mk fa1
git_ -C "$tmp/fa1" branch -q origin/main
put fa1 f.txt
commit fa1
check "ambiguous: a local branch named origin/main still guards main" 'rc 1 && errhas "refusing to commit to main"'
mk fa2
git_ -C "$tmp/fa2" tag main
put fa2 f.txt
commit fa2
check "ambiguous: a tag named main still guards main" 'rc 1 && errhas "refusing to commit to main"'

# The guarded branch, the fixture set up four ways (the same four as skills/settings/test.sh,
# skills/repo-facts/test.sh and skills/session-facts/test.sh): origin/HEAD (case e above and
# fg1 below), the setting only (f above), main only, and nothing (refuse).
mk fg1
git_ -C "$tmp/fg1" checkout -q -b trunk
git_ -C "$tmp/fg1" push -q origin trunk 2> /dev/null
git_ -C "$tmp/fg1" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/trunk
put fg1 f.txt
commit fg1
check "guarded branch, origin/HEAD with no setting: trunk refused" 'rc 1 && errhas "refusing to commit to trunk"'
mk fg2
git_ -C "$tmp/fg2" remote set-head origin -d > /dev/null
put fg2 f.txt
commit fg2
check "guarded branch, main only (no origin/HEAD, no setting): main refused" 'rc 1 && errhas "refusing to commit to main"'
mk fg3
git_ -C "$tmp/fg3" remote set-head origin -d > /dev/null
git_ -C "$tmp/fg3" checkout -q -b trunk
git_ -C "$tmp/fg3" branch -q -D main
git_ -C "$tmp/fg3" update-ref -d refs/remotes/origin/main
put fg3 f.txt
commit fg3
check "guarded branch, nothing found: pre-commit refuses" 'rc 1 && errhas "no main branch found"'
slip fg3
push fg3 trunk
check "guarded branch, nothing found: pre-push refuses" 'rc 1 && errhas "no main branch found"'

# A brand-new repo (no commits yet): the guard falls back to the main_branch setting, else main,
# so the first commit on another branch passes and a first commit on that name is still guarded.
mkdir "$tmp/n1"
git_ init -q "$tmp/n1"; git_ -C "$tmp/n1" checkout -q -b feature/x 2> /dev/null
git_ -C "$tmp/n1" config core.hooksPath "$HOOKS"
put n1 f.txt
commit n1
check "new repo, no commits: first commit on feature/x passes" 'rc 0'
mkdir "$tmp/n2"
git_ init -q "$tmp/n2"; git_ -C "$tmp/n2" checkout -q -b main 2> /dev/null
git_ -C "$tmp/n2" config core.hooksPath "$HOOKS"
put n2 f.txt
commit n2
check "new repo, no commits: first commit on main is still refused" 'rc 1 && errhas "refusing to commit to main"'
mkdir "$tmp/n3"
git_ init -q "$tmp/n3"; git_ -C "$tmp/n3" checkout -q -b trunk 2> /dev/null
git_ -C "$tmp/n3" config core.hooksPath "$HOOKS"
mkdir -p "$tmp/n3/docs/agents"; echo "- main_branch: trunk" > "$tmp/n3/docs/agents/workflow-settings.md"
git_ -C "$tmp/n3" add -A
commit n3
check "new repo, no commits: the main_branch setting is the guarded name" 'rc 1 && errhas "refusing to commit to trunk"'
git_ init -q --bare "$tmp/n4.git"
git_ clone -q "$tmp/n4.git" "$tmp/n4" 2> /dev/null
git_ -C "$tmp/n4" checkout -q -b chore/workflow-setup 2> /dev/null
git_ -C "$tmp/n4" config core.hooksPath "$HOOKS"
put n4 f.txt
commit n4
check "empty remote cloned and branched before the first commit: first commit passes" 'rc 0'

mkdir "$tmp/g"
git_ init -q "$tmp/g"; git_ -C "$tmp/g" checkout -q -b main 2> /dev/null
git_ -C "$tmp/g" config core.hooksPath "$HOOKS"
put g f.txt
commit g
check "no settings file, no origin: main is guarded" 'rc 1 && errhas "refusing to commit to main"'

mk g2 "- main_branch: main"
printf '%s\r\n' "- main_branch: main  # the trunk" "- main_paths_file: scripts/main-paths  # allow-list" > "$tmp/g2/docs/agents/workflow-settings.md"
printf 'inbox/\r\n' > "$tmp/g2/scripts/main-paths"
git_ -C "$tmp/g2" add -A; slip g2 "crlf files"
put g2 inbox/a.md
commit g2
check "CRLF settings and allow-list files, with trailing comments, are read" 'rc 0'

# --- pre-push
mk h "- main_branch: main"
put h f.txt; slip h
push h main
check "push to the guarded branch is refused, naming the fix" 'rc 1 && errhas "refusing to push to main" && errhas "feature/, fix/ or chore/ branch"'
check "the push refusal lists the commit's path" 'errhas ": f.txt"'
git_ -C "$tmp/h" checkout -q -b feature/y
push h feature/y
check "push of a feature branch passes" 'rc 0'
push h feature/y:main
check "push of a feature branch onto main is refused (the remote ref counts)" 'rc 1 && errhas "refusing to push to main"'

mk i "$ALLOW"
put i inbox/a.md; slip i
put i machines/b.md; slip i
push i main
check "push of allow-listed-only commits to the guarded branch passes" 'rc 0'
put i inbox/c.md; slip i
put i scripts/other.sh; slip i
push i main
check "push with one commit outside the allow-list is refused" 'rc 1 && errhas "only inbox/, machines/ may change" && errhas ": scripts/other.sh"'
git_ -C "$tmp/i" checkout -q -b feature/z
push i feature/z
check "the same commits pushed on a feature branch pass" 'rc 0'

mk j "- main_branch: main"
git_ -C "$tmp/j" checkout -q -b trunk
git_ -C "$tmp/j" push -q origin trunk 2> /dev/null
git_ -C "$tmp/j" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/trunk
put j f.txt; slip j
push j trunk
check "push guard takes the branch from origin/HEAD over the setting" 'rc 1 && errhas "refusing to push to trunk"'
git_ -C "$tmp/j" checkout -q main
put j g.txt; slip j
push j main
check "...and a push to main, not guarded there, passes" 'rc 0'

# Private terms: a feature branch push, so only the terms check can refuse.
mk k "- private_terms_check: on"
git_ -C "$tmp/k" checkout -q -b feature/k
put k notes.txt "mentions SecretWord here"; slip k
push k feature/k
check "private-terms check on: a hit in added lines is refused" 'rc 1 && errhas "private terms found" && errhas "SecretWord"'
git_ -C "$tmp/k" reset -q --hard HEAD~1
put k clean.txt; slip k "the secretWORD in a message"
push k feature/k
check "private-terms check on: a hit in a commit message is refused, ignoring case" 'rc 1 && errhas "private terms found"'
git_ -C "$tmp/k" reset -q --hard HEAD~1
put k clean.txt; slip k
push k feature/k
check "private-terms check on: a clean push passes" 'rc 0'

# Deleted files: their paths are not scanned; added, modified and renamed-to paths still are.
mk k2 "- private_terms_check: on"
git_ -C "$tmp/k2" checkout -q -b feature/k2
put k2 secretword-dir/a.txt "clean"; put k2 plain/b.txt "clean"; slip k2
git_ -C "$tmp/k2" push -q --no-verify origin feature/k2 2> /dev/null
git_ -C "$tmp/k2" rm -q -r secretword-dir; slip k2 "remove the folder"
push k2 feature/k2
check "private-terms check on: deleting a file whose path has a term passes" 'rc 0'
put k2 secretword-dir/new.txt "clean"; slip k2
push k2 feature/k2
check "private-terms check on: adding a file whose path has a term is refused" 'rc 1 && errhas "private terms found"'
git_ -C "$tmp/k2" reset -q --hard HEAD~1
git_ -C "$tmp/k2" mv plain/b.txt secretword-moved.txt; slip k2 "rename"
push k2 feature/k2
check "private-terms check on: a rename whose new path has a term is refused" 'rc 1 && errhas "private terms found"'
git_ -C "$tmp/k2" reset -q --hard HEAD~1
put k2 secretword-dir/a.txt "clean"; slip k2 "restore the folder"
git_ -C "$tmp/k2" push -q --no-verify origin feature/k2 2> /dev/null
git_ -C "$tmp/k2" mv secretword-dir/a.txt plain/a.txt; slip k2 "move out"
push k2 feature/k2
check "private-terms check on: a rename away from a private-named path passes" 'rc 0'
git_ -C "$tmp/k2" config color.ui always
put k2 notes.txt "mentions SecretWord here"; slip k2
push k2 feature/k2
check "private-terms check on: color.ui=always, a hit in added lines is still refused" 'rc 1 && errhas "private terms found"'

mk l "- private_terms_check: off"
git_ -C "$tmp/l" checkout -q -b feature/l
put l notes.txt "mentions secretword"; slip l
push l feature/l
check "private-terms check off: the same hit passes" 'rc 0'

mk l2 "- main_branch: main"
git_ -C "$tmp/l2" checkout -q -b feature/l
put l2 notes.txt "mentions secretword"; slip l2
push l2 feature/l
check "private-terms check unset (default off): the hit passes" 'rc 0'

mk m "- private_terms_check: on"
git_ -C "$tmp/m" checkout -q -b feature/m
put m notes.txt "mentions secretword"; slip m
PRIVATE_TERMS="$tmp/no-such-file.txt"
push m feature/m
check "private-terms check on, no deny-list file: passes" 'rc 0'
PRIVATE_TERMS="$tmp/terms.txt"

mk n/repo "- private_terms_check: on" "- private_terms_file: ../home/private-terms.txt"
mkdir -p "$tmp/n/home"; printf 'secretword\n' > "$tmp/n/home/private-terms.txt"
git_ -C "$tmp/n/repo" checkout -q -b feature/n
put n/repo notes.txt "mentions secretword"; slip n/repo
unset PRIVATE_TERMS
push n/repo feature/n
check "no \$PRIVATE_TERMS: the deny-list is the private_terms_file setting" 'rc 1 && errhas "private terms found"'

mk n2/repo "- private_terms_check: on"
mkdir -p "$tmp/n2/home"; printf 'secretword\n' > "$tmp/n2/home/private-terms.txt"
git_ -C "$tmp/n2/repo" checkout -q -b feature/n2
put n2/repo notes.txt "mentions secretword"; slip n2/repo
unset PRIVATE_TERMS
push n2/repo feature/n2
check "no \$PRIVATE_TERMS and no private_terms_file: no check, even with ../home/private-terms.txt" 'rc 0'
check "...and one warning on stderr names the private_terms_file setting" 'errhas "private_terms_file" && [ "$(grep -c "^pre-push: warning" "$tmp/err")" = 1 ]'

mk n3/repo "- private_terms_check: on" "- private_terms_file: ../home/nowhere.txt"
git_ -C "$tmp/n3/repo" checkout -q -b feature/n3
put n3/repo notes.txt "mentions secretword"; slip n3/repo
push n3/repo feature/n3
check "private_terms_file names a file that does not exist: the push goes ahead" 'rc 0'
check "...with one warning that the file was not found" 'errhas "not found" && errhas "nowhere.txt" && [ "$(grep -c "^pre-push: warning" "$tmp/err")" = 1 ]'

mk n4/repo "- private_terms_check: on" "- private_terms_file: ../home/private-terms.txt"
mkdir -p "$tmp/n4/home"; printf 'secretword\n' > "$tmp/n4/home/private-terms.txt"
git_ -C "$tmp/n4/repo" checkout -q -b feature/n4
put n4/repo notes.txt "clean"; slip n4/repo
push n4/repo feature/n4
check "deny-list file exists: the check runs and prints no warning" 'rc 0 && ! errhas "warning"'

mk n5/repo "- private_terms_check: off"
git_ -C "$tmp/n5/repo" checkout -q -b feature/n5
put n5/repo notes.txt "clean"; slip n5/repo
push n5/repo feature/n5
check "private-terms check off, no file: no warning" 'rc 0 && ! errhas "warning"'
PRIVATE_TERMS="$tmp/terms.txt"; export PRIVATE_TERMS

# include lines: another file's terms join the deny-list.
mk r "- private_terms_check: on"
git_ -C "$tmp/r" checkout -q -b feature/r
mkdir -p "$tmp/r-terms/sub"
printf 'include sub/more.txt\ninclude ../nowhere.txt\n' > "$tmp/r-terms/terms.txt"
printf 'includedword\ninclude sub/loop.txt\n' > "$tmp/r-terms/sub/more.txt"
printf 'loopword\n' > "$tmp/r-terms/sub/loop.txt"
PRIVATE_TERMS="$tmp/r-terms/terms.txt"
put r notes.txt "mentions includedword"; slip r
push r feature/r
check "include line: a term only in an included file (relative to the including file) is refused" 'rc 1 && errhas "private terms found" && errhas "includedword" && errhas "more.txt"'
check "...and the missing include file is noted on stderr" 'errhas "not found, skipped" && errhas "nowhere.txt"'
git_ -C "$tmp/r" reset -q --hard HEAD~1
put r notes.txt "mentions loopword"; slip r
push r feature/r
check "include line: includes are one level only, a nested include is not followed" 'rc 0'
git_ -C "$tmp/r" reset -q --hard HEAD~1
git_ -C "$tmp/r" checkout -q -b feature/r2
put r clean.txt; slip r "the include word and include sub/more.txt in a message"
push r feature/r2
check "include line: the include line itself is not a term, and a missing file does not fail the push" 'rc 0 && errhas "not found, skipped"'

# a terms file with no final newline (as Notepad saves it): the last line still counts.
mk nn "- private_terms_check: on"
git_ -C "$tmp/nn" checkout -q -b feature/nn
mkdir -p "$tmp/nn-terms"
printf 'secretword\ninclude other-terms.txt' > "$tmp/nn-terms/terms.txt"
printf 'otherword\n' > "$tmp/nn-terms/other-terms.txt"
PRIVATE_TERMS="$tmp/nn-terms/terms.txt"
put nn notes.txt "mentions otherword"; slip nn
push nn feature/nn
check "no final newline: an include on the last line is read, its term is refused" 'rc 1 && errhas "private terms found" && errhas "otherword"'
git_ -C "$tmp/nn" reset -q --hard HEAD~1
git_ -C "$tmp/nn" checkout -q -b feature/nn2
printf 'harmless\nlastword' > "$tmp/nn-terms/terms.txt"
put nn notes.txt "mentions lastword"; slip nn
push nn feature/nn2
check "no final newline: a plain term on the last line is refused" 'rc 1 && errhas "private terms found" && errhas "lastword"'
PRIVATE_TERMS="$tmp/terms.txt"

mk o "- private_terms_check: on" "$ALLOW"
put o inbox/a.md "secretword"; slip o
push o main
check "both checks run: an allow-listed push to main with a private term is still refused" 'rc 1 && errhas "private terms found" && ! errhas "refusing to push"'

# First push of the guarded branch to an empty remote creates it: not refused.
fresh() {   # fresh <name> [settings line]: a repo with one commit on main, an empty bare remote, hooks on
  d="$tmp/$1"; git_ init -q --bare "$d.git"; git_ init -q "$d"
  git_ -C "$d" checkout -q -b main 2> /dev/null
  git_ -C "$d" remote add origin "$d.git"
  mkdir -p "$d/docs/agents"; [ $# -gt 1 ] && printf '%s\n' "$2" > "$d/docs/agents/workflow-settings.md"
  printf 'x\n' > "$d/f.txt"; [ -n "${3:-}" ] && printf '%s\n' "$3" > "$d/notes.txt"
  git_ -C "$d" add -A; git_ -C "$d" commit -q --no-verify -m init
  git_ -C "$d" config core.hooksPath "$HOOKS"
}
fresh p "- main_branch: main"
push p main
check "first push of main to an empty remote (creates the branch) passes" 'rc 0'
put p g.txt; slip p
push p main
check "...and a later push of a commit to that main is refused" 'rc 1 && errhas "refusing to push to main"'
fresh p2 "- private_terms_check: on" "mentions secretword"
push p2 main
check "first push of main with a private term: created, but the terms check still refuses" 'rc 1 && errhas "private terms found" && ! errhas "refusing to push to main"'

# A brand-new repo whose remote has no branches: the first push of a non-main branch passes,
# a push to main is still guarded, and a repo whose remote has branches (no main) is still refused.
git_ init -q --bare "$tmp/np.git"
git_ clone -q "$tmp/np.git" "$tmp/np" 2> /dev/null
git_ -C "$tmp/np" checkout -q -b chore/workflow-setup 2> /dev/null
git_ -C "$tmp/np" config core.hooksPath "$HOOKS"
put np docs/agents/workflow-settings.md "- main_branch: main"
put np f.txt
commit np
push np chore/workflow-setup
check "empty remote: first push of chore/workflow-setup passes" 'rc 0'
put np g.txt
commit np
check "setup branch already on the remote: a later commit passes" 'rc 0'
push np chore/workflow-setup
check "...and a later push of that branch passes" 'rc 0'
git_ init -q --bare "$tmp/np3.git"
git_ clone -q "$tmp/np3.git" "$tmp/np3" 2> /dev/null
git_ -C "$tmp/np3" checkout -q -b chore/workflow-setup 2> /dev/null
git_ -C "$tmp/np3" config core.hooksPath "$HOOKS"
put np3 f.txt
slip np3
push np3 chore/workflow-setup
put np3 g.txt
commit np3
check "setup branch on the remote, no settings file: a later commit is refused" 'rc 1 && errhas "no main branch found"'
git_ init -q --bare "$tmp/np2.git"
git_ clone -q "$tmp/np2.git" "$tmp/np2" 2> /dev/null
git_ -C "$tmp/np2" checkout -q -b main 2> /dev/null
git_ -C "$tmp/np2" config core.hooksPath "$HOOKS"
put np2 f.txt
slip np2
push np2 main
check "empty remote: first push of main creates it and passes" 'rc 0'
put np2 g.txt; slip np2
push np2 main
check "...and a later push to that main is still refused" 'rc 1 && errhas "refusing to push to main"'
push fg3 trunk
check "remote with branches, no main branch resolvable: first push still refused" 'rc 1 && errhas "no main branch found"'

# Allow-list entries without a trailing slash still mean a folder.
mk q "$ALLOW"
printf 'inbox\nmachines\n' > "$tmp/q/scripts/main-paths"
git_ -C "$tmp/q" add -A; slip q "no trailing slashes"
put q inbox/a.md
commit q
check "allow-list entry 'inbox' (no slash) allows inbox/a.md" 'rc 0'
put q inbox2/b.md
commit q
check "...but not inbox2/b.md" 'rc 1 && errhas "  inbox2/b.md"'
put q inbox3/c.md; slip q "inbox3 slipped in"
push q main
check "pre-push: same normalisation, inbox3/ is refused on main" 'rc 1 && errhas ": inbox3/c.md"'

# Setting values: backticks stripped, a tab after the colon.
mk r
printf '%s\n' "- main_paths_file: \`scripts/main-paths\`" > "$tmp/r/docs/agents/workflow-settings.md"
git_ -C "$tmp/r" add -A; slip r "backticked setting"
put r inbox/a.md
commit r
check "backticked main_paths_file value is read" 'rc 0'
printf '%s\n' "- main_paths_file:	scripts/main-paths" > "$tmp/r/docs/agents/workflow-settings.md"
git_ -C "$tmp/r" add -A; slip r "tab setting"
put r inbox/b.md
commit r
check "a tab after the colon is accepted" 'rc 0'

# Exact-file entry (decision 5): only that file may change on main, not a sibling.
mk s "$ALLOW"
printf 'inbox/\ndocs/LOG.md\n' > "$tmp/s/scripts/main-paths"
git_ -C "$tmp/s" add -A; slip s "exact entry"
put s docs/LOG.md "a line"
commit s
check "exact-file entry: the file may change on main" 'rc 0'
put s docs/LOG.md.bak
commit s
check "exact-file entry: a sibling path is refused, the allow-list names the file" 'rc 1 && errhas "  docs/LOG.md.bak" && errhas "docs/LOG.md may change"'
slip s "sibling slipped in"
push s main
check "pre-push: the sibling of an exact-file entry is refused" 'rc 1 && errhas ": docs/LOG.md.bak"'

# Append-only entry (" append"): added lines pass, a changed or removed line is refused.
mk t "$ALLOW"
printf 'inbox/\ndocs/LOG.md append  # only grows\n' > "$tmp/t/scripts/main-paths"
printf 'one\ntwo\n' > "$tmp/t/docs/LOG.md"
git_ -C "$tmp/t" add -A; slip t "append-only entry"
git_ -C "$tmp/t" push -q --no-verify origin main 2> /dev/null
put t docs/LOG.md "one
two
three"
commit t
check "append-only entry: an added line passes" 'rc 0'
put t docs/LOG.md "one
TWO
three"
commit t
check "append-only entry: a changed line is refused, the allow-list says append only" 'rc 1 && errhas "  docs/LOG.md (append only" && errhas "docs/LOG.md (append only) may change"'
put t docs/LOG.md "one
two
three
four"
slip t "grow"
push t main
check "pre-push: an append-only commit passes" 'rc 0'
put t docs/LOG.md "two
three
four"
slip t "drop a line"
push t main
check "pre-push: a removed line is refused" 'rc 1 && errhas ": docs/LOG.md (append only"'

# Merge commits are read with --cc: a clean merge of allowed paths passes, a merge whose
# resolution changes a disallowed path is refused (pre-push used to skip merges).
mk u "$ALLOW"
git_ -C "$tmp/u" checkout -q -b side
put u inbox/side.md; slip u "side"
git_ -C "$tmp/u" checkout -q main
put u inbox/main.md; slip u "main"
git_ -C "$tmp/u" merge -q --no-ff --no-verify -m merge side > /dev/null 2>&1
push u main
check "merge commit of allowed paths passes pre-push" 'rc 0'
git_ -C "$tmp/u" checkout -q -b side2
put u clash.txt side; slip u "side2 file"
git_ -C "$tmp/u" checkout -q main
put u clash.txt main; slip u "main file"
git_ -C "$tmp/u" merge -q --no-verify side2 > /dev/null 2>&1
put u clash.txt both
git_ -C "$tmp/u" commit -q --no-verify -m "resolved merge"
push u main
check "merge commit that resolves a conflict in a disallowed path is refused, naming the path" 'rc 1 && errhas ": clash.txt"'

# The in-repo hooks are byte copies of the template.
for h in pre-commit pre-push; do
  check ".githooks/$h is byte-identical to templates/.githooks/$h" 'cmp -s "$here/../.githooks/'$h'" "$here/../templates/.githooks/'$h'"'
done

# Drift: the installed policy module (policy.sh, parse.awk, defaults.md) is a byte copy of skills/settings/,
# in the template and in this repo's own .githooks. Byte-compare with cmp.
for f in policy.sh parse.awk defaults.md; do
  check "templates/.githooks/$f is byte-identical to skills/settings/$f" 'cmp -s "$here/../skills/settings/'$f'" "$here/../templates/.githooks/'$f'"'
  check ".githooks/$f is byte-identical to skills/settings/$f" 'cmp -s "$here/../skills/settings/'$f'" "$here/../.githooks/'$f'"'
done

finish
