# Seed: production

For a project with real users or real consequences: the strictest seed, with the agent asking before each push.
Setup copies the Checks lines below into the project's `AGENTS.md`; after that the project owns them. What each setting does: [README](README.md).

## Checks

<!-- seed:checks -->
- verify.check_line: required
- verify.evidence: required  # plus a screenshot for UI changes
- review: code-review
- autonomy: ask-first
<!-- /seed:checks -->

## Also seeds

- `.githooks/` (`pre-commit` and `pre-push`: no commits to `main`), turned on once per clone with `git config core.hooksPath .githooks`.
- Branch protection on `main`: see "Protect `main`" in [SETUP.md](../SETUP.md#protect-main).
