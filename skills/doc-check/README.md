# doc-check

A shared script folder, not a skill: it has no `SKILL.md`, and other skills call it ([decision 0024](../../docs/adr/0024-one-sh-body-shared-script-folders.md)). It holds the one definition of **live docs**, so migrations, the refit audit and later CI agree on what a check covers. Spec: [P4-c](../../workspace/specs/p4-c-refit-alignment/spec.md), decision 7.

**Live docs:** tracked markdown files (`git ls-files '*.md'`), except the LOG file (the `log_file` setting, read through the [settings module](../settings/README.md); default `docs/LOG.md`) and anything under an `archive/` folder. Untracked files are never checked. History in the LOG and archives may name old things and hold stale links.

It needs only POSIX `sh`, `awk`, `sed` and `git`, and never writes.

## Usage

Run from anywhere inside the repo; paths in the output are relative to the repo root.

```text
sh skills/doc-check/doc-check.sh links [<path>]
sh skills/doc-check/doc-check.sh names <term>...
sh skills/doc-check/doc-check.sh placeholders <file>...
```

- `links`: every relative markdown link `[text](target)` in live docs must resolve to an existing file or folder. A `#anchor` and a `?query` are dropped first, and anchors are not checked. Links to a URL (`scheme://`), `mailto:`, a bare `#anchor` and links inside code fences are skipped. A target starting with `/` resolves from the repo root. `<path>` (a file or folder, relative to the repo root) limits the check to live docs at or under it.
- `names`: prints each live-doc line that contains any `<term>` (fixed string, case-sensitive).
- `placeholders`: checks exactly the files given (setup and refit pass the files `distribute` seeded), not the live-docs set, so non-markdown seeds (`.githooks/` scripts, YAML) work too and no git repo is needed. Prints `<file>:<line>: {{name}}` for each `{{...}}` left, once per placeholder, paths as given. It ignores `<base>` and any other `<...>` text. A missing file exits `2`. Spec: [P4-d](../../workspace/specs/p4-d-seeds/spec.md), decision 12.
- Output: one line per finding, `<file>:<line>: <detail>`. `links` prints `broken link: <target>`; `names` prints the line itself.
- Exit codes: `0` nothing found; `1` something found; `2` usage error or not inside a git repo.
