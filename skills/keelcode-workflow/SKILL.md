---
name: keelcode-workflow
description: Orchestrate a coding task end to end (discover, specify, plan, test, implement, verify, optimize, document). Use when starting any feature, bug fix or change bigger than a typo, or when coordinating sub-agents.
---

# Workflow

## Quick card

1. Write the size: Trivial, Small, Standard or High-risk (rules in `AGENTS.md`). Unsure? Pick the bigger one.
2. Read `.agents/project/profile.md`. No `.agents/` folder? Do `keelcode-setup` first. Placeholder? Do `keelcode-discover` first.
3. Follow the skills for your size, one at a time, in this order:
   - Trivial: `keelcode-verify`
   - Small: `keelcode-tdd` → `keelcode-verify`
   - Standard: `keelcode-specify` → `keelcode-plan` → `keelcode-tdd` → `keelcode-verify` → `keelcode-review` → `keelcode-document`
   - High-risk: `keelcode-specify` → `keelcode-spike` (only for unknowns) → `keelcode-plan` → `keelcode-tdd` → `keelcode-verify` → `keelcode-harden` → `keelcode-review` → `keelcode-document`
   - Failure you can't explain: `keelcode-debug` first.
   - Building from a design, mockup or Figma frame: add `keelcode-design-match`.
   - Slow, laggy, or "optimize / clean up / refactor": `keelcode-optimize` (with `keelcode-tdd` for any behaviour change).
   - Big O, data structures, algorithms, interview practice, or logic that slows down as data grows: `keelcode-algorithms`.
   - Security check, secrets, auth or vulnerabilities: `keelcode-security`. Schema, migration, SQL or a slow query: `keelcode-database`.
   - Git or GitHub work (commits, branches, PRs, conflicts, releases, CI): `keelcode-git`.
   - "help" or "what can you do?": `keelcode-help` only.
4. Finish each skill's Quick card before starting the next. Standard or high-risk task: rewrite `.agents/project/handoff.md` (`keelcode handoff`) at each phase end. Follow `keelcode-lean` habits throughout.
5. Review says "Changes needed"? Fix only those findings (each with a failing test first), then verify and review again. Stop after 3 review rounds.
6. End with the result block from `AGENTS.md`.

Done when: `bash .agents/scripts/keelcode verify` prints `RESULT: PASS` and the result block is written.
Stop if: a product decision is unclear and a wrong guess means rebuilding. Ask once, with options.

The rest of this file explains each step. Read the part you need when a step is unclear.

You own the task from request to result. This skill decides which phases run, in what order, who does each, and when to stop. The other `keelcode-*` skills say *how* to do each phase.

## 0. Intake

**Understand before anything else.** Requests are often messy: typos, half sentences, "make it work like the other one". Resolve them yourself from context: the profile, `lessons.md`, `recall.md` (what this user corrected before), `handoff.md`, `git log -5`/`git diff`, and the files just discussed. Then open your reply with:

```
I understand: <goal in plain words, including the details you filled in>
Recommendation: <only if a safer, simpler or more complete option exists; offered, not added>
```

- Clear enough → continue right away. End the line with "say no if I got this wrong".
- Two readings that build different things, where a wrong guess is costly → ask once with 2–3 numbered options, your pick first, and wait. Code-level choices never need asking.
- Learning mode on → also add `A clearer way to ask: "<their request, rewritten>"`.
- Plain questions → answer directly.

Example:
> User: "the cart thing dont do percent right fix pls"
> I understand: the cart total should apply the discount as a percentage (10 → 10% off), but it currently subtracts it as an amount. I'll fix it with a test first. Say no if I got this wrong.
> Recommendation: also reject discounts below 0 or above 100.


Collect the task: the request, linked issue or ticket, any comments from the user, and earlier answers. These together are "the ticket". Wherever a step passes the ticket, pass all of it.

Then **size** it with the table in `AGENTS.md` (trivial / small / standard / high-risk). Write the size and one line of why. When unsure, take the larger size. Apply the user's **quick** or **full** modifier as `AGENTS.md` defines it, and say so in the size line (`Size: Small (quick mode; would be Standard)`).

## 1. Phases

Run in order. Skip only what the size allows.

