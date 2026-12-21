# 03: Settings: a `[retired]` kind, `settings.sh retired`, the `layout` key

Status: ready-for-agent
Check: `sh skills/settings/test.sh` passes with new cases: a fixture project with `workflow_track` gets one line from `settings.sh <repo> retired` naming the key and its reason, and an empty output once removed; `settings.sh <repo> get workflow_track` refuses with the reason; `layout` accepts `phases` and `own` and refuses anything else; existing callers' suites (`repo-facts`, `sync-main`, the hooks) still pass.
Blocked by: None (can start immediately)

**What to build:** one canonical list of retired settings, so a migration and the audit can find and remove them, and a setting that records whether a project keeps its own layout. In the settings defaults, a `[retired]` kind marks a key that no longer exists, with a reason (`replaced by ...` or `gone: ...`). `settings.sh <repo> retired` prints each retired key present in the project's settings file with its reason (exit 0 always; the output is the answer). Reading a retired key as a value is an error that names the reason. `workflow_track` is marked retired (gone: template trials no longer use a track). New key `layout: [phases|own]`, default `phases` (spec decisions 5 and 8).

- [ ] `[retired]` kind parsed by the settings module; `retired` subcommand.
- [ ] `get` on a retired key exits non-zero with the reason.
- [ ] `workflow_track` retired; `layout` added with its kind and default.
- [ ] `skills/settings/README.md` documents both; `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit).
