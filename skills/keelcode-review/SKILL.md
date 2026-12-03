---
name: keelcode-review
description: Review a change cold against its spec through four lenses (correctness, edge cases and security, complexity, tests) and return a verified verdict. Use before handing over standard or high-risk work, when asked to review a branch or PR, and on every re-review after fixes.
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

Maximum 3 rounds. Use the verdict format below.

The rest of this file explains each step. Read the part you need when a step is unclear.

Reviews are cold: the code is judged against the ticket and spec, not against what the builder says it did.

## Reviewer input, and nothing else

- the ticket and spec, verbatim, with user comments, answers, and any QA note or change request
- the branch and base branch (or the PR), and the worktree path
- the recipe path: `.agents/recipes/verify.md`
- on a re-review, the earlier findings, verbatim: the Blocking list from the last *Changes needed* and any QA note or change request since then, so each one gets checked

Never pass builder results, plans' rationale, spike notes, summaries, assumptions, earlier test results or the orchestrator's conclusions. If you built the change yourself, set those aside: re-read the ticket and spec first, then read the diff as a stranger's.

## Steps

1. **Record the reviewed commit** (`git rev-parse <branch>` or `git ls-remote origin <branch>`). Findings refer to it.
2. **Run the four lenses.** With sub-agents: four in parallel, each with the reviewer input and its lens from [references/lenses.md](references/lenses.md). Without: one after another yourself, each a separate pass with only that lens in mind.
3. **Lead pass.** Take the four reports verbatim. For every finding marked blocking, **verify it**: reproduce it (a command, a failing test, a code path with file:line). Unverifiable → downgrade to non-blocking with "unverified". Merge duplicates. Drop style opinions the profile's conventions don't support.
4. **Verdict.**
   - **Approved:** no verified blocking findings. Hand to verification/QA with the *Not covered* and *Backend* lines.
   - **Changes needed:** the verified Blocking list goes back to the builder (the fix loop in `keelcode-workflow`).
5. **Round limit.** Maximum 3 rounds per change. After the third *Changes needed*, stop and list each round's findings for a human.

## What blocks

Blocking means one of: an AC not met, a bug a realistic user or caller would hit, a security or data-loss risk, a failing or missing check that the recipe requires, a test that can't fail (see `keelcode-tdd/references/writing-good-tests.md`), or a hard-rule violation from `AGENTS.md`. Everything else is non-blocking: suggestions, follow-ups, nits.

## Verdict format

```
Verdict: Approved | Changes needed
Reviewed: <branch> @ <commit> against <spec path>
Blocking:
  B1 [lens] <file:line> — <problem> — Evidence: <command/test/path> — Expected: <AC or rule>
Non-blocking:
  N1 [lens] <file:line> — <suggestion>
Earlier findings: <ID: fixed | still open (evidence)>   (re-review only)
Not covered: <what no reviewer could check>
Backend: isolated | shared (<which>)
```
