---
name: keelcode-optimize
description: Make code faster, smoother and easier to maintain, proving every change with before-and-after measurements and green tests. Use when the user says it's slow, laggy, janky or heavy, asks to optimize, speed up, clean up, refactor or improve code quality or maintainability.
---

# Optimize

## Quick card

1. **Pin the goal.** What should get better, and for whom? Fast (response or load time), smooth (no lag or jank when scrolling, typing or animating), light (memory, bundle size) or clean (easy to read and change)? Write one line: `Goal: <metric> on <screen/endpoint/function>`.
2. **Get a safety net.** Run the full suite (`keelcode verify`). Is the code you'll touch untested? Write tests that lock in its current behaviour first (`keelcode-tdd`).
3. **Measure before.** `bash .agents/scripts/keelcode bench --name <goal> -- <command>`, or the stack's tool from [references/playbook.md](references/playbook.md). No number, no optimization.
4. **Find the real cost.** Profile, or time the parts, and list the top 1–3 hotspots. Fix the biggest one first. Never guess. Is the hotspot a loop that grows badly with the data (nested loops, `includes` in a loop)? Use `keelcode-algorithms` for it.
5. **Change one thing at a time,** with the smallest change. Re-run the same measurement. Keep it only if it clearly helps (about 10% or more, or a fixed lag) and every test stays green. Otherwise undo it.
6. **Clean the code you touched** with the maintainability checklist below: clearer names, small focused functions, no duplication or dead code, project conventions. Behaviour must not change.
7. **Verify:** `keelcode verify` → `RESULT: PASS`.
8. **Report** a before → after table with the commands, plus what you chose not to change and why.

Never: optimize without measuring, change what the code does, add a cache without a clear rule for when it empties, rewrite a whole module for a small gain, or trade correctness, security or accessibility for speed.

The rest of this file explains each step. Read the part you need when a step is unclear.

## What "fast", "smooth" and "clean" mean here

| Goal | Users notice | Measure | Good target |
| --- | --- | --- | --- |
| **Fast load** | The page or app opens slowly | Largest Contentful Paint, time to first screen, startup time | LCP ≤ 2.5 s on a mid-range phone |
| **Fast response** | Waiting after a click or request | p50/p95 latency, `keelcode bench` time | p95 ≤ 200 ms for simple API calls |
| **Smooth** | Lag when typing, scrolling or animating | Interaction to Next Paint, long tasks, frames over 16 ms | INP ≤ 200 ms; 60 fps (16 ms per frame) |
| **Light** | Slow downloads, crashes on cheap phones | Bundle size, memory, number of requests | No new heavy dependency; memory stays flat over time |
| **Clean** | Hard to understand or change | Function size, duplication, nesting, how many places a change touches | See the checklist |

"For every user" means measuring the **slow case**, not your fast machine: a mid-range phone, a slow network (throttled in DevTools), a large data set, and the 95th percentile, not the average.

## Measuring

- **Whole commands** (a script, a test, a CLI command, an endpoint with `curl`):
  ```
  bash .agents/scripts/keelcode bench --name search --runs 5 -- node scripts/search.js
  ```
  The first named run saves the baseline. Run the same line after each change to see `before 840 ms -> now 120 ms: 85% faster`. Use `--reset` to start a new baseline. Results stay on this machine (git-ignored).
- **Inside the code:** use the profiler that fits the stack (listed in the playbook) to see which function takes the time.
- **Web pages:** Lighthouse or the browser's Performance panel, with mobile and network throttling on.
- **Compare like with like:** the same input, machine, build mode (production, not dev) and warm-up. Repeat when the numbers vary a lot.

## Finding the hotspot

Common causes, from most to least common:

1. **Doing work again and again:** a database query inside a loop (N+1), re-computing the same value, re-rendering a whole list on every keystroke.
2. **The wrong algorithm for the size:** nested loops over big lists (O(n²)) where a map or set would make it O(n).
3. **Too much at once:** loading every row, every image, all the code up front instead of paging, lazy loading or code splitting.
4. **Waiting in a line:** independent network calls one after another instead of together; blocking calls on the main or UI thread.
5. **Heavy extras:** a large library for a small job; unoptimised images; a missing database index.

The playbook has the fix for each, per stack.

## Maintainability checklist (for the code you touched)

- **Names say what things are and do:** `unpaidInvoices`, not `list2`; `sendReminder()`, not `handle()`.
- **One job per function.** A function you can't describe in one sentence, or longer than about 40 lines, gets split. Deep nesting (more than about 3 levels) becomes early returns or smaller functions.
- **No duplication.** Logic copied in two or more places moves into one shared function, in the place the project keeps such code.
- **No dead code.** Remove unused functions, variables, imports, commented-out code and old flags.
- **No magic values.** `if (retries > 3)` becomes a named constant.
- **Clear boundaries.** UI, business logic and data access stay separate, the way the project's architecture does it. Dependencies are passed in, not reached for globally.
- **Errors are handled one consistent way,** the project's way. Nothing is swallowed silently.
- **Types and comments explain intent.** Comments say *why*, not *what*. Delete comments the change made wrong.
- **Consistent with the project.** Follow the profile's conventions, not personal taste.

Refactoring rules: tests stay green after every step; behaviour, public APIs and outputs don't change; and the diff should make the code shorter or clearer, not just different. A clean-up that the user would need a long explanation to review is too big: split it.

## When to stop

- The goal is reached, or
- the next improvement is under about 10%, needs a redesign, or adds real complexity. Report it as a follow-up with its expected gain instead.

## Report

```
Goal: <metric> on <where>, for <which users/conditions>
| What | Before | After | Command |
| --- | --- | --- | --- |
| search median | 840 ms | 120 ms | keelcode bench --name search -- node scripts/search.js |
Changes: <one line each: hotspot → fix>
Clean-up: <names, functions split, duplication removed, dead code deleted>
Not changed: <ideas skipped, and why>
Evidence: <keelcode verify output: RESULT: PASS>
```
