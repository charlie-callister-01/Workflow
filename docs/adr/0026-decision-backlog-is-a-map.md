# The decision backlog is a wayfinder map

Status: **accepted** (2026-12-04), from the P2 refresh (owner's pipeline idea in `notes/ideas.md`, Direction, from the first idea batch).

**Decisions waiting between the ideas file and the roadmap live in a wayfinder map.** An idea that needs a decision before it can be built becomes a decision ticket in an open map under `workspace/maps/<effort>/` (the first is `p3-decisions`), with its research and reviews linked from the ticket. A resolved ticket points to the roadmap row, skill line or file that carries the answer. `notes/ideas.md` stays the raw backlog; the roadmap stays the plan.

Over: a new pipeline file or folder (a `workspace/backlog.md` or `decisions/` tracker with its own states and tooling). Maps already have decision tickets, a frontier, Blocked-by lines, research links and a closing rule ([0021](0021-maps-close-into-a-destination.md)), and `/start-session` and `session-facts` already read the active map.

Trade-off: a map is built for one foggy effort with one destination; a standing backlog map has no single destination file and may never close if new decisions keep arriving. Each refresh therefore opens a new map for the next phase's decisions and closes the old one, carrying open tickets over. The outdated-ideas check is a separate step (roadmap P3-h), not part of the map.

Reverse it if: the decisions map stays open across two refreshes with tickets nobody picks, or decision tickets start needing states a map does not have.
