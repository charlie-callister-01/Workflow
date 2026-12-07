#!/bin/sh
# Fixture test for sync-main.sh: builds a bare origin and clones in a temp folder, puts a fake gh
# first on the PATH, and checks the output lines and that every refusal leaves the repo unchanged.
# Usage: sh skills/sync-main/test.sh    (prints one line per check, exit 1 if any fail)

set -u
script="$(cd "$(dirname "$0")" && pwd)/sync-main.sh"
. "$(cd "$(dirname "$0")/../../tools" && pwd)/test-lib.sh"

fake="$tmp/fakebin"; mkdir -p "$fake"
# Fake gh: a PR list prints FAKE_HEAD rows ("number<TAB>STATE<TAB>oid").
cat > "$fake/gh" <<'EOF'
#!/bin/sh
case "$1 $2" in
  "pr list") printf '%b' "${FAKE_HEAD:-}" ;;
esac
EOF
chmod +x "$fake/gh"

run() { ( PATH="$fake:$PATH"; capture sh "$script" "$@" ); }
snap() { # state of a repo: branches, HEAD, status
  git -C "$1" for-each-ref --format='%(refname) %(objectname)' refs/heads; git -C "$1" rev-parse HEAD
  git -C "$1" status --porcelain; git -C "$1" worktree list
}

# Fresh origin + seed + clone with a pushed feature branch; $1 = name.
mk() {
  git_ init -q --bare "$tmp/$1-origin.git"
  git_ clone -q "$tmp/$1-origin.git" "$tmp/$1-seed" 2>/dev/null
  echo one > "$tmp/$1-seed/a.txt"; git_ -C "$tmp/$1-seed" add -A; git_ -C "$tmp/$1-seed" commit -qm one
  git_ -C "$tmp/$1-seed" push -q origin main 2>/dev/null
  git_ clone -q "$tmp/$1-origin.git" "$tmp/$1" 2>/dev/null
  git_ -C "$tmp/$1" checkout -q -b feature/x
  echo two > "$tmp/$1/b.txt"; git_ -C "$tmp/$1" add -A; git_ -C "$tmp/$1" commit -qm two
  git_ -C "$tmp/$1" push -q origin feature/x 2>/dev/null
}
# Squash-merge feature/x into origin's main (through the seed), so the branch is not an ancestor of main.
squash() {
  git_ -C "$tmp/$1-seed" pull -q origin main 2>/dev/null
  echo two > "$tmp/$1-seed/b.txt"; git_ -C "$tmp/$1-seed" add -A; git_ -C "$tmp/$1-seed" commit -qm "squash two"
  echo x > "$tmp/$1-seed/c.txt"; git_ -C "$tmp/$1-seed" add -A; git_ -C "$tmp/$1-seed" commit -qm "later"
  git_ -C "$tmp/$1-seed" push -q origin main 2>/dev/null
}
tip() { git -C "$tmp/$1" rev-parse HEAD; }

# 1. Squash-merged branch in the main clone.
mk a; squash a
FAKE_HEAD="7\tMERGED\t$(tip a)\n" run "$tmp/a"
check "squash merge exits 0" 'rc 0'
check "squash merge lines" 'has "switched main" && grep -q "^pulled main [0-9a-f]*\.\.[0-9a-f]*$" "$tmp/out" && has "deleted feature/x"'
check "on main at origin/main, branch gone" '[ "$(git -C "$tmp/a" symbolic-ref --short HEAD)" = main ] && [ "$(git -C "$tmp/a" rev-parse HEAD)" = "$(git -C "$tmp/a" rev-parse origin/main)" ] && ! git -C "$tmp/a" show-ref --verify --quiet refs/heads/feature/x'
check "remote branch left alone" 'git -C "$tmp/a-origin.git" show-ref --verify --quiet refs/heads/feature/x'

# 1b. Remote branch deleted on merge (local tip equals the PR head).
mk a2; squash a2
git_ -C "$tmp/a2-origin.git" branch -q -D feature/x
FAKE_HEAD="7\tMERGED\t$(tip a2)\n" run "$tmp/a2"
check "remote branch gone, PR head matches: deleted" 'rc 0 && has "deleted feature/x"'

# 2. Unpushed commits refused, nothing changed.
mk b; squash b
echo more > "$tmp/b/m.txt"; git_ -C "$tmp/b" add -A; git_ -C "$tmp/b" commit -qm more
before=$(snap "$tmp/b")
FAKE_HEAD="7\tMERGED\t$(tip b)\n" run "$tmp/b"
check "unpushed commits refused" 'rc 1 && has "refused: feature/x has commits not on origin/feature/x"'
check "unpushed: repo unchanged" '[ "$(snap "$tmp/b")" = "$before" ]'

# 3. Dirty tree refused.
mk c; squash c
echo dirt > "$tmp/c/b.txt"
before=$(snap "$tmp/c")
FAKE_HEAD="7\tMERGED\t$(tip c)\n" run "$tmp/c"
check "dirty tree refused" 'rc 1 && has "refused: working tree is dirty"'
check "dirty: repo unchanged" '[ "$(snap "$tmp/c")" = "$before" ]'

