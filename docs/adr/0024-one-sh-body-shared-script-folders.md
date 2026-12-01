# One sh body per script, shared scripts in their own skill folder

Status: **accepted** (2026-12-01), from the architecture review of the roadmap and its check against every earlier decision (`workspace/research/2026-12-01-architecture-candidates-vs-decisions.md`). First built in P1-a Baseline (`skills/marker-reader/`). **Amended** 2026-12-01: a shared script folder also holds a README; and a `ps1` launcher may be short rather than one line.

Every new skill script and home script is **one POSIX `sh` body**, run through Git's `sh` on Windows (git is required anyway), with at most a short `ps1` launcher where a caller needs one: it finds Git's `sh` and passes the arguments on, nothing else. The existing `tools/*.ps1` stay as they are until a slice rewrites them. A script that **several skills share** lives in its own skill folder that holds its scripts and a `README.md` but no `SKILL.md` (first: `skills/marker-reader/`), installed by `copy-skills` like any skill, so the folder name is its interface. Platform-specific work sits behind two **platform adapters**, github and azure, chosen by a concrete `platform:` setting (0010 amended), with `pr_command` kept as an override.

This settles ticket 30 point 11 (PowerShell 5.1 for the toolbox's scripts) against tickets 15 point 8 and 42 point 1 (`sh` plus `ps1` twins), and amends ticket 30 point 8 (scripts in the skill's own folder) for scripts that more than one skill calls.

Over: (a) `sh` and `ps1` twins, which double the writing and testing with nothing varying between them; (b) PowerShell only, which isn't agent-neutral on Linux and macOS sandboxes; (c) a shared script inside one skill's folder, which hides a dependency between skills; (d) a `tools/` script copied by `copy-skills`, a second copy path.

Amendment (2026-12-01): the folder keeps a `README.md` saying what the script does, what it prints and how to tell it is working, so a shared script is as observable as a skill. With no `SKILL.md`, agents still never load it as a skill.

Amendment (2026-12-01, P1-e): a `ps1` launcher may be a few lines rather than one, because finding Git's `sh.exe` from PowerShell takes a short walk up from wherever `git.exe` resolves (`tools/Install-GlobalSkills.ps1` is the first). It still holds no logic of the script's own.

Trade-off: Windows depends on Git's `sh` being on the path for agents and hooks; P1-e's check runs the `sh` body on every machine to prove it.

Reverse it if: the `sh` body fails on a machine that has git, or a work machine can't run it.
