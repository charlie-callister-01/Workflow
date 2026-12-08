# Claude Code model tiers

The toolbox names tiers, not models. A setting such as `ship.helper` holds a tier word; this file says which Claude Code model each word means. Another agent adds its own file of the same shape under `templates/agents/<agent>/`.

| Tier | Claude Code model | Use |
|---|---|---|
| `standard` | Sonnet | Default. Code work, including fixing a red CI run |
| `light` | Haiku | Something to try and measure (tries per PR, `gave up` counts), not the default: a weak fix costs a CI try |

When a skill starts a subagent for a setting that names a tier, set the subagent's model to the row's model. The main session keeps its own model, and reviewers and architecture agents keep their default.

Home keeps its own copy at `agents/claude/` and takes this mapping in a home PR (the toolbox never edits home). Guide: [`guides/shipping.md`](../../../guides/shipping.md).
