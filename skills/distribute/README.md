# distribute

A shared script folder, not a skill: it has no `SKILL.md`, and callers run it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It is the **distribution module**: it copies skills from a fixed ref of the toolbox into a target folder, planning first and then applying. Spec: [P1-e Install and copy-skills](../../workspace/archive/specs/p1-e-install-and-copy-skills/spec.md).

Callers stay thin: home's `scripts/copy-skills` (`--target home`), [`tools/Install-GlobalSkills.ps1`](../../tools/Install-GlobalSkills.ps1) (`--target global`) and [`tools/Install-Workflow.ps1`](../../tools/Install-Workflow.ps1) (`--target project`, below). Refit joins with the `--base` update path (P4-b).

`lib.sh` holds the code every target shares (extracting paths of a ref, the manifest plan and apply); `project.sh` is the project target; `distribute.sh` reads both from the same toolbox ref as itself, never from beside itself.

It needs POSIX `sh`, `git`, `tar`, `awk` and `sed`, all of which come with Git for Windows.

## Usage

```text
sh skills/distribute/distribute.sh --target home   --to <home-repo>  [options]
sh skills/distribute/distribute.sh --target global [--to <dir>]      [options]
sh skills/distribute/distribute.sh --target project --to <project> [--stakes <s>] [--audience <a>] [--working-rules yes|no] [--deploy yes|no] [--platform <p>] [--dry-run]
```

- `--stakes spike|everyday|production` (default `everyday`), `--audience personal|shared` (default `personal`), `--working-rules yes|no` and `--deploy yes|no` (default `no`) and `--platform github|azure` (default `github`): project only; they pick the rows of `templates/files.txt` that apply and fill the seeded parts of a fresh `AGENTS.md` and settings file (see the project target). An unknown value, or any option no longer listed, is a usage error (exit 2).

- `--toolbox <path>`: the toolbox clone. Default: the repo the script sits in, if that is the toolbox. A copy run from home must pass it.
- `--pocock <path>`: a clone of `mattpocock/skills`. Default: `<toolbox>/../mattpocock-skills`. Home only.
- `--beta <branch>`: also install the skills `origin/<branch>` changes as `<skill>-beta`. Nothing is removed on such a run; the next normal run removes the branch's copies again.
- `--dry-run`: print the copy plan and change nothing.
- Exit codes: `0` done; `1` a skill refused by lint, or failed (stderr says why and what to do); `2` usage error.

## What it copies

The source is always `origin/main` after a `git fetch`, read with `git archive`, never the working tree, so half-finished branches don't leak into sessions.

| Target | Into | Takes |
|---|---|---|
| `home` | `<home>/.agents/skills`, plus `<home>/.claude/skills` as a junction to it (a symlink off Windows), recreated every run | toolbox skills with `tier: core` or `optional`; shared script folders (no `SKILL.md`); Pocock's skills |
| `global` | `~/.claude/skills` | toolbox skills with `tier: global`, each with `workflow-repo.txt` (where the toolbox is) |

- **Beta copies**: every `beta/skills/<skill>` installs as `<skill>-beta`, with `name:` renamed and the description stamped `[wf <git describe> beta]`.
- **Pocock's skills**: the `skills` list in his `.claude-plugin/plugin.json`, at the commit pinned by the `<!-- pin: mattpocock-skills <sha> -->` line in [`notes/upstream.md`](../../notes/upstream.md), read with `git archive` (the clone's own state doesn't matter). `setup-matt-pocock-skills` is left out: `/setup-workflow` replaces it.
- **Renamed on copy**, because they clash with built-in skills. The folder, `name:`, and every `/<old>` call and `` `<old>` skill `` mention in his copied text are rewritten:

  | His name | Installed as |
  |---|---|
  | `code-review` | `pocock-code-review` |
  | `research` | `pocock-research` |

