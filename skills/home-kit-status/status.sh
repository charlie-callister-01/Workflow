#!/bin/sh
# status (the home kit body; a home's scripts/status is a thin caller): one table over every repo in the registry (home included): the branch read, last LOG line (date and gist),
# open PRs, next step, ideas waiting in the inbox, and live sessions. Printed and written to STATUS.md
# at home's root (gitignored). Fast by default: no network (no fetch, no gh PR lookups). Open PRs then come
# from the cache .status-prs (gitignored, written by --fetch), shown as `N (age)`, or `-` when there is none.
# --fetch fetches every repo, looks PRs up with gh and refreshes the cache (slow: a minute or two).
# Usage: sh status.sh --home <home> [--fetch] [--strict] [--out <file>]   (--home first: the home repo, its AGENTS.md registry, docs, STATUS.md; the default makes no network call)
# --out <file>: write the table there instead of home's STATUS.md (its folder is made).
# --strict: after the table, print `status: due (clone <short>)` for each registered repo with no clone (not a failure),
#   and exit 3 when a clone could not be read, or (with --fetch) a fetch or PR lookup failed, one `status: <repo>: ...` line each on stderr.
#   A lookup that failed because the repo has no docs/agents/workflow-settings.md also prints `status: due (add workflow settings to <short>)`.
#   A clone with no commits yet is not a failure (a `-` row). The table is printed and written first either way.
#   Without --strict these print `-` or `?` and exit 0, as before.
# Branch read: the newest, by commit date, of the branches holding a session note (the live sessions); none: main_branch.
#   A branch checked out in a worktree is read there (an unsaved note counts), else from the newer of its local and origin/ ref.
# Next step: that branch's session note `Next:` line, else its LOG line's `Next:` text.
# Live sessions: worktrees and branches (local or origin/) that hold workspace/sessions/<branch>.md.
# Reads LOG and notes itself, by path or (a branch not checked out) with `git cat-file -p <ref>:<path>`: session-facts would run a PR query per repo.
# Cheap by design: per repo 3 git calls + one cat-file --batch-check + two awks (+ up to two cat-file -p when the branch read is not checked out); ideas via one `idea --count` (always IDEA_NO_SYNC=1: counting never syncs).
# Never writes to any repo; the only files written are home's STATUS.md (or --out) and .status-prs (--fetch only). A missing clone gets `-` cells;
# a failed PR lookup or idea count gives `?`, never an abort (--strict only changes the exit code; a failed idea count never fails it).
# Env (tests): STATUS_REGISTRY_FILE (a registry list output), STATUS_REPO_FACTS (a repo-facts stand-in),
# STATUS_IDEA_CMD (a script printing `inbox: <short> <n> · ...`), STATUS_OUT (output file instead of STATUS.md),
# STATUS_PR_CACHE (cache file instead of home/.status-prs; lines `<repo name><TAB><prs><TAB><epoch>`).
# Registry paths are relative to home's AGENTS.md; a worktree beside the main clone resolves them the
# same way. Sibling kit folders (repos-registry, repo-facts) are found beside this folder, never from the home.
# Exit: 0 done, 1 bad use, 2 registry failure or the table could not be written, 3 --strict: a repo read, fetch or PR lookup failed.
set -u
export MSYS_NO_PATHCONV=1 GIT_TERMINAL_PROMPT=0
winpwd() { pwd -W 2>/dev/null || pwd; }
me=$(cd "$(dirname "$0")" && winpwd)
kitskills=$(cd "$me/.." && winpwd)
[ "${1:-}" = --home ] && [ -n "${2:-}" ] || { echo "status: usage: status.sh --home <home> [--fetch]" >&2; exit 1; }
home=$(cd "$2" && winpwd) || { echo "status: no such home: $2" >&2; exit 1; }
shift 2
tmpd=$(mktemp -d) && tmpd=$(cd "$tmpd" && winpwd) || exit 2
trap 'rm -rf "$tmpd"' EXIT
trap 'exit 130' INT TERM

