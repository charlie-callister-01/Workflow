# Bundle record: P3 Session loop

The single record for P3's slices, which go live as they are built with no trial gate, like P2 ([roadmap](../../workspace/roadmap.md#p3-session-loop), [decision 0025](../../docs/adr/0025-build-first-trial-from-p5-markers-from-a-sweep.md)). Each slice gets one line: what changed, the check that showed it works, and any problem. A slice that breaks is reverted.

## Slices

- 2026-12-04 · P3-g Token trimming · in progress: the six descriptions `lint-skills` warned about (`open-pr`, `pr-explainer`, `refit-workflow`, `setup-workflow`, `start-session`, `thermo-nuclear-code-quality-review`) cut to 250 characters or fewer; repetition and filler removed from the four session skills with every step, setting, script call and output format kept; `AGENTS.md` and `DEVELOPING.md` say to read only the active roadmap phase's section, not the whole file. Check: `sh tools/lint-skills` prints no warning, and `wc -w` before and after is `start-session` 591 to 550, `save-session` 518 to 498, `end-session` 804 to 783, `open-pr` 825 to 776 (2738 to 2627 in all, 4%, less than the 15 to 30% aimed at because the skills were already dense and unclear wording was left alone). Problem: no skill read the roadmap in full, only `AGENTS.md` and `DEVELOPING.md` pointed at it; the effect on tokens shows in the markers sweep, not yet measured.
