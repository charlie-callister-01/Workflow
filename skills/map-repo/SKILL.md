---
name: map-repo
description: "[wf] Write a repo's folder map: a script regenerates docs/agents/repo-map.md (folders, layers, readers, drift list, audit table); you describe each new folder in one short line. Run in the session project when the layout changed or on request."
disable-model-invocation: true
tier: optional
---

`map-repo` is a script next to this file: `sh <this skill's folder>/map-repo.sh`. The session project is the repo named in the conversation, else the current folder; every git command is `git -C <path>`. Work on a session branch, never `main`: the regenerated map goes into the session's PR, so the diff shows layout changes. Read the project's `docs/agents/workflow-settings.md` first (its branch and PR rules apply).

1. **Run the script.** `sh <this skill's folder>/map-repo.sh <path>`. It rewrites `docs/agents/repo-map.md` whole (folders, layers, readers, `## Drift`, `## Audit`) and prints the drift list. Add `--kind toolbox|home|project` when the detected kind (the audit's Kind row) is wrong, and `--skills <dir>` when readers should come from another skills folder.
2. **Describe each `?`.** For every table row whose "What it holds" is `?`: read the folder (`git -C <path> ls-files <folder>`, open a file or two) and write one short line on what it holds. Edit only that cell; the script owns every other cell. Done when the table has no `?`.
3. **Re-run the script.** Your descriptions are carried forward by folder; the "Stable" check below says what the re-run must show.
4. **Show the drift list**, one line per item, as the script printed it. Report it; the fixes are the owner's call.

The layout rules are `layout.tsv` next to the script; a change to what the layout allows is a change to that file.

## Verification

Run before reporting done; fix a failure, don't report past it.

| Check | Pass condition |
|---|---|
| Branch | the work is on a session branch, not `main` |
| Header | line 3 of `docs/agents/repo-map.md` names `/map-repo` and the short commit it was generated at |
| No `?` | `grep -c '| ? |' docs/agents/repo-map.md` prints `0` |
| Stable | a second script run leaves `git diff` unchanged |
| Drift | the drift list in the reply matches the file's `## Drift` section |
| Readers | the audit's Readers row names a skills folder, or says none was found and the reply says so |
