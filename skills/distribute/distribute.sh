#!/bin/sh
# distribute: copy skills from a fixed ref of the toolbox into a target folder.
# Plan first, then apply. See README.md for the interface, the copy plan and the manifest.
#
# Usage:
#   sh distribute.sh --target home   --to <home-repo>  [options]
#   sh distribute.sh --target global [--to <dir>]      [options]
# Options:
#   --toolbox <path>   toolbox clone (default: the repo this script sits in, if it is the toolbox)
#   --pocock <path>    clone of mattpocock/skills (default: <toolbox>/../mattpocock-skills)
#   --beta <branch>    also install that branch's changed skills as <skill>-beta; never removes
#   --stakes <s>       project only: spike | everyday | production (default everyday): which seed's Checks the new AGENTS.md gets, and whether .githooks/ is written
#   --audience <a>     project only: personal | shared (default personal): shared keeps the shared-only block and the PR templates
#   --working-rules <y> project only: yes | no (default no): keep the Working rules block (shared only)
#   --deploy <y>       project only: yes | no (default no): yes adds `deploy: on` to the Checks
#   --platform <p>     project only: github | azure (default github)
#   --base <version>   project only: update a primed project; seeded files the toolbox changed since <version> are three-way merged into workspace/refit/update/
#   --dry-run          print the copy plan and change nothing
# `--target project --to <project>` hands off to project.sh (read from origin/main); see README.md.
# Exit codes: 0 done; 1 refused (a skill failed lint) or failed (stderr says why); 2 usage error.
# Needs POSIX sh, git, tar, awk and sed (Git for Windows ships all of them).

set -eu

usage() {
  echo "usage: sh distribute.sh --target home|global|project [--to <dir>] [--toolbox <path>] [--pocock <path>] [--beta <branch>] [--stakes <s> --audience <a> --working-rules yes|no --deploy yes|no --platform <p>] [--base <version>] [--dry-run]" >&2
  exit 2
}

die() { echo "distribute: $*" >&2; exit 1; }

is_windows() {
  case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) return 0 ;; *) return 1 ;; esac
}

# The value of one frontmatter key in a SKILL.md (first block between --- lines).
frontmatter() {
  awk -v key="$2" '
    NR == 1 && $0 != "---" { exit }
    NR > 1 && $0 == "---" { exit }
    NR > 1 && index($0, key ":") == 1 { v = substr($0, length(key) + 2); sub(/^ +/, "", v); print v; exit }
  ' "$1"
}

# Rewrite the name: line of a copied skill.
set_name() {
  sed "2,/^---\$/s/^name:.*/name: $2/" "$1/SKILL.md" > "$1/SKILL.md.tmp"
  mv "$1/SKILL.md.tmp" "$1/SKILL.md"
}

# Stamp a beta copy's description with [wf <version> beta], replacing any [wf ...] tag.
stamp_beta() {
  sed "2,/^---\$/s/^description: *\(\"\{0,1\}\)\(\[wf[^]]*\] *\)\{0,1\}/description: \1[wf $2 beta] /" "$1/SKILL.md" > "$1/SKILL.md.tmp"
  mv "$1/SKILL.md.tmp" "$1/SKILL.md"
}

# Pocock's skills whose names clash with built-in skills: renamed on copy.
pocock_rename() {
  case "$1" in
    code-review) echo pocock-code-review ;;
    research) echo pocock-research ;;
    *) echo "$1" ;;
  esac
}

# Rewrite calls to the renamed skills in every text file of one copied Pocock skill.
rewrite_pocock_refs() {
  find "$1" -type f -name '*.md' | while IFS= read -r f; do
    sed -E \
      -e 's#(^|[^[:alnum:]_./-])/(code-review|research)([^[:alnum:]_/-]|$)#\1/pocock-\2\3#g' \
      -e 's#`(code-review|research)` skill#`pocock-\1` skill#g' \
      "$f" > "$f.tmp"
    mv "$f.tmp" "$f"
  done
}

unlock_line="Run this only when the owner asked for this step in this conversation."

