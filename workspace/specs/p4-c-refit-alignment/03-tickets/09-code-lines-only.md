# 09: `repo-facts` counts only code lines towards the detail limit

Status: resolved
Check: `sh skills/repo-facts/test.sh` passes with new cases: a fixture branch with one small `code_pattern` change (under `pr.fast_code_max_lines`) plus many changed lines in non-code files (docs, restored archive files) gets `track: code-fast` with a `why:` that counts only the code lines; a branch whose `code_pattern` files alone reach the limit still gets `detail` and its explainer line; the existing manifest, pure-rename and cross-pattern-rename cases still pass; `sh skills/session-facts/test.sh` and `sh skills/sync-main/test.sh` (callers) pass; `sh tools/lint-skills` passes.
Blocked by: None (can start immediately)

**What to build:** found in ticket 08's real run. Once one changed file matches `code_pattern`, `repo-facts track` counts every changed line in the branch towards `pr.fast_code_max_lines`, docs included. The second project's refit changed 10 lines in 5 code-path files and about 6,600 lines of docs (mostly restored archive files), and landed on `detail`. Spec decision 10 says a refit lands on a light track by itself.

The rule becomes: whether a branch is code is unchanged (any `code_pattern` file left after the manifest and pure-rename exclusions); the line count compared with `pr.fast_code_max_lines` sums only the files that match `code_pattern`. A rename that crosses `code_pattern` counts its code side in full (a rename into or out of code is as many code lines as the file has). The `why:` line says the count is of code lines (for example `code, 10 code lines < 300`).

- [x] `skills/repo-facts/repo-facts.sh` `track`: line count over `code_pattern` files only; a cross-pattern rename counts its code side.
- [x] Fixture cases in `skills/repo-facts/test.sh` as the Check says.
- [x] `skills/repo-facts/README.md` (and `CUSTOMISING.md` or the settings README where they describe `pr.fast_code_max_lines`) say the limit counts code lines only.
- [x] `CHANGELOG.md` one line.
- [ ] One PR (`feature/` branch, merge commit).
