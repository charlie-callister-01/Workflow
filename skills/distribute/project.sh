#!/bin/sh
# project.sh: distribute's project target. distribute.sh hands off here (a copy read from origin/main).
# Reads templates/files.txt at origin/main, plans, then applies:
#   owned files   planned against docs/agents/.distribute-manifest: copy, replace, remove (lib.sh)
#   seeded files  copied only when missing: copy, else `skip: <file> (exists)`
# Last line: `workflow_version: <origin/main sha>`. See README.md.
#
# Usage: sh project.sh --toolbox <path> --to <project> [--stakes spike|everyday|production] [--audience personal|shared]
#   [--working-rules yes|no] [--deploy yes|no] [--platform github|azure] [--base <version>] [--dry-run]
# Needs POSIX sh, git, tar, awk and sed (Git for Windows ships all of them).

set -eu

die() { echo "distribute: $*" >&2; exit 1; }

# The project target's hooks for lib.sh's manifest_apply.
installed_ref() { echo "$sha"; }
after_copy() { :; }

# Does this row's condition hold for this run? Terms stakes=<s>, audience=<a>, platform=<p>, joined by commas
# (all must hold); a term's value may list alternatives with | (stakes=everyday|production). No condition: always.
condition_holds() {
  [ -n "$1" ] || return 0
  c_old=$IFS; IFS=,; set -- $1; IFS=$c_old
  for term in "$@"; do
    case "$term" in
      stakes=*) cur=$stakes ;;
      audience=*) cur=$audience ;;
      platform=*) cur=$platform ;;
      *) die "files.txt: unknown condition '$term' (only stakes=, audience= and platform=)" ;;
    esac
    case "|${term#*=}|" in *"|$cur|"*) ;; *) return 1 ;; esac
  done
}

# Fill a fresh AGENTS.md from the template: $1 template, $2 output, $3 file holding the Checks lines.
# The shared-only block stays (markers gone) for a shared project, else goes; Working rules likewise with
# --working-rules yes. The marker comment always goes, and so does the blank line it leaves behind.
fill_agents() {
  awk -v shared="$audience" -v wr="$working_rules" -v cf="$3" '
    /^<!-- Marker names/ { skipc = 1 }
    skipc { if ($0 ~ /-->/) skipc = 0; next }
    /^<!-- shared-only:start -->/ { if (shared != "shared") dropS = 1; next }
    /^<!-- shared-only:end -->/ { dropS = 0; next }
    /^<!-- working-rules:start -->/ { if (wr != "yes") dropW = 1; next }
    /^<!-- working-rules:end -->/ { dropW = 0; next }
    dropS || dropW { next }
    /^$/ { if (pb) next; pb = 1; print; next }
    { pb = 0 }
    $0 == "{{checks}}" { while ((getline l < cf) > 0) print l; close(cf); next }
    { print }
  ' "$1" > "$2"
}

# Fill the `## Seeded from` placeholders of a fresh workflow-settings.md: $1 template, $2 output.
fill_settings() {
  sed -e "s/{{audience}}/$audience/" -e "s/{{stakes}}/$stakes/" -e "s/{{seeded}}/$(date +%F)/" \
      -e "s/{{seed_version}}/$sha/" "$1" > "$2"
}

# Read a files.txt into <owned.tsv> and <seeded.tsv> (source<TAB>destination), keeping the rows this run's profile and platform select.
read_rows() {
  : > "$2"; : > "$3"
  while read -r kind src dest cond; do
    case "$kind" in ""|"#"*) continue ;; esac
    [ -n "$src" ] && [ -n "$dest" ] || die "files.txt: row needs <kind> <source> <destination>: $kind $src"
    condition_holds "$cond" || continue
    case "$kind" in
      owned) printf '%s\t%s\n' "$src" "$dest" >> "$2" ;;
      seeded) printf '%s\t%s\n' "$src" "$dest" >> "$3" ;;
      *) die "files.txt: unknown kind '$kind' (owned or seeded)" ;;
    esac
  done < "$1"
}

