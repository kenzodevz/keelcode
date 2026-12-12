---
name: keelcode-tdd
description: Test first (red, green, tidy) with proof. Use before any code that changes behaviour: features, bug fixes, refactors.
---

# Test first

## Quick card

**NO PRODUCTION CODE UNLESS A TEST FOR IT HAS FAILED FIRST.**

For each behaviour, repeat:
1. **RED.** Write ONE test. Name it after the behaviour, with the AC if there is a spec: `142:AC-3 rejects expired token`.
2. Run ONLY that test file (the command is in the profile, under *Run one test file*).
3. Check that it FAILS, and fails because the feature is missing. A typo or import error does not count: fix it and run again. New function? Add a stub that returns a wrong value first.
4. **GREEN.** Write the least code that makes it pass. Nothing extra.
5. Run the test file again. It must pass.
6. Run the FULL test suite. Everything must pass.
7. **REFACTOR** only if it makes the code shorter or clearer. Run the suite again.

Rules:
- Code written before its test? Delete it and start again from step 1.
- Test passed at step 3? It tests nothing new. Change the test.
- Never use `.only`, skip, retries or longer timeouts. The guard blocks them.
- Paste every RED output and the final full-suite output in your result.

Details, reasons and examples for each step: [references/guide.md](references/guide.md). Open it only when a step is unclear.
