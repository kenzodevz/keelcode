# Algorithms and data structures: details

The reasons and examples behind each step of the `keelcode-algorithms` quick card. Read only the part you need.

## Working out Big O

- Count the loops over the input: one loop O(n), a loop inside a loop over the same input O(n²), halving each step O(log n).
- Hidden loops count: `list.includes`, `in` on a list, `indexOf`, `remove(0)`, string `+=` in a loop and slicing copy the data. Each is O(n).
- Recursion: (number of calls) × (work per call). Fibonacci without memo is O(2ⁿ); with memo O(n).
- Sorting is O(n log n). Hash map and set operations are O(1) on average.
- Space: count what you store, including the recursion stack and copies.
- Amortized: a dynamic array append is O(1) on average even though it sometimes copies.

## Common upgrades

| Slow version | Better | Why |
| --- | --- | --- |
| `x in list` / `includes` inside a loop | Put the items in a set or map first | O(n·m) → O(n + m) |
| Nested loops to find pairs that sum to k | Hash map of seen values, or sort + two pointers | O(n²) → O(n) or O(n log n) |
| Re-summing a range every query | Prefix sums | O(n) per query → O(1) |
| Sorting to get the top k | Heap of size k | O(n log n) → O(n log k) |
| Linear search in sorted data | Binary search | O(n) → O(log n) |
| Recomputing overlapping subproblems | Memoization or a DP table | exponential → polynomial |
| Repeated "are these connected?" | Union-find | near O(1) per query |
| `list.pop(0)` / `shift()` as a queue | `collections.deque` or an index pointer | O(n) → O(1) |
| Building a string with `+=` in a loop | Collect parts, join once | O(n²) → O(n) |

## Differential test (the brute force as oracle)

```python
import random
def test_matches_brute_force():
    for _ in range(500):
        xs = [random.randint(-5, 5) for _ in range(random.randint(0, 8))]
        k = random.randint(-10, 10)
        assert fast_pairs(xs, k) == brute_pairs(xs, k), (xs, k)
```

Small values and lengths find edge cases fastest. Print the failing input so it becomes its own unit test.

## Measuring with keelcode scale

Write a tiny runner that builds an input of size n and calls the function, then:

```bash
bash .agents/scripts/keelcode scale -- python3 bench_pairs.py {n}
bash .agents/scripts/keelcode scale --start 100 -- node bench.js {n}      # slow code: start smaller
bash .agents/scripts/keelcode scale --sizes 1000,10000,100000 -- ./solve {n}
```

It doubles n until a run takes about 2 s (`--budget` in ms), subtracts start-up time, and fits the slope: about 1 means O(n) or O(n log n), about 2 means O(n²). Use `keelcode bench` for before → after timings at one size.

## Explaining an answer

State: the idea in one sentence, the data structure and why, time and space Big O with the reason, and the edge cases covered. For learners, add a small worked example traced step by step.
