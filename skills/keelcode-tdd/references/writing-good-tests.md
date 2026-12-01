# Writing tests that can fail

Read this before writing or changing a test, adding a fake or mock, or adding a helper that only tests use.

A test is worth keeping when it would catch a real mistake. Two questions decide that:

```
1. Which bug would this test catch?
2. Does it run the real code, or a stand-in?
```

Writing the test first and watching it fail answers the first question for you. Using real code unless there's a strong reason not to answers the second.

## 1. Know the bug each test catches

Before writing the body, finish this sentence: *"This test fails if someone…"*. Good endings name a mistake a person could really make:

- …takes the wrong branch (`>` instead of `>=`)
- …forgets a side effect (the email isn't sent, the row isn't saved)
- …passes the wrong argument or unit (cents instead of dollars)
- …breaks a boundary (empty list, zero, the maximum)
- …changes a promised format (an API field renamed)

If the only ending is "…changes the wording" or "…renames a constant", the test guards a *decision*, not *behaviour*. It will fail on every deliberate change and stay green through real bugs.

### Write expected values by hand

Compute the expected value yourself and write it down as a literal. Never compute it with the code you're testing, because then both sides of the comparison share the same bug and agree with each other.

```python
# ❌ Both sides come from the same function, so this can never fail
assert slugify("Hello World") == slugify("Hello World")

# ✅ The expected value is written by a person
assert slugify("Hello World") == "hello-world"
```

Tables of inputs with literal expected outputs are the clearest form:

```go
cases := []struct{ in string; want string }{
    {"Hello World", "hello-world"},
    {"  spaces  ", "spaces"},
    {"", ""},
}
```

### Test what depends on a decision, not the decision

```typescript
// ❌ Only fails when someone deliberately changes the number
expect(MAX_LOGIN_ATTEMPTS).toBe(5);

// ✅ Fails if the lock-out logic breaks
for (let i = 0; i < 5; i++) await login("ana", "wrong");
expect(await login("ana", "right")).toEqual({ ok: false, reason: "locked" });
```

### Test what it does, not what the file says

Checking that a script, config or document *contains* a certain line only proves the file is the file. Run it on controlled input and check what comes out: its output, the files it writes, its exit code. Instructions written for AI agents are tested by giving an agent a task and checking what it does (see `evals/`). Prose for humans needs no test.

### Test your code, not your framework

Test the promises your code makes at its edges: the route you register returns the right response, the query you build selects the right rows, the event you publish has the right shape. Whether the web framework calls a registered handler is the framework's job to test.

If a library surprised you, one small test that pins down the behaviour you rely on is fine; name the assumption in the test name. Simple getters, constructors and pass-through functions need no test of their own unless they validate, convert, default or cause a side effect. Test the first thing a caller would notice instead.

## 2. Run the real thing

### Never assert on the stand-in

A check that a fake exists, or was rendered, passes because you put it there. It says nothing about your code.

```typescript
// ❌ Proves the mock was rendered
expect(screen.getByTestId("mock-header")).toBeInTheDocument();

// ✅ Proves the real component shows what the user needs
expect(screen.getByRole("banner")).toHaveTextContent("Shop");
```

If a check would fail only when the fake is removed, delete the check or remove the fake.

### Replace only the slow or outside part

Before you fake something, list what the real thing does: what it writes, what it returns, what it changes. Keep everything your test depends on real, and fake only the layer below that is slow, external or costs money: the network call, not the function that also saves the result you later read.

```python
# ❌ Faking the whole service also removes the cache write the test checks later
service = Mock(spec=PriceService)

# ✅ Fake only the HTTP client; the service and its cache stay real
service = PriceService(http=FakeHttp({"/price/42": {"amount": 1999}}))
```

Not sure? Run the test against the real thing first and watch what actually happens.

### Make fakes strict

When the arguments, the number of calls or their order are part of the contract, check them. A fake that accepts anything confirms nothing. Give success, failure and malformed responses their own fixtures, so the wrong branch can't pass by accident.

### Make fake data complete

A fake response should have every field the real one has, not just the ones this test reads. Code further along may read a field you left out, and then the test passes while the real system breaks.

### Keep test-only code in the tests

If a method exists only so tests can clean up or peek inside (`resetForTests()`, `_internalState()`), it belongs in a test helper, not in the production class. Ask: is it called from anywhere except tests? Does this class really own that resource?

### Prefer real parts over elaborate fakes

When the fake setup is longer than the test, when fakes keep missing methods the real object has, or when tests break every time a fake changes, switch to an integration test with the real parts: a test database, a temp folder, a local server.

## Before you finish: the mutation check

Imagine small, realistic mistakes in the code you just wrote, and make sure at least one test fails for each:

- a constant or argument changed (`10` → `100`, `>=` → `>`)
- the wrong branch taken
- a state change or side effect left out
- an empty or default value returned
- missing validation for zero, empty, null, unauthorised or malformed input

A mistake that no test notices is either unprotected behaviour or a sign that a test can't fail.

## Quick reference

| When you… | Do this |
| --- | --- |
| Start a test | Name the bug it catches |
| Need an expected value | Write it by hand as a literal |
| Test a script, config or agent document | Run it and check its effects |
| Want to test a dependency | Test your own edge, not their internals |
| Are about to assert on a fake | Assert on the real result instead |
| Are about to fake a method | List its effects; fake only the slow or outside layer |
| Build fake data | Include every real field |
| Need cleanup that only tests use | Keep it in a test helper |
| See fake setup growing | Use real parts in an integration test |
| Complete a test file | Imagine small mistakes (mutation check) |

## Warning signs

- The same object or function produces both the input and the expected value.
- The test can only fail by crashing or by a missing selector.
- It breaks on every deliberate change and never on an accident.
- Expected values are hidden inside loops, builders or helpers.
- It searches source text, or checks that something removed is still removed.
- It would still make sense if only the framework existed.
- It exists for coverage numbers and checks no outcome.
- It checks a `mock-…` test ID, or fails only when a fake is removed.
- A method is called only from tests.
- More than half the test is fake setup, or nobody can say why a fake is needed.
- Something is faked "just to be safe".
