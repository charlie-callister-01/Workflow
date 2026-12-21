# lib.sh: the parts of distribute that every target shares. Sourced, never run: distribute.sh
# fetches it from the same toolbox ref as itself (home's copy-skills runs a temp copy of the script,
# so nothing may be found beside it).
#   extract <repo> <ref> <dir> <path>...   git archive the paths of a ref into <dir>, skipping paths the ref lacks
#   manifest_plan                          build $work/plan from $work/candidates, $work/refused and the manifest
#   manifest_apply                         apply $work/plan to $skills_dir and rewrite the manifest
# The caller supplies die, and these variables: work, target, skills_dir, manifest, beta. The project
# target also supplies $work/owned-names (every destination an owned row names, any condition).
# manifest_apply calls two hooks the caller defines: `installed_ref <source>` prints the ref to record,
# and `after_copy <folder> <source>` does the target's own work on a freshly copied folder.

# Extract <paths> of <ref> in <repo> into <dir>, skipping paths the ref lacks.
extract() {
  x_repo=$1; x_ref=$2; x_dir=$3; shift 3
  mkdir -p "$x_dir"
  for p in "$@"; do
    if [ -n "$(git -C "$x_repo" ls-tree "$x_ref" -- "$p")" ]; then
      git -C "$x_repo" -c core.autocrlf=false archive "$x_ref" -- "$p" | tar -x -C "$x_dir"
    fi
  done
}

# Three-way merge: merge_one <base> <ours> <theirs> <out> writes <out> and returns 0 when clean, 1 when
# conflicted; $merge_conflicts holds the conflict count. All three inputs go in with LF endings (a CRLF
# file against an LF template would conflict on every line); the output gets <ours>'s CRLF back.
# Needs $work for scratch files. Inputs are never written.
merge_one() {
  mkdir -p "$(dirname "$4")"
  tr -d '\r' < "$2" > "$4"
  tr -d '\r' < "$1" > "$work/merge-base.lf"
  tr -d '\r' < "$3" > "$work/merge-theirs.lf"
  merge_conflicts=0
  git merge-file -L project -L base -L toolbox "$4" "$work/merge-base.lf" "$work/merge-theirs.lf" || merge_conflicts=$?
  [ "$merge_conflicts" -lt 128 ] || die "git merge-file failed on $2"
  if [ -n "$(tr -cd '\r' < "$2" | head -c 1)" ]; then
    sed 's/$/\r/' "$4" > "$work/merge-out.crlf" && cp "$work/merge-out.crlf" "$4"
  fi
  [ "$merge_conflicts" -eq 0 ]
}

# Print the conflict hunks (marker to marker) of a merged file, indented, without carriage returns.
conflict_hunks() {
  awk '/^<<<<<<< /{ p = 1 } p { sub(/\r$/, ""); print "  " $0 } /^>>>>>>> /{ p = 0 }' "$1"
}

# The copy plan: one `action<TAB>folder<TAB>detail` line per candidate or manifest entry, in $work/plan.
manifest_plan() {
  if [ -f "$manifest" ]; then cp "$manifest" "$work/old-manifest" || die "could not read $manifest"; else : > "$work/old-manifest"; fi
  : > "$work/plan"
  while IFS="$(printf '\t')" read -r folder source dir; do
    why=$(awk -F'\t' -v sf="$source" -v f="$folder" '$1 == sf && $2 == f { print $3; exit }' "$work/refused")
    if [ -n "$why" ]; then
      printf 'refuse\t%s\t%s\n' "$folder" "$why" >> "$work/plan"
      # An installed copy of a refused skill stays as it was, and stays in the manifest.
      awk -v f="$folder" '$1 == f' "$work/old-manifest" >> "$work/lint-kept"
    elif awk -v f="$folder" '$1 == f { found = 1 } END { exit !found }' "$work/old-manifest"; then
      printf 'replace\t%s\t%s\n' "$folder" "$source" >> "$work/plan"
    elif [ "$target" = global ] && [ -f "$skills_dir/$folder/workflow-repo.txt" ]; then
      # Installed by the old Install-GlobalSkills.ps1, before the manifest existed.
      printf 'replace\t%s\t%s, adopted\n' "$folder" "$source" >> "$work/plan"
    elif [ "$target" = project ] && [ -e "$skills_dir/$folder" ]; then
      # An owned file is the toolbox's, replaced even when no manifest lists it yet, but only in a
      # primed project (it has the settings file) or when it already equals the toolbox's version: in a
      # foreign repo the same path may be the project's own file.
      if [ -f "$skills_dir/docs/agents/workflow-settings.md" ] || cmp -s "$dir" "$skills_dir/$folder"; then
        printf 'replace\t%s\t%s, not in manifest\n' "$folder" "$source" >> "$work/plan"
      else
        printf 'conflict\t%s\texists, not installed by the toolbox; left alone, merge it by hand\n' "$folder" >> "$work/plan"
      fi
    elif [ -e "$skills_dir/$folder" ]; then
      printf 'skip\t%s\tnot installed by distribute; left alone\n' "$folder" >> "$work/plan"
    else
      printf 'copy\t%s\t%s\n' "$folder" "$source" >> "$work/plan"
    fi
  done < "$work/candidates"
  while read -r folder source oldref; do
    [ -n "$folder" ] || continue
    case "$folder" in .|..|/*|../*|*/../*|*/..) die "bad line in $manifest: $folder" ;; */*) [ "$target" = project ] || die "bad line in $manifest: $folder" ;; esac
    awk -F'\t' -v f="$folder" '$1 == f { found = 1 } END { exit !found }' "$work/candidates" && continue
    if [ -n "$beta" ]; then
      printf 'keep\t%s\t--beta never removes\n' "$folder" >> "$work/plan"
    elif [ "$target" = project ] && { [ -L "$skills_dir/$folder" ] || { [ -e "$skills_dir/$folder" ] && [ ! -f "$skills_dir/$folder" ]; } || ! grep -qxF "$folder" "$work/owned-names"; }; then
      # The manifest is the project's committed file: only a regular file an owned row names is removed.
      printf 'skip\t%s\tnot an owned file; left alone\n' "$folder" >> "$work/plan"
    else
      printf 'remove\t%s\tsource gone\n' "$folder" >> "$work/plan"
    fi
  done < "$work/old-manifest"
}

# Apply the plan: removes first, then copies; the manifest last.
manifest_apply() {
  mkdir -p "$skills_dir"
  : > "$work/new-manifest"
  while IFS="$(printf '\t')" read -r action folder detail; do
    case "$action" in
      remove) rm -rf "${skills_dir:?}/$folder" ;;
      keep) awk -v f="$folder" '$1 == f' "$work/old-manifest" >> "$work/new-manifest" ;;
    esac
  done < "$work/plan"
  while IFS="$(printf '\t')" read -r folder source dir; do
    action=$(awk -F'\t' -v f="$folder" '$2 == f { print $1; exit }' "$work/plan")
    case "$action" in copy|replace) ;; *) continue ;; esac
    rm -rf "${skills_dir:?}/$folder"
    mkdir -p "$(dirname "$skills_dir/$folder")"
    cp -R "$dir" "$skills_dir/$folder"
    after_copy "$folder" "$source"
    printf '%s %s %s\n' "$folder" "${source%%:*}" "$(installed_ref "$source")" >> "$work/new-manifest"
  done < "$work/candidates"
  mkdir -p "$(dirname "$manifest")"
  sort "$work/new-manifest" "$work/lint-kept" > "$manifest"
}
