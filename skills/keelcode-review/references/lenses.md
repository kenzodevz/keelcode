# Review lenses

Each lens reviewer gets the reviewer input from `keelcode-review` and one lens below. Report findings as `[lens] file:line — problem — evidence — blocking? (why)`. A finding without a location and evidence is a guess; mark it non-blocking.

## correctness
Does the change do what the spec says, for every AC?
- Map each AC to the code and the test that proves it. Missing either → finding.
- Trace the main path with concrete values. Off-by-one, wrong branch, wrong default, inverted condition, wrong unit, timezone, rounding, encoding.
- State changes and side effects happen exactly once, in the right order, and are persisted.
- Contracts: return types, error types, API payloads and status codes match the spec's Interfaces.
- Behaviour outside the spec's scope unchanged (no accidental regressions in callers: search for usages).

## edge-cases-security
What breaks it?
- Empty, null/None/nil, zero, negative, one, max, very long, unicode, duplicate, concurrent, out-of-order, retried input.
- Error paths: network failure, timeout, partial write, not found, permission denied. Fail closed?
- Walk the Security and Privacy checklists in `keelcode-harden/references/checklists.md` for the touched code.
- Run the app or the function with hostile input where you can; paste the result.

## complexity
Is this the simplest change that meets the spec, in this codebase's style?
- Code that no AC needs (YAGNI), speculative options, single-use abstractions, new layers.
- Duplication of existing helpers or patterns (cite the existing one's path).
- Diverges from the profile's conventions (naming, structure, error handling).
- Unnecessary new dependency.
- Functions or modules that are hard to read: deep nesting, long parameter lists, mixed responsibilities. Suggest the smaller form.
- Dead code, leftover debug output, commented-out code, TODOs without a follow-up.

## tester
Do the tests prove the spec, and can they fail?
- Run the recipe's checks yourself on the reviewed commit; paste the output. A red check that is also red on the base is pre-existing.
- For each test, apply the mutation check from `keelcode-tdd/references/writing-good-tests.md`: name a realistic mutation that it would catch. None → finding.
- Mirror assertions, mock assertions, change detectors, text-grepping tests → findings.
- ACs without a test, or only an e2e test where a unit test would be precise.
- Run `bash .agents/scripts/guard-tests.sh --base <base>` and `bash .agents/scripts/check-evidence.sh <spec path>`; paste both. Any `BLOCKED` line or `MISSING` AC → blocking. An `keelcode-allow:` exception without a stated reason a human approved → blocking.
- Loosened assertions the guard can't see (a weaker matcher, a removed expectation, a deleted test file it warned about) → blocking unless the spec changed to match.
- UI change: run the walk-through from the recipe and attach the evidence.

## lead (verification pass)
- For each blocking finding: reproduce it. Paste the reproduction. Can't reproduce → non-blocking, "unverified".
- Merge duplicates across lenses; keep the clearest evidence.
- Remove findings that contradict the ticket, spec, a user answer or the profile's conventions.
- Return the verdict in the `keelcode-review` format.
