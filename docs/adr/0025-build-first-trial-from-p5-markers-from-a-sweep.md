# Build first, trial from P5; markers come from a sweep in home

Status: **accepted** (2026-12-03), from the P2-b Evidence spec (`workspace/archive/specs/p2-b-evidence/spec.md`, decisions 1 and 2). Amends [0019](0019-trials-per-module-weekly-review.md) and roadmap decision ticket 09 point 3.

**Build first, trial later.** Modules in P2 to P4 go live the way P1's slices did: no trial gate, and one line per slice in a bundle record for the phase (what changed, the check that showed it works, any problem). Proper trials (a trial file from `notes/trials/_template.md`, a pass condition written first, a keep / tune / drop verdict) start at P5 Evolution, judged against the baselines the markers have collected by then. 0019's trial file, pass condition and verdict stand; only when they start changes.

**Markers come from a sweep, not from `session-facts --end`.** A hand-run script in home, `scripts/markers`, reads the transcripts of home's sessions and appends one row per finished session to `markers/<machine>.tsv`, using the marker reader. `session-facts` does not change.

Over: (a) a trial gate on every P2 to P4 module, which the P1 slices showed to be more ceremony than evidence for small, reversible changes, while the baselines a gate needs were not being collected; (b) writing the row at session end through `session-facts --end`, which misses sessions that end with `/save-session` and `/clear`, undercounts the session still running, and adds a commit to home's `main` every session.

Trade-off: P2 to P4 modules have no pass condition of their own, so a module that is worse than it looks is found at P5 or by the owner earlier, not by a gate; a slice that breaks is reverted. The sweep is run by hand, at least every few weeks because transcripts are kept 30 days; a missed month loses rows.

Reverse it if: a P2 to P4 module ships that a trial would have stopped, or the sweep is skipped long enough that the baselines have gaps.
