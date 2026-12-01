---
name: keelcode-tdd
description: Test-first development (red, green, tidy) with proof. Use before writing any production code that changes behaviour, such as features, bug fixes, refactors and behaviour changes.
---

# Test first

## Quick card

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

The rest of this file explains each step. Read the part you need when a step is unclear.

## Why the test comes first

A test only earns trust once you have seen it catch the problem it was written for. Written after the code, a test passes on its first run, and that pass tells you nothing: maybe it checks the right thing, maybe it checks nothing at all. Written first and watched failing, it has already shown it can tell broken from working.

So the order is fixed: **failing test, then the code that makes it pass, then tidy up.**

## The one rule

```
NO PRODUCTION CODE UNLESS A TEST FOR IT HAS FAILED FIRST
```

If code got written before its test (by you, or in an earlier attempt), remove it and rebuild it from the test. Don't keep it open "for reference" and don't copy pieces back; that is writing the test after the code with extra steps.

### When you may skip it

Only these, nothing else:

- **Spike code** (`keelcode-spike`): thrown away; the real build starts fresh here.
- **Changes with no behaviour:** wording, comments, docs, styling, configuration values, generated files. Check them another way (render the page, run the linter, open the file) and say how you checked.

Every other "this one is different" is an excuse; see the table below.

## The loop in detail

### 1. Red: one failing test

Pick the next single behaviour. Write one test for it, named after what the user or caller observes:

```python
def test_10_percent_discount_takes_10_percent_off():
    cart = Cart([Item(price=200, qty=1)])
    assert cart.total(discount_percent=10) == 180
```

- One behaviour per test. If the name needs "and", it is two tests.
- Use the real code. Reach for a fake only when the real thing is slow, external or costs money.
- With a spec, put the criterion ID in the name: `142:AC-3 ...`. `keelcode evidence` looks for it.

### 2. Prove it fails, for the right reason

Run only that test file, using the profile's *Run one test file* command, for example `pytest tests/test_cart.py -q`, `npx vitest run src/cart.test.ts`, `go test ./cart -run TestDiscount`, `cargo test discount`. A suite-wide script can silently ignore an extra path, so don't rely on it here.

Read the failure:

| What you see | What it means | Do |
| --- | --- | --- |
| Assertion fails with the expected message | The behaviour is missing | Go to green |
| Import, syntax or name error | The test can't run yet | Add a stub that returns a wrong value, then run again |
| The test passes | It tests something that already works | Change the test until it fails for the missing behaviour |
| Fails somewhere unexpected | You don't understand the code yet | Switch to `keelcode-debug` |

When the logic sits somewhere the runner can't reach (an event handler inside a component with no DOM in tests), move the logic into a plain function where the project keeps such code, test that, and mention in your result which call site still has no test.

### 3. Green: the least code that passes

Write the simplest code that turns this test green. No options nobody asked for, no "while I'm here" refactors, no second feature.

```python
def total(self, discount_percent=0):
    subtotal = sum(i.price * i.qty for i in self.items)
    return subtotal * (100 - discount_percent) / 100
```

If the test still fails, change the code, not the test.

### 4. Prove green, for the whole project

1. Run the test file again: it passes.
2. Run the **entire** suite with the project's own command (`npm test`, `pytest`, `go test ./...`, `cargo test`). Your file passing says nothing about the rest.
3. No new warnings or errors in the output. Noise that was already there before you started is not yours to fix, but don't add to it.

Any red test in that run goes in your report by name, including ones you didn't cause. A failure you saw and didn't mention makes the report false.

### 5. Tidy, only while green

Rename unclear things, remove duplication, extract a helper only if it makes the change shorter. Run the suite after each tidy step. If tidying makes the diff longer, undo it: that's new design, not tidying.

Then pick the next behaviour and go back to step 1.

## Choosing the level

Test at the lowest level that still exercises the real behaviour:

