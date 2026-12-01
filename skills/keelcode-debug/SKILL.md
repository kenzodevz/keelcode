---
name: keelcode-debug
description: Find the root cause of a failure systematically before fixing it. Use when a test fails unexpectedly, a bug is reported, a build or check breaks, behaviour is unexplained, or a fix didn't work.
---

# Debug

## Quick card

1. Read the WHOLE error. Write down the file, line and values.
2. Make a command that shows the failure every time. Paste it with its output.
3. Look at what changed: `git log -5`, `git diff`, and the lock files.
4. Write ONE guess: "The cause is X, because Y. If true, Z will happen when I do W."
5. Do W. Guess wrong? Cross it out, note what you learned, make the next guess. Change only ONE thing at a time.
6. Cause confirmed? Write a test that fails because of it. Watch it fail.
7. Fix the cause with the smallest change. Remove your debug prints.
8. Run the test, the full suite, and the step 2 command again.

Stop if: 3 fixes failed. Go back to step 1 and trace from scratch.
Never: raise timeouts, add retries, or loosen a test to make it pass.

The rest of this file explains each step. Read the part you need when a step is unclear.

Fixing a symptom you don't understand creates a second bug. Find the cause, prove it, then fix it under `keelcode-tdd`.

## The rule

```
NO FIX WITHOUT A REPRODUCTION AND A NAMED CAUSE
```

## Steps

1. **Read the whole error.** The full message, stack trace, and the first failure (later failures are often consequences). Note file, line, and the values involved.
2. **Reproduce.** The smallest command that shows the failure every time. Flaky? Run it 10–20 times and record the rate; flakiness is a bug with a cause (ordering, time, shared state, concurrency, network), not a property of the test.
3. **Check what changed.** `git log` / `git diff` against the last known-good state, dependency lock changes, environment and config. If there's a known-good commit, `git bisect run <repro command>` finds the culprit faster than reading.
4. **Locate.** Trace the bad value back from where it surfaces to where it's first wrong. Add temporary logging or use the debugger at the boundaries between components; check input and output at each one. Read the code that's actually executing, including the library's, not what you assume it does.
5. **Hypothesize, one at a time.** State: "The cause is X, because Y. If true, then Z will happen when I do W." Run W. Confirmed → step 6. Refuted → cross it off, write down what you learned, next hypothesis. Never change two things at once.
6. **Write the failing test** that captures the cause (not just the symptom), and watch it fail (`keelcode-tdd` RED).
7. **Fix the cause** with the smallest change. Remove all temporary logging.
8. **Verify** the test, the full suite, and the original reproduction.
9. **Look sideways.** Same pattern elsewhere in the codebase? Fix it if it's in scope, otherwise list it under Follow-ups.

## Stop signals

- **Three fixes tried, still failing:** stop guessing. The model in your head is wrong. Go back to step 4 and re-trace from scratch, or question the architecture.
- **The fix needs a timeout raised, a retry added, or a test loosened:** that hides the cause. Don't, unless the cause is proven to be real-world latency and the spec allows it.
- **Can't reproduce in 20 minutes:** report what you tried, the environment differences you found, and the logging you'd add. Don't ship a speculative fix.

## Result

```
Symptom: <what was seen>
Reproduction: <command> → <output, trimmed>
Cause: <one sentence, with file:line>
Evidence: <the check that confirmed the hypothesis>
Fix: <what changed>
Regression test: <name>, RED output, then GREEN + full suite output
Related: <same pattern elsewhere, or none>
```
