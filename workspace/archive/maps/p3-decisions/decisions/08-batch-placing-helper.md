# A placing helper for the idea batch

Type: grilling
Style: nail
Status: resolved
Blocked by: -

## Question

Applying the first idea batch needed a hand-written plan file and inserter. Does the `idea` skill get a placing helper (in home's `idea` script or a toolbox script folder), what is its input (the approved table?), and does it carry the outdated-ideas check? Shapes P3-i Batch helper.

From the P2 session note's open questions and the P2-i bundle line (2026-12-04).

## Answer

Grilled 2026-12-04 (one round, owner's answers).

1. **Yes, a placing helper.** It takes the approved table as TSV, one row per line: idea text, repo, place, heading or ticket, action, why. It writes each line into its target repo's ideas file, adds the `## Log` line and clears the routed inbox lines through home's `idea --clear`. It never decides anything; the model still writes new decision-ticket files.
2. **It lives in the toolbox**, as a script in the `idea` skill's folder (`skills/idea/place.sh`), because the ideas files and their format are the toolbox's. Home's `idea` keeps capture and the inbox.
3. **The outdated-ideas check is a model step in the same batch**, not part of the script. The light-tier subagent also gets each ideas file's open `[ ]` lines and proposes `drop` or `merge` rows for lines later work already covers, marked "outdated", in the same approved table.
4. **It also flags open decision tickets** that a later decision already answers. It only flags them: a ticket closes through its own `## Answer`, never through the batch. (This was the map's fog line.)

Carried by roadmap row P3-i.
