# 03: Refit three-way template merge

Status: ready-for-agent
Check: `sh skills/refit/test.sh` passes, including new cases for a clean merge, a conflict, an unchanged file and a project file edited since setup (kept).
Blocked by: 02

**What to build:** The second half of the refit script. For each template changed since the project's `workflow_version`, it three-way merges with `git merge-file` into `.scratch/workflow-update/`: base = the template at the project's version, theirs = the template now, ours = the project's file. It reports clean merges and conflicts. Lines the project edited are kept by default; a real conflict is reported for the owner to decide and never overwrites the project's file. The project's own files are not touched by the script; the skill wraps this later.

**Blocked by:** 02 (the script folder and the version reading).

- [ ] Output files land only under `.scratch/workflow-update/`; the project's real files are unchanged after a run.
- [ ] The report names each file as clean, conflict (with markers present) or unchanged, and the count.
- [ ] Base is read from the toolbox at `workflow_version` with `git`, not from the working tree.
- [ ] A template new since the version (no base) and a project file that no longer exists are reported, not merged blindly.
- [ ] README updated; `test.sh` cases added.
- [ ] One PR for this ticket.