- **Lint refusal** (toolbox skills only, home and global alike; Pocock's are never linted): each source tree (`origin/main`, and the `--beta` branch) is checked with the `tools/lint-skills` read from that same tree, so a stale working tree cannot change the verdict. A skill with a lint failure is refused: not copied, an installed copy stays as it was (and in the manifest), the plan shows `refuse: <skill> (<first lint message>)`, and the run does everything else, then exits 1. Warnings never refuse. The lint is read through `tools/lint-skills --tsv`; if it exits with anything but 0 or 1 (a crash, a bad root), the run stops with `lint-skills failed for <ref> (exit N)`, exit 1, nothing installed. `--dry-run` shows the refuse lines and exits 1 too. A source with no `tools/lint-skills` (an older commit) prints one `lint: skipped for <ref> ...` line and is not checked.

- **Agent-callable skills** (`home` only): the setting `skills.agent_callable` (a comma-separated list such as `to-spec, to-tickets`, in the home repo's `## Checks` block; the toolbox default is `<unset>`, see [`skills/settings`](../settings/README.md)) is read through `policy.sh`, taken from `skills/settings/` of the extracted toolbox ref (never from beside the script, so a temp copy of `distribute.sh` works; a ref without it stops the run). For each listed skill that this run copies or replaces (toolbox or Pocock), the **installed copy only** loses its `disable-model-invocation: true` frontmatter line and gains "Run this only when the owner asked for this step in this conversation." as the first body line (right under the H1 when the skill opens with one); the line is not added again if the skill already has it. The source is never changed, and the next run unlocks the fresh copy again. The plan (and `--dry-run`) prints `unlock: <skill>` for each. A listed name that is not installed (unknown, `skip`ped, or refused) prints a `distribute: warning: ...` line on stderr and is ignored: it never fails the run. The `global` target ignores the setting. Unset or empty changes nothing.

## Copy plan and manifest

Each run prints its **copy plan** before it changes anything (the `refuse` line and count appear only when a skill is refused):

```text
copy: grilling (pocock)
replace: start-session (toolbox)
remove: old-skill (source gone)
skip: alpha (not installed by distribute; left alone)
refuse: broken-skill (name 'other' does not match folder 'broken-skill')
plan: 1 copy, 1 replace, 1 remove, 1 skip, 1 refuse
unlock: to-spec
into: /c/.../home/.agents/skills (from 415354e pocock@49dd158)
```

The **manifest** `.distribute-manifest` in the target folder records what was installed, one line per folder: `<folder> <source> <ref>`. The script only replaces or removes folders the manifest lists, so a skill installed by hand is never touched, and a name clash with one is a `skip`. The one exception: in the `global` target, a folder holding `workflow-repo.txt` was installed by the old `Install-GlobalSkills.ps1`, and is adopted (`replace: ... adopted`).

## The project target

`--target project` hands off early to `project.sh` (read from `origin/main`, like `lib.sh`), which reads [`templates/files.txt`](../../templates/files.txt) at `origin/main`: one row per project file, `<kind> <source> <destination> [condition]`, the header of that file explains the columns. Both kinds are copied from the ref with `git archive`, never the working tree.

- **owned** (the toolbox's: `.githooks/*` with the policy module, `docs/agents/platform.md`, `tools/New-AzurePr.ps1`, `tools/Export-StandaloneHtml.ps1`): planned against the committed manifest `docs/agents/.distribute-manifest` (`<file> owned <sha>`), so a run prints `copy:`, `replace:` or `remove:` (a row that no longer applies, such as the other platform's). An owned file already there with no manifest entry is replaced too (the project must not edit them) when the project is primed (`docs/agents/workflow-settings.md` exists) or the file equals the toolbox version; otherwise it is `conflict: <file> (...)`, not written, counted in the plan line, to merge by hand. A manifest line is removed only when it names a regular file that an owned row (now, at the base or in the old table) names; anything else (a folder, a symlink, another path) is `skip: <path> (not an owned file; left alone)`.
- **seeded** (the project's after the first copy: `AGENTS.md`, the other `docs/agents/*`, `docs/LOG.md`, `.gitattributes`, the PR template for a `shared` project, per platform): `copy:` when missing, else `skip: <file> (exists)`. A project with `CLAUDE.md` but no `AGENTS.md` keeps both: `skip: AGENTS.md (CLAUDE.md exists; ...)`, and `/refit-workflow` moves it. Never overwritten, and there is no `--force`.
- **`--base <version>`** (updating a primed project): the target also reads `templates/files.txt` at `<version>` (before the file existed, a fixed table in `project.sh` reproduces the old `Install-Workflow.ps1` mapping, STATUS, HANDOFF, PLAN, phase and ADR template included for stakes other than `spike`). A `<version>` that is not an ancestor of `origin/main` falls back to its merge base with it, and one that is no commit of the toolbox to the fixed old table (so nothing is merged, only `retired:` rows show); both print a `warning:` line on stderr. The three merge inputs are normalised to LF and the result keeps the project file's line ending. For each seeded file the project has and the toolbox changed since `<version>`, `git merge-file` (base = the template at `<version>`, theirs = now, ours = the project's file) writes the result to `workspace/refit/update/<destination>` and the plan prints `merge-clean:` or `conflict:` (markers in the file); a seeded row gone from the list prints `retired:` (a migration handles it). The merge is `merge_one <base> <ours> <theirs> <out>` in `lib.sh` (returns 0 clean, 1 conflicted). On `--dry-run` each `conflict:` line is followed by its hunks (marker to marker, indented two spaces, labels `project` and `toolbox`); everything merges in a temp folder, so the project is not touched. Unchanged templates print only `skip:`; owned files are planned as in a fresh install; missing seeded files are copied; the project's own seeded files are never written. `--dry-run` shows the plan and the conflict hunks only.
- It stages the hooks executable (`git add --chmod=+x`) and sets `core.hooksPath` to `.githooks` unless one is set (a folder that is no git repo gets a note instead; `--dry-run` prints `would ...` lines).
- No skill is copied into a project.
- The last line is `workflow_version: <sha>`: the `origin/main` commit it extracted, whichever branch the toolbox clone is on.

## How to tell it is working

- `sh skills/distribute/test.sh` builds a throwaway toolbox, Pocock clone and home in a temp folder and prints one `ok` or `FAIL` line per check (about 40 s on Windows).
- A second run straight after the first prints only `replace:` lines.
- In home, `ls .claude/skills/` lists the same folders as `.agents/skills/`.

## Safety

- It never runs `rm -r` on a junction (some git-for-windows tools follow one into the real copy). If `.claude/skills` is a real folder with files, or a file, it stops before changing anything.
- With Pocock's clone missing, it prints the `git clone` command and stops; it never clones by itself.
- The whole script is parsed before it runs, so a run that replaces its own copy in home is safe.
