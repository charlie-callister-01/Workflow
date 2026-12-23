# The profile questions (refit step 3)

Asked once, during `/align-audit`'s grill, with defaults.

**No `## Seeded from` in `docs/agents/workflow-settings.md`** (a v1 project): ask the list in `W/skills/setup-workflow/questions.md` (audience, stakes, platform, Working rules, deploys; lint rules are not asked). Defaults come from the old preset line: `full`, `lite`, `fast-lane` give `personal` and `everyday`; `team` gives `shared` and `everyday`. Record the answers in `refit.md`'s header as exactly these keys, which migration 0010 reads:

```text
audience: personal
stakes: everyday
platform: github
working_rules: no
deploy: no
```

**`## Seeded from` present:** ask "has the profile changed?" (default no). No: nothing more. Yes: ask the list again, record the new answers the same way, and offer the diff of the new stakes' Checks lines against `AGENTS.md` (the command in migration 0010 step 4). Show each missing line, apply only the ones the owner accepts, never change a line the project already has.
