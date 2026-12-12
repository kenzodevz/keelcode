# Project profile: <name>

Verified <YYYY-MM-DD> at <short commit> by <agent>. Lines marked (unverified) were inferred, not confirmed.

## Summary
<2–3 sentences: what this software does, for whom, and how it runs (web app, CLI, library, service, mobile, desktop).>

## Stack
| Part | Choice | Version | Source |
| --- | --- | --- | --- |
| Language | | | e.g. `.nvmrc` |
| Framework | | | |
| Package manager | | | lock file |
| Database / ORM | | | |
| Test framework(s) | | | |
| Lint / format / types | | | |
| CI | | | |

## Commands
| Purpose | Command | Notes |
| --- | --- | --- |
| Install | | |
| Build | | |
| Lint | | |
| Format check | | |
| Typecheck | | |
| Unit tests | | |
| Run one test file | | e.g. `npx vitest run path` |
| Integration / e2e | | |
| Run app | | port |

CI requires: <the jobs that must pass, from CI config>

## Map
| Path | Owns | Notes |
| --- | --- | --- |
| | | |

## Architecture
<Entry points, layers, boundaries, data flow. One short paragraph or a small diagram.>

## Conventions
- Naming:
- File layout:
- Error handling:
- Logging:
- Tests: <style, fixtures, mocking, where tests live>
- Commits / branches:
- Other:

## Environment
- Env var names (from `.env.example`):
- Secrets come from: <secret manager command, or "ask a human">
- External services:
- Ports in use (avoid): 
- Shared / non-isolated systems and their off-limits commands:

## Risk areas
- Security-sensitive:
- Fragile / untested:

## Docs locations
- Specs: `docs/specs/` (KeelCode default) or <project's own>
- ADRs:
- API docs:
- Changelog:

## Gaps
<Missing tests, types, lint, docs, CI — facts, not fixes.>

## Not yet profiled
<Areas skipped for time.>
