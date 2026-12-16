# Working from home

Every session starts in one private **home repo** that points at all your other repos, instead of inside one project. This guide grows slice by slice through the roadmap's P1 Move to home; parts not built yet name the slice that brings them. Module rows: Home, Evidence and Session bookends in the [systems map](systems-map.md#3-modules).

## What it is

Three kinds of repo, siblings in one folder ([decision 0009](../docs/adr/0009-toolbox-home-and-knowledge-repos.md)):

| Repo | Visibility | Holds |
|---|---|---|
| Toolbox (this repo) | public | skills, templates, guides, scripts, decisions; nothing private |
| Home | private | `AGENTS.md` with the `## Other repos` table, shared docs (coding standards first), scripts, idea inbox, per-agent settings (from P1-c Home A) |
| Knowledge | private | notes and learning, replacing the Obsidian vault (from P1-c Home A) |

Built so far:

- **Marker reader** (P1-a Baseline): `skills/marker-reader/marker-reader.sh` turns one session transcript into one row of markers. Its [README](../skills/marker-reader/README.md) lists the columns.
- **Home setup prompt** (P1-b): "Set up a home repo" in [SETUP.md](../SETUP.md#4-set-up-a-home-repo-optional).
- **Home and knowledge repos** (P1-c Home A): created with that prompt, both private and primed like any project. Home's `AGENTS.md` holds the `## Other repos` table and home has shared coding standards; knowledge starts empty with its starting checklist.
- **Privacy checks** (P1-d): before private material moves, this repo's pre-push hook (`.githooks/pre-push`) refuses a push whose new commits mention a term from home's deny-list, and gitleaks scans every pull request for secrets (`.github/workflows/gitleaks.yml`).
- **Session project** (P1-g): `/start-session <name>` picks one repo from home's `## Other repos` table, and `/start-session`, `/open-pr` and `/end-session` then act on that repo's path, not on home. [`skills/repos-registry/`](../skills/repos-registry/README.md) reads the table; [`skills/repo-facts/`](../skills/repo-facts/README.md) asks git and the platform (github and azure; azure not yet proven on a real repo).
- **Skills from home** (P1-f Home B): the toolbox keeps no `.claude/skills/` copies; `skills/` is the source and sessions on the toolbox use home's copies. Other projects keep their own copies until P4 Refit and migrations.
- **Session note** (P1-h, live 2026-12-02): each session branch keeps a short note at `workspace/sessions/<branch with / replaced by ->.md` (scope and decisions, status and next with one `Next:` line, files and tree, checks run with one `Check:` line, open questions). [`skills/session-facts/`](../skills/session-facts/README.md) is the only script that reads or writes it and the LOG line: `/start-session` reads one `session-facts` call instead of opening files, `/save-session` writes the note and the day's LOG line, commits and pushes, and `/end-session` folds the note into the LOG line and deletes it once the branch has a PR. `/open-pr` rebases onto `main` first, and `docs/LOG.md merge=union` keeps parallel sessions' lines. Decision [0018](../docs/adr/0018-session-note-per-branch.md); STATUS and HANDOFF retire later (P3).
- **Checks and verified PRs** (P1-i, live 2026-12-02): every repo's rules are plain `stage.knob[.flow]: value` lines in a `## Checks` section of its `AGENTS.md`, and the settings module, [`skills/settings/`](../skills/settings/README.md), resolves any setting from those lines, then `workflow-settings.md`, then the toolbox's one [defaults file](../skills/settings/defaults.md). `/open-pr` picks one of four **PR tracks** with `repo-facts track` and prints which and why; code PRs carry a `## Verification` section with a check `/open-pr` ran itself. [Spec](../workspace/archive/specs/p1-i-checks-and-verified-prs/spec.md).
- **Switch-over** (P1-j Home C, 2026-12-02): every session starts in home and picks its project with `/start-session <name>`; the toolbox no longer acts as home. Matt Pocock's Claude Code plugin is uninstalled, so his skills come only from home's copies.

## Why

Working across several repos from inside one of them means skills copied into every project and drifting apart, and no single place for ideas, settings and status across repos. Home is the one place an agent starts from and reads everything else through pointers ([AI Hero's home repo pattern](https://www.aihero.dev/the-home-repo-pattern), [research](../workspace/research/2026-11-23-home-repo-pattern.md), decision ticket [42 Setting up home](../workspace/archive/maps/toolbox-roadmap/decisions/42-setting-up-home.md)). From P1-j Home C switch-over, the toolbox is one project among the others, reached from home like any of them.

## How to use it

1. **Set up home and knowledge once** (P1-c Home A): run the prompt in [SETUP.md](../SETUP.md#4-set-up-a-home-repo-optional) from the folder that holds your repos. The agent inventories, shows a plan, and changes nothing until you approve it. You push.
2. **Copy skills into home** (from P1-e Install and copy-skills): once per machine, clone Matt Pocock's skills beside your repos (`git clone https://github.com/mattpocock/skills.git mattpocock-skills`); then, in home, `sh scripts/copy-skills` (add `--dry-run` to see the copy plan first). Re-run it after a toolbox skill change is merged. Global skills: `powershell -File tools/Install-GlobalSkills.ps1` from the toolbox. Details: [skills/distribute/README.md](../skills/distribute/README.md).
3. **Pick the session project** (from P1-g Session project): start the agent in home and run `/start-session <name>`, where `<name>` is a row of the `## Other repos` table in home's `AGENTS.md`. The reply's first line is `Session project: <name> (<path>)`; from then on `/start-session`, `/open-pr` and `/end-session` work on that path with `git -C`, so the branch, PRs and LOG line are the project's, not home's. If the path is missing, the agent shows the table's `git clone` line and runs it only after you say yes.
   - **Fallback:** with no `<name>`, or a name not in the table, the agent prints the table as a menu and asks. Started in a folder with no `## Other repos` table, the session project is that folder, as before. Without the `repo-facts` script installed, the skills run plain `git` and `pr_list_command` instead.
   - Every session starts in home (from P1-j Home C switch-over). A project that still has its own skill copies keeps them until P4 Refit and migrations, but you start its sessions in home too; the toolbox has none.
4. **Save before clearing** (from P1-h Session note): run `/save-session` before a `/clear` or when you stop mid-work (on `main` or a detached HEAD it first makes a `chore/` branch for the work). It writes the session note and the LOG line, commits and pushes them on the session branch, lists anything still uncommitted and says "Safe to clear". The next `/start-session` on that branch takes its next step from the note's `Next:` line; if the branch gained commits after the last save, it says the last session may have ended without saving. `/end-session` saves too while the branch has no PR; once it has one, it folds the note away.
   - **Fallback:** without `session-facts` installed, the skills read and write the note and `docs/LOG.md` by path with plain `git`.
5. **Open a PR** (from P1-i Checks and verified PRs): run `/open-pr`. One session branch carries the session's docs and notes to one PR at the end; a separate PR only for code, a second repo, or a merge you want mid-session; a session branch merges by the end of its session or within 2 days. `/open-pr` rebases, then prints `track:` and `why:` and writes the body that track needs:

   | track | when | body |
   |---|---|---|
   | fast | docs-only, no decision files | title, 1 to 3 lines, changed files |
   | notes | docs touching ADRs, specs or research (`pr.track.notes_paths`) | `## Summary` and one why line |
   | code-fast | code, small (`--small`, or under `pr.fast_code_max_lines` added plus removed lines) | `## Summary` and `## Evidence`, no Merge Danger, `## Verification` with the three-question check, self review, no explainer |
   | detail | other code | explainer recommendation, `/pr` body, `## Verification` with the three-question check, `/pocock-code-review` |

   **`## Verification`** (code tracks only): the session note's `Check:` line (followed to the ticket's or spec's `## Check` when it is a path); for a runnable check, the command `/open-pr` ran and about the last 20 lines of its real output; for a manual one, its steps and result marked `manual`; then `settings <path> in-force`. With no `Check:` line anywhere it asks you for one; when `verify.evidence` is `required` and the check failed or can't run, it refuses and opens nothing. The tracks and the threshold are provisional and will be tuned.
6. **Measure a session** (any time): `sh skills/marker-reader/marker-reader.sh --header ~/.claude/projects/<repo-slug>/<session>.jsonl`. From P2-b Evidence, `/end-session` does this for you.

## How to configure it

- **Deny-list**: `private-terms.txt` in home, one term per line, matched as plain text ignoring case; blank lines and `#` lines are skipped; an `include <path>` line adds another file's terms (path relative to this file, one level only). List the employer, customer and people's names, emails and machine paths that must never reach the toolbox. The hook reads the file named by the repo's `private_terms_file` setting (for example `../home/private-terms.txt`; there is no default) or `$PRIVATE_TERMS`; when `private_terms_check` is on and no file resolves, it skips the check and prints one warning line on stderr, and the push goes ahead.
- **Turn the hook on** once per toolbox clone: `git config core.hooksPath .githooks`. To push past a hit you have checked is harmless: `git push --no-verify`.
- **A repo's rules**: its `## Checks` lines in `AGENTS.md` (or behind one pointer line to `docs/agents/checks.md`). The most specific line wins (`review.small-change` over `review`). `sh skills/settings/settings.sh <repo> in-force --source` prints every setting in force and where it came from; change a value in that file, and a toolbox default only in [`skills/settings/defaults.md`](../skills/settings/defaults.md).
- **PR tracks**: `pr.track` forces a track; `pr.track.notes_paths` names the decision folders for notes; `pr.fast_code_max_lines` (default 300) is the code-fast threshold. Set them as Checks lines or in `workflow-settings.md`.
- **CI on docs-only changes**: the platform files ([github](../platforms/github.md#ci-on-docs-only-changes), [azure](../platforms/azure.md#ci-on-docs-only-changes)) say how to skip builds for notes without leaving a required check Pending; apply them to a repo when it is next worked on.
- Home's other settings: the `## Other repos` table (P1-c Home A; columns name, path relative to home, clone URL, kind, what it is), which `/start-session <name>` reads from P1-g, and skills copied from home from P1-e onwards.

## How to tell it's working

- Each P1 slice has a line in the bundle record, [notes/trials/p1-move-to-home.md](../notes/trials/p1-move-to-home.md), with the check that showed it works.
- P1 is done when the bundle record has a line for every slice from P1-a to P1-k, the switch-over session's LOG line is in another repo, and an idea captured in a project session is in home's `inbox/` on `origin` ([roadmap](../workspace/roadmap.md#p1-move-to-home)).
- A push from the toolbox whose commits name a deny-list term stops with `pre-push: private terms found`, listing each hit; the gitleaks check is green on every pull request.
- `sh scripts/copy-skills --dry-run` in home prints only `replace:` lines when nothing changed, and `/skills` in a home session shows each skill once, by bare name, with no `mattpocock-skills:` entries. `sh skills/distribute/test.sh` prints `all checks passed`.
- `/start-session <name>` in home answers first with `Session project: <name> (<path>)`, and its `remote:` line is the project's remote, not home's.
- `/open-pr` prints `track:` and `why:` before writing the body, and every code PR has a `## Verification` section with a command and its output (or a `manual` check) followed by the settings in force. `sh skills/settings/test.sh` and `sh skills/repo-facts/test.sh` print `all checks passed`.
- P1-i passes when every code PR in P1 from P1-i on carries a `## Verification` with a check that was run (judged as P1-j and P1-k land, in the bundle record).
- P1-h Session note passed on 2026-12-02: `/start-session` leaves less context than the baseline (median `start_context` 58,732 over its first 5 sessions, against the home baseline's 59,122, [bundle record](../notes/trials/p1-move-to-home.md#home-baseline-p1-h-judges-against-this)).
