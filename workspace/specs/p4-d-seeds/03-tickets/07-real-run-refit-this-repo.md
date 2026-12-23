# 07: Real run: refit this repo off `lite`, delete `presets/`

Status: ready-for-human
Check: the refit pull request has migration 0010's commit; `docs/agents/workflow-settings.md` has `## Seeded from` (`personal`, `everyday`) and no `preset:` line; `AGENTS.md`'s `## Checks` lines are unchanged or changed only by a diff row the owner approved in `refit.md`; `doc-check placeholders` is clean on the seeded files; `presets/` is deleted and `grep -rn "presets/" --include=*.md . | grep -v archive | grep -v LOG` finds only history; `sh skills/refit/refit.sh pending` is empty.
Blocked by: 01, 02, 03, 04, 05, 06

**What to build:** the first real run of seeding (spec decision 7; decision 37 point 10 as amended): this Workflow repo, the first v1 project, refitted off preset `lite` with the one refit flow. The owner answers the profile questions; 0010 runs; `distribute` brings the new templates as merges. Then `presets/` is deleted (readable at tag `v1.0`) and the docs that still point at it are fixed. Watch, as input to 09 and 0017's reverse-if: every Checks line changed during or after the run, with its reason.

- [ ] Refit PR opened with the commits above.
- [ ] `presets/` deleted in the same PR or a follow-up, with links fixed.
- [ ] Roadmap row P4-d marked done; `CHANGELOG.md` one line.
- [ ] Any finding goes to the `align-audit` checklist or `notes/ideas.md`.
