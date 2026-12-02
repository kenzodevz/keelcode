# Optimization playbook

Fixes by kind of project. Always measure first, change one thing, then measure again (`keelcode-optimize`).

## Web frontend (React, Vue, Svelte, Angular, plain JS)

**Measure:** Lighthouse (mobile, throttled), the browser's Performance panel (long tasks over 50 ms), React or Vue DevTools profiler, and bundle size (`npx vite-bundle-visualizer`, `npx source-map-explorer`, `next build` output).

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| Slow first load (LCP) | Big JS bundle; large hero image; render-blocking fonts or CSS | Split code by route (`import()`, `next/dynamic`); serve modern image formats (AVIF/WebP) with width and height set and `fetchpriority="high"` on the hero; `font-display: swap`; remove unused dependencies |
| Lag when typing or clicking (INP) | Heavy work in event handlers; re-rendering big trees | Debounce search input; move heavy work off the main thread (Web Worker) or out of the handler; memoise only components the profiler shows re-rendering; keep state close to where it's used |
| Janky scrolling of long lists | Thousands of DOM nodes | Virtualise the list (`@tanstack/react-virtual`, `vue-virtual-scroller`); paginate or load more |
| Layout jumps (CLS) | Images or ads without size; late-loading fonts | Reserve space: `width`/`height` or `aspect-ratio`; skeletons |
| Slow animations | Animating `top`, `left`, `width` | Animate `transform` and `opacity` only; respect `prefers-reduced-motion` |
| Many requests | Fetching per item; no caching | Batch requests; use the project's data layer cache (React Query, SWR) with clear invalidation |

## Backend and APIs (Node, Python, Go, Java, PHP, Ruby, .NET)

**Measure:** `keelcode bench` around a `curl` call or a script; p95 latency in logs or APM; the database's slow-query log and `EXPLAIN`/`EXPLAIN ANALYZE`; a profiler (`node --cpu-prof`, `py-spy`, `pprof`, async-profiler, Xdebug, `rbspy`, dotnet-trace).

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| Slow list endpoints | N+1 queries | Load related rows in one query (`include`, `select_related`, `JOIN`, `IN (...)`); count queries in a test |
| Slow filters or sorts | Missing index | Add an index for the filtered or sorted columns via a migration; confirm with `EXPLAIN` |
| Huge responses | Returning everything | Paginate; select only the needed columns; compress (gzip/brotli) |
| Slow fan-out | Calls made one after another | Run independent calls concurrently (`Promise.all`, `asyncio.gather`, goroutines + `errgroup`) with a limit |
| Same work repeated | Recomputing stable results | Cache with an explicit expiry and invalidation on write; never cache per-user data in a shared cache without a user key |
| Spikes under load | Connection exhaustion; blocking I/O on an event loop | Connection pooling; move CPU-heavy work to a worker or queue; don't block the event loop |

## Mobile and desktop apps (React Native, Flutter, Swift, Kotlin, Electron)

**Measure:** the platform profiler (Xcode Instruments, Android Studio Profiler, Flutter DevTools, React Native perf monitor, Chrome DevTools for Electron); frame times (16 ms budget for 60 fps); cold start time.

- Long lists: use the platform's recycling list (`FlatList` with `getItemLayout`, `ListView.builder`, `LazyColumn`, `UICollectionView`).
- Keep the UI thread free: move parsing, image decoding and heavy math to a background thread or isolate.
- Images: resize to display size, and cache.
- Startup: defer non-critical setup until after the first screen.
- Electron: avoid synchronous IPC; don't load everything in the main process.

## Data scripts, CLIs and libraries (Python, JS, Go, Rust…)

**Measure:** `keelcode bench`; `cProfile`/`py-spy`, `node --cpu-prof`, `go test -bench`, `cargo bench`, `hyperfine` if installed.

- Replace nested loops over large collections with dictionaries or sets (O(n²) → O(n)).
- Stream big files line by line instead of reading them whole.
- Use vectorised operations (NumPy, pandas) instead of Python loops over rows.
- Avoid building strings in loops; join once.
- Compile regular expressions once, outside loops.
- Reuse expensive objects (clients, connections, parsers).

## Memory

- Growing memory over time: remove event listeners, timers and subscriptions when components or objects go away; bound caches (maximum size or expiry).
- Big peaks: stream or paginate instead of loading everything.
- Measure with heap snapshots (browser DevTools, `node --inspect`, `tracemalloc`, `pprof` heap).

## Code quality tools (use what the project already has)

| Stack | Linters and analysers |
| --- | --- |
| JS/TS | ESLint (complexity, no-unused-vars), TypeScript `strict`, `knip` for unused exports and files |
| Python | Ruff, mypy, `radon cc` for complexity, `vulture` for dead code |
| Go | `go vet`, `staticcheck`, `gocyclo` |
| Java/Kotlin | SpotBugs, PMD, detekt |
| PHP | PHPStan, Psalm |
| Ruby | RuboCop |
| C# | Roslyn analysers, `dotnet format` |

Don't add a new tool to the project uninvited. Suggest it as a follow-up.

## Traps

- **Micro-optimising cold code.** A 2 ms function called once doesn't matter. Profile first.
- **Memoising everything.** It adds memory and complexity. Memoise only what the profiler shows re-rendering or recomputing.
- **Caching without invalidation.** Fast, wrong data is worse than slow, right data.
- **Benchmarking dev builds.** Measure production builds.
- **Optimising for your own fast machine.** Throttle the CPU and network; test with large data.
- **Big-bang rewrites.** Small, measured steps that each keep the tests green.
