---
name: keelcode-verify
description: Prove a change works with the project's full checks, and keep its check recipe working. Use before calling anything done, or when the checks are missing or broken.
---

# Verify

## Quick card

1. Open `.agents/recipes/checks.sh`. Does it say `CONFIGURED=0`?
   - Fill in the `step` lines from the *Suggested check commands* in `.agents/project/facts.md` (run `bash .agents/scripts/keelcode discover --write` if that file is missing).
   - Run each command once to confirm it works.
   - Set `CONFIGURED=1`.
2. Run `bash .agents/scripts/keelcode verify`. It runs the checks, the test guard and the spec evidence. If the code hasn't changed since the last PASS, it says so and doesn't run them again (so commit right after verifying).
3. `RESULT: FAIL`? Fix the cause, then run it again.
4. Is a failure also red on the base branch? Check out the base, run the same check, and report the failure as pre-existing.
5. Changed something a user sees? Run the app and capture screenshots or video (see *Driving the app* in references/guide.md).
6. Paste the whole `keelcode verify` output into your result.

Never: skip, delete, `.only`, retry or slow down a test; use the user's real data, ports or accounts.

Details, reasons and examples for each step: [references/guide.md](references/guide.md). Open it only when a step is unclear.
