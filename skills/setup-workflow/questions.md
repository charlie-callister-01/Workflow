# The setup questionnaire

Asked once, as one numbered list, each question with its default filled in so "yes" accepts all. Ask nothing again later; nothing is written before the answers. `/refit-workflow` reuses this list (its own SKILL.md says when).

| # | Question | Default | Goes to |
|---|---|---|---|
| 1 | Audience: `personal` or `shared` (who works in this repo) | `personal` | `--audience` |
| 2 | Stakes: `spike`, `everyday` or `production` (how much rides on it) | `everyday` | `--stakes` |
| 3 | Platform: `github` or `azure` | the step 1 guess, else `github` | `--platform` |
| 4 | Agents the project expects (any number, comma-separated) | `claude` | `agents:` in the settings file |
| 5 | Working rules (the flow table in `AGENTS.md`): asked only when audience is `shared` | `no` (`shared` only) | `--working-rules` |
| 6 | Does the project deploy? | `no` | `--deploy` (and `deploy: on` in Checks) |
| 7 | Lint rules as errors, per detected stack (.NET, JS/TS): asked only for `everyday` and `production` | `yes` | the snippet below |
| 8 | Owner name, vault folder (blank = off), Azure org/project/repo (azure only), test and format commands, `code_pattern` | the explored values | settings placeholders |

Question 5 not asked: pass `--working-rules no`.

## Lint snippets (question 7, yes)

Take the snippet for the stack from the "Lint snippets" section of `W\seeds\README.md`. A `.editorconfig` (.NET) or `eslint.config.js` (JS/TS) that does not exist is written with the snippet; one that exists is never overwritten: show the lines that are missing and add them only after a yes. Mention the CI flag (`dotnet build -warnaserror`, `eslint . --max-warnings 0`) in the commit summary.
