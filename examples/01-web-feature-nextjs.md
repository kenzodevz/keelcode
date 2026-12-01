# Example 1 — Standard feature in a Next.js + Postgres web app

Illustrative walkthrough. Commands and outputs show the expected shape, not a real run.

**Request:** "Users should be able to export their invoice list as CSV."

## Prompt (works the same in any agent)

```
Use the keelcode-workflow skill. Ticket: users can export their invoice list as CSV from the invoices page.
```

Claude Code also accepts `/keelcode-workflow …`; Codex `$keelcode-workflow …`; Gemini CLI picks it from the description or `/skills`.

## 1. Discover

The agent reads `.agents/project/profile.md`. It's the placeholder, so `keelcode-discover` runs and writes:

```
Profile: .agents/project/profile.md (new)
Stack: TypeScript 5.6, Next.js 15 App Router, Prisma 6 + Postgres 16, Vitest, Playwright, pnpm
Verify with: pnpm i --frozen-lockfile · pnpm lint · pnpm typecheck · pnpm test · pnpm build · pnpm e2e
Risk areas: src/lib/auth (sessions), src/app/api/billing (payments)
Gaps: no security scan in CI
```

## 2. Triage

```
Size: Standard (new endpoint + UI, touches authorization of billing data)
Why: Accountants re-type invoices into spreadsheets; an export removes that.
Steps: Specify, Plan, TDD, Harden (data access + new route), Review. Spike skipped: CSV is plain text, no new library.
```

## 3. Specify → `docs/specs/142-invoice-csv-export/spec.md`

| ID | Given | When | Then |
| --- | --- | --- | --- |
| AC-1 | a signed-in user with 3 invoices | they click "Export CSV" | a file `invoices-YYYY-MM-DD.csv` downloads with a header row and 3 rows |
| AC-2 | the same user | they request `/api/invoices/export` | only *their* invoices are included (never another account's) |
| AC-3 | an invoice whose customer name contains `,` `"` or a newline | it is exported | the field is quoted per RFC 4180 |
| AC-4 | a customer name starting with `=`, `+`, `-` or `@` | it is exported | the value is prefixed with `'` (CSV-injection guard) |
| AC-5 | a signed-out visitor | they request the export URL | 401, no data |
| AC-6 | a user with 0 invoices | they export | a file with only the header row |

Non-goals: Excel format, scheduled exports, filters beyond what the list already shows.

## 4. Plan → `plan.md` (after one review round)

| # | Task | ACs | Done when |
| --- | --- | --- | --- |
| 1 | `toCsv(rows)` pure function in `src/lib/csv.ts` | AC-3, AC-4, AC-6 | `csv.test.ts` green |
| 2 | `GET /api/invoices/export` using existing `requireSession()` and `invoiceRepo.forAccount()` | AC-2, AC-5 | route tests green |
| 3 | "Export CSV" button on `/invoices` | AC-1 | Playwright `export.spec.ts` green, video recorded |

Review cut applied: "add a generic `ExportService` with pluggable formats" — no AC needs a second format.

## 5. TDD (task 1, first cycle)

```
$ pnpm vitest run src/lib/csv.test.ts
FAIL  src/lib/csv.test.ts > 142:AC-4 prefixes formula-leading values with a quote
  AssertionError: expected '=SUM(A1)' to be "'=SUM(A1)"
```

Then minimal code, green, next test.

## 6. Verify (`keelcode-verify`, recipe created on first run)

```
Recipe: .agents/recipes/verify.md (new), .agents/recipes/checks.sh (configured: install, lint, typecheck, test, build)
Install / Format / Lint / Typecheck / Tests / Build / Security / UI / Evidence / Guard: pass / pass / pass / pass / 318 pass / pass / n/a / pass / 6 of 6 ACs / clean
Spec: 142:AC-1 ✓ e2e export.spec.ts · 142:AC-2 ✓ route.test.ts · 142:AC-3, AC-4, AC-6 ✓ csv.test.ts · 142:AC-5 ✓ route.test.ts
Evidence: /tmp/tmp.k2/videos/export-flow.webm
Not covered: none
Backend: isolated (postgres container on port 55432)
Pre-existing failures: none
```

## 7. Harden, review, document

- Harden: Security lens finds no rate limit on the export route → High → fixed with the project's existing `rateLimit()` middleware, test first.
- Review: four lenses; tester lens flags the e2e test asserting only that a download happened → blocking → test now parses the file and checks rows. Round 2: Approved.
- Document: spec → Implemented; changelog entry under *Unreleased*.

## 8. Result (end of task)

```
Summary: Users can now download their invoices as a spreadsheet file from the invoices page. Only their own invoices are included, and names that could trigger spreadsheet formulas are neutralized.
Changed: src/lib/csv.ts, src/app/api/invoices/export/route.ts, src/app/invoices/ExportButton.tsx, tests, docs/specs/142-…, CHANGELOG.md
Evidence: (verify block above)
Not covered: none
Assumptions: date in filename uses the user's timezone; columns match the on-screen table order
Follow-ups: CI has no dependency audit (Low)
```
