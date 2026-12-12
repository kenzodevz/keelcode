# Plan: details

The reasons and examples behind each step of the `keelcode-plan` quick card. Read only the part you need.

A plan answers *how*: the design that satisfies the spec, and the order of work that gets there with the codebase green at every step. Write it to `docs/specs/<id>-<slug>/plan.md` using [references/plan-template.md](plan-template.md).

## Inputs

Spec (with AC IDs), profile, spike results if any, user answers, and the code in the affected area.

## Steps

1. **Fit the existing architecture.** Name the modules you'll touch and the existing patterns you'll reuse (with file paths). A new pattern needs a reason in one line. A new dependency needs: why the standard library or an existing dependency won't do, its maintenance and licence status, and its size.
2. **Design.** Only what a reviewer needs: components and responsibilities, data model or schema changes, interfaces between parts, error handling strategy, and how state flows. A small diagram (Mermaid or ASCII) helps when there are more than three moving parts.
3. **Risks and unknowns.** Each unknown that the plan rests on and nobody has proven → a spike (`spike.md`) before building. Each risk → its mitigation (feature flag, migration with rollback, backwards-compatible step).
4. **Tasks.** Break the work into tasks that each:
   - take one TDD cycle or a few (roughly under an hour of agent work),
   - leave the build and suite green,
   - map to one or more AC IDs,
   - have a **Done when** line: the observable check (a test name, a command and its expected output, a screen state).
   Order: schema/migrations and interfaces first, then core logic, then integration, then UI, then docs. Mark tasks that can run in parallel.
5. **Verification plan.** Which `keelcode-verify` checks prove each AC, and which ACs need manual QA (with the steps).
6. **Rollout.** Only when relevant: flags, migration order, backwards compatibility, rollback.

## Plan review (one round)

Review your own plan cold, or hand it to a sub-agent with only the ticket, spec, plan and repo path. The review's job is to **cut**:

- Tasks that build what no AC asks for → cut (YAGNI).
- New abstractions, layers or config options with a single user → cut.
- New dependencies the stack already covers → cut.
- Tasks without a checkable Done-when → rewrite.
- ACs no task covers → add a task.
- Ordering that leaves the suite red between tasks → reorder.

Apply each cut unless it contradicts the ticket or a user answer. List each cut you reject, with the reason, in the plan's *Review* section. One round only; don't wait for approval unless the task is high-risk.

## Rules

- The plan is not code. No implementation beyond signatures and short illustrative snippets.
- Spike code never appears in the plan; the spike's *lesson* does.
- When building shows the plan was wrong, update the plan before continuing and note it in the plan's change log.

## Result

```
Plan: <path> — <n> tasks, covers AC-1..AC-n
Spikes needed: <list or none>
New dependencies: <list with reason, or none>
Review cuts: <applied n, rejected m (reasons)>
```
