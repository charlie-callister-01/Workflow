# Seed: everyday

For a normal project you keep using: every change is defined with a check, shown with real output, and reviewed.
Setup copies the Checks lines below into the project's `AGENTS.md`; after that the project owns them. What each setting does: [README](README.md).

## Checks

<!-- seed:checks -->
- verify.check_line: required
- verify.evidence: required
- review: code-review
- review.small-change: self
- autonomy: normal
<!-- /seed:checks -->

## Also seeds

- `.githooks/` (`pre-commit` and `pre-push`: no commits to `main`), turned on once per clone with `git config core.hooksPath .githooks`.
- Branch protection on `main`: see "Protect `main`" in [SETUP.md](../SETUP.md#protect-main).
