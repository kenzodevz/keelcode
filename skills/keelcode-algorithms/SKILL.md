---
name: keelcode-algorithms
description: Pick data structures and algorithms and prove the Big O. Use for complexity questions, LeetCode or interview practice, recursion, DP, graphs, or code that slows as data grows.
---

# Algorithms and data structures

## Quick card

1. **Know the input size.** Find the real or stated limit on n (and m, k…). The limit tells you how fast it must be: see the table in [references/complexity.md](references/complexity.md) (n ≤ 10⁵ needs about O(n log n) or better).
2. **Restate the problem** in one line with inputs, outputs and edge cases (empty, one item, duplicates, negatives, huge values, already sorted).
3. **Brute force first.** Write the simplest correct version and say its Big O. Keep it as a test oracle.
4. **Find the pattern.** Match the problem to a pattern in [references/patterns.md](references/patterns.md) (hash map lookup, two pointers, sliding window, binary search, BFS/DFS, heap, union-find, DP, prefix sums…).
5. **Choose the data structure** by the operations you need most and their cost (complexity.md). Prefer the language's built-in, tested structures.
6. **Test first** (`keelcode-tdd`): edge cases plus a **differential test** that compares the new version with the brute force on many random small inputs.
7. **Implement**, then state time and space Big O with a one-line reason ("each item is pushed and popped once → O(n)").
8. **Measure the growth:** `bash .agents/scripts/keelcode scale -- <command with {n}>`. It times the code at growing sizes and reports the Big O it sees. It must match what you claimed.
9. **Verify:** `keelcode verify` → `RESULT: PASS`. Report before → after Big O and the scale numbers.

Practicing (interview, homework, "give me a hint")? Don't hand over the answer: give one hint at a time (pattern, then structure, then key step), and let the user write the code. In learning mode, explain why each step works.

Never: claim a Big O you didn't reason about and measure, replace a built-in sort or map with a hand-written one without a reason, or trade readable code for a micro-gain that the scale numbers don't show.

Details, reasons and examples for each step: [references/guide.md](references/guide.md). Open it only when a step is unclear.
