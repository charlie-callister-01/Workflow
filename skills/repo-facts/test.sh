#!/bin/sh
# Fixture test for repo-facts.sh: builds throwaway repos in a temp folder, with the platform answers
# set as <op>_command lines in each project's settings (normalised answers, or failures and garbage),
# and checks what the script prints and how it words and branches on them. The adapters (gh and az
# flags) are tested in skills/platform/test.sh; no CLI is faked here and none is on the PATH.
# Usage: sh skills/repo-facts/test.sh    (prints one line per check, exit 1 if any fail)

set -u
script="$(cd "$(dirname "$0")" && pwd)/repo-facts.sh"
. "$(cd "$(dirname "$0")/../../tools" && pwd)/test-lib.sh"

# A PATH with git, sh and the core tools. Every platform answer is an override, so no CLI is reached.
base=
for t in git sh awk sed mktemp cat basename dirname grep cut tr chmod rm sleep; do
  d=$(dirname "$(command -v "$t")")
  case ":$base:" in *":$d:"*) ;; *) base="$base${base:+:}$d" ;; esac
done
# For the one case that wants no CLI at all (a placeholder setting counts as unset): a folder of
# wrappers that exec the real tools by absolute path, so the PATH holds no folder that might also
# hold gh or az (on ubuntu runners they sit in /usr/bin).
nobin="$tmp/nobin"; mkdir -p "$nobin"
wrap="$tmp/wrapbin"; mkdir -p "$wrap"
for t in git sh awk sed mktemp cat basename dirname grep cut tr chmod rm sleep env head tail sort wc mkdir ls tee; do
  p=$(command -v "$t") || continue
  case "$p" in /*|[A-Za-z]:*) ;; *) continue ;; esac
  printf '#!/bin/sh\nexec "%s" "$@"\n' "$p" > "$wrap/$t"
  chmod +x "$wrap/$t"
done

run() { ( PATH="$base"; capture sh "$script" "$@" ); }
run_nobin() { ( PATH="$nobin:$wrap"; capture sh "$script" "$@" ); }

settings() { # settings <repo> <lines...>
  mkdir -p "$1/docs/agents"; f="$1/docs/agents/workflow-settings.md"; shift
  printf '# Workflow settings\n\n## Repo\n\n' > "$f"
  for l in "$@"; do printf -- '- %s\n' "$l" >> "$f"; done
}
# The platform answers, as overrides. A call sets what the platform says in the environment:
# FAKE_PRS (open_prs rows, printf %b escapes; the default is two PRs), FAKE_STATE (the pr_state
# line; the default is none), FAKE_FAIL=yes (the platform call fails the way a CLI does).
# pr_command records what it was handed in $CREATED and prints the new PR's link.
export CREATED="$tmp/created"
export FAKE_PRS='12\tFix the thing\tfix/thing\n3\tAdd docs\tchore/docs\n'
O_FAIL='[ -z "${FAKE_FAIL:-}" ] || { echo "HTTP 502" >&2; exit 1; }'
O_PRS="pr_list_command: $O_FAIL; printf '%b' \"\$FAKE_PRS\""
O_STATE="pr_state_command: $O_FAIL; printf '%s\n' \"\${FAKE_STATE:-none}\""
O_CREATE="pr_command: printf '%s|%s|%s|%s\n' \"<title>\" <file> <base> \"\$(basename \"\$(pwd)\")\" > \"\$CREATED\"; echo https://x/pull/1"
psettings() { # psettings <repo> <lines...>: settings plus the three overrides
  r=$1; shift
  settings "$r" "$@" "$O_PRS" "$O_STATE" "$O_CREATE"
}

# A bare origin with main, and a clone of it.
git_ init -q --bare "$tmp/origin.git"
git_ clone -q "$tmp/origin.git" "$tmp/seed" 2>/dev/null
echo one > "$tmp/seed/a.txt"; git_ -C "$tmp/seed" add -A; git_ -C "$tmp/seed" commit -qm one; git_ -C "$tmp/seed" push -q origin main 2>/dev/null
proj="$tmp/my-project"
git_ clone -q "$tmp/origin.git" "$proj" 2>/dev/null
psettings "$proj" "platform: github" "main_branch: main"
git_ -C "$proj" checkout -q -b feature/x
echo two > "$proj/b.txt"; git_ -C "$proj" add b.txt; git_ -C "$proj" commit -qm two

# 1. Summary on a github project.
run "$proj"
check "summary exits 0" 'rc 0'
check "summary names the project" 'has "project: my-project" && grep -q "^path: .*my-project$" "$tmp/out"'
check "summary lines in order" '[ "$(cut -d: -f1 "$tmp/out" | tr "\n" " ")" = "project path remote branch main_branch behind ahead dirty newer_branches pr_state prs pr pr " ]'
check "branch, behind and ahead" 'has "branch: feature/x" && has "main_branch: main" && has "behind: 0" && has "ahead: 1"'
check "dirty counts files (untracked settings)" 'has "dirty: 1"'
check "prs formatted" 'has "prs: 2" && has "pr: #12 Fix the thing (fix/thing)" && has "pr: #3 Add docs (chore/docs)"'
git_ -C "$proj" add -A; git_ -C "$proj" commit -qm settings

# 1b. pr_state: what the platform says, open or merged by number; closed and none are none.
FAKE_STATE='open #9 aaa' run "$proj" --no-fetch
check "pr_state open" 'rc 0 && has "pr_state: open #9"'
FAKE_STATE='merged #5 ddd' run "$proj" --no-fetch
check "pr_state merged" 'has "pr_state: merged #5"'
FAKE_STATE='closed #6 eee' run "$proj" --no-fetch
check "pr_state none when the platform says closed" 'has "pr_state: none"'
run "$proj" --no-fetch
check "pr_state none when no PR" 'has "pr_state: none"'
FAKE_PRS='' run "$proj" prs
check "no open PRs" 'rc 0 && has "prs: 0"'

# 2. Fetch: behind and newer branches; --no-fetch skips it.
git_ -C "$tmp/seed" checkout -q -b other; sleep 1
echo three > "$tmp/seed/c.txt"; git_ -C "$tmp/seed" add -A; git_ -C "$tmp/seed" commit -qm three
git_ -C "$tmp/seed" push -q origin other 2>/dev/null; git_ -C "$tmp/seed" push -q origin other:main 2>/dev/null
run "$proj" --no-fetch summary
check "--no-fetch leaves remote refs alone" 'has "behind: 0" && has "newer_branches: -"'
run "$proj"
check "fetch updates behind" 'has "behind: 1"'
check "newer remote branches listed" 'has "newer_branches: origin/main, origin/other"'

# 3. Platform failures still exit 0 with a ? line, whatever the reason.
FAKE_FAIL=yes run "$proj"
check "platform call failing is a ? line for prs and pr_state" 'rc 0 && has "prs: ? (pr_list_command failed: HTTP 502)" && has "pr_state: ? (pr_state_command failed: HTTP 502)"'
settings "$proj" "main_branch: main"
run "$proj"
check "no platform line" 'rc 0 && has "prs: ? (no platform: line in workflow-settings.md)" && has "pr_state: ? (no platform: line in workflow-settings.md)"'
settings "$proj" "platform: gitlab"
run "$proj"
check "unknown platform" 'rc 0 && has "prs: ? (unknown platform: gitlab)"'
rm -r "$proj/docs"
run "$proj"
check "no settings file" 'rc 0 && has "prs: ? (no docs/agents/workflow-settings.md)"'
git_ -C "$proj" remote set-url origin "$tmp/gone.git"
run "$proj"
check "failed fetch is a line, exit 0" 'rc 0 && grep -q "^fetch: failed (" "$tmp/out"'
git_ -C "$proj" remote set-url origin "$tmp/origin.git"

# 4. Malformed answers and settings oddities.
psettings "$proj" "platform: github"
FAKE_STATE=garbage run "$proj" --no-fetch
check "a malformed pr_state answer is a ? line, like platform trouble" 'rc 0 && has "pr_state: ? (pr_state_command printed: garbage)"'
FAKE_PRS='garbage\n' run "$proj" prs
check "a malformed open_prs answer is a ? line" 'rc 0 && has "prs: ? (pr_list_command printed: garbage)"'
settings "$proj" "platform: github" "pr_list_command: <see platforms/...>"
run_nobin "$proj" prs
check "template placeholder counts as unset" 'rc 0 && has "prs: ? (gh not installed)"'
psettings "$proj" "platform: github"
git_ -C "$proj" checkout -q --detach
run "$proj" --no-fetch
check "pr_state on a detached HEAD" 'rc 0 && has "pr_state: ? (HEAD is detached)"'
git_ -C "$proj" checkout -q feature/x

# 5. pr-create: base and head, filled safely; refuses on main.
echo body > "$tmp/body.md"
run "$proj" pr-create --title 'Say "hi" & $HOME' --body-file "$tmp/body.md"
check "pr-create prints the link; pr_command gets title, file and base safely" 'rc 0 && has https://x/pull/1 && [ "$(cat "$tmp/created")" = "Say \"hi\" & \$HOME|$tmp/body.md|main|my-project" ]'
(cd "$tmp" && PATH="$base" sh "$script" "$proj" pr-create --title t --body-file body.md > "$tmp/out" 2> "$tmp/err")
check "relative body file resolved from the caller" 'grep -qF "|$tmp/body.md|" "$tmp/created"'
git_ -C "$proj" checkout -qf main
run "$proj" pr-create --title t --body-file "$tmp/body.md"
check "pr-create refuses on the default branch" 'rc 1 && grep -q "on main; branch first" "$tmp/err"'
git_ -C "$proj" checkout -qf feature/x
settings "$proj" "platform: github" "pr_command: echo nope >&2; exit 1"
run "$proj" pr-create --title t --body-file "$tmp/body.md"
check "pr-create fails loud with the platform's reason" 'rc 1 && grep -q "pr_command failed: nope" "$tmp/err"'
settings "$proj" "platform: github" "pr_command: true"
run "$proj" pr-create --title t --body-file "$tmp/body.md"
check "pr-create fails loud on a malformed answer" 'rc 1 && grep -q "pr_command printed: nothing" "$tmp/err"'

# 7. Default branch: origin/HEAD, main, master; settings mismatch is a note.
settings "$proj" "platform: github" "main_branch: develop"
git_ -C "$proj" remote set-head origin other
run "$proj" default-branch
check "origin/HEAD wins" 'rc 0 && has other'
run "$proj"
check "main_branch mismatch noted, git wins" 'has "main_branch: other" && has "main_branch_note: workflow-settings.md says main_branch: develop; git says other (git wins)"'
# The guarded branch, the fixture set up four ways (the same four as skills/settings/test.sh,
# tools/githooks-test.sh and skills/session-facts/test.sh): origin/HEAD, the setting only, main only, nothing.
gbq() { git_ -C "$1" init -q -b "$2"; echo x > "$1/f"; git_ -C "$1" add -A; git_ -C "$1" commit -qm c; }
gb1="$tmp/gb1"; mkdir -p "$gb1"; gbq "$gb1" trunk; git_ -C "$gb1" branch -q main
settings "$gb1" "main_branch: develop"
git_ -C "$gb1" update-ref refs/remotes/origin/trunk trunk; git_ -C "$gb1" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/trunk
run "$gb1" default-branch
check "guarded branch, origin/HEAD set: it wins over the setting and main" 'rc 0 && has trunk'
git_ -C "$gb1" symbolic-ref --delete refs/remotes/origin/HEAD
run "$gb1" default-branch
check "guarded branch, setting names a missing branch: falls through to main" 'rc 0 && has main'
run "$gb1"
check "guarded branch, setting names a missing branch: the summary notes the mismatch, git wins" 'has "main_branch: main" && has "main_branch_note: workflow-settings.md says main_branch: develop; git says main (git wins)"'
git_ -C "$gb1" branch -q develop
run "$gb1" default-branch
check "guarded branch, setting only: the setting wins over main" 'rc 0 && has develop'
gb2="$tmp/gb2"; mkdir -p "$gb2"; gbq "$gb2" main
run "$gb2" default-branch
check "guarded branch, main only" 'rc 0 && has main'
gb3="$tmp/gb3"; mkdir -p "$gb3"; gbq "$gb3" trunk
run "$gb3" default-branch
check "guarded branch, nothing found: refuse (exit 1)" 'rc 1 && grep -q "no main branch found" "$tmp/err"'
run "$gb3"
check "guarded branch, nothing found: the summary prints main_branch: -" 'has "main_branch: -"'

settings "$proj" "platform: github"; git_ -C "$proj" remote set-head origin -d
git_ -C "$proj" branch -q master main; git_ -C "$proj" update-ref refs/remotes/origin/master main
run "$proj" default-branch
check "no origin/HEAD: main before master" 'has main'
m="$tmp/master-repo"; git_ -c init.defaultBranch=master init -q "$m"; echo x > "$m/x"; git_ -C "$m" add -A; git_ -C "$m" commit -qm x
run "$m" default-branch
check "no main: master" 'rc 0 && has master'
run "$m"
check "no remote: remote -, behind ?" 'rc 0 && has "remote: -" && has "behind: ?" && has "prs: ? (no docs/agents/workflow-settings.md)"'
git_ -C "$m" branch -qm trunk
run "$m" default-branch
check "no default branch: exit 1" 'rc 1 && grep -q "no main branch found" "$tmp/err"'

# 7b. The settings module is a sibling folder; repo-facts installed alone fails clearly.
alone="$tmp/alone/repo-facts"; mkdir -p "$alone"; cp "$script" "$alone/repo-facts.sh"
PATH="$base" sh "$alone/repo-facts.sh" "$proj" > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"
check "no settings module: exit 1 with a clear message" 'rc 1 && grep -q "settings module not found" "$tmp/err" && [ ! -s "$tmp/out" ]'
PATH="$base" sh "$alone/repo-facts.sh" "$proj" default-branch > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"
check "no settings module: default-branch stops too (it asks policy.sh)" 'rc 1 && grep -q "settings module not found" "$tmp/err"'

# 7c. track: the branch's committed diff against origin/<main>, four tracks and the rules.
git_ init -q --bare "$tmp/t-origin.git"
git_ clone -q "$tmp/t-origin.git" "$tmp/t-seed" 2>/dev/null
echo base > "$tmp/t-seed/base.txt"; git_ -C "$tmp/t-seed" add -A; git_ -C "$tmp/t-seed" commit -qm base; git_ -C "$tmp/t-seed" push -q origin main 2>/dev/null
trk="$tmp/track-repo"; git_ clone -q "$tmp/t-origin.git" "$trk" 2>/dev/null
tbranch() { git_ -C "$trk" checkout -q -f -B work origin/main; }   # a fresh branch at origin/main
tcommit() { # tcommit <file> <lines>: a commit adding a file of that many lines
  mkdir -p "$(dirname "$trk/$1")"; awk -v n="$2" 'BEGIN { for (i = 1; i <= n; i++) print "line " i }' > "$trk/$1"
  git_ -C "$trk" add -A; git_ -C "$trk" commit -qm "add $1"
}
twhy() { grep -q "^why: $1" "$tmp/out"; }
code_pat_line="code_pattern: ^src/"; notes_paths_line="pr.track.notes_paths: docs/adr/ workspace/specs/"
printf 'docs/agents/\n' >>"$trk/.git/info/exclude"

settings "$trk" "$code_pat_line" "$notes_paths_line"; tbranch; run "$trk" track
check "track: no changes is none" 'rc 0 && has "track: none" && twhy "no changes against origin/main"'
tcommit docs/guide.md 3; run "$trk" track
check "track fast: docs only, no notes path" 'rc 0 && has "track: fast" && twhy "docs only, no notes path"'
check "track output is exactly two lines" '[ "$(wc -l < "$tmp/out" | tr -d " ")" = 2 ] && [ ! -s "$tmp/err" ]'
tbranch; tcommit docs/guide.md 3; tcommit docs/adr/0001-x.md 3; run "$trk" track
check "track notes: docs under a notes path" 'has "track: notes" && twhy "docs only, docs/adr/0001-x.md is under docs/adr/"'
tbranch; tcommit src/app.sh 5; run "$trk" track
check "track code-fast: small code diff" 'has "track: code-fast" && twhy "code, 5 code lines < 300"'
tbranch; tcommit src/app.sh 340; run "$trk" track
check "track detail: big code diff" 'has "track: detail" && twhy "code, 340 code lines >= 300"'
tbranch; tcommit src/app.sh 299; run "$trk" track
check "threshold: 299 lines is code-fast" 'has "track: code-fast" && twhy "code, 299 code lines < 300"'
tbranch; tcommit src/app.sh 300; run "$trk" track
check "threshold: 300 lines is detail" 'has "track: detail" && twhy "code, 300 code lines >= 300"'
# renames: a moved file counts only its edited lines (origin/main is pointed at a commit holding the big file, then put back)
orig_main=$(git_ -C "$trk" rev-parse origin/main)
tbranch; tcommit src/big.sh 400; git_ -C "$trk" update-ref refs/remotes/origin/main HEAD
tbranch; mkdir -p "$trk/src/moved"; git_ -C "$trk" mv src/big.sh src/moved/big.sh; git_ -C "$trk" commit -qm move; run "$trk" track
check "a pure move of a big code file counts 0: fast, no explainer" 'has "track: fast" && twhy "docs only, only owned files and pure renames changed" && ! has "explainer:"'
awk 'NR == 1 { print "changed one"; next } NR == 2 { print "changed two"; next } { print }' "$trk/src/moved/big.sh" > "$trk/ed.tmp"; mv "$trk/ed.tmp" "$trk/src/moved/big.sh"; git_ -C "$trk" add -A; git_ -C "$trk" commit -qm edit; run "$trk" track
check "a move with edits counts only the edited lines" 'has "track: code-fast" && twhy "code, 4 code lines < 300"'
# renames across code_pattern count in full; same-side ones count only their edits
tbranch; tcommit scripts/tool.sh 400; git_ -C "$trk" update-ref refs/remotes/origin/main HEAD
tbranch; git_ -C "$trk" mv scripts/tool.sh src/tool.sh; echo extra >> "$trk/src/tool.sh"; git_ -C "$trk" add -A; git_ -C "$trk" commit -qm move; run "$trk" track
check "a big file moved into code_pattern (with an edit) counts in full" 'has "track: detail" && twhy "code, 401 code lines >= 300"'
tbranch; tcommit src/small.sh 100; git_ -C "$trk" update-ref refs/remotes/origin/main HEAD
tbranch; mkdir -p "$trk/docs"; git_ -C "$trk" mv src/small.sh docs/small.sh; echo extra >> "$trk/docs/small.sh"; git_ -C "$trk" add -A; git_ -C "$trk" commit -qm move; run "$trk" track
check "a code file moved out of code_pattern (with an edit) is still a code track, counted in full" 'has "track: code-fast" && twhy "code, 100 code lines < 300"'
tbranch; mkdir -p "$trk/docs"; git_ -C "$trk" mv src/small.sh docs/small.sh; git_ -C "$trk" commit -qm move; run "$trk" track
check "a pure rename out of code_pattern is still code, counted in full (not docs only)" 'has "track: code-fast" && twhy "code, 100 code lines < 300" && ! has "docs only"'
tbranch; tcommit scripts/pure.sh 400; git_ -C "$trk" update-ref refs/remotes/origin/main HEAD
tbranch; git_ -C "$trk" mv scripts/pure.sh src/pure.sh; git_ -C "$trk" commit -qm move; run "$trk" track
check "a pure rename into code_pattern is counted in full (not docs only)" 'has "track: detail" && twhy "code, 400 code lines >= 300" && ! has "docs only"'
tbranch; tcommit src/rw.sh 400; git_ -C "$trk" update-ref refs/remotes/origin/main HEAD
tbranch; mkdir -p "$trk/src/moved"; git_ -C "$trk" mv src/rw.sh src/moved/rw.sh
awk 'BEGIN { for (i = 1; i <= 400; i++) print (i <= 300 ? "new " i : "line " i) }' > "$trk/rw.tmp"; mv "$trk/rw.tmp" "$trk/src/moved/rw.sh"
git_ -C "$trk" add -A; git_ -C "$trk" commit -qm "move and rewrite"; run "$trk" track
check "a moved file mostly rewritten counts in full (similarity fallback)" 'has "track: detail" && twhy "code, 800 code lines >= 300"'
git_ -C "$trk" update-ref refs/remotes/origin/main "$orig_main"
tbranch; tcommit src/app.sh 5; tcommit docs/big.md 300; run "$trk" track
check "docs lines do not count: 5 code lines plus 300 docs lines is code-fast" 'has "track: code-fast" && twhy "code, 5 code lines < 300"'
tbranch; tcommit src/app.sh 10; tcommit docs/archive/a.md 3000; tcommit docs/archive/b.md 3600; run "$trk" track
check "a few code lines beside thousands of docs lines is code-fast, counting code only" 'has "track: code-fast" && twhy "code, 10 code lines < 300" && ! has "explainer:"'
tbranch; tcommit src/app.sh 300; tcommit docs/archive/a.md 20; run "$trk" track
check "code lines alone at the limit are detail with the explainer line" 'has "track: detail" && twhy "code, 300 code lines >= 300" && has "explainer: yes (src/app.sh is code, not a test file)"'
settings "$trk" "$code_pat_line" "$notes_paths_line" "pr.fast_code_max_lines: 50"; tbranch; tcommit src/app.sh 60; run "$trk" track
check "pr.fast_code_max_lines is read" 'has "track: detail" && twhy "code, 60 code lines >= 50"'
settings "$trk" "$code_pat_line" "$notes_paths_line"; tbranch; tcommit src/app.sh 240; run "$trk" track --small
check "--small makes code-fast" 'has "track: code-fast" && twhy "code, --small"'
tbranch; tcommit docs/adr/0001-x.md 3; run "$trk" track --small
check "--small does not touch a docs diff" 'has "track: notes"'
tbranch; mkdir -p "$trk/src"; printf 'a\000b\000c\n' > "$trk/src/blob.bin"  # a NUL byte: git sees binary on every run
git_ -C "$trk" add -A; git_ -C "$trk" commit -qm blob; run "$trk" track
check "binary file counts 0 lines" 'has "track: code-fast" && twhy "code, 0 code lines < 300"'
tbranch; tcommit src/app.sh 5; echo dirty > "$trk/src/uncommitted.sh"; tcommit docs/x.md 1; rm "$trk/src/uncommitted.sh"
git_ -C "$trk" reset -q --hard HEAD~1; echo dirty > "$trk/src/uncommitted.sh"; run "$trk" track
check "only committed changes count" 'twhy "code, 5 code lines < 300"'; rm -f "$trk/src/uncommitted.sh"
settings "$trk" "$code_pat_line" "$notes_paths_line" "pr.track: notes"; tbranch; tcommit src/app.sh 340; run "$trk" track
check "pr.track forces the track" 'has "track: notes" && twhy "forced by pr.track"'
settings "$trk" "$code_pat_line" "$notes_paths_line" "pr.track: bogus"; run "$trk" track
check "invalid pr.track: track ? with the settings module's reason" 'rc 0 && has "track: ?" && twhy "bad setting: pr.track must be fast, notes, code-fast or detail, got .bogus. (from settings)"'
settings "$trk" "$code_pat_line" "$notes_paths_line" "pr.fast_code_max_lines: many"; run "$trk" track
check "non-numeric threshold: track ? with the settings module's reason" 'rc 0 && has "track: ?" && twhy "bad setting: pr.fast_code_max_lines must be a whole number, got .many. (from settings)"'
# An older defaults.md without pr.fast_code_max_lines: empty value, track ? with the reason.
mkdir -p "$tmp/tb3/skills"; cp -R "$(dirname "$script")/../settings" "$(dirname "$script")/../platform" "$(dirname "$script")" "$tmp/tb3/skills/"
sed -i '/^- pr\.fast_code_max_lines:/d' "$tmp/tb3/skills/settings/defaults.md"
settings "$trk" "$code_pat_line" "$notes_paths_line"; tbranch; tcommit src/app.sh 5; ( PATH="$base"; capture sh "$tmp/tb3/skills/repo-facts/repo-facts.sh" "$trk" track )
check "empty pr.fast_code_max_lines: track ? with the no value reason" 'rc 0 && has "track: ?" && twhy "no value for pr.fast_code_max_lines; is skills/settings/defaults.md installed?"'
# explainer line (detail track only) and pr.test_paths
small_line="pr.fast_code_max_lines: 1"
settings "$trk" "$code_pat_line" "$notes_paths_line" "$small_line"; tbranch; tcommit src/app.sh 5; run "$trk" track
check "explainer: yes when code changes outside test files" 'has "track: detail" && has "explainer: yes (src/app.sh is code, not a test file)"'
tbranch; tcommit src/app-test.sh 5; run "$trk" track
check "explainer: no for a test-only change (default test_paths)" 'has "track: detail" && has "explainer: no (code changes are test files only)"'
tbranch; tcommit src/tests/a.sh 5; tcommit src/util.test.js 5; tcommit src/x_test.go 5; tcommit src/test.sh 5; run "$trk" track
check "explainer: no for every default test pattern" 'has "explainer: no (code changes are test files only)"'
tbranch; tcommit src/app-test.sh 5; tcommit src/app.sh 5; run "$trk" track
check "explainer: yes when tests and code mix" 'has "explainer: yes (src/app.sh is code, not a test file)"'
settings "$trk" "$code_pat_line" "$notes_paths_line" "$small_line" "pr.test_paths: spec/"; tbranch; tcommit src/app-test.sh 5; run "$trk" track
check "pr.test_paths is read: the default patterns no longer apply" 'has "explainer: yes (src/app-test.sh is code, not a test file)"'
tbranch; tcommit src/spec/a.sh 5; run "$trk" track
check "pr.test_paths: a directory prefix matches at any depth" 'has "explainer: no (code changes are test files only)"'
settings "$trk" "$code_pat_line" "$notes_paths_line"; tbranch; tcommit src/app.sh 5; run "$trk" track
check "explainer: not printed on code-fast" 'has "track: code-fast" && ! has "explainer:"'
tbranch; tcommit docs/guide.md 3; run "$trk" track
check "explainer: not printed on docs tracks" '! has "explainer:"'
settings "$trk" "$code_pat_line" "$notes_paths_line" "pr.track: detail"; tbranch; tcommit docs/guide.md 3; run "$trk" track
check "explainer: no for a docs change forced to detail" 'has "explainer: no (no code changes)"'
settings "$trk" "code_pattern: [" "$notes_paths_line" "pr.track: detail"; tbranch; tcommit src/app.sh 5; run "$trk" track
check "explainer: forced detail with an invalid code_pattern is an error, not no code changes" 'has "track: detail" && has "explainer: ? (code_pattern is not a valid regex: [)" && ! has "no code changes"'
# The script-branch idea: extensionless sh scripts under code_pattern are code.
settings "$trk" "code_pattern: ^scripts/" "$notes_paths_line"; tbranch; tcommit scripts/idea 40; tcommit scripts/sweep 40; run "$trk" track
check "script branch: extensionless sh scripts under code_pattern are code-fast" 'has "track: code-fast" && twhy "code, 80 code lines < 300"'
tbranch; tcommit scripts/idea 200; tcommit scripts/sweep 200; run "$trk" track
check "script branch: a big one is detail, explainer yes" 'has "track: detail" && has "explainer: yes (scripts/idea is code, not a test file)"'
settings "$trk" "pr.track.notes_paths: docs/adr/"; tbranch; tcommit src/app.sh 340; run "$trk" track
check "no code_pattern: all counted as docs, said in why" 'has "track: fast" && twhy "no code_pattern set"'
# manifest-listed (owned) files and pure renames leave the code count; the default notes_paths is workspace/
orig_main=$(git_ -C "$trk" rev-parse origin/main)
settings "$trk" "$code_pat_line"; tbranch; tcommit src/owned.sh 400; tcommit src/mv.sh 400; tcommit src/gone.sh 5
mkdir -p "$trk/docs/agents"; printf 'src/owned.sh owned abc123\n' > "$trk/docs/agents/.distribute-manifest"
git_ -C "$trk" add -f -A; git_ -C "$trk" commit -qm manifest; git_ -C "$trk" update-ref refs/remotes/origin/main HEAD
tbranch; awk 'BEGIN { for (i = 1; i <= 400; i++) print "other " i }' > "$trk/src/owned.sh"; git_ -C "$trk" mv src/mv.sh src/mv2.sh
git_ -C "$trk" add -A; git_ -C "$trk" commit -qm "replace owned, rename"; run "$trk" track
check "owned files replaced and a pure rename: fast, never detail, no explainer" 'has "track: fast" && ! has "track: detail" && ! has "explainer:"'
tcommit src/new.sh 340; run "$trk" track
check "the same branch plus one real code change is still detail" 'has "track: detail" && twhy "code, 340 code lines >= 300" && has "explainer: yes (src/new.sh is code, not a test file)"'
tbranch; awk 'BEGIN { for (i = 1; i <= 400; i++) print "other " i }' > "$trk/src/owned.sh"; tcommit docs/guide.md 3; run "$trk" track
check "an owned file changed beside docs: counted as docs, fast" 'has "track: fast" && twhy "docs only, no notes path"'
tbranch; git_ -C "$trk" rm -q -f docs/agents/.distribute-manifest; git_ -C "$trk" commit -qm "drop manifest"
git_ -C "$trk" update-ref refs/remotes/origin/main HEAD
tbranch; awk 'BEGIN { for (i = 1; i <= 400; i++) print "other " i }' > "$trk/src/owned.sh"; git_ -C "$trk" add -A; git_ -C "$trk" commit -qm "replace owned"; run "$trk" track
check "no manifest: nothing is excluded, an owned-looking file counts" 'has "track: detail" && twhy "code, 800 code lines >= 300"'
tbranch; tcommit workspace/p01-x/spec.md 20; run "$trk" track
check "a spec-only change under workspace/p01-x/ lands on notes (default notes_paths)" 'has "track: notes" && twhy "docs only, workspace/p01-x/spec.md is under workspace/"'
# the manifest is read from the merge base: a branch cannot exclude its own change by adding a row
tbranch; tcommit src/app.sh 400; mkdir -p "$trk/docs/agents"; printf 'src/app.sh owned x\n' > "$trk/docs/agents/.distribute-manifest"
git_ -C "$trk" add -f -A; git_ -C "$trk" commit -qm "own it"; run "$trk" track
check "a manifest row the branch adds for a file it rewrites does not exclude it" 'has "track: detail" && twhy "code, 400 code lines >= 300"'
git_ -C "$trk" update-ref refs/remotes/origin/main "$orig_main"
settings "$trk" "$code_pat_line" "$notes_paths_line"; git_ -C "$trk" update-ref -d refs/remotes/origin/main; run "$trk" track
check "no origin/main: track ? with why" 'rc 0 && has "track: ?" && twhy "no origin/main"'
git_ -C "$trk" fetch -q origin
run "$trk" track --no-fetch
check "--no-fetch is for summary only" 'rc 2'
run "$proj" summary --small
check "--small is for track only" 'rc 2'
mkdir -p "$tmp/plain"
run "$tmp/plain" track
check "track: not a git repo, exit 1" 'rc 1'

# 7c2. pr: branch, dirty, pushed, track, why, pr_state in one call.
prr="$tmp/pr-repo"; git_ clone -q "$tmp/t-origin.git" "$prr" 2>/dev/null
printf 'docs/agents/\n' >>"$prr/.git/info/exclude"
psettings "$prr" "platform: github" "main_branch: main" "code_pattern: ^src/"
git_ -C "$prr" checkout -q -b feature/pr-facts
mkdir -p "$prr/docs"; echo guide > "$prr/docs/guide.md"; git_ -C "$prr" add -A; git_ -C "$prr" commit -qm guide
run "$prr" pr --no-fetch
check "pr: six lines in order" 'rc 0 && [ "$(cut -d: -f1 "$tmp/out" | tr "\n" " ")" = "branch dirty pushed track why pr_state " ] && [ ! -s "$tmp/err" ]'
check "pr: clean, no upstream" 'has "branch: feature/pr-facts" && has "dirty: 0" && has "pushed: no (no upstream)"'
check "pr: track and why are what track prints" 'has "track: fast" && twhy "docs only, no notes path"'
echo x > "$prr/untracked.txt"; run "$prr" pr --no-fetch
check "pr: dirty counts files" 'has "dirty: 1"'
rm "$prr/untracked.txt"
git_ -C "$prr" push -q -u origin feature/pr-facts 2>/dev/null; run "$prr" pr --no-fetch
check "pr: pushed yes when not ahead of upstream" 'has "pushed: yes" && has "dirty: 0"'
echo more >> "$prr/docs/guide.md"; git_ -C "$prr" commit -qam more; echo more2 >> "$prr/docs/guide.md"; git_ -C "$prr" commit -qam more2
run "$prr" pr --no-fetch
check "pr: ahead of upstream is no (ahead 2)" 'has "pushed: no (ahead 2)"'
git_ -C "$prr" push -q origin feature/pr-facts 2>/dev/null
FAKE_STATE='open #9 aaa' run "$prr" pr --no-fetch
check "pr: pr_state open, last line" 'has "pr_state: open #9" && [ "$(tail -n 1 "$tmp/out")" = "pr_state: open #9" ]'
FAKE_STATE='merged #5 ddd' run "$prr" pr --no-fetch
check "pr: pr_state merged" 'has "pr_state: merged #5"'
run "$prr" pr --no-fetch
check "pr: pr_state none" 'has "pr_state: none"'
FAKE_STATE='closed #6 eee' run "$prr" pr --no-fetch
check "pr: pr_state none when the only PR is closed" 'has "pr_state: none"'
FAKE_FAIL=yes run "$prr" pr --no-fetch
check "pr: platform unavailable is a line, exit 0" 'rc 0 && has "pr_state: ? (pr_state_command failed: HTTP 502)"'
run "$prr" pr
check "pr: fetches like summary" 'rc 0 && has "pushed: yes"'
git_ -C "$prr" remote set-url origin "$tmp/gone.git"; run "$prr" pr
check "pr: failed fetch is a line, exit 0" 'rc 0 && grep -q "^fetch: failed (" "$tmp/out" && has "branch: feature/pr-facts"'
git_ -C "$prr" remote set-url origin "$tmp/t-origin.git"
run "$prr" pr --small
check "pr: --small is for track only" 'rc 2'
run "$tmp/plain" pr
check "pr: not a git repo, exit 1" 'rc 1'

# 7d. hooks: off when the repo has .githooks/ and core.hooksPath is not .githooks.
hk="$tmp/hooks-project"
git_ clone -q "$tmp/origin.git" "$hk" 2>/dev/null
run "$hk" --no-fetch
check "no .githooks/: no hooks line" 'rc 0 && ! grep -q "^hooks:" "$tmp/out"'
mkdir -p "$hk/.githooks"
run "$hk" --no-fetch
check ".githooks/ and hooksPath unset: hooks: off" 'rc 0 && has "hooks: off"'
git_ -C "$hk" config core.hooksPath other-hooks
run "$hk" --no-fetch
check ".githooks/ and hooksPath elsewhere: hooks: off" 'has "hooks: off"'
git_ -C "$hk" config core.hooksPath .githooks
run "$hk" --no-fetch
check ".githooks/ and hooksPath set: no hooks line" 'rc 0 && ! grep -q "^hooks:" "$tmp/out"'

# 8. Usage and repo errors.
mkdir -p "$tmp/plain"
run "$tmp/plain"
check "not a git repo: exit 1" 'rc 1 && grep -q "not a git repo" "$tmp/err" && [ ! -s "$tmp/out" ]'
run "$proj" bogus
check "bad command: exit 2" 'rc 2'
run "$proj" prs --no-fetch
check "--no-fetch only with summary" 'rc 2'
run "$proj" pr-create --title t
check "pr-create needs --body-file" 'rc 2'
run
check "no path: exit 2" 'rc 2'

finish