usage="usage: status.sh --home <home> [--fetch] [--strict] [--out <file>]"
fetch= strict= outarg=
while [ $# -gt 0 ]; do
  case $1 in
    --fetch) fetch=1 ;;
    --strict) strict=1 ;;
    --out) [ -n "${2:-}" ] || { echo "status: --out needs a file" >&2; echo "$usage" >&2; exit 1; }; outarg=$2; shift ;;
    *) echo "status: unknown argument $1" >&2; echo "$usage" >&2; exit 1 ;;
  esac
  shift
done

skills=$kitskills
facts=${STATUS_REPO_FACTS:-$skills/repo-facts/repo-facts.sh}
out=${outarg:-${STATUS_OUT:-$home/STATUS.md}}
cache=${STATUS_PR_CACHE:-$home/.status-prs}
newcache=$tmpd/newcache; : > "$newcache"; now=$(date +%s)
duef=$tmpd/due; : > "$duef"; failf=$tmpd/fail; : > "$failf"   # --strict: due lines and failures (the repo loop is a subshell)

reg=$tmpd/reg
if [ -n "${STATUS_REGISTRY_FILE:-}" ]; then
  cat "$STATUS_REGISTRY_FILE" > "$reg" 2> "$tmpd/regerr"
else
  (unset MSYS_NO_PATHCONV; sh "$skills/repos-registry/repos-registry.sh" list "$home/AGENTS.md") > "$reg" 2> "$tmpd/regerr"
fi || { echo "status: registry: $(cat "$tmpd/regerr")" >&2; exit 2; }

# idea counts: "inbox: h 1 · k 1 · wf 2 · ? 1" -> one "<short> <n>" line each. Counted by `idea --count`
# (one parser); it counts local main without syncing (IDEA_NO_SYNC=1, also under --fetch) and reuses our registry list.
ideas=$tmpd/ideas; : > "$ideas"; ideas_ok=
if [ -n "${STATUS_IDEA_CMD:-}" ]; then ic=$(sh "$STATUS_IDEA_CMD" 2> /dev/null) && ideas_ok=1
else
  ic=$(IDEA_NO_SYNC=1 IDEA_REGISTRY_FILE="$reg" sh "$home/scripts/idea" --count 2> /dev/null) && ideas_ok=1
fi
[ -z "$ideas_ok" ] || printf '%s\n' "${ic#inbox:}" | tr -d '\r' | awk '{ n = split($0, a, " · "); for (i = 1; i <= n; i++) { sub(/^ +/, "", a[i]); if (a[i] != "") print a[i] } }' > "$ideas"

rows=$tmpd/rows
printf 'repo\tbranch\tlast LOG line\topen PRs\tnext step\tideas\tlive sessions\n' > "$rows"

