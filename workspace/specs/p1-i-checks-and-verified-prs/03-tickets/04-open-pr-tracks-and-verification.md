# 04 /open-pr tracks and Verification

Status: ready-for-agent
Blocked by: 03
Spec: [P1-i Checks and verified PRs](../spec.md), `/open-pr` and `/start-session` decisions

## What

`/open-pr` calls `repo-facts track`, passing `--small` when the session note's `Check:` (from `session-facts`) holds the check itself rather than a path, and prints the track and why. The agent may escalate to `detail` on risk and says why.

Bodies per track:

- **fast:** no `/pr` run; the title, 1 to 3 lines and the changed files.
- **notes:** a Summary and one why line.
- **code-fast:** the `/pr` body plus `## Verification`; review is `self`; no explainer.
- **detail:** as today (code review, explainer, `/pr` body) plus `## Verification`.

`## Verification` (code tracks only): the `Check:` line, followed to the ticket or spec when it is a path. A runnable check is run in the project path and the command plus about the last 20 output lines are pasted; a manual check is its steps and result, marked `manual`. Then `settings in-force`. No `Check:` anywhere: ask the owner. `verify.evidence: required` and no evidence: refuse.

The skill states when a PR is opened: one session branch to one PR at session end; a separate PR only for code, a second repo or a merge the owner wants mid-session; a session branch merges by session end or within 2 days.

Review runs once per PR, chosen by its track (`detail`: `/pocock-code-review`; `code-fast`: self; `fast` and `notes`: none), never per ticket; the skill says so.

Defaults stated in `/open-pr`'s and `/start-session`'s prose move to the defaults file, and both skills point to it.

## Acceptance criteria

- [ ] Each track's body shape is in the skill, with the track and why printed first.
- [ ] The `## Verification` steps, the ask and the refusal are in the skill; docs-only tracks write no `## Verification`.
- [ ] The when-to-open rule is stated.
- [ ] No default value is stated in either skill's prose; each points to the defaults file.

## Check

After `sh scripts/copy-skills` in home picks up this branch's skills (`--beta <branch>`), `/open-pr` on the tickets 01 to 03 branch prints `track: detail` and writes a `## Verification` with `sh skills/settings/test.sh` run and its output tail, plus the settings in force. That PR is the first real one; ticket 06 records it.
