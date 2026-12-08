#!/bin/sh
# Fixture test for repo-facts.sh: builds throwaway repos in a temp folder, puts a fake gh
# and az first on the PATH (the real ones are left off it), and checks what the script
# prints and which commands each adapter builds.
# Usage: sh skills/repo-facts/test.sh    (prints one line per check, exit 1 if any fail)

set -u
script="$(cd "$(dirname "$0")" && pwd)/repo-facts.sh"
. "$(cd "$(dirname "$0")/../../tools" && pwd)/test-lib.sh"

# A PATH with git, sh and the core tools but not the real gh or az.
base=
for t in git sh awk sed mktemp cat basename dirname grep cut tr chmod rm sleep; do
  d=$(dirname "$(command -v "$t")")
  case ":$base:" in *":$d:"*) ;; *) base="$base${base:+:}$d" ;; esac
done
fake="$tmp/fakebin"; nobin="$tmp/nobin"; mkdir -p "$fake" "$nobin"
log="$tmp/calls.log"

# For the not-installed cases: a folder of wrappers that exec the real tools by absolute path, so
# the PATH holds no folder that might also hold gh or az (on ubuntu runners they sit in /usr/bin).
wrap="$tmp/wrapbin"; mkdir -p "$wrap"
for t in git sh awk sed mktemp cat basename dirname grep cut tr chmod rm sleep env head tail sort wc mkdir ls tee; do
  p=$(command -v "$t") || continue
  case "$p" in /*|[A-Za-z]:*) ;; *) continue ;; esac
  printf '#!/bin/sh\nexec "%s" "$@"\n' "$p" > "$wrap/$t"
  chmod +x "$wrap/$t"
done

# Fake gh and az: log the folder and arguments; FAKE_AUTH=no means not signed in.
# A PR list for one branch (--head, --source-branch) prints FAKE_HEAD: "number<TAB>state" rows.
cat > "$fake/gh" <<'EOF'
#!/bin/sh
echo "gh [$(basename "$(pwd)")] $*" >> "$FAKE_LOG"
case "$1 $2" in
  "auth status") [ "${FAKE_AUTH:-yes}" = yes ] ;;
  "pr list") [ "${FAKE_FAIL:-}" = yes ] && { echo "HTTP 502" >&2; exit 1; }
    case " $* " in *" --head "*) printf '%b' "${FAKE_HEAD:-}"; exit 0 ;; esac
    printf '12\tFix the thing\tfix/thing\n3\tAdd docs\tchore/docs\n' ;;
  "pr create") echo "https://example.invalid/pull/13" ;;
esac
EOF
cat > "$fake/az" <<'EOF'
#!/bin/sh
echo "az [$(basename "$(pwd)")] $*" >> "$FAKE_LOG"
case "$1 $2 $3" in
  "account show "*) [ "${FAKE_AUTH:-yes}" = yes ] ;;
  "repos pr list")
    case " $* " in *" --source-branch "*) printf '%b' "${FAKE_HEAD:-}"; exit 0 ;; esac
    printf '41\tAzure change\trefs/heads/feature/az\n' ;;
  "repos pr create") echo 42 ;;
esac
EOF
chmod +x "$fake/gh" "$fake/az"
export FAKE_LOG="$log"

run() { : > "$log"; ( PATH="$fake:$base"; capture sh "$script" "$@" ); }
run_nobin() { : > "$log"; ( PATH="$nobin:$wrap"; capture sh "$script" "$@" ); }
logged() { grep -qF -- "$1" "$log"; }

settings() { # settings <repo> <lines...>
  mkdir -p "$1/docs/agents"; f="$1/docs/agents/workflow-settings.md"; shift
  printf '# Workflow settings\n\n## Repo\n\n' > "$f"
  for l in "$@"; do printf -- '- %s\n' "$l" >> "$f"; done
}

# A bare origin with main, and a clone of it.
git_ init -q --bare "$tmp/origin.git"
git_ clone -q "$tmp/origin.git" "$tmp/seed" 2>/dev/null
echo one > "$tmp/seed/a.txt"; git_ -C "$tmp/seed" add -A; git_ -C "$tmp/seed" commit -qm one; git_ -C "$tmp/seed" push -q origin main 2>/dev/null
proj="$tmp/my-project"
git_ clone -q "$tmp/origin.git" "$proj" 2>/dev/null
settings "$proj" "platform: github" "main_branch: main"
git_ -C "$proj" checkout -q -b feature/x
echo two > "$proj/b.txt"; git_ -C "$proj" add b.txt; git_ -C "$proj" commit -qm two

# 1. Summary on a github project.
run "$proj"
check "summary exits 0" 'rc 0'
check "summary names the project" 'has "project: my-project" && grep -q "^path: .*my-project$" "$tmp/out"'
check "summary lines in order" '[ "$(cut -d: -f1 "$tmp/out" | tr "\n" " ")" = "project path remote branch main_branch behind ahead dirty newer_branches pr_state prs pr pr " ]'
check "branch, behind and ahead" 'has "branch: feature/x" && has "main_branch: main" && has "behind: 0" && has "ahead: 1"'
check "dirty counts files (untracked settings)" 'has "dirty: 1"'
check "github prs formatted" 'has "prs: 2" && has "pr: #12 Fix the thing (fix/thing)" && has "pr: #3 Add docs (chore/docs)"'
check "gh run inside the project folder" 'logged "gh [my-project] pr list --state open --json number,title,headRefName"'
git_ -C "$proj" add -A; git_ -C "$proj" commit -qm settings

# 1b. pr_state: the current branch's PR, open before merged; closed counts as none.
FAKE_HEAD='9\tOPEN\n7\tMERGED\n' run "$proj" --no-fetch
check "pr_state open" 'rc 0 && has "pr_state: open #9"'
check "gh asks for the current branch, every state" 'logged "gh [my-project] pr list --head feature/x --state all"'
FAKE_HEAD='8\tCLOSED\n5\tMERGED\n4\tMERGED\n' run "$proj" --no-fetch
check "pr_state merged (newest merged, closed skipped)" 'has "pr_state: merged #5"'
FAKE_HEAD='6\tCLOSED\n' run "$proj" --no-fetch
check "pr_state none when only closed" 'has "pr_state: none"'
run "$proj" --no-fetch
check "pr_state none when no PR" 'has "pr_state: none"'

# 2. Fetch: behind and newer branches; --no-fetch skips it.
git_ -C "$tmp/seed" checkout -q -b other; sleep 1
echo three > "$tmp/seed/c.txt"; git_ -C "$tmp/seed" add -A; git_ -C "$tmp/seed" commit -qm three
git_ -C "$tmp/seed" push -q origin other 2>/dev/null; git_ -C "$tmp/seed" push -q origin other:main 2>/dev/null
run "$proj" --no-fetch summary
check "--no-fetch leaves remote refs alone" 'has "behind: 0" && has "newer_branches: -"'
run "$proj"
check "fetch updates behind" 'has "behind: 1"'
check "newer remote branches listed" 'has "newer_branches: origin/main, origin/other"'

# 3. Platform failures still exit 0 with a prs: ? line.
run_nobin "$proj"
check "gh missing" 'rc 0 && has "prs: ? (gh not installed)" && has "pr_state: ? (gh not installed)"'
FAKE_AUTH=no run "$proj"
check "gh not signed in" 'rc 0 && has "prs: ? (gh not signed in)" && has "pr_state: ? (gh not signed in)"'
FAKE_FAIL=yes run "$proj"
check "gh pr list failing" 'rc 0 && has "prs: ? (gh pr list failed: HTTP 502)" && has "pr_state: ? (gh pr list failed: HTTP 502)"'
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

# 4. Overrides: pr_list_command and pr_command, run in the project folder.
mkdir -p "$proj/docs/agents"
cat > "$proj/docs/agents/workflow-settings.md" <<'EOF'
# Workflow settings

- platform: github
- pr_list_command: `printf '7\tOverride PR\tfeat/o\n'`  # trailing note
- pr_command: `printf '%s|%s|%s|%s\n' "<title>" <file> <base> "$(basename "$(pwd)")" > "$CREATED"; echo https://x/pull/1`
EOF
export CREATED="$tmp/created"
run "$proj" prs
check "pr_list_command replaces prs" 'rc 0 && has "prs: 1" && has "pr: #7 Override PR (feat/o)" && [ ! -s "$log" ]'
FAKE_HEAD='9\tOPEN\n' run "$proj" --no-fetch
check "pr_state ignores pr_list_command" 'has "pr_state: open #9" && has "pr: #7 Override PR (feat/o)"'
echo body > "$tmp/body.md"
run "$proj" pr-create --title 'Say "hi" & $HOME' --body-file "$tmp/body.md"
check "pr_command fills title, file and base safely" 'rc 0 && [ "$(cat "$tmp/created")" = "Say \"hi\" & \$HOME|$tmp/body.md|main|my-project" ]'
settings "$proj" "platform: github" "pr_state_command: echo garbage" "pr_list_command: echo garbage"
run "$proj" --no-fetch
check "a malformed platform answer is a ? line, like platform trouble" 'rc 0 && has "pr_state: ? (pr_state_command printed: garbage)" && has "prs: ? (pr_list_command printed: garbage)"'
settings "$proj" "platform: github" "pr_list_command: <see platforms/...>"
run "$proj" prs
check "template placeholder counts as unset" 'rc 0 && has "prs: 2" && logged "gh [my-project] pr list"'

# 5. github pr-create builds base and head; refuses on main.
settings "$proj" "platform: github"
run "$proj" pr-create --title "A title" --body-file "$tmp/body.md"
check "gh pr create command" 'rc 0 && logged "gh [my-project] pr create --base main --head feature/x --title A title --body-file $tmp/body.md"'
(cd "$tmp" && PATH="$fake:$base" sh "$script" "$proj" pr-create --title t --body-file body.md > "$tmp/out" 2> "$tmp/err")
check "relative body file resolved from the caller" 'grep -qF -- "--body-file $tmp/body.md" "$log"'
git_ -C "$proj" checkout -qf main
run "$proj" pr-create --title t --body-file "$tmp/body.md"
check "pr-create refuses on the default branch" 'rc 1 && grep -q "on main; branch first" "$tmp/err"'
git_ -C "$proj" checkout -qf feature/x
run_nobin "$proj" pr-create --title t --body-file "$tmp/body.md"
check "pr-create fails loud when gh missing" 'rc 1 && grep -q "gh not installed" "$tmp/err"'

# 6. Azure adapter (fake az only; unproven on a real Azure repo).
settings "$proj" "platform: azure"
run "$proj" prs
check "az prs formatted, refs/heads stripped" 'rc 0 && has "prs: 1" && has "pr: #41 Azure change (feature/az)"'
check "az pr list command" 'logged "az [my-project] repos pr list --status active --query [].[pullRequestId,title,sourceRefName] --output tsv"'
FAKE_AUTH=no run "$proj" prs
check "az not signed in" 'has "prs: ? (az not signed in)"'
run_nobin "$proj" prs
check "az missing" 'has "prs: ? (az not installed)"'
FAKE_HEAD='44\tactive\n43\tcompleted\n' run "$proj" --no-fetch
check "az pr_state open" 'has "pr_state: open #44"'
check "az asks for the current branch, every status" 'logged "az [my-project] repos pr list --source-branch feature/x --status all --query [].[pullRequestId,status] --output tsv"'
FAKE_HEAD='45\tabandoned\n43\tcompleted\n' run "$proj" --no-fetch
check "az pr_state merged" 'has "pr_state: merged #43"'
run "$proj" --no-fetch
check "az pr_state none" 'has "pr_state: none"'
FAKE_AUTH=no run "$proj" --no-fetch
check "az pr_state not signed in" 'has "pr_state: ? (az not signed in)"'
run_nobin "$proj" --no-fetch
check "az pr_state missing" 'has "pr_state: ? (az not installed)"'
git_ -C "$proj" checkout -q --detach
run "$proj" --no-fetch
check "pr_state on a detached HEAD" 'rc 0 && has "pr_state: ? (HEAD is detached)"'
git_ -C "$proj" checkout -q feature/x
run "$proj" pr-create --title "Az title" --body-file "$tmp/body.md"
check "az pr create command" 'rc 0 && has 42 && logged "az [my-project] repos pr create --source-branch feature/x --target-branch main --title Az title --description body"'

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
: > "$log"; PATH="$fake:$base" sh "$alone/repo-facts.sh" "$proj" > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"
check "no settings module: exit 1 with a clear message" 'rc 1 && grep -q "settings module not found" "$tmp/err" && [ ! -s "$tmp/out" ]'
: > "$log"; PATH="$fake:$base" sh "$alone/repo-facts.sh" "$proj" default-branch > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"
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
check "track code-fast: small code diff" 'has "track: code-fast" && twhy "code, 5 lines < 100"'
tbranch; tcommit src/app.sh 240; run "$trk" track
check "track detail: big code diff" 'has "track: detail" && twhy "code, 240 lines >= 100"'
tbranch; tcommit src/app.sh 99; run "$trk" track
check "threshold: 99 lines is code-fast" 'has "track: code-fast" && twhy "code, 99 lines < 100"'
tbranch; tcommit src/app.sh 100; run "$trk" track
check "threshold: 100 lines is detail" 'has "track: detail" && twhy "code, 100 lines >= 100"'
tbranch; tcommit src/app.sh 5; tcommit docs/big.md 200; run "$trk" track
check "lines count over all changed files, docs too" 'has "track: detail" && twhy "code, 205 lines >= 100"'
settings "$trk" "$code_pat_line" "$notes_paths_line" "pr.fast_code_max_lines: 50"; tbranch; tcommit src/app.sh 60; run "$trk" track
check "pr.fast_code_max_lines is read" 'has "track: detail" && twhy "code, 60 lines >= 50"'
settings "$trk" "$code_pat_line" "$notes_paths_line"; tbranch; tcommit src/app.sh 240; run "$trk" track --small
check "--small makes code-fast" 'has "track: code-fast" && twhy "code, --small"'
tbranch; tcommit docs/adr/0001-x.md 3; run "$trk" track --small
check "--small does not touch a docs diff" 'has "track: notes"'
tbranch; mkdir -p "$trk/src"; printf 'a\000b\000c\n' > "$trk/src/blob.bin"  # a NUL byte: git sees binary on every run
git_ -C "$trk" add -A; git_ -C "$trk" commit -qm blob; run "$trk" track
check "binary file counts 0 lines" 'has "track: code-fast" && twhy "code, 0 lines < 100"'
tbranch; tcommit src/app.sh 5; echo dirty > "$trk/src/uncommitted.sh"; tcommit docs/x.md 1; rm "$trk/src/uncommitted.sh"
git_ -C "$trk" reset -q --hard HEAD~1; echo dirty > "$trk/src/uncommitted.sh"; run "$trk" track
check "only committed changes count" 'twhy "code, 5 lines < 100"'; rm -f "$trk/src/uncommitted.sh"
settings "$trk" "$code_pat_line" "$notes_paths_line" "pr.track: notes"; tbranch; tcommit src/app.sh 240; run "$trk" track
check "pr.track forces the track" 'has "track: notes" && twhy "forced by pr.track"'
settings "$trk" "$code_pat_line" "$notes_paths_line" "pr.track: bogus"; run "$trk" track
check "invalid pr.track: track ? naming it" 'rc 0 && has "track: ?" && twhy "pr.track is .bogus."'
settings "$trk" "$code_pat_line" "$notes_paths_line" "pr.fast_code_max_lines: many"; run "$trk" track
check "non-numeric threshold: track ?" 'rc 0 && has "track: ?" && twhy "pr.fast_code_max_lines is .many."'
settings "$trk" "pr.track.notes_paths: docs/adr/"; tbranch; tcommit src/app.sh 240; run "$trk" track
check "no code_pattern: all counted as docs, said in why" 'has "track: fast" && twhy "no code_pattern set"'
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
settings "$prr" "platform: github" "main_branch: main" "code_pattern: ^src/"
git_ -C "$prr" checkout -q -b feature/pr-facts
mkdir -p "$prr/docs"; echo guide > "$prr/docs/guide.md"; git_ -C "$prr" add -A; git_ -C "$prr" commit -qm guide
run "$prr" pr --no-fetch
check "pr: six lines in order" 'rc 0 && [ "$(cut -d: -f1 "$tmp/out" | tr "\n" " ")" = "branch dirty pushed track why pr_state " ] && [ ! -s "$tmp/err" ]'
check "pr: clean, no upstream" 'has "branch: feature/pr-facts" && has "dirty: 0" && has "pushed: no (no upstream)"'
check "pr: track and why are what track prints" 'has "track: fast" && twhy "docs only, no notes path"'
check "pr: no fetch with --no-fetch" '! logged "fetch"'
echo x > "$prr/untracked.txt"; run "$prr" pr --no-fetch
check "pr: dirty counts files" 'has "dirty: 1"'
rm "$prr/untracked.txt"
git_ -C "$prr" push -q -u origin feature/pr-facts 2>/dev/null; run "$prr" pr --no-fetch
check "pr: pushed yes when not ahead of upstream" 'has "pushed: yes" && has "dirty: 0"'
echo more >> "$prr/docs/guide.md"; git_ -C "$prr" commit -qam more; echo more2 >> "$prr/docs/guide.md"; git_ -C "$prr" commit -qam more2
run "$prr" pr --no-fetch
check "pr: ahead of upstream is no (ahead 2)" 'has "pushed: no (ahead 2)"'
git_ -C "$prr" push -q origin feature/pr-facts 2>/dev/null
FAKE_HEAD='9\tOPEN\n' run "$prr" pr --no-fetch
check "pr: pr_state open, last line" 'has "pr_state: open #9" && [ "$(tail -n 1 "$tmp/out")" = "pr_state: open #9" ]'
FAKE_HEAD='5\tMERGED\n' run "$prr" pr --no-fetch
check "pr: pr_state merged" 'has "pr_state: merged #5"'
run "$prr" pr --no-fetch
check "pr: pr_state none" 'has "pr_state: none"'
FAKE_HEAD='6\tCLOSED\n' run "$prr" pr --no-fetch
check "pr: pr_state none when the only PR is closed" 'has "pr_state: none"'
FAKE_AUTH=no run "$prr" pr --no-fetch
check "pr: platform unavailable is a line, exit 0" 'rc 0 && has "pr_state: ? (gh not signed in)"'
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
