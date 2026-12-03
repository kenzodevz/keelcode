# Complexity reference

## How fast must it be? (about 10⁸ simple steps per second)

| Input size n | Target Big O | Typical approach |
| --- | --- | --- |
| ≤ 10 | O(n!) | Try every order (permutations) |
| ≤ 20 | O(2ⁿ) | Try every subset, bitmasks |
| ≤ 500 | O(n³) | Triple loops, Floyd–Warshall, interval DP |
| ≤ 5,000 | O(n²) | Double loops, 2D DP |
| ≤ 10⁶ | O(n log n) | Sorting, heaps, binary search, divide and conquer |
| ≤ 10⁸ | O(n) | One pass, hash maps, two pointers, prefix sums |
| bigger | O(log n) or O(1) | Math, binary search on the answer |

Python is roughly 10–50 times slower than C++ or Java per step: aim one row lower.

## Data structure costs (average case)

| Structure | Access | Search | Insert | Delete | Notes |
| --- | --- | --- | --- | --- | --- |
| Dynamic array | O(1) | O(n) | O(1) at end, O(n) middle | O(1) end, O(n) middle | Cache-friendly default |
| Linked list | O(n) | O(n) | O(1) with a pointer | O(1) with a pointer | Rarely better than an array in practice |
| Hash map / set | — | O(1) | O(1) | O(1) | No order; worst case O(n) |
| Balanced BST / sorted map | O(log n) | O(log n) | O(log n) | O(log n) | Ordered keys, range queries |
| Binary heap | min/max O(1) | O(n) | O(log n) | pop O(log n) | Priority queue, top k |
| Stack / queue / deque | ends O(1) | O(n) | ends O(1) | ends O(1) | Use a deque for queues |
| Trie | — | O(word length) | O(word length) | O(word length) | Prefix search, autocomplete |
| Union-find | — | ~O(1) | ~O(1) union | — | With path compression and union by rank |
| Graph: adjacency list | — | O(degree) | O(1) | O(degree) | Sparse graphs (most real ones) |
| Graph: adjacency matrix | O(1) edge check | — | O(1) | O(1) | Dense graphs; O(V²) space |

## Built-ins by language

| Need | Python | JavaScript / TypeScript | Java | C++ | Go |
| --- | --- | --- | --- | --- | --- |
| Hash map / set | `dict`, `set` | `Map`, `Set` | `HashMap`, `HashSet` | `unordered_map`, `unordered_set` | `map`, `map[T]struct{}` |
| Sorted map | `sortedcontainers` (package) | none built in | `TreeMap`, `TreeSet` | `map`, `set` | none built in |
| Heap | `heapq` (min-heap) | none built in (write one or use a package) | `PriorityQueue` | `priority_queue` (max-heap) | `container/heap` |
| Queue / deque | `collections.deque` | array + head index | `ArrayDeque` | `deque` | slice + head index |
| Sort | `sorted`, `list.sort` | `arr.sort((a, b) => a - b)` (numbers need the comparator) | `Arrays.sort`, `Collections.sort` | `std::sort` | `sort.Slice`, `slices.Sort` |
| Binary search | `bisect` | write it (or a package) | `Arrays.binarySearch`, `Collections.binarySearch` | `lower_bound`, `upper_bound` | `sort.Search`, `slices.BinarySearch` |

## Sorting algorithms

| Algorithm | Time | Space | Stable | Use |
| --- | --- | --- | --- | --- |
| Built-in sort (Timsort, introsort, pdqsort) | O(n log n) | O(n) or O(log n) | depends | Almost always |
| Merge sort | O(n log n) | O(n) | yes | Linked lists, external sorting |
| Quick sort | O(n log n) avg, O(n²) worst | O(log n) | no | In-place general sorting |
| Heap sort | O(n log n) | O(1) | no | Guaranteed bound, little memory |
| Counting / radix sort | O(n + k) | O(n + k) | yes | Small integer keys |
| Insertion sort | O(n²) | O(1) | yes | Tiny or nearly sorted arrays |

## Graph algorithms

| Problem | Algorithm | Time |
| --- | --- | --- |
| Shortest path, unweighted | BFS | O(V + E) |
| Shortest path, weights ≥ 0 | Dijkstra with a heap | O((V + E) log V) |
| Shortest path, negative weights | Bellman–Ford | O(V·E) |
| All pairs shortest paths | Floyd–Warshall | O(V³) |
| Minimum spanning tree | Kruskal (union-find) or Prim (heap) | O(E log E) |
| Order with dependencies | Topological sort (Kahn's BFS or DFS) | O(V + E) |
| Connected components | DFS, BFS or union-find | O(V + E) |
| Cycle detection | DFS with colours (directed), union-find (undirected) | O(V + E) |
