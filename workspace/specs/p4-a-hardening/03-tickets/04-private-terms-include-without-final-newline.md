# 04: an `include` on the terms file's last line is read when it has no final newline

Status: ready-for-agent
Check: `sh tools/githooks-test.sh` passes, including the new case: a terms file ending in `include other-terms.txt` with no trailing newline, and a pushed commit adding a term from `other-terms.txt`, is refused.
Blocked by: None (can start immediately)

**What to build:** The private-terms check in `templates/.githooks/pre-push` (near line 50) reads the include lines with `while IFS= read -r inc`, which drops an unterminated last line, so a term from an included file is pushed with no refusal (a file saved by Notepad has no final newline). Make the loop `while IFS= read -r inc || [ -n "$inc" ]; do`, and give the same guard to any other line loop over the terms file in the hook.

**Blocked by:** None (can start immediately).

- [ ] The failing case is written first (terms file with the unterminated `include` last line; today pre-push lets the commit through).
- [ ] Every loop that reads the terms file or its sed output has the `|| [ -n "$line" ]` guard; a case covers a plain term on an unterminated last line too.
- [ ] Fix lands in `templates/.githooks/pre-push` and is copied to this repo's `.githooks/pre-push` in the same PR.
- [ ] `sh tools/githooks-test.sh` and callers pass.
- [ ] `docs/REFACTOR.md` marks this finding done with the PR number; `CHANGELOG.md` has one line.
- [ ] One PR for this ticket (`fix/` branch).
