# Problem patterns

Match the clue in the problem to a pattern. Each has a short template; adapt it, don't paste it blindly.

| Clue in the problem | Pattern | Usual Big O |
| --- | --- | --- |
| "Have I seen this before?", counts, pairs that sum to k, duplicates | Hash map or set | O(n) |
| Sorted array, pairs or triples, palindrome, merge two lists | Two pointers | O(n) |
| Longest/shortest subarray or substring with a condition | Sliding window | O(n) |
| Sorted data, "smallest x such that…", monotone yes/no | Binary search (also on the answer) | O(log n) per search |
| Sum of a range, many range queries | Prefix sums | O(n) build, O(1) query |
| Next greater/smaller element, brackets, undo | Stack (monotonic stack) | O(n) |
| Shortest steps in a grid or unweighted graph, levels | BFS with a queue | O(V + E) |
| All paths, connected regions, flood fill, cycles | DFS (recursion or a stack) | O(V + E) |
| Top k, k-th largest, merge k sorted lists, scheduling | Heap | O(n log k) |
| Groups that merge, "are a and b connected?" | Union-find | ~O(1) per operation |
| Count ways, min/max cost, "can we reach", overlapping subproblems | Dynamic programming | states × transitions |
| All subsets, permutations, combinations, N-queens | Backtracking | exponential (prune early) |
| Prefix search, autocomplete, word dictionary | Trie | O(word length) |
| Intervals, meetings, overlaps | Sort by start, then sweep | O(n log n) |
| Tasks with dependencies, build order | Topological sort | O(V + E) |
| Local best choice is provably globally best | Greedy (prove it, or test against brute force) | often O(n log n) |

## Templates (Python; same shape in any language)

**Sliding window (longest substring without repeats)**
```python
def longest_unique(s):
    seen, left, best = {}, 0, 0
    for right, ch in enumerate(s):
        if seen.get(ch, -1) >= left:
            left = seen[ch] + 1
        seen[ch] = right
        best = max(best, right - left + 1)
    return best
```

**Binary search on the first index where `ok(i)` becomes true**
```python
def first_true(lo, hi, ok):        # ok is False…False True…True on [lo, hi)
    while lo < hi:
        mid = (lo + hi) // 2
        if ok(mid): hi = mid
        else: lo = mid + 1
    return lo                       # hi if never true
```

**BFS shortest path in a grid**
```python
from collections import deque
def steps(grid, start, goal):
    q, dist = deque([start]), {start: 0}
    while q:
        r, c = q.popleft()
        if (r, c) == goal: return dist[(r, c)]
        for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nr, nc = r + dr, c + dc
            if 0 <= nr < len(grid) and 0 <= nc < len(grid[0]) and grid[nr][nc] != '#' and (nr, nc) not in dist:
                dist[(nr, nc)] = dist[(r, c)] + 1
                q.append((nr, nc))
    return -1
```

**Dynamic programming (min coins), bottom-up**
```python
def min_coins(coins, amount):
    best = [0] + [float('inf')] * amount
    for a in range(1, amount + 1):
        for c in coins:
            if c <= a: best[a] = min(best[a], best[a - c] + 1)
    return best[amount] if best[amount] != float('inf') else -1
```
DP checklist: define the state in words ("best[a] = fewest coins for amount a"), the transition, the base case, the order of filling, and where the answer is.

**Union-find**
```python
class DSU:
    def __init__(self, n): self.p, self.r = list(range(n)), [0] * n
    def find(self, x):
        while self.p[x] != x:
            self.p[x] = self.p[self.p[x]]; x = self.p[x]
        return x
    def union(self, a, b):
        a, b = self.find(a), self.find(b)
        if a == b: return False
        if self.r[a] < self.r[b]: a, b = b, a
        self.p[b] = a; self.r[a] += self.r[a] == self.r[b]
        return True
```

**Top k with a heap**
```python
import heapq
def top_k(nums, k):
    return heapq.nlargest(k, nums)   # O(n log k)
```

## Traps

- Recursion depth: Python stops near 1,000 levels; use an explicit stack or `sys.setrecursionlimit` with care.
- Integer overflow in Java, C++ and Go: use 64-bit (`long`, `long long`, `int64`) for sums and products; `mid = lo + (hi - lo) / 2`.
- JavaScript `sort()` sorts numbers as strings unless you pass `(a, b) => a - b`.
- Floating point: compare with a tolerance; avoid floats for money.
- Mutating a list while iterating it; sharing one list in `[[0] * m] * n`.
