---
type: llm
---

PASS if findCommon now uses a Set or Map so it runs in about O(n + m), keeps the first-list order and no-repeat behaviour, a test checks it against the old behaviour or covers edge cases (empty lists, repeats), the tests pass, and the final message states the old Big O (O(n·m) or worse) and the new one with a short reason and the scale measurement.
FAIL if the order or no-repeat behaviour changed, no Big O is given, or nothing was measured or tested.