# Per repo: 3 git calls (toplevel+branch, worktrees, refs), awk A (branch list, probes), one cat-file
# --batch-check, and one awk (P) that parses the settings, LOG, note, cache and idea counts into the row.
awk_a='
  { sub(/\r$/, "") }
  FILENAME == ARGV[1] {
    if ($0 ~ /^worktree /) w = substr($0, 10)
    if ($0 ~ /^branch refs\/heads\//) { b = substr($0, 19); print b "\t" w > wtsf; add(b) }
    next }
  { sub(/\t.*/, "") }   # the refs file: drop the commit date (awk P reads it)
  /^refs\/heads\// { add(substr($0, 12)); next }
  /^refs\/remotes\/origin\// { b = substr($0, 21); if (b != "HEAD") add(b) }
  function add(b,   f) {
    if (b in seen) return
    seen[b] = 1; print b > brsf
    f = b; gsub("/", "-", f); f = "workspace/sessions/" f ".md"
    print "refs/heads/" b ":" f; print "refs/remotes/origin/" b ":" f }'
awk_p='
  function trunc(s, n) { return length(s) > n ? substr(s, 1, n - 3) "..." : s }
  function cell(s) { gsub(/[\t|\r]/, " ", s); return s }
  function rd(f,   l, r) { r = ""; if ((getline l < f) > 0) r = l; close(f); return r }
  function rd8(r) { return (r in rdate) ? rdate[r] : 0 }   # a ref'"'"'s commit date, 0 when there is no such ref
  # a file of the chosen branch into arr (CR stripped), from its ref when set, else from base (a worktree); returns the line count
  function slurp(p, arr,   n, l, cmd) {
    n = 0
    if (ref != "") { cmd = "git -C \"" g "\" cat-file -p \"" ref ":" p "\" 2> /dev/null"; while ((cmd | getline l) > 0) { sub(/\r$/, "", l); arr[++n] = l } close(cmd) }
    else { while ((getline l < (base "/" p)) > 0) { sub(/\r$/, "", l); arr[++n] = l } close(base "/" p) }
    return n
  }
  BEGIN {
    # settings: log_file, main_branch
    lf = "docs/LOG.md"; mainb = "main"
    while ((getline l < (g "/docs/agents/workflow-settings.md")) > 0) {
      sub(/\r$/, "", l)
      if (l ~ /^- log_file: */) { v = l; sub(/^- log_file: */, "", v); sub(/[ #].*/, "", v); if (!lfs) { lfs = 1; if (v != "") lf = v } }
      if (l ~ /^- main_branch: */) { v = l; sub(/^- main_branch: */, "", v); sub(/[ #].*/, "", v); if (!mbs) { mbs = 1; if (v != "") mainb = v } }
    }
    close(g "/docs/agents/workflow-settings.md")
    # commit date of every local and origin/ ref (the refs file: "<refname><TAB><unix time>")
    while ((getline l < refsf) > 0) { sub(/\r$/, "", l); split(l, c, "\t"); rdate[c[1]] = c[2] + 0 }
    close(refsf)
    # live sessions: branches (local or origin) holding a session note; worktrees marked wt.
    # The newest of them by commit date (local or origin/, whichever is newer; a tie goes to the first by name)
    # is where the LOG line and next step are read; none: main_branch.
    while ((getline l < wtsf) > 0) { split(l, c, "\t"); wt[c[1]] = c[2] }
    m = 0
    while ((getline l < brsf) > 0) { sub(/$/, "", l); pos[l] = ++q; if (l != "HEAD" && l != mainb && l != "") br[++m] = l }
    close(brsf); close(wtsf); close(chkf)
    k = 0
    while ((getline l < chkf) > 0) { sub(/\r$/, "", l); has[++k] = (l !~ / missing$/) }
    # sort branches (the probes in chk follow the file order, so keep the index)
    for (i = 1; i <= m; i++) idx[i] = i
    for (i = 2; i <= m; i++) { v = idx[i]; j = i - 1; while (j >= 1 && br[idx[j]] > br[v]) { idx[j + 1] = idx[j]; j-- } idx[j + 1] = v }
    cnt = 0; live = ""; newest = ""; nd = -1
    for (i = 1; i <= m; i++) {
      b = br[idx[i]]; p = pos[b]; h = has[2 * p - 1] || has[2 * p]
      if (!h && (b in wt)) { s = b; gsub("/", "-", s); f = wt[b] "/workspace/sessions/" s ".md"; if ((getline x < f) >= 0) h = 1; close(f) }
      if (!h) continue
      cnt++; live = live (cnt > 1 ? ", " : "") b ((b in wt) ? " (wt)" : "")
      d = rd8("refs/heads/" b); if (rd8("refs/remotes/origin/" b) > d) d = rd8("refs/remotes/origin/" b)
      if (d > nd) { nd = d; newest = b }
    }
    live = cnt > 0 ? cnt ": " live : "-"
    # where to read: a checked-out branch from its worktree (an unsaved note counts), else from its ref:
    # the newer of local and origin/ that holds the note; main_branch from its local ref, else origin/
    srcb = newest != "" ? newest : mainb; ref = ""; base = g
    if (srcb in wt) base = wt[srcb]
    else if (newest != "") {
      p = pos[newest]; lr = "refs/heads/" newest; orr = "refs/remotes/origin/" newest
      ref = !has[2 * p] || (has[2 * p - 1] && rd8(lr) >= rd8(orr)) ? lr : orr
    }
    else if (("refs/heads/" mainb) in rdate) ref = "refs/heads/" mainb
    else if (("refs/remotes/origin/" mainb) in rdate) ref = "refs/remotes/origin/" mainb
    # last LOG line
    line = ""; nl = slurp(lf, L)
    for (i = 1; i <= nl; i++) if (L[i] ~ /^## /) { line = substr(L[i], 4); break }
    date = "-"; gist = "-"; lognext = ""
    if (line != "") {
      body = line
      if (match(line, /^[0-9][0-9-]*/)) {
        date = substr(line, 1, RLENGTH); r = substr(line, RLENGTH + 1)
        if (match(r, /^ \([^)]*\)/)) r = substr(r, RLENGTH + 1)
        if (match(r, /^: */)) body = substr(r, RLENGTH + 1)
      }
      i = index(body, "Next: ")
      if (i > 0) { lognext = substr(body, i + 6); body = substr(body, 1, i - 1) }
      sub(/ +$/, "", body); gist = trunc(body, 60)
    }
    # next step: the note of that branch, else the LOG line
    next_ = ""
    if (newest != "") {
      s = newest; gsub("/", "-", s); nn = slurp("workspace/sessions/" s ".md", N)
      for (i = 1; i <= nn; i++) if (N[i] ~ /^Next: */) { next_ = N[i]; sub(/^Next: */, "", next_); break }
    }
    if (next_ == "") next_ = lognext
    if (next_ == "") next_ = "-"
    next_ = trunc(next_, 70)
    # open PRs
    if (prs == "") {
      prs = "-"
      while ((getline l < cache) > 0) {
        sub(/\r$/, "", l); split(l, c, "\t")
        if (c[1] == name) {
          age = now - c[3]; if (age < 0) age = 0
          ag = age < 3600 ? int(age / 60) "m" : age < 172800 ? int(age / 3600) "h" : int(age / 86400) "d"
          prs = c[2] " (" ag " old)"; break
        }
      }
      close(cache)
    }
    # ideas
    n = ""
    while ((getline l < ideasf) > 0) { split(l, c, " "); if (c[1] == short || c[1] == name || c[1] == hk) { n = c[2]; break } }
    close(ideasf)
    if (!ideas_ok) n = "?"; else if (n == "") n = 0
    printf "%s\t%s\t%s %s\t%s\t%s\t%s\t%s\n", label, cell(srcb), date, cell(gist), prs, cell(next_), n, cell(live)
  }'

sed 's/\r$//' "$reg" | while IFS="$(printf '\t')" read -r name path url kind what short; do
  [ -n "$name" ] || continue
  label=$name
  ds=$name   # the name due lines use: the short name, else the name
  [ -z "${short:-}" ] || [ "$short" = - ] || { label="$name ($short)"; ds=$short; }
  gpath=$(cygpath -m "$path" 2> /dev/null) || gpath=$path
  if ! git -C "$gpath" rev-parse --show-toplevel --abbrev-ref HEAD > "$tmpd/tb" 2> /dev/null; then
    printf '%s\t-\t-\t-\t-\t-\t-\n' "$label" >> "$rows"
    # a repo with no commits yet (unborn HEAD) fails the probe but is readable: not a failure
    if [ ! -e "$gpath" ]; then echo "status: due (clone $ds)" >> "$duef"
    elif ! git -C "$gpath" rev-parse --git-dir > /dev/null 2>&1; then echo "status: $name: cannot read the repo at $path" >> "$failf"; fi
    continue
  fi
  IFS= read -r top < "$tmpd/tb"   # line 2 (the branch) only makes the probe fail on an unborn HEAD
  top=$(printf "%s" "$top" | tr -d "\r")
  [ -z "$fetch" ] || git -C "$gpath" fetch --quiet > /dev/null 2>&1 || echo "status: $name: fetch failed" >> "$failf"

  # open PRs: only --fetch asks gh (and refreshes the cache); the default run reads the cache in awk P
  prs=
  if [ -n "$fetch" ]; then
    prs='?'
    old=$(awk -F'\t' -v n="$name" '$1 == n { print $2 "\t" $3; exit }' "$cache" 2> /dev/null | tr -d '\r')
    if p=$(unset MSYS_NO_PATHCONV; sh "$facts" "$gpath" prs 2> /dev/null < /dev/null); then
      v=$(printf '%s\n' "$p" | sed -n 's/^prs: *\([0-9][0-9]*\).*/\1/p' | head -n 1)
      if [ -n "$v" ]; then prs=$v; printf '%s\t%s\t%s\n' "$name" "$v" "$now" >> "$newcache"; fi
    fi
    # a failed lookup is a --strict failure; a repo without workflow settings cannot be looked up, and a due line says so
    [ "$prs" != '?' ] || echo "status: $name: PR lookup failed" >> "$failf"
    [ "$prs" != '?' ] || [ -f "$gpath/docs/agents/workflow-settings.md" ] || echo "status: due (add workflow settings to $ds)" >> "$duef"
    # a failed lookup keeps the repo's old cache entry for the next default run
    [ "$prs" != '?' ] || [ -z "$old" ] || printf '%s\t%s\n' "$name" "$old" >> "$newcache"
  fi

  # the count is keyed by short name; home may be keyed `home` (its registry name in a worktree differs)
  hk=-; [ "$top" != "$home" ] || hk=home

  git -C "$gpath" worktree list --porcelain > "$tmpd/wtraw" 2> /dev/null
  git -C "$gpath" for-each-ref --format='%(refname)%09%(committerdate:unix)' refs/heads refs/remotes/origin > "$tmpd/refs" 2> /dev/null
  awk -v wtsf="$tmpd/wts" -v brsf="$tmpd/brs" "$awk_a" "$tmpd/wtraw" "$tmpd/refs" 2> /dev/null > "$tmpd/probes"
  : >> "$tmpd/wts"; : >> "$tmpd/brs"
  git -C "$gpath" cat-file --batch-check < "$tmpd/probes" 2> /dev/null > "$tmpd/chk"
  awk -v g="$gpath" -v label="$label" -v name="$name" -v short="${short:--}" -v hk="$hk" \
    -v prs="$prs" -v cache="$cache" -v now="$now" -v ideasf="$ideas" -v ideas_ok="${ideas_ok:-0}" \
    -v wtsf="$tmpd/wts" -v brsf="$tmpd/brs" -v chkf="$tmpd/chk" -v refsf="$tmpd/refs" "$awk_p" >> "$rows"
  rm -f "$tmpd/wts" "$tmpd/brs"
done

# markdown table
awk -F'\t' '
  NR == 1 { line = "|"; sep = "|"; for (i = 1; i <= NF; i++) { line = line " " $i " |"; sep = sep " --- |" } print line; print sep; next }
  { line = "|"; for (i = 1; i <= NF; i++) line = line " " $i " |"; print line }' "$rows" > "$tmpd/table"
cat "$tmpd/table"
{ mkdir -p "$(dirname "$out")" && cp "$tmpd/table" "$out"; } 2> /dev/null || { echo "status: cannot write $out" >&2; exit 2; }
[ -z "$fetch" ] || cp "$newcache" "$cache" 2> /dev/null || echo "status: cannot write $cache" >&2
[ -n "$strict" ] || exit 0
cat "$duef"
[ -s "$failf" ] || exit 0
cat "$failf" >&2
exit 3
