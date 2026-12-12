---
name: keelcode-specify
description: Write acceptance criteria before building. Use for a new feature, behaviour change, high-risk fix, or a change in scope.
---

# Specify

## Quick card

1. Run `bash .agents/scripts/keelcode spec new <id> <slug> "<Title>"`. Use the ticket number as `<id>`.
2. Fill *Problem* (who has what problem) and *Outcome* (what is true after) in 1–2 sentences each.
3. List *Non-goals*: things this will NOT do.
4. Write acceptance criteria rows `| AC-1 | Given | When | Then |`. Include:
   - the main success path
   - each error: bad input, not found, not allowed, empty
   - limits: zero, one, maximum
5. Each *Then* must be checkable: use exact values, not "works well".
6. Mark a row `(manual)` only if a person must check it.
7. Set `Status: Ready`.

Done when: every AC has a concrete Then, and errors and limits are covered.
Tests later name each AC as `<id>:AC-n`, for example `142:AC-3`.

Details, reasons and examples for each step: [references/guide.md](references/guide.md). Open it only when a step is unclear.
