# Review: details

The reasons and examples behind each step of the `keelcode-review` quick card. Read only the part you need.

Reviews are cold: the code is judged against the ticket and spec, not against what the builder says it did.

## Reviewer input, and nothing else

- the ticket and spec, verbatim, with user comments, answers, and any QA note or change request
- the branch and base branch (or the PR), and the worktree path
- the recipe path: `.agents/recipes/verify.md`
- on a re-review, the earlier findings, verbatim: the Blocking list from the last *Changes needed* and any QA note or change request since then, so each one gets checked

Never pass builder results, plans' rationale, spike notes, summaries, assumptions, earlier test results or the orchestrator's conclusions. If you built the change yourself, set those aside: re-read the ticket and spec first, then read the diff as a stranger's.

## Steps

1. **Record the reviewed commit** (`git rev-parse <branch>` or `git ls-remote origin <branch>`). Findings refer to it.
2. **Run the four lenses.** With sub-agents: four in parallel, each with the reviewer input and its lens from [references/lenses.md](lenses.md). Without: one after another yourself, each a separate pass with only that lens in mind.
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
