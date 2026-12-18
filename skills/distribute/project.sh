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
  toolbox=""; to=""; preset=full; platform=github; dry=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --toolbox) [ "$#" -ge 2 ] || die "--toolbox needs a value"; toolbox=$2; shift 2 ;;
      --to) [ "$#" -ge 2 ] || die "--to needs a value"; to=$2; shift 2 ;;
      --preset) [ "$#" -ge 2 ] || die "--preset needs a value"; preset=$2; shift 2 ;;
      --platform) [ "$#" -ge 2 ] || die "--platform needs a value"; platform=$2; shift 2 ;;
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
  git -C "$toolbox" show "$ref:skills/distribute/lib.sh" > "$work/lib.sh" 2>/dev/null ||
    die "skills/distribute/lib.sh is missing from the toolbox ref $ref"
  . "$work/lib.sh"
  target=project; skills_dir=$to; beta=""
  manifest="$to/docs/agents/.distribute-manifest"

  extract "$toolbox" "$ref" "$work/src" templates/files.txt
  [ -f "$work/src/templates/files.txt" ] || die "templates/files.txt is missing from the toolbox ref $ref"

  # The file list: rows that apply to this preset and platform, as owned.tsv / seeded.tsv (source<TAB>destination).
  : > "$work/owned.tsv"; : > "$work/seeded.tsv"
  while read -r kind src dest cond; do
    case "$kind" in ""|"#"*) continue ;; esac
    [ -n "$src" ] && [ -n "$dest" ] || die "files.txt: row needs <kind> <source> <destination>: $kind $src"
    condition_holds "$cond" || continue
    case "$kind" in
      owned) printf '%s\t%s\n' "$src" "$dest" >> "$work/owned.tsv" ;;
      seeded) printf '%s\t%s\n' "$src" "$dest" >> "$work/seeded.tsv" ;;
      *) die "files.txt: unknown kind '$kind' (owned or seeded)" ;;
    esac
  done < "$work/src/templates/files.txt"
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
  manifest_plan

  # Seeded files: copied only when missing. CLAUDE.md without AGENTS.md is refit's to move, so skip both.
  : > "$work/seeded-copy"
  while IFS="$(printf '\t')" read -r src dest; do
    if [ "$dest" = AGENTS.md ] && [ -e "$to/CLAUDE.md" ] && [ ! -e "$to/AGENTS.md" ]; then
      printf 'skip\t%s\tCLAUDE.md exists; /refit-workflow moves it to AGENTS.md\n' "$dest" >> "$work/plan"
    elif [ -e "$to/$dest" ]; then
      printf 'skip\t%s\texists\n' "$dest" >> "$work/plan"
    else
      printf 'copy\t%s\tseeded\n' "$dest" >> "$work/plan"
      printf '%s\t%s\n' "$src" "$dest" >> "$work/seeded-copy"
    fi
  done < "$work/seeded.tsv"

  awk -F'\t' '
    { printf "%s: %s (%s)\n", $1, $2, $3; n[$1]++ }
    END { printf "plan: %d copy, %d replace, %d remove, %d skip\n", n["copy"], n["replace"], n["remove"], n["skip"] }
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
  enable_hooks
  echo "done"
  echo "workflow_version: $sha"
}

# Parsed whole before it runs.
main "$@"; exit $?
