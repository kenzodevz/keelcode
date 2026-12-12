# Hardening checklists

Walk only the lenses that apply. Each item is a question about the diff and what it calls.

## Security (OWASP-aligned)
- **Input:** Is every external input (body, query, headers, files, env, CLI args, messages) validated for type, length, range and format at the boundary? Allow-list over deny-list?
- **Injection:** SQL/NoSQL through parameterized queries or the ORM only? No string-built shell commands, file paths, LDAP, XPath, template or regex from input?
- **Output encoding:** HTML/JS/URL contexts escaped by the framework, no `dangerouslySetInnerHTML`/`v-html`/`|safe` on user data?
- **AuthN/AuthZ:** Is every new route/handler/resolver behind the right authentication? Is authorization checked per object (no IDOR), server-side, on every path including bulk and export?
- **Sessions/tokens:** Expiry, rotation, secure/httpOnly/SameSite cookies, CSRF protection for state-changing requests?
- **Secrets:** None in code, logs, errors, URLs, client bundles or test fixtures?
- **Crypto:** Standard library primitives only, no home-made crypto, passwords hashed with argon2/bcrypt/scrypt, randomness from a CSPRNG?
- **SSRF / open redirect:** Are outbound URLs and redirects from input restricted to an allow-list?
- **Files:** Upload size/type limits, no path traversal, stored outside web root, served with safe content type?
- **Deserialization:** No unsafe deserializers (pickle, YAML load, Java serialization) on untrusted data?
- **Dependencies:** New package necessary, maintained, licence-compatible, no known advisories, pinned by lock file?
- **Errors:** Fail closed; error messages don't leak stack traces, queries or internals to callers?
- **Rate limits:** Auth, expensive, and enumeration-prone endpoints limited?

## Privacy
- Only the personal data the feature needs is collected and stored. PII kept out of logs and analytics. Retention and deletion paths exist where the project has them.

## Performance
- No N+1 queries (count queries in a test). Indexes exist for new filters/sorts/joins.
- No unbounded result sets: pagination or limits on every list.
- No repeated work in loops (I/O, regex compile, allocation) that could be hoisted.
- Caching only with a clear invalidation rule.
- Frontend: no new large dependency in the main bundle (measure size), images sized and lazy-loaded, no layout thrash, memoization only where a profile shows re-render cost.
- Async: no blocking calls on an event loop or UI thread; independent awaits run concurrently.

## Scalability
- New state stored where it survives restarts and multiple instances (not process memory) if the service is horizontally scaled.
- Per-user or per-request resources bounded (connections, goroutines/threads, file handles, memory).
- Background work idempotent and safe to retry; queues have dead-letter handling.

## Reliability
- Every network/disk call has a timeout. Retries are bounded, with backoff and jitter, and only for idempotent operations.
- Partial failure handled: transactions or compensating steps, no half-written state.
- Migrations are backwards compatible with the running version (expand → migrate → contract) and have a rollback.
- Resources released on every path (`finally`, `defer`, `using`, context managers).
- Concurrency: shared state protected; no check-then-act races.

## Accessibility (WCAG 2.2 AA)
- Semantic elements first (`button`, `a`, `label`, headings in order, landmarks); ARIA only to fill gaps.
- Every interactive element reachable and operable by keyboard, with a visible focus indicator and logical order. No keyboard traps; dialogs trap and restore focus.
- Every input has a programmatic label; errors are announced and tied to their field.
- Text contrast ≥ 4.5:1 (3:1 for large text and UI components). Information not conveyed by colour alone.
- Images have meaningful `alt` (or empty for decorative). Icons-only buttons have accessible names.
- Motion respects `prefers-reduced-motion`. Target size ≥ 24×24 CSS px.
- If the project has axe/pa11y/Lighthouse, run it on the changed screens and paste the result.

## Responsiveness
- Changed screens checked at ~360px, ~768px and ≥1280px widths (screenshots). No horizontal scroll, overlapping or cut-off content. Text zoom to 200% still usable. Touch targets usable on mobile.

## Observability
- Errors logged once, with context and correlation ID, at the right level. No secrets or PII.
- A metric or log line exists that would show this feature failing in production.