# files.txt for the toolbox versions before templates/files.txt existed (every commit before it was added,
# back to the first version): the mapping the old tools/Install-Workflow.ps1 had. Seeded rows are what that
# installer copied once; it copied every file of templates/docs/agents, STATUS, HANDOFF, PLAN, the phase and
# ADR templates for every stakes but spike (the old full and fast-lane profiles), and it never overwrote anything.
old_files_txt() {
  cat <<'EOF'
owned templates/.githooks/pre-commit .githooks/pre-commit
owned templates/.githooks/pre-push .githooks/pre-push
owned templates/.githooks/policy.sh .githooks/policy.sh
owned templates/.githooks/parse.awk .githooks/parse.awk
owned templates/.githooks/defaults.md .githooks/defaults.md
owned platforms/github.md docs/agents/platform.md platform=github
owned platforms/azure.md docs/agents/platform.md platform=azure
owned tools/New-AzurePr.ps1 tools/New-AzurePr.ps1 platform=azure
owned tools/Export-StandaloneHtml.ps1 tools/Export-StandaloneHtml.ps1
seeded templates/AGENTS.md AGENTS.md
seeded templates/CLAUDE.md CLAUDE.md
seeded templates/docs/agents/briefs.md docs/agents/briefs.md
seeded templates/docs/agents/domain.md docs/agents/domain.md
seeded templates/docs/agents/issue-tracker.md docs/agents/issue-tracker.md
seeded templates/docs/agents/triage-labels.md docs/agents/triage-labels.md
seeded templates/docs/agents/workflow-settings.md docs/agents/workflow-settings.md
seeded templates/docs/LOG.md docs/LOG.md
seeded templates/.gitattributes .gitattributes
seeded templates/docs/STATUS.md docs/STATUS.md stakes=everyday|production
seeded templates/docs/HANDOFF.md docs/HANDOFF.md stakes=everyday|production
seeded templates/docs/PLAN.md docs/PLAN.md stakes=everyday|production
seeded templates/docs/phases/P-NN.md docs/phases/P-01.md stakes=everyday|production
seeded templates/docs/adr/0000-template.md docs/adr/0000-template.md stakes=everyday|production
EOF
}

# --base: a seeded file the project has and the toolbox changed since the base is merged three ways
# (base = the template then, theirs = the template now, ours = the project's file) into $work/merged/<dest>;
# the project's file is never written. Returns 1 when there is nothing to merge.
plan_merge() {
  bsrc=$(awk -F'\t' -v d="$2" '$2 == d { print $1; exit }' "$work/base-seeded.tsv")
  [ -n "$bsrc" ] && [ -f "$work/base/$bsrc" ] || return 1
  ! cmp -s "$work/base/$bsrc" "$work/src/$1" || return 1
  # Merged into $work (a temp folder) either way; a real run copies it to workspace/refit/update/ later.
  if merge_one "$work/base/$bsrc" "$to/$2" "$work/src/$1" "$work/merged/$2"; then
    printf 'merge-clean\t%s\twritten to workspace/refit/update/%s\n' "$2" "$2" >> "$work/plan"
  else
    printf 'conflict\t%s\t%s conflict(s) marked in workspace/refit/update/%s\n' "$2" "$merge_conflicts" "$2" >> "$work/plan"
    if [ "$dry" -eq 1 ]; then
      mkdir -p "$(dirname "$work/hunks/$2")"
      conflict_hunks "$work/merged/$2" > "$work/hunks/$2"
    fi
  fi
}

# Turn the seeded hooks on: stage them executable and set core.hooksPath (it does not travel with a clone).
enable_hooks() {
  [ -f "$to/.githooks/pre-commit" ] || return 0
  if [ ! -e "$to/.git" ]; then
    echo "note: not a git repo, so core.hooksPath is not set and the hooks are not staged executable (git config core.hooksPath .githooks; git add --chmod=+x .githooks/pre-commit .githooks/pre-push)"
    return 0
  fi
  current=$(git -C "$to" config --get core.hooksPath 2>/dev/null || true)
  if [ "$dry" -eq 1 ]; then
    echo "would run: git add --chmod=+x .githooks/pre-commit .githooks/pre-push"
    echo "would set: core.hooksPath = .githooks (unless it is already set to something else)"
    return 0
  fi
  if git -C "$to" add --chmod=+x .githooks/pre-commit .githooks/pre-push; then
    echo "staged: .githooks/pre-commit and pre-push executable (100755)"
  else
    echo "note: could not stage the hooks executable; run: git add --chmod=+x .githooks/pre-commit .githooks/pre-push"
  fi
  if [ "$current" = .githooks ]; then
    echo "set: core.hooksPath = .githooks (already)"
  elif [ -n "$current" ]; then
    echo "note: core.hooksPath is already '$current', left alone; to use the toolbox hooks run: git config core.hooksPath .githooks"
  elif git -C "$to" config core.hooksPath .githooks; then
    echo "set: core.hooksPath = .githooks"
  else
    echo "note: could not set core.hooksPath; run: git config core.hooksPath .githooks"
  fi
}

