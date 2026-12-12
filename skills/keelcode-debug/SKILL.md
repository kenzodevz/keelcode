---
name: keelcode-debug
description: Find a failure's root cause before fixing. Use when a test fails, a bug is reported, a build breaks, behaviour is unexplained, or a fix didn't work.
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

Details, reasons and examples for each step: [references/guide.md](references/guide.md). Open it only when a step is unclear.
