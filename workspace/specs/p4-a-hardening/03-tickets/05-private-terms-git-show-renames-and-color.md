# 05: the private-terms check handles renames and `color.ui=always`

Status: ready-for-agent
Check: `sh tools/githooks-test.sh` passes, including the new cases: a file renamed away from a private-named path is pushed; the same push with `color.ui=always` set still refuses a private term.
Blocked by: 04

**What to build:** Two findings share one line, the `git show` pipe in `templates/.githooks/pre-push` (near line 88). (a) Moving a file out of a private-named path is refused: `git show` detects the rename and prints `diff --git a/<old> b/<new>`, and the grep matches the old name, although the header (lines 15-16) says a rename is checked by its new path. Add `--no-renames`, so the old path is a delete that `--diff-filter=d` skips. (b) With `color.ui=always` or `color.diff=always`, `git show` colours its output and the grep for lines starting with `+` or `diff --git` matches nothing, so the check passes everything. Add `--no-color` to that `git show` and to any other git output the hooks parse.

**Blocked by:** 04 (same hook file; 04 edits the include loop a few lines above).

- [ ] Failing cases first: `git mv <private-dir>/a.txt public/a.txt`, commit, push is refused today; with `color.ui=always` a commit adding a private term is let through today.
- [ ] `git show` in pre-push has `--no-renames` and `--no-color`; other parsed git output in `pre-commit` and `pre-push` gets `--no-color` where git supports it.
- [ ] Existing case "renaming to a private name is refused" still passes.
- [ ] Copy changed hooks to this repo's `.githooks/` in the same PR.
- [ ] `sh tools/githooks-test.sh` and callers pass.
- [ ] `docs/REFACTOR.md` marks both findings done with the PR number; `CHANGELOG.md` has one line.
- [ ] One PR for this ticket (`fix/` branch).
