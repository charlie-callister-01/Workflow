# Beta skill folder naming

Type: grilling
Style: nail
Status: resolved
Blocked by: -

## Question

`lint-skills` wants a beta skill named `<skill>-beta`, while `distribute` installs `beta/skills/<x>` as `<x>-beta`. Which name does the folder under `beta/skills/` carry, and which check changes? Settle before the first beta skill.

From the P2 session note's open questions (2026-12-04).

## Answer

Grilled 2026-12-07 (owner's answers).

1. **The folder keeps the plain skill name**: `beta/skills/<x>/`, the same path as `skills/<x>/` under a `beta/` prefix, so a beta copy is a straight overlay of production.
2. **`distribute` is unchanged**: it adds `-beta` on install, the one place the beta name is made.
3. **`lint-skills` changes**: a folder under `beta/skills/` must match an existing `skills/<x>`, and neither the folder nor its `name:` ends in `-beta`. Today's rule (folder and name end in `-beta`) would install as `<x>-beta-beta`.

Carried by a `fix/beta-skill-naming` PR, before the first beta skill.
