# Example 2 — Small bug fix in a Python FastAPI service

Illustrative walkthrough.

**Request:** "Orders placed just before midnight show up on the wrong day in the daily report."

## Prompt

```
Fix this bug using the KeelCode workflow: orders placed just before midnight appear on the next day in /reports/daily.
```

## Triage

```
Size: Small (one module, behaviour is clear)
Why: Store managers reconcile the daily report against the till; mismatched days break reconciliation.
Steps: TDD, Debug. Spec as inline ACs. Review skipped (small); Harden skipped (no input/auth change).
```

Inline acceptance criteria:
- AC-1: An order at 23:59:30 store-local time is counted on that local day.
- AC-2: An order at 00:00:10 store-local time is counted on the new local day.
- AC-3: Stores in different timezones each use their own local day.

## Debug (`keelcode-debug`)

```
Symptom: order at 23:58 America/New_York on 11-30 appears in the 12-01 report
Reproduction: pytest tests/reports/test_daily.py::test_late_order -x → (new test) FAIL: 0 orders for 2026-11-30, expected 1
Cause: reports/daily.py:41 groups by `created_at.date()` on a UTC datetime; store timezone never applied
Evidence: the order is stored as 2026-12-01T04:58Z; .date() returns 12-01. Logging the bucket key for 23:58 local in New York and 00:30 local in Berlin shows both off by one day in opposite directions.
Fix: convert to store.tz before taking .date(); compute boundaries with zoneinfo
```

Hypotheses tried: (1) DB stores local time — refuted, column is `timestamptz`. (2) Off-by-one in range end — refuted, `<` is correct. (3) Timezone ignored when bucketing — confirmed.

## TDD

```
$ pytest tests/reports/test_daily.py -q
F.F
FAILED test_daily.py::test_order_before_local_midnight_counts_same_day - assert 0 == 1
FAILED test_daily.py::test_each_store_uses_its_own_timezone - assert {'b': 0} == {'b': 1}
```

After the fix:

```
$ pytest tests/reports/test_daily.py -q
...                                                    [100%]
$ pytest -q
412 passed, 1 failed
FAILED tests/integrations/test_s3_upload.py::test_presign - botocore ... NoCredentialsError
$ git stash && pytest tests/integrations/test_s3_upload.py -q; git stash pop
1 failed   ← also fails on base: pre-existing
$ mypy src
Success: no issues found in 87 source files
```

## Improve

Lesson added to `.agents/project/lessons.md`:

```
- Bucket by day only after converting to the store's zoneinfo; never call .date() on UTC datetimes — because daily reports shifted late orders (2026-12-01)
```

## Result (excerpt)

```
Summary: Late-evening orders now appear on the correct day in each store's daily report, using the store's own timezone.
Not covered: none
Pre-existing failures: tests/integrations/test_s3_upload.py::test_presign (needs AWS credentials; also fails on main)
Follow-ups: two other reports call .date() on UTC values: reports/weekly.py:33, exports/tax.py:58 (Medium)
```
