# 04: `repo-facts` code count leaves out owned files and pure renames

Status: ready-for-agent
Check: `sh skills/repo-facts/test.sh` passes with new cases: a fixture branch that only renames files and replaces files listed in the project's distribute manifest gets `track: notes` or `fast`, never `detail`, and no explainer line; the same branch plus one real code change still gets `detail`; a spec-only change under `workspace/p01-x/` lands on the notes track; the hooks' policy defaults match the new `notes_paths` (`sh tools/githooks-test.sh` passes).
Blocked by: None (can start immediately)

**What to build:** a pull request is judged by the code the project owns and actually changed. When `repo-facts track` counts changed files and lines, it leaves out files listed in the project's distribute manifest (owned files: reviewed in the toolbox) and pure renames (100% similarity). A refit pull request, or one that only archives a phase, then lands on a light track by itself. No new track, no branch-name rule (spec decision 10). The `pr.track.notes_paths` default, and the matching line in the hooks' policy defaults, change from `workspace/specs/` to `workspace/`, so spec-only PRs in the phase layout land on notes.

- [ ] Manifest-listed files excluded from the code count (no manifest: nothing excluded).
- [ ] Pure renames count as zero.
- [ ] `notes_paths` default and the policy defaults changed to `workspace/`.
- [ ] `skills/repo-facts/README.md` documents the rules; `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit).
