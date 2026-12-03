# Guides

One short guide per module group, so the owner can learn what a module does, why, and how to use and tune it without reading skills. Module row: [systems map](systems-map.md#3-modules).

## What it is

| Piece | Where | Job |
|---|---|---|
| Template | `guides/guide-template.md` | Five headings, in order: What it is, Why, How to use it, How to configure it, How to tell it's working |
| Guides | `guides/<module-slug>.md` | One per module group, toolbox only |
| Front door | `USING.md` | A table of every module with its guide (or "-"), plus "What do I do when..." task pointers |
| Settings list | `CUSTOMISING.md` | Every setting, its default and the guide that explains it |
| Drift check | `skills/settings/test.sh` | Fails when a key in `skills/settings/defaults.md` is missing from `CUSTOMISING.md` |

Projects carry no guides. A project's settings and `## Checks` lines name a guide by its toolbox path (for example `guides/session-bookends.md`).

## Why

Guides were scattered (a long workflow note, `USING.md`, skill READMEs) and drifted. One template and one home per guide keep each fact in one place: [decision 10](../workspace/archive/maps/toolbox-roadmap/decisions/10-artifact-organisation.md) point 4, [ADR 0020](../docs/adr/0020-one-home-per-fact.md).

## How to use it

To find help: open `USING.md`, find the module row, follow its guide link.

To add a module's guide (agent or owner, in the same PR that ships the module):

1. Copy `guides/guide-template.md` to `guides/<module-slug>.md` and fill in all five headings. Mark anything not built yet with its slice.
2. Put the guide's link in the module's row in `USING.md`.
3. Add each new setting to `CUSTOMISING.md`, pointing at the guide.
4. Keep the guide short (about 60 lines). Link ADRs and READMEs; do not restate them.

## How to configure it

None.

## How to tell it's working

- Every module row in `USING.md` has a guide link or "-".
- `sh skills/settings/test.sh` passes (no key in `defaults.md` is missing from `CUSTOMISING.md`).
- Each guide has the five template headings, in order.
