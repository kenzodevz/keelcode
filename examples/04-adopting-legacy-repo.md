# Example 4 — Adopting KeelCode in a legacy repo with no tests (PHP / Laravel)

Illustrative walkthrough. Shows how the system adapts instead of forcing a stack.

## Install

```bash
git clone <this repo> ~/keelcode
~/keelcode/install.sh --target ~/work/shop-legacy --agents claude,codex,cursor
```

## First prompt

```
Run keelcode-discover on this repo, then tell me the three riskiest gaps.
```

## Discovery result

```
Profile: .agents/project/profile.md (new)
Stack: PHP 8.1, Laravel 9, MySQL 8, Composer; frontend Blade + jQuery; no JS build
Verify with: composer install · php artisan test (0 tests) · no linter · no static analysis
Risk areas: app/Http/Controllers/CheckoutController.php (payments, 900 lines, 31 bug-fix commits in a year)
Gaps: no tests; no PHPStan/Psalm; no CI; .env committed in history (names only checked — values not read)
```

The profile records the gaps as facts. The agent does **not** add PHPStan or CI uninvited; those are listed for a human.

## The first change still follows TDD

**Request:** "Coupon codes should be case-insensitive."

1. The project has PHPUnit via Laravel but zero tests. The first task is a tiny, separate change: confirm `php artisan test` runs (it does; 0 tests).
2. **Characterization test first** for current behaviour around the change (`CouponTest::test_exact_code_applies_discount`), green against today's code. This pins what must not break.
3. RED: `test_lowercase_code_applies_discount` fails with `expected 10.00, got 0.00`.
4. GREEN: normalise with `Str::upper()` in `CouponRepository::findByCode`, the one place codes are looked up (found by `keelcode-discover`'s map, confirmed by grep).
5. Verify: `php artisan test` → 2 passed. No typecheck exists → reported as `n/a` with the gap, not silently skipped.

## Improve

```
Lessons: added 1 (.agents/project/lessons.md)
  - Coupon codes are stored uppercase; normalise at the repository, not the controller — because controllers call findByCode from 3 places
Debt logged:
  High — CheckoutController has no tests and handles payments
  Medium — no static analysis; suggest PHPStan level 5 as its own reviewed change
  High — .env present in git history; rotate secrets (human action)
```

## What changed for the team

- Every agent on the team now starts from the same profile and lessons.
- The verify recipe documents how to run the app against a throwaway MySQL container on a fixed port, so agents stop touching the shared dev database.
