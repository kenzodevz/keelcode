---
name: keelcode-plan
description: Turn a spec into small, checkable tasks, with a spike for unknowns. Use after the spec and before code, or when the plan proved wrong.
---

# Plan

## Quick card

1. Open `docs/specs/<id>-<slug>/plan.md` (created by `keelcode spec new`).
2. *Touches*: list each file or module you will change, and an existing file whose pattern you will copy.
3. *Tasks*: one row per small step. Each row has:
   - the ACs it covers
   - a *Done when* that names a test or command
4. Order: data and interfaces first, logic next, UI after, docs last. The build must stay green after every task.
5. Check: every AC from the spec appears in at least one task.
6. Cut: delete any task, option or abstraction that no AC needs.
7. Something unproven (new library or API)? Run a 30-minute spike first, outside the repo: `references/spike.md`.

Done when: every AC is covered, every task has a checkable *Done when*, and nothing is extra.

Details, reasons and examples for each step: [references/guide.md](references/guide.md). Open it only when a step is unclear.
