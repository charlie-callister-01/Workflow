# Review cadence

Type: grilling
Style: rounds
Status: resolved
Blocked by: -

## Question

Does a code review run on every ticket or once per PR? Options: per-PR review plus a thermo-nuclear review on the full slice, or a review on the slice plus thermo-nuclear on the phase. P2 ran two read-only reviewers per `detail` PR and one bounded review at the phase end; use those as evidence.

From `notes/ideas.md` (idea 2026-12-03).

## Answer

Grilled 2026-12-07 (owner's answers).

1. **Review once per PR, not per ticket.** A ticket is reviewed on its own only when it is its own PR. Fixture tests gate each ticket.
2. **Per-PR review is unchanged**: two read-only reviewers (standards and spec) on `detail` and code PRs; `review.small-change: self` stays.
3. **One thermo-nuclear review per phase**: at phase close, the main chat runs `/code-review max` over the whole phase diff (merge-base of the phase's first PR to `main`) as the last step before the phase is marked done. It hunts cross-slice bugs; spec match is already covered per PR. Findings become `fix/` tickets in the next phase, not a blocker.

Carried by roadmap row P3-h; the P3 phase close is the first run.
