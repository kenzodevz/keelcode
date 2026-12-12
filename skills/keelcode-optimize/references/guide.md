# Optimize: details

The reasons and examples behind each step of the `keelcode-optimize` quick card. Read only the part you need.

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
