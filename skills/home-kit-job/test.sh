#!/bin/sh
# Fixture test for job.sh (the home kit body): the whole job in a throwaway home repo, with stub sibling kit
# folders (markers, machine-inventory, status, main-commit, repos-registry) that record their calls and answer from files; it never
# touches this repo or a real home. A mutation check at the end runs the suite against broken copies of the script.
# Usage: sh skills/home-kit-job/test.sh    (one line per check, exit 1 if any fail)
set -u
sdir="$(cd "$(dirname "$0")" && pwd)"
real="$sdir/job.sh"
tmp=$(mktemp -d) && tmp=$(cd "$tmp" && { pwd -W 2>/dev/null || pwd; }) || exit 2
trap 'rm -rf "$tmp"' EXIT INT TERM
fails=0
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid
export HOME_JOB_MACHINE=BOX-1 HOME_JOB_NOW="2026-01-05 08:15"

ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; sed 's/^/     out: /' "$tmp/out"; sed 's/^/     err: /' "$tmp/err"; fi; }
rc() { [ "$(cat "$tmp/rc")" = "$1" ]; }
has() { grep -qxF -- "$1" "$2"; }   # <line> <file>: the file has exactly that line

# stub kit: each stub logs "<name> <args> [machine]" to $STUB/calls and answers from files in $STUB
kit=$tmp/kit; STUB=$tmp/stub; export STUB
mkdir -p "$kit/home-kit-job" "$kit/home-kit-markers" "$kit/home-kit-machine-inventory" "$kit/home-kit-status" "$kit/home-kit-main-commit" "$kit/repos-registry"
# the registry: Gamma (short g) and Beta (short bt)
cat > "$kit/repos-registry/repos-registry.sh" <<'EOF'
#!/bin/sh
echo "registry $*" >> "$STUB/calls"
printf 'Gamma\t../gamma\thttps://example.invalid/gamma\tshared\tGamma repo\tg\nBeta\t../beta\thttps://example.invalid/beta\tshared\tBeta repo\tbt\n'
EOF
cat > "$kit/home-kit-markers/markers.sh" <<'EOF'
#!/bin/sh
shift 2; echo "markers ${1:-run} $MARKERS_MACHINE" >> "$STUB/calls"
if [ "${1:-}" = --due ]; then cat "$STUB/markers-due-$MARKERS_MACHINE" 2> /dev/null; exit 0; fi
cat "$STUB/markers-out" 2> /dev/null || echo "markers: 2 rows added, 0 skipped as running, pushed"
exit "$(cat "$STUB/markers-rc" 2> /dev/null || echo 0)"
EOF
cat > "$kit/home-kit-machine-inventory/machine-inventory.sh" <<'EOF'
#!/bin/sh
shift 2; echo "inventory ${1:-run} $INVENTORY_MACHINE" >> "$STUB/calls"
if [ "${1:-}" = --due ]; then cat "$STUB/inventory-due-$INVENTORY_MACHINE" 2> /dev/null; exit 0; fi
echo pushed
EOF
cat > "$kit/home-kit-status/status.sh" <<'EOF'
#!/bin/sh
echo "status $*" >> "$STUB/calls"
while [ $# -gt 0 ]; do [ "$1" = --out ] && out=$2; shift; done
rc=$(cat "$STUB/status-rc" 2> /dev/null || echo 0)
[ "$rc" = 2 ] || printf '| repo | branch |\n| --- | --- |\n| Alpha (a) | main |\n' | tee "$out"
cat "$STUB/status-due" 2> /dev/null
cat "$STUB/status-err" >&2 2> /dev/null
exit "$rc"
EOF
cat > "$kit/home-kit-main-commit/main-commit.sh" <<'EOF'
#!/bin/sh
shift 2
if [ "$1" = sync ]; then echo "main-commit sync GCM_INTERACTIVE=${GCM_INTERACTIVE:-}" >> "$STUB/calls"; exit "$(cat "$STUB/sync-rc" 2> /dev/null || echo 0)"; fi
echo "main-commit $1 $2 $4 $5" >> "$STUB/calls"; cp "$3" "$STUB/page"
cat "$STUB/commit-out" 2> /dev/null || echo pushed
EOF

# the home: main holds markers for box-1 and box-2, machines for box-3
h=$tmp/home
mkdir -p "$h/docs/agents" "$h/markers" "$h/machines"
git init -q -b main "$h"; git -C "$h" config core.autocrlf false
printf '# Workflow settings\n\n- main_branch: main\n' > "$h/docs/agents/workflow-settings.md"
: > "$h/markers/box-1.tsv"; : > "$h/markers/box-2.tsv"; : > "$h/machines/box-3.md"; : > "$h/machines/box-1.md"
git -C "$h" add -A; git -C "$h" commit -qm fixture

reset() { rm -rf "$STUB"; mkdir -p "$STUB"; : > "$STUB/calls"; }
run() { sh "$1" --home "$h" ${2:-} > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"; }
calls() { cat "$STUB/calls"; }

suite() { # <job.sh to test>
  j=$kit/home-kit-job/job.sh
  cp "$1" "$j"
  rm -f "$h/.home-job.log"

  echo "== a good run"
  reset
  echo "markers: due (last sweep 30 days ago)" > "$STUB/markers-due-box-2"
  echo "inventory: stale (40 days)" > "$STUB/inventory-due-box-3"
  echo "status: due (clone g)" > "$STUB/status-due"
  run "$j"
  check "good: exit 0" 'rc 0'
  check "good: prints the log line" 'has "home-job: 2026-01-05 08:15 good" "$tmp/out"'
  check "good: log line" 'has "2026-01-05 08:15 good" "$h/.home-job.log"'
  check "good: status runs with fetch and strict" 'calls | grep -q "^status --home .* --fetch --strict --out "'
  check "good: this machine not due, so markers and inventory do not run" '! calls | grep -q "run box-1"'
  check "good: page committed by replace of status/status.md with the daily message" 'has "main-commit replace status/status.md -m chore(status): daily run" "$STUB/calls"'
  check "good: page has the Last updated line" 'has "Last updated: 2026-01-05 08:15 on box-1 (Home job)." "$STUB/page"'
  check "good: page has the table" 'has "| Alpha (a) | main |" "$STUB/page"'
  check "good: Due list has other machines by override" 'has "- box-2: markers: due (last sweep 30 days ago)" "$STUB/page" && has "- box-3: inventory: stale (40 days)" "$STUB/page"'
  check "good: Due list has status due lines" 'has "- clone g" "$STUB/page"'
  check "good: main synced first, with no credential prompt allowed" '[ "$(calls | head -n 1)" = "main-commit sync GCM_INTERACTIVE=never" ]'
  check "good: this machine (hostname BOX-1, file box-1) is not in the Due list" '! grep -q "box-1:" "$STUB/page"'
  check "good: other machines are asked once each, this one never" 'calls | grep -q "^markers --due box-3$" && calls | grep -q "^inventory --due box-2$" && [ "$(calls | grep -c -- "--due box-1$")" = 2 ]'
  check "good: no failed lines" '! grep -q "failed" "$STUB/page"'

  echo "== scheduled run after a good one the same day"
  reset
  run "$j" --scheduled
  check "skip: exit 0 and says so" 'rc 0 && has "home-job: skipped (today'"'"'s run was good)" "$tmp/out"'
  check "skip: nothing runs" '[ ! -s "$STUB/calls" ]'
  check "skip: no log line" '[ "$(wc -l < "$h/.home-job.log")" -eq 1 ]'

  echo "== by hand after a good one"
  reset
  run "$j"
  check "by hand: runs anyway" 'rc 0 && calls | grep -q "^status "'

  echo "== a failed run: status strict failure"
  rm -f "$h/.home-job.log"; reset
  echo 3 > "$STUB/status-rc"; echo "status: Beta: PR lookup failed" > "$STUB/status-err"
  echo "status: due (clone z)" > "$STUB/status-due"
  run "$j" --scheduled
  check "failed: exit 3" 'rc 3'
  check "failed: reason in the log" 'has "2026-01-05 08:15 failed: Beta: PR lookup failed" "$h/.home-job.log"'
  check "failed: rows that could be built are still written" 'has "| Alpha (a) | main |" "$STUB/page"'
  check "failed: failure and due lines in the Due list" 'has "- failed: Beta: PR lookup failed" "$STUB/page" && has "- clone z" "$STUB/page"'
  check "failed: no settings due line, so the registry is not read" '! calls | grep -q "^registry "'

  echo "== scheduled run after a failed one"
  reset
  run "$j" --scheduled
  check "retry: runs" 'rc 0 && calls | grep -q "^status "'
  check "retry: good line added after the failed one" '[ "$(tail -n 1 "$h/.home-job.log")" = "2026-01-05 08:15 good" ] && [ "$(wc -l < "$h/.home-job.log")" -eq 2 ]'

  echo "== a lookup failed only for want of workflow settings"
  rm -f "$h/.home-job.log"; reset
  echo 3 > "$STUB/status-rc"; echo "status: Gamma: PR lookup failed" > "$STUB/status-err"
  echo "status: due (add workflow settings to g)" > "$STUB/status-due"
  run "$j"
  check "no settings: the run is good" 'rc 0 && has "2026-01-05 08:15 good" "$h/.home-job.log"'
  check "no settings: due, not failed, on the page" 'has "- add workflow settings to g" "$STUB/page" && ! grep -q "failed" "$STUB/page"'
  check "no settings: read from home's registry" 'calls | grep -q "^registry list .*/AGENTS.md$"'
  reset
  echo 3 > "$STUB/status-rc"; printf 'status: Gamma: PR lookup failed\nstatus: Beta: PR lookup failed\nstatus: Beta: fetch failed\n' > "$STUB/status-err"
  echo "status: due (add workflow settings to g)" > "$STUB/status-due"
  run "$j"
  check "no settings plus real failures: only the real ones fail the run" 'rc 3 && [ "$(tail -n 1 "$h/.home-job.log")" = "2026-01-05 08:15 failed: Beta: PR lookup failed; Beta: fetch failed" ]'

  echo "== a queued push fails the run"
  rm -f "$h/.home-job.log"; reset
  echo "queued: push failed (offline)" > "$STUB/commit-out"
  run "$j"
  check "queued: exit 3" 'rc 3'
  check "queued: reason in the log" 'has "2026-01-05 08:15 failed: main-commit: queued: push failed (offline)" "$h/.home-job.log"'

  echo "== this machine due"
  rm -f "$h/.home-job.log"; reset
  echo "markers: due (no sweep yet)" > "$STUB/markers-due-box-1"
  echo "inventory: missing" > "$STUB/inventory-due-box-1"
  echo "markers: 1 rows added, 0 skipped as running, queued: offline" > "$STUB/markers-out"
  run "$j"
  check "due here: markers and inventory run for this machine" 'calls | grep -q "^markers run box-1$" && calls | grep -q "^inventory run box-1$"'
  check "due here: they run before status" '[ "$(calls | grep -n "^markers run" | cut -d: -f1)" -lt "$(calls | grep -n "^status " | cut -d: -f1)" ]'
  check "due here: a queued line in markers output fails the run" 'rc 3 && grep -q "failed: markers: queued: offline" "$h/.home-job.log"'
  check "due here: this machine's due lines are not in the Due list" '! grep -q "box-1:" "$STUB/page"'

  echo "== a failing step"
  rm -f "$h/.home-job.log"; reset
  echo "markers: due (no sweep yet)" > "$STUB/markers-due-box-1"; echo 1 > "$STUB/markers-rc"
  run "$j"
  check "step exit: fails the run, the rest still runs" 'rc 3 && grep -q "failed: markers exited 1" "$h/.home-job.log" && calls | grep -q "^main-commit "'

  echo "== a failed sync"
  rm -f "$h/.home-job.log"; reset
  echo 1 > "$STUB/sync-rc"
  run "$j"
  check "sync failed: fails the run, the page is still committed" 'rc 3 && grep -q "failed: sync exited 1" "$h/.home-job.log" && calls | grep -q "^main-commit replace "'

  echo "== no table"
  rm -f "$h/.home-job.log"; reset
  echo 2 > "$STUB/status-rc"; echo "status: registry: broken" > "$STUB/status-err"
  run "$j"
  check "no table: page says so and the run fails with the reason" 'rc 3 && grep -q "could not be built" "$STUB/page" && grep -q "failed: status exited 2 (status: registry: broken)" "$h/.home-job.log"'

  echo "== the log keeps 200 lines"
  reset
  i=0; while [ $i -lt 250 ]; do echo "2025-01-01 00:00 good"; i=$((i + 1)); done > "$h/.home-job.log"
  run "$j"
  check "log: trimmed to 200, newest last" '[ "$(wc -l < "$h/.home-job.log")" -eq 200 ] && [ "$(tail -n 1 "$h/.home-job.log")" = "2026-01-05 08:15 good" ]'

  echo "== bad use"
  sh "$j" > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"
  check "no --home: exit 1" 'rc 1'
  sh "$j" --home "$h" --nope > "$tmp/out" 2> "$tmp/err"; echo $? > "$tmp/rc"
  check "unknown argument: exit 1" 'rc 1'
}

suite "$real"

mutate() { # <label> <sed expr>
  sed "$2" "$real" > "$tmp/mut"
  if cmp -s "$real" "$tmp/mut"; then bad "mutation '$1' did not apply"; return; fi
  saved_fails=$fails; fails=0; suite "$tmp/mut" > "$tmp/mutlog" 2>&1; caught=$(grep -c '^FAIL' "$tmp/mutlog")
  fails=$saved_fails
  if [ "$caught" -gt 0 ]; then ok "mutation caught: $1 ($caught checks failed)"; else bad "mutation survived: $1"; fi
}
echo "== mutations"
mutate "scheduled run never skips" 's/if \[ -n "\$scheduled" \] && grep/if false \&\& grep/'
mutate "skips after a failed run too" 's/ good\\\$" "\$log"/" "$log"/'
mutate "queued line ignored" "s/grep -o 'queued:.\*'/grep -o 'NEVER'/"
mutate "step exit code ignored" 's/if \[ "\$r" -ne 0 \]; then$/if false; then/'
mutate "status strict failures ignored" 's/if \[ "\$r" -eq 3 \]; then$/if false; then/'
mutate "status not strict" 's/ --fetch --strict / --fetch /'
mutate "this machine counted as another" 's/\[ "\$m" != "\$machine" \] || continue/: || continue/'
mutate "markers run even when not due" 's/\[ -z "\$d" \] || step markers/step markers/'
mutate "page not committed on a failed run" 's/^step main-commit/[ -s "$fails" ] || step main-commit/'
mutate "wrong commit message" 's/chore(status): daily run/chore(status): update/'
mutate "failed run exits 0" 's/^\[ -s "\$fails" \] && exit 3$/:/'
mutate "missing-settings lookup still fails the run" 's/grep -vxF -f "\$tmpd\/skip"/grep -vxF -f \/dev\/null/'
mutate "every failed lookup excused" 's/(\$6 in ns) || (\$1 in ns)/1/'
mutate "machine name not made lower case" "s/| tr 'A-Z' 'a-z' | tr -c/| tr -c/"
mutate "main not synced first" 's/^step sync sh/: step sync sh/'
mutate "credential prompts allowed" 's/ GCM_INTERACTIVE=never//'
mutate "log not trimmed" 's/tail -n 199 "\$log"/cat "$log"/'

[ "$fails" -eq 0 ] && echo "all ok" || echo "$fails FAILED"
[ "$fails" -eq 0 ]
