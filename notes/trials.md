# Trials

An index: one line per trial or bundle record. Each trial has its own file in `trials/`, made from [`trials/_template.md`](trials/_template.md): module, project, markers with baseline, target and drop-if, review by, results, verdict and what was learned. Trials start at P5; until then modules go live under a bundle record with no gate ([decision 0025](../docs/adr/0025-build-first-trial-from-p5-markers-from-a-sweep.md)). Beta copies live in `beta/`; how tracks work: `../DEVELOPING.md`, "Pace and release tracks".

A trial ends with a verdict: **keep** (move the beta copy over production, tag a release, add a `CHANGELOG.md` line), **tune** (change it and keep trying) or **drop** (move the beta copy to `archive/`, say why).

| Module | Review by | Verdict | File |
|---|---|---|---|
| AGENTS.md as the main file (decision 0006) | 2026-11-23 | keep | [agents-md-main-file.md](trials/agents-md-main-file.md) |
| P1 Move to home | - | bundle record, no gate | [p1-move-to-home.md](trials/p1-move-to-home.md) |
| P2 Module kit and evidence | - | bundle record, no gate | [p2-module-kit-and-evidence.md](trials/p2-module-kit-and-evidence.md) |
| P3 Session loop | - | bundle record, no gate | [p3-session-loop.md](trials/p3-session-loop.md) |
