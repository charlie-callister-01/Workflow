---
name: idea
description: "[wf] Capture an idea into the home repo's inbox without using the session's context. Optional argument: the idea text."
disable-model-invocation: true
tier: core
needs: the home repo's scripts/idea
---

Capture an idea without using the session's context.

- With text: run `sh scripts/idea '<text>'` (sessions start in the home repo, so the path is relative to the session's start folder), passing the text as one single-quoted argument with any `'` in it written as `'\''`, so the shell never splits or runs it. Reply with only the script's output line: no commentary, no follow-up.
- With no text: run `sh scripts/idea --count` and show its line.
- If the script is missing, say the home repo has no idea script and stop.
