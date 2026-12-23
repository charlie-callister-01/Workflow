# settings

A shared script folder, not a skill: it has no `SKILL.md`, and other skills call it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It is the **settings module**: one resolver that answers "what is this setting in this repo, and where does it come from". The files stay the single source of truth and stay readable by hand (a teammate without the toolbox reads the same lines); the module is an aid, never the only way to read them. Spec: [P1-i Checks and verified PRs](../../workspace/archive/specs/p1-i-checks-and-verified-prs/spec.md).

It needs POSIX `sh`, `git` and `awk`, all of which come with Git for Windows.

## Usage

```text
sh skills/settings/settings.sh <repo> get <key>... [--flow <flow>] [--source]
sh skills/settings/settings.sh <repo> in-force [--source]
sh skills/settings/settings.sh <repo> retired
sh skills/settings/policy.sh <repo> get <key> [flow]
```

`policy.sh` is the one resolution body (P3-a ticket 01); `settings.sh get` and `in-force` read through it, so they and every other caller give the same answer. It prints the value only (no `--source`), with the same exit codes. It can also be **sourced**: loading defines functions and does nothing else, then `policy_get <repo-top> <key> [flow]` prints the value (`policy_load` and `policy_resolve` are the pieces `settings.sh` uses for `in-force`). It finds `parse.awk` and `defaults.md` in its own folder: `$POLICY_DIR` if set, else the folder of `$0`, so a hook that sources it from its own folder needs nothing set. `policy.sh <repo> guarded-branch` (sourced: `policy_guarded_branch <repo-top>`) prints the branch to guard: `origin/HEAD`, else the `main_branch` setting (a fallback for clones without `origin/HEAD`: used only when that branch exists, else it is skipped), else `main`, else `master` (a remote-tracking or local branch, or an unborn branch of that name in a new repo); in a brand-new repo with no refs at all (unborn `HEAD`) it guards the `main_branch` setting, else `main`, so the first commit can land; stderr carries the one wording of "no main branch found", `$policy_none_msg` when sourced. None found: nothing printed, exit 3 (sourced: return 1); writers (the hooks, `session-facts save` and `fold`) then refuse and readers print `-`. `policy.sh <repo> check --staged | <old> <new>` (sourced: `policy_check <repo-top> ...`) says whether a change may land on the guarded branch: it prints nothing and exits 0 when allowed, else one refusal line per path and exits 1 (2: usage). `--staged` reads the index against HEAD; `<old> <new>` reads that pair of commits (an `<old>` that is no commit, such as the parent of a root commit, means the empty tree), and a merge `<new>` is read with `git diff-tree --cc`, so only what differs from every parent counts (the commits the merge brings in are checked on their own by the pre-push walk). The allow-list is the file named by `main_paths_file`, one entry per line, `#` comments, relative to the repo root: **a folder** (`inbox/`; a missing trailing slash still means a folder), **an exact file** (`docs/LOG.md`), or **an append-only entry**, the path followed by ` append` (`docs/LOG.md append`): that file may change only by adding lines, and a changed or removed line is refused, even when a folder entry also holds the file (the append-only entry wins over any plain entry; printed as `<path> (append only: a line was changed or removed)`). A path no entry allows is refused. `policy_allowed_list <repo-top>` prints the entries on one line for a hook's refusal message.

### The installed copy

A project has no `skills/` folder, so `templates/.githooks/` holds byte copies of `policy.sh`, `parse.awk` and `defaults.md`, and `Install-Workflow.ps1` copies them into the project's `.githooks/` with the hooks. Both hooks source `.githooks/policy.sh` for `main_branch`, `main_paths_file`, `private_terms_check` and `private_terms_file`; `tools/New-AzurePr.ps1` runs `sh .githooks/policy.sh <repo> get code_pattern` (`skills/settings/policy.sh` when run inside the toolbox). `defaults.md` is copied too, so the installed copy gives the same answers as the toolbox; a copy without it would still work, because `get` skips a missing defaults file. Change the module only in `skills/settings/`; `tools/githooks-test.sh` byte-compares each copy (the template's and this repo's own `.githooks/`) with the source and fails on any difference, so after an edit copy the three files into both folders.

