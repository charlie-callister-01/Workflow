# Trial: <module> in <project>

Copy this file to `notes/trials/<slug>.md` and fill in the top half before the trial starts. The pass condition is written first so the result can't bend it ([decision 0025](../../docs/adr/0025-build-first-trial-from-p5-markers-from-a-sweep.md), [0019](../../docs/adr/0019-trials-per-module-weekly-review.md)). Add one line to the index, [`../trials.md`](../trials.md). Trials start at P5; before that, modules go live under a bundle record.

## Module

What is switched on, through which setting, and how the change is carried (a `<skill>-beta` copy or the template beta track). Link its guide.

## Project

Where it runs. Name a private project generically (for example "a personal web app").

## Markers

One to three, one line each: **marker**, baseline (the same project before, or production), target, and a **drop if** line naming the harm that ends the trial.

- <marker>: baseline <value>, target <value>. Drop if <harm>.

## Usage

Always measured, whatever the markers: tokens per session, and Actions minutes where the project has CI.

## Review by

Date, or a count of sessions set by the trial's kind (quick, module, whole workflow).

## Results

Filled in at the end, from the scripts. Numbers only.

## Opinion

Optional. The owner's own view beside the numbers. Never a marker.

## Verdict

**keep**, **tune** or **drop**, and why. On keep, move any beta copy over production, tag a release and add a `CHANGELOG.md` line. On drop, move the beta copy to `archive/` and say why.

## What was learned

What the next trial or the module's guide ("how to tell it's working") should take from this one.

## Optional: trying a second agent

When the module is a second agent beside Claude Code (first used for [AGENTS.md as the main file](agents-md-main-file.md)), add these to the file as you go:

- **Setup**: the workflow is in the project (`/setup-workflow` or `/refit-workflow`); the instruction file is `AGENTS.md` with `CLAUDE.md` only importing it; skills are copied to the agent's own folder (for Antigravity, `.agents/skills/`, kept out of git through `.git/info/exclude`); no second instruction file; note any global rules the agent loads, since they can skew the results. Rollback: `git rm CLAUDE.md`, `git mv AGENTS.md CLAUDE.md`, remove `workflow_track: beta`, delete `.agents/`.
- **Each session**: start and end the same way in both agents, tag the LOG line with the agent (`## YYYY-MM-DD [antigravity]: ...`) and note the handover friction: what the second agent missed, redid or got wrong from the other's work.
- **Skills**: one line per skill used, working, partly or broken, and why. Typical breakers: Claude tool names (`AskUserQuestion`, `Agent`, `Artifact`), `gh` or `az` assumptions, PowerShell against bash.
- **Instruction file**: rules the agent ignored or misread; lines that only make sense to one agent.
- **Markers**: cost or usage per session against Claude for similar work, and how often you had to stop or redirect it.
