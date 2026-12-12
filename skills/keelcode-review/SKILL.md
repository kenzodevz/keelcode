---
name: keelcode-review
description: Review a change cold against its spec, with a hardening pass for high-risk work. Use before handing over standard or high-risk work, or to review a branch or PR.
---

# Review

## Quick card

1. Read ONLY the ticket and spec, then the diff: `git diff <base>...<branch>`. Ignore anyone's summary of the work.
2. Do 4 passes. Each pass uses one section of `references/lenses.md`:
   - correctness: is every AC met, and where?
   - edge-cases-security: what input breaks it?
   - complexity: what can be removed?
   - tester: run `bash .agents/scripts/keelcode verify --base <base>`; can each test fail?
   - Migrations or schema in the diff? Also run `keelcode migration-check --base <base>`.
3. Write each finding as `[lens] file:line — problem — evidence`.
4. Blocking = an AC not met, a real bug, a security risk, a failing check, or a test that cannot fail.
5. For each blocking finding, reproduce it. Can't? Mark it non-blocking and "unverified".
6. Verdict: **Approved** (no blocking findings) or **Changes needed** (list them).
7. High-risk task? Before the verdict, do the hardening pass in `references/hardening.md` (security, reliability, data, speed lenses).

Maximum 3 rounds. Use the verdict format in references/guide.md.

Details, reasons and examples for each step: [references/guide.md](references/guide.md). Open it only when a step is unclear.
