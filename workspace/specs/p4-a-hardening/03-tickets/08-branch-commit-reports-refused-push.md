# 08: a push that can never succeed is reported, with a non-zero exit

Status: ready-for-agent
Check: `sh skills/branch-commit/test.sh` passes, including the new cases: a push refused by a pre-push hook (a LOG line with a private term) prints the first lines of the hook's error and exits non-zero on every run; a connection failure still prints "queued" and exits 0.
Blocked by: 07

**What to build:** When a pre-push hook or the remote refuses a branch-commit push, `push_and_report` (`skills/branch-commit/branch-commit.sh` near line 291) prints "queued: push failed, retries next time" with exit 0 on every run, and the queued commits never leave the machine. git push's stderr goes to a temp file that is never shown, so a permanent refusal (a private term, the main guard) looks like a network blip. Print the first lines of the push error, and exit non-zero when a hook or the remote refused (anything but a connection failure).

**Blocked by:** 07 (same file and the same writer loop; 07 reorders `check_queue` and `sync_branch` just above).

- [ ] Failing case first: a pre-push hook that runs the private-terms check, a LOG line with a private term written with branch-commit; today every run prints "queued" with exit 0.
- [ ] How a refusal is told from a connection failure is stated in the PR (hook refusal "remote rejected" or hook output vs "Could not resolve host", "unable to access"); the fixture covers both.
- [ ] Callers that read branch-commit's exit status (log-lines, main-commit and the home kits) are checked: a non-zero from a refused push does not break their flow silently.
- [ ] `sh skills/branch-commit/test.sh`, `sh skills/end-session/test.sh` and callers pass.
- [ ] `docs/REFACTOR.md` marks this finding done with the PR number; `CHANGELOG.md` has one line.
- [ ] One PR for this ticket (`fix/` branch).
