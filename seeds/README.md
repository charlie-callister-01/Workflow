# Seeds

One file per stakes value: [`spike.md`](spike.md), [`everyday.md`](everyday.md), [`production.md`](production.md). Setup and refit read the one that matches the project's stakes and copy its `## Checks` lines (the block between `<!-- seed:checks -->` and `<!-- /seed:checks -->`) into the project's `AGENTS.md`. After that the lines belong to the project: edit them there, and refit only offers a diff, never an overwrite. No skill reads the stakes value itself; skills read the lines. Decisions: [0017](../docs/adr/0017-seed-files-per-stakes.md), [0014](../docs/adr/0014-verified-means-run-and-shown.md).

## What each stakes value seeds

| Setting | spike | everyday | production |
|---|---|---|---|
| `verify.check_line` | optional | required | required |
| `verify.evidence` | none | required | required, plus a screenshot for UI changes |
| `review` | none | code-review | code-review |
| `review.small-change` | not seeded | self | not seeded |
| `autonomy` | loose | normal | ask-first |

- **spike**: a throwaway or exploration. Nothing slows the agent down; no hooks.
- **everyday**: a project you keep using. Every change has a `Check:` line, shown with real output, and gets a review; a small change is reviewed by its author. Seeds `.githooks/` and points at "Protect `main`" in [SETUP.md](../SETUP.md#protect-main).
- **production**: real users or consequences. The same, with every change reviewed, a screenshot for UI changes, and the agent asking before each push. Seeds the same hooks and protection pointer.

## The Checks settings

One `stage.knob[.flow]: value` line each in `## Checks` of `AGENTS.md`; a flow suffix such as `review.small-change` wins over the plain key. To switch a setting on, off or to another value, edit its line; each change is its own commit with its reason. Defaults: [`skills/settings/defaults.md`](../skills/settings/defaults.md).

| Setting | Values | Seeded | What it does |
|---|---|---|---|
| `verify.check_line` | `required`, `optional` | yes | `required`: every code change is defined with a runnable `Check:` line. |
| `verify.evidence` | `required`, `none` | yes | `required`: a code PR carries the command that was run and its real output. Add a trailing comment such as `# plus a screenshot for UI changes` for UI work. |
| `review` | `none`, `self`, `code-review` | yes | How code PRs are reviewed. |
| `review.small-change` | same as `review` | `everyday` only | Overrides `review` for a small change. |
| `autonomy` | `loose`, `normal`, `ask-first` | yes | Always: never merge, never push to `main`, never delete branches nobody asked to delete. `loose`: may commit, push its branch and open a PR unasked. `normal`: also asks before adding dependencies, deleting files outside the task, or changing CI or config. `ask-first`: also asks before each push and before starting a long run. A project's line can only narrow home's permissions. |
| `plan.review` | `design-review`, `doubt` | no (off) | Review the plan before building: `design-review` checks shape and scope; `doubt` tries to disprove it and keeps dismissed objections with reasons. Switch it on by adding the line. |
| `adr` | per project | no (off) | When a change needs a decision record (an ADR). Add the line to require one. |
| `high_risk` | paths and globs | no (off) | Paths that need more care (auth, secrets, migrations). A change touching one gets a grilling first, a fresh-context doubt review, and advice to merge the next day. Paths only, never topics. |
| `gate.pre_push` | a command | no (off) | A command the `pre-push` hook runs before a push (for example the test command). Add the line to turn the gate on. |
| `deploy` | `on` | no (off) | For a project that deploys; see below. Setup adds `deploy: on` when you answer that the project deploys. |

Per PR, `/open-pr` writes the Checks lines in force into `## Verification`, so each PR records the rules it met. Check the resolved values with `sh skills/settings/settings.sh <repo> in-force --source`.

## What `deploy: on` brings in

The three stages after merge:
1. **Deploy**: a smoke test runs against the deployed change.
2. **Release**: the release check (a flag turned on, the check re-run). Every release flag gets a removal ticket and a date.
3. **Post-release**: the logs are reviewed a day later.

## Lint snippets

Setup offers these per detected stack, for `everyday` and `production`, so tools catch the agents' mistakes instead of reviews. Only .NET and JS/TS have snippets.

**.NET** (`.editorconfig`): raise the analyzers you care about to errors.

```ini
[*.cs]
dotnet_analyzer_diagnostic.severity = warning
dotnet_diagnostic.CS8600.severity = error
dotnet_diagnostic.CS8602.severity = error
dotnet_diagnostic.CS8603.severity = error
dotnet_diagnostic.CS8618.severity = error
dotnet_diagnostic.IDE0005.severity = error
```

Build with `dotnet build -warnaserror` in CI to fail on the rest.

**JS/TS** (ESLint flat config, `eslint.config.js`): warnings count as failures with `--max-warnings 0`.

```js
export default [
  {
    rules: {
      "no-unused-vars": "error",
      "no-undef": "error",
      "eqeqeq": "error",
      "no-console": "error",
    },
  },
];
```

Run `eslint . --max-warnings 0` in CI.

## How to tell it works

- `## Seeded from` in `docs/agents/workflow-settings.md` records the audience, stakes, date and seed version the project was seeded from.
- Each PR's `## Verification` lists the Checks lines it met and the check's real output. A code PR without it means a Check was skipped.
- `git log` on the `## Checks` section is the trace of how the lines changed.