main() {
  toolbox=""; to=""; stakes=everyday; audience=personal; working_rules=no; deploy=no; platform=github; dry=0; base=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --toolbox) [ "$#" -ge 2 ] || die "--toolbox needs a value"; toolbox=$2; shift 2 ;;
      --to) [ "$#" -ge 2 ] || die "--to needs a value"; to=$2; shift 2 ;;
      --stakes) [ "$#" -ge 2 ] || die "--stakes needs a value"; stakes=$2; shift 2 ;;
      --audience) [ "$#" -ge 2 ] || die "--audience needs a value"; audience=$2; shift 2 ;;
      --working-rules) [ "$#" -ge 2 ] || die "--working-rules needs a value"; working_rules=$2; shift 2 ;;
      --deploy) [ "$#" -ge 2 ] || die "--deploy needs a value"; deploy=$2; shift 2 ;;
      --platform) [ "$#" -ge 2 ] || die "--platform needs a value"; platform=$2; shift 2 ;;
      --base) [ "$#" -ge 2 ] || die "--base needs a value"; base=$2; shift 2 ;;
      --dry-run) dry=1; shift ;;
      *) die "unknown option '$1'" ;;
    esac
  done
  [ -n "$toolbox" ] || die "--toolbox <path> is required (run through distribute.sh)"
  [ -n "$to" ] || die "--to <project> is required"
  [ -d "$to" ] || die "project folder not found: $to"
  to=$(cd "$to" && pwd)
  toolbox=$(cd "$toolbox" && pwd)
  case "$stakes" in spike|everyday|production) ;; *) die "--stakes must be spike, everyday or production" ;; esac
  case "$audience" in personal|shared) ;; *) die "--audience must be personal or shared" ;; esac
  case "$working_rules$deploy" in yesyes|yesno|noyes|nono) ;; *) die "--working-rules and --deploy take yes or no" ;; esac

  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  trap 'exit 1' INT TERM

  # The toolbox at origin/main, never the working tree; lib.sh from the same ref.
  git -C "$toolbox" fetch --quiet origin || die "git fetch failed in $toolbox"
  ref=origin/main
  sha=$(git -C "$toolbox" rev-parse --short "$ref")
  bsha=""
  if [ -n "$base" ]; then
    # A base that is no ancestor of origin/main falls back to the merge base; an unknown one to the fixed
    # old table (no base templates, so nothing is merged, only retired rows are reported). Both warn.
    if bsha=$(git -C "$toolbox" rev-parse --verify --quiet "$base^{commit}"); then
      if ! git -C "$toolbox" merge-base --is-ancestor "$bsha" "$ref"; then
        mb=$(git -C "$toolbox" merge-base "$bsha" "$ref" 2>/dev/null || true)
        if [ -n "$mb" ]; then
          echo "warning: --base $base is not an ancestor of origin/main; using the merge base $(git -C "$toolbox" rev-parse --short "$mb")" >&2
          bsha=$mb
        else
          echo "warning: --base $base shares no history with origin/main; using the fixed old file table (nothing is merged)" >&2
          bsha=""
        fi
      fi
    else
      echo "warning: --base $base is not a toolbox version (no such commit in $toolbox); using the fixed old file table (nothing is merged)" >&2
      bsha=""
    fi
  fi
  git -C "$toolbox" show "$ref:skills/distribute/lib.sh" > "$work/lib.sh" 2>/dev/null ||
    die "skills/distribute/lib.sh is missing from the toolbox ref $ref"
  . "$work/lib.sh"
  target=project; skills_dir=$to; beta=""
  manifest="$to/docs/agents/.distribute-manifest"

  extract "$toolbox" "$ref" "$work/src" templates/files.txt "seeds/$stakes.md"
  [ -f "$work/src/templates/files.txt" ] || die "templates/files.txt is missing from the toolbox ref $ref"

  # The file list: rows that apply to this stakes, audience and platform, as owned.tsv / seeded.tsv (source<TAB>destination).
  read_rows "$work/src/templates/files.txt" "$work/owned.tsv" "$work/seeded.tsv"
  # --base: the same list at the base version (the fixed table before files.txt existed), and its sources.
  : > "$work/base-seeded.tsv"
  if [ -n "$base" ]; then
    [ -z "$bsha" ] || extract "$toolbox" "$bsha" "$work/base" templates/files.txt
    if [ -f "$work/base/templates/files.txt" ]; then cp "$work/base/templates/files.txt" "$work/base-files.txt"; else old_files_txt > "$work/base-files.txt"; fi
    read_rows "$work/base-files.txt" "$work/base-owned.tsv" "$work/base-seeded.tsv"
    # shellcheck disable=SC2046
    [ -z "$bsha" ] || extract "$toolbox" "$bsha" "$work/base" $(cut -f1 "$work/base-seeded.tsv")
  fi
  # shellcheck disable=SC2046
  extract "$toolbox" "$ref" "$work/src" $(cut -f1 "$work/owned.tsv" "$work/seeded.tsv")
  for f in $(cut -f1 "$work/owned.tsv" "$work/seeded.tsv"); do
    [ -f "$work/src/$f" ] || die "files.txt lists $f, which $ref does not have"
  done

  # Owned files: candidates for the manifest plan.
  : > "$work/candidates"; : > "$work/refused"; : > "$work/lint-kept"
  while IFS="$(printf '\t')" read -r src dest; do
    printf '%s\towned\t%s\n' "$dest" "$work/src/$src" >> "$work/candidates"
  done < "$work/owned.tsv"
  # Every destination an owned row names, whatever its condition, now or at the base or in the old table:
  # the only files a manifest line may ask to remove.
  { awk '$1 == "owned" { print $3 }' "$work/src/templates/files.txt"
    [ ! -f "$work/base-files.txt" ] || awk '$1 == "owned" { print $3 }' "$work/base-files.txt"
    old_files_txt | awk '$1 == "owned" { print $3 }'; } > "$work/owned-names"
  manifest_plan

  # Seeded files: copied only when missing. CLAUDE.md without AGENTS.md is refit's to move, so skip both.
  : > "$work/seeded-copy"
  while IFS="$(printf '\t')" read -r src dest; do
    if [ "$dest" = AGENTS.md ] && [ -e "$to/CLAUDE.md" ] && [ ! -e "$to/AGENTS.md" ]; then
      printf 'skip\t%s\tCLAUDE.md exists; /refit-workflow moves it to AGENTS.md\n' "$dest" >> "$work/plan"
    elif [ -e "$to/$dest" ]; then
      [ -n "$base" ] && plan_merge "$src" "$dest" || printf 'skip\t%s\texists\n' "$dest" >> "$work/plan"
    else
      printf 'copy\t%s\tseeded\n' "$dest" >> "$work/plan"
      printf '%s\t%s\n' "$src" "$dest" >> "$work/seeded-copy"
    fi
  done < "$work/seeded.tsv"
  # A seeded row the list no longer has: a migration handles the file, so only say so.
  while IFS="$(printf '\t')" read -r src dest; do
    awk -F'\t' -v d="$dest" '$2 == d { found = 1 } END { exit !found }' "$work/seeded.tsv" ||
      printf 'retired\t%s\tseeded row gone from files.txt; a migration handles it\n' "$dest" >> "$work/plan"
  done < "$work/base-seeded.tsv"

  awk -F'\t' -v b="$base" -v hd="$work/hunks" '
    { printf "%s: %s (%s)\n", $1, $2, $3; n[$1]++
      if ($1 == "conflict") { hf = hd "/" $2; while ((getline l < hf) > 0) print l; close(hf) } }
    END {
      printf "plan: %d copy, %d replace, %d remove, %d skip%s\n", n["copy"], n["replace"], n["remove"], n["skip"], (n["conflict"] > 0 && b == "" ? sprintf(", %d conflict (not written)", n["conflict"]) : "")
      if (b != "") printf "update since %s: %d merge-clean, %d conflict, %d retired (merged files go to workspace/refit/update/)\n", b, n["merge-clean"], n["conflict"], n["retired"]
    }
  ' "$work/plan"
  # The Checks lines come from the stakes seed (between its seed:checks markers); a project that deploys adds deploy: on.
  if [ -s "$work/seeded-copy" ]; then
    [ -f "$work/src/seeds/$stakes.md" ] || die "seeds/$stakes.md is missing from the toolbox ref $ref"
    sed -n "/<!-- seed:checks -->/,/<!-- \/seed:checks -->/p" "$work/src/seeds/$stakes.md" | sed "1d;\$d" > "$work/checks.txt"
    [ -s "$work/checks.txt" ] || die "seeds/$stakes.md has no Checks block between its seed:checks markers"
    [ "$deploy" != yes ] || echo "- deploy: on" >> "$work/checks.txt"
    while IFS="$(printf '\t')" read -r src dest; do echo "seeded: $dest"; done < "$work/seeded-copy"
  fi
  echo "into: $to (from $sha)"
  if [ "$dry" -eq 1 ]; then
    enable_hooks
    echo "dry run: nothing changed"
    echo "workflow_version: $sha"
    return 0
  fi

  manifest_apply
  while IFS="$(printf '\t')" read -r src dest; do
    mkdir -p "$(dirname "$to/$dest")"
    case "$dest" in
      AGENTS.md) fill_agents "$work/src/$src" "$to/$dest" "$work/checks.txt" ;;
      docs/agents/workflow-settings.md) fill_settings "$work/src/$src" "$to/$dest" ;;
      *) cp "$work/src/$src" "$to/$dest" ;;
    esac
  done < "$work/seeded-copy"
  if [ -d "$work/merged" ]; then
    mkdir -p "$to/workspace/refit/update"
    cp -R "$work/merged/." "$to/workspace/refit/update/"
  fi
  enable_hooks
  echo "done"
  echo "workflow_version: $sha"
}

# Parsed whole before it runs.
main "$@"; exit $?
