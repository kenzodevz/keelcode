---
name: keelcode-specify
description: Write or update a specification (requirements, acceptance criteria, constraints, non-goals) before building, following Specification-Driven Development. Use for any new feature, behaviour change or high-risk fix, and when a change request alters scope.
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

The rest of this file explains each step. Read the part you need when a step is unclear.

A spec says **what** must be true when the work is done, in terms someone can check. It is the contract that tests, plan, review and QA are all measured against. It does not say *how*; that's the plan.

## Where

`docs/specs/<id>-<slug>/spec.md`, using [references/spec-template.md](references/spec-template.md). `<id>` is the ticket or issue number if there is one, else the next free `NNNN`. If the profile names another spec location, use it.

Small tasks don't need a file: put 2–5 acceptance criteria in the result instead.

## Steps

1. **Gather.** The ticket (with all user comments and answers), the profile, related existing specs, and the code that currently implements the area. Read the current behaviour before describing the new one.
2. **Problem and outcome.** One paragraph: who has what problem, and what changes for them when this ships.
3. **Scope.** In scope, and **non-goals** (things a reasonable person might expect that this deliberately won't do). Non-goals prevent scope creep more than anything else.
4. **Acceptance criteria.** Numbered, each independently testable, in Given / When / Then form. Cover:
   - the main path,
   - each error and empty state (invalid input, not found, unauthorized, timeout, conflict),
   - boundaries (zero, one, max, limits, pagination),
   - anything the ticket states as a number (performance, size, count).
   Each criterion gets an ID (`AC-1`, `AC-2`, …). Tests refer to them **qualified by the spec's id**: `142:AC-3` for `docs/specs/142-…/spec.md`, in the test name or a comment next to it. `.agents/scripts/check-evidence.sh` fails when an AC of an `Implemented` spec has no test that names it.
   An AC that can only be checked by a person (visual polish, a real payment) gets `(manual)` in its row and a QA step in the plan's Verification table; the evidence check skips it.
5. **Constraints.** Compatibility (APIs, data, browsers, platforms), security and privacy, performance budgets, accessibility level (default WCAG 2.2 AA for UI), and conventions from the profile that matter here.
6. **Interfaces.** For anything other code or users call: signatures, routes, payloads, CLI flags, events, schema changes. Include an example request/response where it removes ambiguity.
7. **Open questions.** Each one either answered from the repo or ticket, decided by you (move it to Assumptions), or — only if it's a product decision a wrong guess would make expensive — asked (see "Asking and stopping" in `AGENTS.md`).
8. **Status.** `Draft` while writing, `Ready` when the above is complete, `Implemented` after verify, `Superseded by <id>` when replaced.

## Quality bar

Before marking `Ready`, check each criterion:

- Could two people disagree on whether it passed? Rewrite it with a concrete value.
- Does it describe behaviour the user or caller can observe, not internal structure?
- Is there a criterion for each failure mode, not just success?
- Can it be checked automatically? If not, say how it will be checked (manual QA step, metric).

## Keeping specs alive

- A **change request** updates the spec first (new or changed ACs, marked with the date), then the plan.
- When implementation reveals the spec was wrong, fix the spec in the same change and say so in the result. Code and spec never silently disagree.
- Never delete a shipped spec; mark it `Superseded`.

## Result

```
Spec: <path> (new | updated: <what>) — Status: <status>
Acceptance criteria: <count>, IDs AC-1..AC-n
Assumptions: <decisions made without asking>
Asked: <questions sent to a human, or none>
```