# Make one installed skill agent-callable: drop the `disable-model-invocation: true` frontmatter line and put the
# owner's-ask line right under the H1 (else first in the body), unless the file already has it. $1 = installed folder.
unlock_skill() {
  has=0
  grep -qxF "$unlock_line" "$1/SKILL.md" && has=1
  awk -v line="$unlock_line" -v has="$has" '
    { l = $0; sub(/\r$/, "", l) }
    NR == 1 { if (l == "---") { st = 1; print; next } else st = 3 }
    st == 1 { if (l == "---") { st = 2; print; next } if (l == "disable-model-invocation: true") next; print; next }
    st == 2 {
      if (l == "") { print; next }
      if (has) st = 3
      else if (l ~ /^# /) { print; print ""; print line; st = 3; next }
      else { print line; print ""; st = 3 }
    }
    st == 3 { print }
    END { if (st == 2 && !has) print line }
  ' "$1/SKILL.md" > "$1/SKILL.md.tmp"
  mv "$1/SKILL.md.tmp" "$1/SKILL.md"
}

# Add one candidate: folder name, source label, staged folder.
add_candidate() {
  # A later candidate with the same folder replaces an earlier one.
  if [ -f "$work/candidates" ]; then
    awk -F'\t' -v f="$1" '$1 != f' "$work/candidates" > "$work/candidates.tmp"
    mv "$work/candidates.tmp" "$work/candidates"
  fi
  printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "$work/candidates"
}

# Does this target take a toolbox folder? Script folders (no SKILL.md) go home only.
wanted() {
  if [ ! -f "$1/SKILL.md" ]; then
    [ "$target" = home ]
    return
  fi
  tier=$(frontmatter "$1/SKILL.md" tier)
  case "$target:$tier" in
    home:core|home:optional|global:global) return 0 ;;
    *) return 1 ;;
  esac
}

