---
name: keelcode-harden
description: Check and improve a change for security, performance, accessibility, responsiveness, reliability and scalability. Use for high-risk changes, for anything touching input handling, auth, data access, hot paths or UI, and for optimization requests.
---

# Harden

## Quick card

1. Pick the lenses that apply from the table below. Write "skipped: <reason>" for the others.
2. For each lens, open its list in `references/checklists.md`. Answer each question for the changed code.
3. Found a problem in this change? Write a test that shows it first, then fix it (`keelcode-tdd`).
4. Found an old problem outside this change? Write it under Follow-ups with a severity.
5. Speed claims need numbers: measure before and after, and paste the command. A deeper speed or clean-up pass is `keelcode-optimize`; a full security check is `keelcode-security`; schema and migration risks are `keelcode-database`.

Severity: Critical (blocks the change), High (fix now), Medium (fix if in scope), Low (follow-up).
Done when: every applied lens has its questions answered and every Critical and High is fixed.

The rest of this file explains each step. Read the part you need when a step is unclear.

Correct is not finished. This pass checks the qualities tests rarely cover, scoped to **what the change touches**. It is not a licence to rewrite the codebase.

## How

1. List which lenses apply from the table. Skip the rest with one word each ("Accessibility: no UI").
2. For each applicable lens, walk its checklist in [references/checklists.md](references/checklists.md) against the diff and the code it calls.
3. For each problem: fix it under `keelcode-tdd` if it's in the change's scope (a test that demonstrates the problem first: the injection payload, the N+1 query count, the missing label), or record it as a Follow-up with severity if it's pre-existing and outside scope.
4. **Measure, don't guess,** for performance: a benchmark, query count, bundle size, or profile before and after. No number, no performance claim.
5. Use the tools the project already has (profile → *Stack*). Introduce a new scanner or linter only as a Follow-up suggestion.

| Lens | Applies when the change… |
| --- | --- |
| Security | takes input, handles auth/sessions/permissions, touches secrets, files, shell, SQL, HTML, deserialization, URLs, or adds a dependency |
| Privacy | stores, logs or transmits personal data |
| Performance | is on a request path, loop over data, query, render path, startup, or bundle |
| Scalability | adds state, storage, queues, fan-out, or per-user resources |
| Reliability | calls the network, disk, or another service; adds retries, jobs, or migrations |
| Accessibility | changes UI |
| Responsiveness | changes layout |
| Observability | adds a feature someone will need to debug in production |

## Severity

- **Critical:** exploitable vulnerability, data loss, secret exposure, outage risk. Blocks the change.
- **High:** likely bug under realistic load or input, WCAG A failure, unbounded resource use. Fix in this change.
- **Medium:** degradation under unusual conditions, WCAG AA failure. Fix if in scope, else Follow-up.
- **Low:** hygiene. Follow-up.

## Result

```
Lenses: <applied> · skipped: <lens: reason>
Fixed: <severity, lens, what, test name>
Measured: <metric before → after, command>
Follow-ups: <severity, lens, what, where>
```
