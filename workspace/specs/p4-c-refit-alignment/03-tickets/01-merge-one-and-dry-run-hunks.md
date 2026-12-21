# 01: `merge_one` in the distribute library; the dry run shows conflict hunks

Status: ready-for-agent
Check: `sh skills/distribute/test.sh` passes with new cases: a CRLF project file against an LF toolbox template merges clean, and the result keeps CRLF; the same pair with a real conflict prints its hunk on `--dry-run`, writes nothing to the project, and on a real run lands in `workspace/refit/update/` with CRLF kept; `wc -l < skills/distribute/distribute.sh` is under 500.
Blocked by: None (can start immediately)

**What to build:** the owner sees the actual conflicts before anything changes, and no merge fails because of line endings. Add one function to the shared distribute library, `merge_one`: it takes base, ours and theirs, writes one output file, and reports clean or conflicted. It evens out line endings before `git merge-file`, and the output keeps the project file's own line endings (CRLF or LF). On `--dry-run` the project target merges into a temp folder and prints each `conflict:` file's hunks under its line, then removes the folder. On a real run, the output goes to `workspace/refit/update/` as today. `distribute.sh` only chooses the output folder; the merge logic lives in the library (spec decision 6).

- [ ] `merge_one` in the shared library; the project target's `--base` merges go through it.
- [ ] The dry run prints the conflict hunks and changes nothing in the project.
- [ ] Line endings: evened out for the merge, restored to the project file's own.
- [ ] `test.sh` cases: CRLF against LF clean, CRLF against LF conflict (dry run and real run), LF against LF unchanged.
- [ ] `skills/distribute/README.md` documents the hunks on a dry run; `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit).