- `<repo>`: any folder inside the repo; its top level is used. `--source` may come anywhere after it.
- `get` with one key prints the resolved value, or nothing (exit 0) when the key is unset everywhere. With several keys it prints `<key>: <value>` lines in the order asked (an unset key prints `<key>:`). With `--flow <flow>`, `key.flow` is tried before `key` (for example `get . review --flow small-change` tries `review.small-change`, then `review`).
- **Checks on read.** Each value is checked against the kind its key declares in `defaults.md` (the first bracket of the key's comment: `[a|b|c]`, `[n]` or `[n 1..60]`, `[paths]`, `[text]`). A bad value is exit 2 with `bad setting: <key> must be <kind>, got '<value>' (from <source>)`; a key no source (defaults included) has a value for is exit 2 with `no value for <key>; is skills/settings/defaults.md installed?` when `defaults.md` is not installed, or when it declares a kind for the key but no value (an older copy missing a default; a `<...>` placeholder default such as `pr.track` is deliberately unset and fine). A number of more than 9 digits is refused before it is compared. Unset (empty or `<...>`) always passes, and a key `defaults.md` does not declare has no kind and no check. With several keys any bad or missing key fails the whole call, naming the first in the order asked, and nothing is printed. Callers keep no checks of their own.
- `in-force` prints one `key: value` line for every key with a resolved value: the keys in the defaults file (in its order), then every other key found in the Checks section (in its order), then every other `pr.*` key found in `workflow-settings.md`. A key unset everywhere is not listed. `in-force` lists values as resolved and does not check them: `get` is where values are checked against their kinds. The `pr.` rule is deliberate: only keys starting `pr.` are listed from `workflow-settings.md` (matched as `^pr\.`), because that file also holds other knobs (platform, seeded-from and the like) that are not settings in force. `get` is not limited this way and reads any key from any source.
- `--source` appends the source in parentheses after two spaces: `review: code-review  (checks)`, and for `get` just `code-review  (checks)`. The source is `checks`, `settings` or `defaults`.
- **Retired settings.** A key `defaults.md` marks `# [retired] <reason>` (reason: `replaced by ...` or `gone: ...`) no longer exists. `settings.sh <repo> retired` prints one `<key>: <reason>` line for each retired key the project's Checks or `workflow-settings.md` still has (any value, a `<...>` placeholder included), nothing when none, and exits 0 either way: the output is the answer. It takes no other argument. `get` on a retired key (alone or among several) prints nothing and exits 2 with `retired setting: <key> no longer exists (<reason>)`, whether or not the project sets it. A retirement is one line in `defaults.md`; a migration reads this list to remove the keys. `workflow_track` is the first (`gone: template trials no longer use a track`).
- **`layout`** (kind `[phases|own]`, default `phases`): `phases` means the project keeps the toolbox's phase layout; `own` means the owner keeps their own and the layout migration does not apply. Any other value is exit 2.
- Exit codes: `0` done; `1` not a git repo or not a folder (stderr says why); `2` usage error, a bad setting or no value.

## Sources and order

1. **Checks**: the `## Checks` section of the repo's `AGENTS.md`. When that section is exactly one line and it names `docs/agents/checks.md`, the lines are read from that file instead (a repo moves its Checks there once they pass about six lines).
2. **Settings**: `docs/agents/workflow-settings.md`.
3. **Defaults**: [`defaults.md`](defaults.md), next to the script.

The first source with a value wins. Within each source, `key.flow` is tried before `key`; so a plain line in a higher source beats a flow line in a lower one (the flow line only wins within its own source). A line whose value is empty or an unfilled `<...>` template counts as unset and is skipped, so the next source answers.

## Line form and parsing

`stage.knob[.flow]: value`, as a bullet (`- key: value`, `* key: value`) or a plain line. After the optional `- ` or `* ` bullet, a line matches a key when it starts with exactly `<key>:`: the key is matched as written (case included), and no space is needed after the colon. Within one file the first matching line for a key decides: if its value is empty or a `<...>` placeholder, that file gives the key as unset (later lines in the same file are not tried) and the next source answers. Values follow the rules `repo-facts` used for `workflow-settings.md`, moved unchanged:

- a value in backticks is taken as written, between the first and last backtick;
- otherwise a trailing `  # comment` is dropped;
- a value that is a `<...>` placeholder counts as unset;
- Windows line endings are tolerated.

The rule is written once, in [`parse.awk`](parse.awk) (optional `src` and `sect` variables); `settings.sh` and `repos-registry` both read settings lines through it, so a change to the line form is made there only.

## The defaults file

[`defaults.md`](defaults.md) holds the toolbox's defaults in the same `- key: value  # reason` form, grouped under headings: the four seeded Checks settings plus `review.small-change` (the flow line for review), the PR track settings (`pr.track` is written as `<unset>`, so it parses as unset), and the four `ship.*` Shipping settings (`ship.ci_watch: auto`, `ship.ci_tries: 3`, `ship.ci_timeout: 20` minutes, `ship.ci_grace: 90` seconds; read by `ci-watch` and `/open-pr`). Every key's comment starts with its kind in a bracket, and the kinds live only here (`CUSTOMISING.md` links to this file); `parse.awk` drops comments, so it is unchanged. The `## Skills` group holds `skills.agent_callable` (`<unset>` by default, kind `[text]`): a comma-separated list of skill names (for example `to-spec, to-tickets`), set in a project's `## Checks` block. `distribute --target home` reads it through `policy.sh` and, in the installed copy only, lets those skills be called by the agent (see [`skills/distribute/README.md`](../distribute/README.md)); `--target global` ignores it. Defaults are changed only in the toolbox, in one place.

## How to see and change a value

- See what is in force and from where: `sh skills/settings/settings.sh <repo> in-force --source`.
- Change it for one repo: edit its Checks line in `AGENTS.md` (or `docs/agents/checks.md`); that wins over everything else. A knob that is not about checks can live in `docs/agents/workflow-settings.md`.
- Change a default for every repo: edit `defaults.md` in the toolbox.

## Connects to

Reads only: the repo's `AGENTS.md`, `docs/agents/checks.md`, `docs/agents/workflow-settings.md` and this folder's `defaults.md`. It writes nothing and runs no network call.

Called by: `repo-facts` (for every setting it reads, since P1-i ticket 02). `/open-pr` (the settings in force in a PR's `## Verification`, `verify.evidence`) and, for the track settings, `repo-facts track` (ticket 03).

## How to tell it's working

- `sh skills/settings/test.sh` builds throwaway repos in a temp folder and prints one `ok` or `FAIL` line per check (about 78 checks, a few seconds). It covers most-specific-wins with and without a flow, each source winning over the next, an unset key, Checks inline and behind the pointer line, backticks, trailing comments, `<...>` values, Windows line endings, `in-force` and `--source`, and the exit codes, plus `policy.sh get`, `guarded-branch` and `check` run, sourced and as an installed copy.
- Mutation check, done when built: dropping the flow-first lookup, reversing the source order, stopping at an unset value instead of falling through, reading Checks lines from the whole file instead of the section, not following the pointer line, keeping a trailing comment and returning `0` for a non-repo each fail a check. (The carriage-return strip is not observable on Git for Windows, where awk drops carriage returns itself; the rule stays for other platforms.)
- On a real repo: `sh skills/settings/settings.sh . in-force --source` prints the settings in force in well under a second.
