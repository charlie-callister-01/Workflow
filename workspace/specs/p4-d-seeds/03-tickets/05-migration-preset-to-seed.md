# 05: Migration `0010-preset-to-seed`

Status: ready-for-agent
Check: `sh skills/refit/test.sh` passes, with fixtures where 0010 is pending on a v1 project (a `preset:` line, no `## Seeded from`), passes after it ran, and leaves existing Checks lines byte-for-byte unchanged; `sh skills/settings/test.sh` passes with `preset` in the retired list; `sh skills/doc-check/doc-check.sh links migrations` exits 0.
Blocked by: 01, 02

**What to build:** the migration that moves a v1 project off its preset (spec, slice 2 point 5; decision 37 point 2). It reads the profile answers from `refit.md`'s header (asked by refit, ticket 06; defaults from the old preset: `full`, `lite`, `fast-lane` give `personal`, `everyday`; `team` gives `shared`), writes `## Seeded from`, removes the `preset:` line, adds `preset` to the retired settings list (so 0009's rule covers it after), and offers the seed's Checks lines as a diff: a missing line is proposed, an existing line is never overwritten. Its Check: no `preset:` line and a complete `## Seeded from`. Follows the tightening and doc-search rules in `migrations/README.md` (P4-c): live docs naming "preset" are listed for the owner.

- [ ] `migrations/0010-preset-to-seed.md` with its Check.
- [ ] `preset` in the retired settings list.
- [ ] Fixture cases in `skills/refit/test.sh` as in the Check.
- [ ] `CHANGELOG.md` one line.
- [ ] One PR for this ticket (`feature/` branch, merge commit).
