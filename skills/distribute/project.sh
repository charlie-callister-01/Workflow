#!/bin/sh
# project.sh: distribute's project target. distribute.sh hands off here (a copy read from origin/main).
# Reads templates/files.txt at origin/main, plans, then applies:
#   owned files   planned against docs/agents/.distribute-manifest: copy, replace, remove (lib.sh)
#   seeded files  copied only when missing: copy, else `skip: <file> (exists)`
# Last line: `workflow_version: <origin/main sha>`. See README.md.
#
# Usage: sh project.sh --toolbox <path> --to <project> [--preset full|fast-lane|lite] [--platform github|azure] [--dry-run]
# Needs POSIX sh, git, tar, awk and sed (Git for Windows ships all of them).

set -eu

die() { echo "distribute: $*" >&2; exit 1; }

# The project target's hooks for lib.sh's manifest_apply.
installed_ref() { echo "$sha"; }
after_copy() { :; }

# Does this row's condition (preset=<p> or platform=<p>, or none) hold for this run?
condition_holds() {
  case "$1" in
    "") return 0 ;;
    preset=*) [ "${1#preset=}" = "$preset" ] ;;
    platform=*) [ "${1#platform=}" = "$platform" ] ;;
    *) die "files.txt: unknown condition '$1' (only preset=<p> and platform=<p>)" ;;
  esac
}

# Read a files.txt into <owned.tsv> and <seeded.tsv> (source<TAB>destination), keeping the rows this run's preset and platform select.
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
# ADR templates for every preset but lite, and it never overwrote anything.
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
seeded templates/docs/STATUS.md docs/STATUS.md preset=full
seeded templates/docs/STATUS.md docs/STATUS.md preset=fast-lane
seeded templates/docs/HANDOFF.md docs/HANDOFF.md preset=full
seeded templates/docs/HANDOFF.md docs/HANDOFF.md preset=fast-lane
seeded templates/docs/PLAN.md docs/PLAN.md preset=full
seeded templates/docs/PLAN.md docs/PLAN.md preset=fast-lane
seeded templates/docs/phases/P-NN.md docs/phases/P-01.md preset=full
seeded templates/docs/phases/P-NN.md docs/phases/P-01.md preset=fast-lane
seeded templates/docs/adr/0000-template.md docs/adr/0000-template.md preset=full
seeded templates/docs/adr/0000-template.md docs/adr/0000-template.md preset=fast-lane
EOF
}

# --base: a seeded file the project has and the toolbox changed since the base is merged three ways
# (base = the template then, theirs = the template now, ours = the project's file) into $work/merged/<dest>;
# the project's file is never written. Returns 1 when there is nothing to merge.
plan_merge() {
  bsrc=$(awk -F'\t' -v d="$2" '$2 == d { print $1; exit }' "$work/base-seeded.tsv")
  [ -n "$bsrc" ] && [ -f "$work/base/$bsrc" ] || return 1
  ! cmp -s "$work/base/$bsrc" "$work/src/$1" || return 1
  mkdir -p "$(dirname "$work/merged/$2")"
  # All three inputs go in with LF endings (a CRLF working tree against LF templates would conflict on
  # every line); the result gets the project file's own line ending back.
  tr -d '\r' < "$to/$2" > "$work/merged/$2"
  tr -d '\r' < "$work/base/$bsrc" > "$work/merge-base.lf"
  tr -d '\r' < "$work/src/$1" > "$work/merge-theirs.lf"
  conflicts=0; git merge-file "$work/merged/$2" "$work/merge-base.lf" "$work/merge-theirs.lf" || conflicts=$?
  [ "$conflicts" -lt 128 ] || die "git merge-file failed on $2"
  if [ -n "$(tr -cd '\r' < "$to/$2" | head -c 1)" ]; then
    sed 's/$/\r/' "$work/merged/$2" > "$work/merge-out.crlf" && cp "$work/merge-out.crlf" "$work/merged/$2"
  fi
  if [ "$conflicts" -eq 0 ]; then
    printf 'merge-clean\t%s\twritten to workspace/refit/update/%s\n' "$2" "$2" >> "$work/plan"
  else
    printf 'conflict\t%s\t%s conflict(s) marked in workspace/refit/update/%s\n' "$2" "$conflicts" "$2" >> "$work/plan"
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
  toolbox=""; to=""; preset=full; platform=github; dry=0; base=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --toolbox) [ "$#" -ge 2 ] || die "--toolbox needs a value"; toolbox=$2; shift 2 ;;
      --to) [ "$#" -ge 2 ] || die "--to needs a value"; to=$2; shift 2 ;;
      --preset) [ "$#" -ge 2 ] || die "--preset needs a value"; preset=$2; shift 2 ;;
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

  extract "$toolbox" "$ref" "$work/src" templates/files.txt
  [ -f "$work/src/templates/files.txt" ] || die "templates/files.txt is missing from the toolbox ref $ref"

  # The file list: rows that apply to this preset and platform, as owned.tsv / seeded.tsv (source<TAB>destination).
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

  awk -F'\t' -v b="$base" '
    { printf "%s: %s (%s)\n", $1, $2, $3; n[$1]++ }
    END {
      printf "plan: %d copy, %d replace, %d remove, %d skip%s\n", n["copy"], n["replace"], n["remove"], n["skip"], (n["conflict"] > 0 && b == "" ? sprintf(", %d conflict (not written)", n["conflict"]) : "")
      if (b != "") printf "update since %s: %d merge-clean, %d conflict, %d retired (merged files go to workspace/refit/update/)\n", b, n["merge-clean"], n["conflict"], n["retired"]
    }
  ' "$work/plan"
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
    cp "$work/src/$src" "$to/$dest"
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