1. **Discover** (`keelcode-discover`). Read `.agents/project/profile.md`. Missing, stale, or the task touches an area the profile doesn't cover? Run discovery for that area first.
2. **Triage.** From the ticket and profile, write two things:
   - **Why:** the problem in one or two sentences, in user terms.
   - **Steps:** which of Spike, Specify, Plan, TDD, Harden, Review apply, with a one-line reason for each skipped one.
3. **Blockers.** If the ticket depends on unfinished work (another branch, an unmerged PR, a missing API), ask whether to wait or build on top of it. If it can build on the other branch, offer that.
4. **Specify** (`keelcode-specify`) for standard and high-risk tasks. Small tasks write acceptance criteria inline in the result instead of a file.
5. **Spike** (`keelcode-spike`) if Steps has Spike. An answer of **No** is a true block: ask, with the evidence and what it changes.
6. **Plan** (`keelcode-plan`), then one plan-review pass (see `keelcode-plan`). Apply each cut unless it contradicts the ticket or a user answer; list each cut you reject with the reason. Don't wait for approval unless the task is high-risk.
7. **Build** with `keelcode-tdd`, task by task from the plan. Use `keelcode-debug` whenever something fails for a reason you can't name.
8. **Verify** (`keelcode-verify`): the full ladder, not just your test file.
9. **Harden** (`keelcode-harden`) for high-risk tasks, and for standard tasks that touch input handling, auth, data access, hot paths or UI.
10. **Review** (`keelcode-review`) for standard and high-risk tasks. *Changes needed* → fix (below). Maximum 3 review rounds; after the third failed round, stop and list each round's findings.
11. **Document** (`keelcode-document`): spec status, docs, ADRs, changelog.
12. **Ship** (`keelcode-git`, *Shipping jobs*) only if the user or project asks for a PR or merge.
13. **Improve** (`keelcode-improve`): one retro line; record lessons if anything went wrong twice or surprised you.

## 2. Fix loop

The change came back with findings (from review, QA or the user).

1. Stop any environment you started for the earlier run.
2. Fix exactly those findings, each under `keelcode-tdd` (a failing test that reproduces the finding first).
3. A fix never re-runs specify or plan, unless a finding shows the plan itself was wrong; then update the plan first.
4. Re-run Verify, then Review with the earlier findings so each is checked.

A **change request** (new scope from the user, not a finding) is different: update the spec first, then run Plan → Build → Verify → Review for only what it adds or changes.

## 3. Delegation

If your agent can start sub-agents (separate contexts), use them for work that benefits from a fresh or independent view:

| Role | Gets | Returns |
| --- | --- | --- |
| Builder | Ticket, spec, plan, profile path, branch, base, whether TDD applies | Diff summary + `keelcode-tdd` result block |
| Spiker | Spike brief, profile path | `keelcode-spike` result block |
| Reviewers (one per lens) | **Only** the ticket, spec, branch and base, recipe path — never the builder's report | Findings per `keelcode-review` |
| Verifier | Branch, commit, recipe path | `keelcode-verify` result block |

Rules for delegating:

- A sub-agent starts with nothing. Pass every input the role lists, by path where possible.
- Wait for each result unless the roles are independent (the review lenses are; run them in parallel).
- Don't override a sub-agent's configured model unless the user asked.
- Keep their final reports; don't re-read their logs or redo their work.
- Sub-agents can't ask the user. They return a line starting `Blocked:` and you ask for them.

**No sub-agents?** Do every role yourself, in order. For review, clear your working assumptions first: re-read the ticket and spec, then read the diff as if someone else wrote it, one lens at a time.

## 4. Checks before handing over

- The branch or working tree contains the change (pushed, if the project uses a remote).
- `keelcode-verify` passed, or every red check is named as pre-existing (also red on the base).
- If a check failed, try one fix round. Still failing? Stop, with the output.

**Cross-platform targets.** If the ticket mentions a platform you can't run (Windows, macOS, mobile, a specific browser), run it through the project's CI matrix or a remote runner if one is available, and require the result to name the exact commit. Otherwise write `<platform> check: manual` under Not covered. Never block the whole task on it.

## 5. Result

Use the result format in `AGENTS.md`. Add one line per phase or sub-agent run (what it did, its result), the branch, and the check output. Keep it telegraphic: cut filler, keep every fact, number, command, hash, path and decision.
