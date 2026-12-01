# Upstream register

One row per outside source the toolbox takes from: the version pinned, what was taken and where it landed (decision ticket [05](../workspace/archive/maps/toolbox-roadmap/decisions/05-what-to-adopt.md) point 3, [decision 0008](../docs/adr/0008-borrow-ideas-not-packs.md)). Ideas are borrowed and rewritten; whole skills come in only when they stand alone, with a credit line and the source version. "Planned" means decided but not built yet.

## Pins

| Source | Pinned | Read | Taken | Landed | Planned |
|---|---|---|---|---|---|
| [Matt Pocock's skills](https://github.com/mattpocock/skills) | commit `49dd158d1076134a641b33efb035946536778336` (2026-10-09; plugin version 1.3.1, 46 commits past tag `v1.3.1`, before `v1.3.2`) | installed 2026-11-10; [research](../workspace/research/2026-11-23-matt-pocock-v1-3-2-and-main.md) to `main` 2026-11-19 | the whole skill set, used as is and called by bare name | the Claude Code plugin, user scope; never copied into `skills/` | from P1-e: a clone at this commit, copied by home's `copy-skills` instead of the plugin (decision ticket [06](../workspace/archive/maps/toolbox-roadmap/decisions/06-multi-agent-projects.md) point 7); the three v1.3.2 fixes from 05 point 11 |
| [agent-skills](https://github.com/addyosmani/agent-skills) (Addy Osmani) | v0.6.17 (last commit 2026-11-18) | 2026-11-22, 2026-11-23 ([research](../workspace/research/2026-11-22-addy-osmani-agent-skills.md), [post](../workspace/research/2026-11-23-addy-osmani-agent-skills-post.md)) | ideas only so far | - | Verification checklist and Scope block (05 points 5, 6); `doubt-driven-development` as trial 1; `security-and-hardening` gaps as trial 2 |
| [cursor-team-kit](https://github.com/cursor/plugins/tree/main/cursor-team-kit) | v1.2.0 | 2026-11-22 ([research](../workspace/research/2026-11-22-cursor-pstack-and-team-kit.md)) | nothing yet | - | - |
| [pstack](https://github.com/cursor/plugins/tree/main/pstack) (Lauren Tan) | v0.15.46 | 2026-11-22 ([research](../workspace/research/2026-11-22-cursor-pstack-and-team-kit.md)) | ideas only so far | - | `/interrogate` as trial 3; dismissed findings with reasons in the thermo-nuclear review |
| [superpowers](https://github.com/obra/superpowers) (Jesse Vincent) | v7.0.2 | 2026-11-22 ([survey](../workspace/research/2026-11-22-survey-of-skill-sets-and-workflows.md)) | nothing yet | - | transcript diagnosis, parked as fog |

`skills/distribute/distribute.sh` reads Pocock's pin from the hidden line below; move it with the table's pin, in the same commit.

<!-- pin: mattpocock-skills 49dd158d1076134a641b33efb035946536778336 -->

## Monthly sync

Once a month, by hand: for each row, compare the pin with the source's latest release (`gh api repos/<owner>/<repo>/releases/latest`, or its commits for a source without releases). Raise one idea per change worth taking, then move the pin and the Read date. Moving Pocock's pin changes what every agent runs from P1-e on, so it goes in its own PR. Automating the diff is a later roadmap item (decision ticket 30).
