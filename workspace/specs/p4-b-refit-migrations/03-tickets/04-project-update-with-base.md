# 04: `distribute --target project --base`: three-way template merges

Status: ready-for-agent
Check: `sh skills/distribute/test.sh` passes with the new `--base` cases: a fixture project primed at an older fixture-toolbox commit gets one `merge-clean:`, one `conflict:` and one `retired:` line, the merged files land in `workspace/refit/update/`, owned files are replaced, and the project's own seeded files are untouched.
Blocked by: 02

**What to build:** updating a primed project is the install with a base. With `--base <version>`, the project target reads `templates/files.txt` at `<version>` and at `origin/main` (for a version older than the file, a fixed table in `project.sh` reproduces the old `Install-Workflow.ps1` mapping, including STATUS and HANDOFF for presets other than lite). For each seeded file the toolbox changed since the base, `git merge-file` (base = the template at `<version>`, theirs = now, ours = the project's file) writes the result to `workspace/refit/update/<destination>` and the plan prints `merge-clean:` or `conflict:`. A seeded row gone from the list prints `retired:` (a migration handles it). Unchanged templates print nothing new; owned files are planned as in a fresh install; missing seeded files are copied. Seeded files in the project are never written. Spec What it is 3, decisions 7, 10.

- [ ] `--base` on the project target, with `--dry-run` showing the plan only.
- [ ] The fixed table for pre-`files.txt` versions, with a comment naming the commit range it covers.
- [ ] A `<version>` that is not an ancestor of `origin/main` stops the run with a clear message (exit 1), nothing written.
- [ ] `test.sh` cases: clean merge, conflict, retired row, old version through the fixed table, bad version.
- [ ] `skills/distribute/README.md` documents `--base`; `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit).
