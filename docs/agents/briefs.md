# Subagent briefs

One template for every subagent the main chat spawns. Copy the brief, fill each `<...>`, delete what doesn't apply, and send it as the spawn prompt. The subagent sees only the brief, so name files by path; don't paste whole files.

Rules for every brief:
- **Size:** more than about two separate pieces (new scripts, new fixture tests, a doc set) means one agent per piece, or say why not. Run two or three at most at once.
- **Model:** implementers, mergers and fix-ups run on Sonnet or lighter, never the main session's model; set the model on every spawn. Reviewers and architecture agents keep their default.
- **Shell (Windows, Git Bash):** one foreground run per command; no sleep-polling of your own background runs; run only the affected test while iterating and the full suite once; no cosmetic fixes after green; no `python` (or any tool) unless `machines/<machine>.md` in home lists it.
- **File content:** write it with the Write or Edit tool. Shell calls hold commands only, never a heredoc of file text.
- **Git:** commit as `type(scope): message`, push the branch, open no PR (the main chat runs `/open-pr`), never `--no-verify`, never push `main`, never force-push.

## Implementer

```
Goal: <one sentence>. Spec/ticket: <path>.
Only this: <the pieces, at most two>. Not doing: <neighbouring work>.

Ticket check: if the ticket has no `Check:` line, stop and ask. Do not build.

Work in: worktree <path>, branch <name>. Other lanes own <files>; don't touch them.
Read first: <AGENTS.md, the spec/ticket, <=3 files>.

Done means: <the Check: line>, plus <tests to run>. Paste the output of each.
Bookkeeping: CHANGELOG.md line (and docs/LOG.md if asked); commit as
`<type(scope): message>`; push the branch; no PR; never --no-verify.
Shared plan files are not yours: don't edit workspace/roadmap.md, notes/trials/* bundle
records, notes/ideas.md or map files. Put the roadmap status and the bundle-record line
you would have written in your report; the main chat applies them at PR time.
Shell and file rules: see docs/agents/briefs.md ("Rules for every brief").

Report back (short): files changed (one line each); each check's output; the roadmap
status and bundle-record line for row <id>; commit hash; anything left undone or decided
yourself.
```

## Reviewer

```
Goal: review <branch/diff/spec> for <correctness | spec match | standards>. Read-only.
Only this: <the Done-when rows or the files>. Not doing: fixes, rewrites, style nits.
Time bound: report once every Done-when row is checked, or after <20> minutes, whichever
comes first; say what is still unchecked.

Work in: worktree <path> (read only). Don't edit, commit or push.
Read first: <spec path>, <diff command>, <standards file>.

Done means: one finding list, most serious first; each finding has file:line, why it is
wrong, and the check that shows it. Run any check you cite and paste its output.
Shell rules: see docs/agents/briefs.md.

Report back (short): findings list; Done-when rows checked and not checked; verdict.
```

## Ticket writer

```
Goal: run `to-tickets` on <spec path>, from the spec alone. Model: Sonnet.
Only this: slice the spec into tickets. Not doing: building, editing the spec, or
asking the main chat for context (list gaps as questions in the report instead).

Work in: <scratch folder per the spec>; write the ticket files there with the Write tool.
Read first: the spec and its Done-when rows.

Done means: every ticket has a `Check:` line and every spec decision is covered.
Return exactly:
1. A table `# · title · depends on · Check:`, one row per ticket.
2. A coverage list: each spec decision, then its ticket numbers.
Bookkeeping: no commit, no push; the main chat does both after approval. Don't edit shared
plan files (workspace/roadmap.md, notes/trials/*, notes/ideas.md, map files).

Main chat: refuse the table if any ticket has no `Check:` or any decision has no ticket,
and send it back. Only a complete table goes to the owner for approval.
Needs P3-j (to-tickets unlocked for the agent on the owner's ask).
```