# Stage a toolbox tree's skills/ and beta/skills/ as candidates.
# $1 = extracted tree, $2 = source label, $3 = "all" or a file of folder names to take.
stage_toolbox() {
  for kind in skills beta/skills; do
    [ -d "$1/$kind" ] || continue
    for dir in "$1/$kind"/*/; do
      [ -d "$dir" ] || continue
      name=$(basename "$dir")
      [ "$3" = all ] || grep -qxF "$kind/$name" "$3" || continue
      wanted "$dir" || continue
      if [ "$kind" = beta/skills ] || [ "$3" != all ]; then
        folder="$name-beta"
        dest="$work/stage/$folder"
        rm -rf "$dest"; cp -R "$dir" "$dest"
        if [ -f "$dest/SKILL.md" ]; then
          set_name "$dest" "$folder"
          stamp_beta "$dest" "$version"
        fi
      else
        folder="$name"
        dest="$work/stage/$folder"
        rm -rf "$dest"; cp -R "$dir" "$dest"
      fi
      add_candidate "$folder" "$2" "$dest"
    done
  done
}

# The skill target's hooks for lib.sh's manifest_apply: the ref to record, and the work on a copied folder.
installed_ref() {
  case "$1" in
    pocock) echo "pocock@$(echo "$pin" | cut -c1-7)" ;;
    branch:*) echo "${1#branch:}@$(git -C "$toolbox" rev-parse --short "origin/$beta")" ;;
    *) echo "$sha" ;;
  esac
}

after_copy() {
  ! grep -qxF "$1" "$work/unlock" || unlock_skill "$skills_dir/$1"
  if [ "$target" = global ] && [ -f "$skills_dir/$1/SKILL.md" ]; then
    repo_path=$toolbox
    is_windows && repo_path=$(cygpath -w "$toolbox")
    printf '%s' "$repo_path" > "$skills_dir/$1/workflow-repo.txt"
  fi
}

# Lint one extracted tree with its own tools/lint-skills --tsv; a lint run that fails (not 0 or 1) stops the run; failures (not warnings) go to $work/refused
# as `source<TAB>folder<TAB>first message`. $1 tree, $2 source label, $3 1 if its skills install as -beta
# (a branch tree), $4 name for the notice.
lint_tree() {
  if [ ! -f "$1/tools/lint-skills" ]; then
    echo "lint: skipped for $4 (no tools/lint-skills there)" >> "$work/notices"
    return 0
  fi
  # lint-skills --tsv: `folder<TAB>level<TAB>message`; exit 0 clean, 1 findings. Any other exit is a failed source.
  lint_rc=0
  sh "$1/tools/lint-skills" --tsv "$1" > "$work/lint.out" 2> "$work/lint.err" || lint_rc=$?
  case "$lint_rc" in 0|1) ;; *)
    die "lint-skills failed for $4 (exit $lint_rc): $(head -n 1 "$work/lint.err")"
  ;; esac
  if [ "$lint_rc" = 1 ] && ! grep -q "	error	" "$work/lint.out"; then
    die "lint-skills failed for $4 (exit 1 with no error lines): $(head -n 1 "$work/lint.err")"
  fi
  awk -F'\t' -v src="$2" -v br="$3" '
    $2 == "error" {
      n = split($1, p, "/")
      folder = p[n]
      if (p[1] == "beta" || br == 1) folder = folder "-beta"
      if (!(src SUBSEP folder in seen)) { seen[src SUBSEP folder] = 1; printf "%s\t%s\t%s\n", src, folder, $3 }
    }' "$work/lint.out" >> "$work/refused"
}

main() {
  target=""; to=""; toolbox=""; pocock=""; beta=""; dry=0; stakes=everyday; audience=personal; working_rules=no; deploy=no; platform=github; base=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --target) [ "$#" -ge 2 ] || usage; target=$2; shift 2 ;;
      --to) [ "$#" -ge 2 ] || usage; to=$2; shift 2 ;;
      --toolbox) [ "$#" -ge 2 ] || usage; toolbox=$2; shift 2 ;;
      --pocock) [ "$#" -ge 2 ] || usage; pocock=$2; shift 2 ;;
      --beta) [ "$#" -ge 2 ] || usage; beta=$2; shift 2 ;;
      --stakes) [ "$#" -ge 2 ] || usage; stakes=$2; shift 2 ;;
      --audience) [ "$#" -ge 2 ] || usage; audience=$2; shift 2 ;;
      --working-rules) [ "$#" -ge 2 ] || usage; working_rules=$2; shift 2 ;;
      --deploy) [ "$#" -ge 2 ] || usage; deploy=$2; shift 2 ;;
      --platform) [ "$#" -ge 2 ] || usage; platform=$2; shift 2 ;;
      --base) [ "$#" -ge 2 ] || usage; base=$2; shift 2 ;;
      --dry-run) dry=1; shift ;;
      *) usage ;;
    esac
  done
  case "$target" in home|global|project) ;; *) usage ;; esac
  [ -z "$base" ] || [ "$target" = project ] || die "--base is for --target project"

  if [ -z "$toolbox" ]; then
    here=$(cd "$(dirname "$0")" && pwd)
    toolbox=$(git -C "$here" rev-parse --show-toplevel 2>/dev/null || true)
    [ -n "$toolbox" ] && [ -f "$toolbox/skills/distribute/distribute.sh" ] ||
      die "not run from the toolbox: pass --toolbox <path>"
  fi
  toolbox=$(cd "$toolbox" && pwd)
  if [ "$target" = project ]; then
    case "$stakes" in spike|everyday|production) ;; *) usage ;; esac
    case "$audience" in personal|shared) ;; *) usage ;; esac
    case "$working_rules" in yes|no) ;; *) usage ;; esac
    case "$deploy" in yes|no) ;; *) usage ;; esac
    case "$platform" in github|azure) ;; *) usage ;; esac
    [ -n "$to" ] || die "--target project needs --to <project>"
    # Early hand-off: project.sh comes from the same ref as lib.sh, never from beside this script.
    git -C "$toolbox" fetch --quiet origin || die "git fetch failed in $toolbox"
    ptmp=$(mktemp)
    git -C "$toolbox" show "origin/main:skills/distribute/project.sh" > "$ptmp" 2>/dev/null ||
      { rm -f "$ptmp"; die "skills/distribute/project.sh is missing from origin/main"; }
    prc=0
    set --; [ "$dry" -eq 0 ] || set -- --dry-run; [ -z "$base" ] || set -- "$@" --base "$base"
    sh "$ptmp" --toolbox "$toolbox" --to "$to" --stakes "$stakes" --audience "$audience" --working-rules "$working_rules" --deploy "$deploy" --platform "$platform" "$@" || prc=$?
    rm -f "$ptmp"
    return "$prc"
  fi
  if [ "$target" = home ]; then
    [ -n "$to" ] || die "--target home needs --to <home-repo>"
    [ -d "$to" ] || die "home folder not found: $to"
    to=$(cd "$to" && pwd)
    skills_dir="$to/.agents/skills"
  else
    [ -n "$to" ] || to="$HOME/.claude/skills"
    skills_dir="$to"
  fi

  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  trap 'exit 1' INT TERM
  mkdir -p "$work/stage"

  # 1. The toolbox at origin/main, never the working tree.
  git -C "$toolbox" fetch --quiet origin || die "git fetch failed in $toolbox"
  ref=origin/main
  sha=$(git -C "$toolbox" rev-parse --short "$ref")
  version=$(git -C "$toolbox" describe --tags --always "$ref")
  # lib.sh comes from the same ref, never from beside this script (copy-skills runs a temp copy of it).
  git -C "$toolbox" show "$ref:skills/distribute/lib.sh" > "$work/lib.sh" 2>/dev/null ||
    die "skills/distribute/lib.sh is missing from the toolbox ref $ref"
  . "$work/lib.sh"
  extract "$toolbox" "$ref" "$work/main" skills beta/skills notes/upstream.md tools/lint-skills
  stage_toolbox "$work/main" "toolbox" all
  refs="$sha"

  # 2. Pocock's skills, at the pin, for home only.
  if [ "$target" = home ]; then
    [ -n "$pocock" ] || pocock="$toolbox/../mattpocock-skills"
    pin=$(sed -n 's/.*<!-- pin: mattpocock-skills \([0-9a-f]*\) -->.*/\1/p' "$work/main/notes/upstream.md" 2>/dev/null | head -1)
    [ -n "$pin" ] || die "no '<!-- pin: mattpocock-skills <sha> -->' line in notes/upstream.md on $ref"
    [ -d "$pocock/.git" ] || die "Pocock's clone not found. Run: git clone https://github.com/mattpocock/skills.git \"$pocock\""
    git -C "$pocock" cat-file -e "$pin^{commit}" 2>/dev/null || git -C "$pocock" fetch --quiet origin ||
      die "git fetch failed in $pocock"
    git -C "$pocock" cat-file -e "$pin^{commit}" 2>/dev/null || die "pinned commit $pin not in $pocock"
    extract "$pocock" "$pin" "$work/pocock" .claude-plugin/plugin.json skills
    sed -n 's#.*"\./\(skills/[^"]*\)".*#\1#p' "$work/pocock/.claude-plugin/plugin.json" > "$work/pocock-list"
    while IFS= read -r path; do
      name=$(basename "$path")
      [ "$name" = setup-matt-pocock-skills ] && continue
      [ -f "$work/pocock/$path/SKILL.md" ] || die "Pocock's plugin.json lists $path but it has no SKILL.md"
      folder=$(pocock_rename "$name")
      dest="$work/stage/$folder"
      rm -rf "$dest"; cp -R "$work/pocock/$path" "$dest"
      [ "$folder" = "$name" ] || set_name "$dest" "$folder"
      rewrite_pocock_refs "$dest"
      add_candidate "$folder" "pocock" "$dest"
    done < "$work/pocock-list"
    refs="$refs pocock@$(echo "$pin" | cut -c1-7)"
  fi

  # 3. A named branch's changed skills, as <skill>-beta.
  if [ -n "$beta" ]; then
    git -C "$toolbox" rev-parse --verify --quiet "origin/$beta" >/dev/null || die "no branch origin/$beta"
    base=$(git -C "$toolbox" merge-base "$ref" "origin/$beta") || die "origin/$beta shares no history with $ref"
    git -C "$toolbox" diff --name-only "$base" "origin/$beta" -- skills beta/skills |
      awk -F/ '$1 == "skills" { print "skills/" $2 } $1 == "beta" { print "beta/skills/" $3 }' | sort -u > "$work/changed"
    # A changed beta/skills/<x> and a changed skills/<x> both become <x>-beta: the beta/skills/ one wins.
    extract "$toolbox" "origin/$beta" "$work/branch" skills beta/skills tools/lint-skills
    main_version=$version
    version=$(git -C "$toolbox" describe --tags --always "origin/$beta")
    stage_toolbox "$work/branch" "branch:$beta" "$work/changed"
    version=$main_version
    refs="$refs $beta@$(git -C "$toolbox" rev-parse --short "origin/$beta")"
  fi

  # 4. Lint the toolbox skills with the lint script of the tree they come from (Tier 1, decision 09 point 12).
  # A failing skill is refused; Pocock's skills are never linted. A source with no lint script is skipped with a notice.
  touch "$work/candidates" "$work/refused" "$work/lint-kept" "$work/notices"
  lint_tree "$work/main" toolbox 0 "$ref"
  [ -z "$beta" ] || lint_tree "$work/branch" "branch:$beta" 1 "origin/$beta"

  # 5. The junction must be replaceable before anything changes.
  if [ "$target" = home ]; then
    link="$to/.claude/skills"
    if [ -e "$link" ] && [ ! -L "$link" ] && [ -n "$(ls -A "$link" 2>/dev/null)" ]; then
      die "$link is a real folder with files in it; move them out, then run again"
    fi
    if [ -f "$link" ] && [ ! -L "$link" ]; then
      die "$link is a file; move it, then run again"
    fi
  fi

  # 6. The copy plan.
  manifest="$skills_dir/.distribute-manifest"
  manifest_plan

  cat "$work/notices"
  awk -F'\t' '
    $1 == "keep" { next }
    { printf "%s: %s (%s)\n", $1, $2, $3; n[$1]++ }
    END {
      printf "plan: %d copy, %d replace, %d remove, %d skip", n["copy"], n["replace"], n["remove"], n["skip"]
      if (n["refuse"] > 0) printf ", %d refuse", n["refuse"]
      printf "\n"
    }
  ' "$work/plan"
  # Home only: skills.agent_callable (read through policy.sh, sourced so a home that is no git repo still works)
  # lists installed skills to unlock in the copy. The source is never changed.
  : > "$work/unlock"
  if [ "$target" = home ]; then
    # policy.sh comes from the toolbox tree extracted above (the fixed ref), never from beside this script:
    # copy-skills runs a temp copy of the script, which has no settings folder next to it.
    pol="$work/main/skills/settings"
    [ -f "$pol/policy.sh" ] || die "skills/settings/policy.sh is missing from the toolbox ref $ref; cannot read skills.agent_callable"
    listed=$( POLICY_DIR=$pol; . "$pol/policy.sh"; policy_get "$to" skills.agent_callable ) || die "could not read skills.agent_callable"
    for name in $(printf '%s' "$listed" | tr ',' ' '); do
      case "$name" in */*|.|..|*[*?[]*) echo "distribute: warning: skills.agent_callable: ignoring bad name '$name'" >&2; continue ;; esac
      action=$(awk -F'\t' -v f="$name" '$2 == f { print $1; exit }' "$work/plan")
      cdir=$(awk -F'\t' -v f="$name" '$1 == f { print $3; exit }' "$work/candidates")
      case "$action" in
        copy|replace) [ -f "$cdir/SKILL.md" ] && { echo "$name" >> "$work/unlock"; continue; } ;;
      esac
      echo "distribute: warning: skills.agent_callable lists $name, which is not installed; ignored" >&2
    done
    while IFS= read -r name; do
      echo "unlock: $name"
    done < "$work/unlock"
  fi
  echo "into: $skills_dir (from $refs)"
  # A refused skill ends the run with exit 1, after everything else is done.
  rc=0
  refused_n=$(awk -F'\t' '$1 == "refuse"' "$work/plan" | wc -l | tr -d ' ')
  if [ "$refused_n" -gt 0 ]; then
    echo "distribute: $refused_n skill(s) refused: they fail lint-skills; fix them in the toolbox" >&2
    rc=1
  fi
  if [ "$dry" -eq 1 ]; then
    echo "dry run: nothing changed"
    return "$rc"
  fi

  # 7. Apply: removes first, then copies; the manifest last.
  manifest_apply

  # 8. Home: recreate .claude/skills as a junction (a symlink off Windows).
  if [ "$target" = home ]; then
    mkdir -p "$to/.claude"
    # Never rm -r a junction: some git-for-windows tools follow it into the real copy (06).
    if [ -L "$link" ]; then
      if is_windows; then
        MSYS_NO_PATHCONV=1 cmd /c rmdir "$(cygpath -w "$link")" >/dev/null 2>&1 || die "could not remove the old junction $link"
      else
        rm "$link"
      fi
    elif [ -d "$link" ]; then
      rmdir "$link" || die "could not remove the empty folder $link"
    elif [ -e "$link" ]; then
      die "$link is a file; move it, then run again"
    fi
    if is_windows; then
      MSYS_NO_PATHCONV=1 cmd /c mklink /J "$(cygpath -w "$link")" "$(cygpath -w "$skills_dir")" >/dev/null ||
        die "could not create the junction $link"
    else
      ln -s ../.agents/skills "$link"
    fi
    echo "junction: $link -> $skills_dir"
  fi
  echo "done"
  return "$rc"
}

# Parsed whole before it runs, so replacing this file mid-run is safe.
main "$@"; exit $?