- **Unit:** pure logic, calculations, parsing, validation.
- **Integration:** when the behaviour *is* the connection: a real database (container or in-memory), the real HTTP layer, the real file system in a temp folder.
- **End to end:** only for a critical user path the spec names.

Use the levels and tools the project already has (see the profile).

Before writing or changing any test, read [references/writing-good-tests.md](references/writing-good-tests.md). It covers naming the bug a test catches, hand-written expected values, when a fake is allowed, and the mutation check.

## Excuses, and the answer to each

| You catch yourself thinking | Answer |
| --- | --- |
| "It's too small to need a test." | Small code breaks too, and its test takes a minute. |
| "I'll add the test afterwards." | A test written afterwards passes first time and proves nothing. |
| "I tested it by hand." | A hand test leaves no record and won't run again on the next change. |
| "I already wrote the code; deleting it wastes time." | That time is spent either way. Untrusted code costs more later. |
| "I'll keep the code as a reference while I write the test." | You will copy it, which makes it a test-after with extra steps. Remove it. |
| "I need to explore first." | Fine: explore in a spike, throw it away, then start here. |
| "This is hard to test." | Hard to test usually means hard to use. Simplify the design. |
| "The existing code has no tests." | Test the behaviour you're changing, not the whole file. |
| "Test-first slows me down." | Bugs found in review or production are slower. |
| "This case is special." | The only exceptions are listed above. |

## Stop signs

Stop and restart the behaviour from step 1 if any of these is true:

- Code exists that no failing test asked for.
- A new test passed on its first run.
- You can't say why a test failed.
- You plan to "add tests later".
- You're arguing that the rules don't fit this one case.

## Worked example: a bug report

**Report:** "Signing up with a password of only spaces is accepted."

**Red.** A test that describes the correct behaviour:

```typescript
test("rejects a password made only of spaces", () => {
  expect(validatePassword("        ")).toEqual({ ok: false, reason: "Password required" });
});
```

**Prove red:**

```
$ npx vitest run src/auth/validatePassword.test.ts
FAIL  rejects a password made only of spaces
  expected { ok: true } to equal { ok: false, reason: "Password required" }
```

**Green:**

```typescript
export function validatePassword(pw: string) {
  if (pw.trim() === "") return { ok: false, reason: "Password required" };
  // existing length and strength checks follow
}
```

**Prove green:**

```
$ npx vitest run src/auth/validatePassword.test.ts
PASS  rejects a password made only of spaces
$ npm test
Tests  318 passed (318)
```

**Tidy:** nothing needed here. Next behaviour.

Every bug follows this shape: a failing test that reproduces it, then the fix, so the bug can't quietly come back.

## Done checklist

- [ ] Each new function or behaviour has a test.
- [ ] You saw each new test fail, for the missing behaviour, before writing the code.
- [ ] The code is the least that makes the tests pass.
- [ ] The full suite passes, and the output has no new warnings.
- [ ] Tests run the real code, with fakes only where unavoidable.
- [ ] The error and edge cases of the behaviour you changed are covered (every AC that names one).

A box you can't tick means the loop was skipped somewhere. Go back to it.

## When stuck

| Problem | Try |
| --- | --- |
| Don't know how to test it | Write the call you wish existed, then the assertion. If that doesn't help, report it and list what you tried. |
| The test is complicated | The design is complicated. Make the interface smaller. |
| Everything needs faking | The code is too tangled. Pass dependencies in instead of creating them inside. |
| The setup is huge | Move setup into test helpers; if it's still huge, simplify the design. |
| It fails for an unclear reason | Switch to `keelcode-debug`. |

## Result

Run the full suite **before** changing anything, so you know what was already failing.

Paste, exactly as printed:

- that first full-suite run, cut down to its counts and any failures
- every red run, showing the test failing
- the final full-suite run, and the typecheck if the project has one

Finish with two short lines: anything left without a test (and the reason), and anything that differs from the spec (and the reason). Passing output may be shortened. Failures are never hidden: each failing test and its error in full, plus the full-log path when the log is very long (`keelcode run` prints exactly that).