# 4. Open PR refused; no PR refused.
mk d; squash d
before=$(snap "$tmp/d")
FAKE_HEAD="9\tOPEN\tabc\n7\tMERGED\t$(tip d)\n" run "$tmp/d"
check "open PR refused" 'rc 1 && has "refused: PR #9 is open"'
FAKE_HEAD="6\tCLOSED\tabc\n" run "$tmp/d"
check "closed unmerged refused" 'rc 1 && has "refused: no merged PR for feature/x"'
FAKE_HEAD="" run "$tmp/d"
check "no PR refused" 'rc 1 && has "refused: no merged PR for feature/x"'
check "PR refusals: repo unchanged" '[ "$(snap "$tmp/d")" = "$before" ]'

# 5. Worktree: the merged branch lives in a linked worktree; it is detached and kept.
mk e; git_ -C "$tmp/e" checkout -q main
git_ -C "$tmp/e" worktree add -q "$tmp/e-wt" feature/x 2>/dev/null; squash e
FAKE_HEAD="7\tMERGED\t$(tip e-wt)\n" run "$tmp/e-wt"
check "worktree detached" 'rc 0 && has "detached e-wt" && has "deleted feature/x"'
check "worktree kept at origin/main, main pulled" '[ -d "$tmp/e-wt" ] && [ "$(git -C "$tmp/e-wt" rev-parse HEAD)" = "$(git -C "$tmp/e" rev-parse origin/main)" ] && [ "$(git -C "$tmp/e" rev-parse main)" = "$(git -C "$tmp/e" rev-parse origin/main)" ] && ! git -C "$tmp/e" show-ref --verify --quiet refs/heads/feature/x'

# 6. --remove-worktree.
mk f; git_ -C "$tmp/f" checkout -q main
git_ -C "$tmp/f" worktree add -q "$tmp/f-wt" feature/x 2>/dev/null; squash f
FAKE_HEAD="7\tMERGED\t$(tip f-wt)\n" run "$tmp/f-wt" --remove-worktree
check "worktree removed" 'rc 0 && has "removed f-wt" && has "deleted feature/x" && [ ! -d "$tmp/f-wt" ]'

# 6b. Branch name reused after an old PR merged: new commits, pushed, not in the merged PR.
mk h; squash h
oldtip=$(tip h)
git_ -C "$tmp/h" checkout -q -B feature/x origin/main
echo new > "$tmp/h/n.txt"; git_ -C "$tmp/h" add -A; git_ -C "$tmp/h" commit -qm "new work"
git_ -C "$tmp/h" push -q -f origin feature/x 2>/dev/null
before=$(snap "$tmp/h")
FAKE_HEAD="7\tMERGED\t$oldtip\n" run "$tmp/h"
check "reused branch name refused" 'rc 1 && has "refused: feature/x has commits not in merged PR #7"'
check "reused branch: repo unchanged" '[ "$(snap "$tmp/h")" = "$before" ]'

# 6c. Commits pushed after the merge: remote branch holds them, the PR head does not.
mk i; squash i
oldtip=$(tip i)
echo late > "$tmp/i/l.txt"; git_ -C "$tmp/i" add -A; git_ -C "$tmp/i" commit -qm late
git_ -C "$tmp/i" push -q origin feature/x 2>/dev/null
before=$(snap "$tmp/i")
FAKE_HEAD="7\tMERGED\t$oldtip\n" run "$tmp/i"
check "commits pushed after merge refused" 'rc 1 && has "refused: feature/x has commits not in merged PR #7"'
check "pushed after merge: repo unchanged" '[ "$(snap "$tmp/i")" = "$before" ]'

# 6d. Main is checked out in another linked worktree: refused before acting.
mk j; git_ -C "$tmp/j" checkout -q --detach
git_ -C "$tmp/j" worktree add -q "$tmp/j-main" main 2>/dev/null
git_ -C "$tmp/j" worktree add -q "$tmp/j-wt" feature/x 2>/dev/null; squash j
before=$(snap "$tmp/j-wt")
FAKE_HEAD="7\tMERGED\t$(tip j-wt)\n" run "$tmp/j-wt"
check "main in another worktree refused" 'rc 1 && grep -q "^refused: main is checked out in .*j-main$" "$tmp/out"'
check "main elsewhere: repo unchanged" '[ "$(snap "$tmp/j-wt")" = "$before" ]'

# 7. No guarded branch: no origin/HEAD, no main or master.
mk g; squash g
git_ -C "$tmp/g" remote set-head origin -d 2>/dev/null
git_ -C "$tmp/g" branch -q -m main trunk 2>/dev/null
git_ -C "$tmp/g" update-ref -d refs/remotes/origin/main
before=$(snap "$tmp/g")
FAKE_HEAD="7\tMERGED\t$(tip g)\n" run "$tmp/g"
check "no guarded branch refused" 'rc 1 && has "refused: no guarded branch found"'
check "no guarded branch: repo unchanged" '[ "$(snap "$tmp/g")" = "$before" ]'

# 8. Usage.
run
check "no path is a usage error" 'rc 2'

finish
