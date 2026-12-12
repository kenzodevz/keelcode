---
name: keelcode-workflow
description: Run a coding task end to end: size it, pick the skills, finish with proof. Use for any feature, fix or change bigger than a typo.
---

# Workflow

## Quick card

1. Start with `I understand: <goal>`. Write the size: Trivial, Small, Standard or High-risk. Unsure? Pick the bigger one.
2. Read `.agents/project/profile.md`. Missing or a placeholder? Do `keelcode-setup` first.
3. Follow the skills for your size, one at a time, in this order:
   - Trivial: `keelcode-verify`
   - Small: `keelcode-tdd` → `keelcode-verify`
   - Standard: `keelcode-specify` → `keelcode-plan` → `keelcode-tdd` → `keelcode-verify` → `keelcode-review` → docs
   - High-risk: same as Standard, plus a spike in `keelcode-plan` for unknowns and the hardening pass in `keelcode-review`
   - Docs (last step): update what the change made wrong (`references/documenting.md`).
   - Failure you can't explain: `keelcode-debug` first.
   - Building from a design, mockup or Figma frame: add `keelcode-design-match`.
   - Slow, laggy, or "optimize / clean up / refactor": `keelcode-optimize` (with `keelcode-tdd` for any behaviour change).
   - Big O, data structures, algorithms, interview practice, or logic that slows down as data grows: `keelcode-algorithms`.
   - Security check, secrets, auth or vulnerabilities: `keelcode-security`. Schema, migration, SQL or a slow query: `keelcode-database`.
   - Git or GitHub work (commits, branches, PRs, conflicts, releases, CI): `keelcode-git`.
   - "help" or "what can you do?": `keelcode-help` only.
4. Finish each skill's Quick card before starting the next. Standard or high-risk task: rewrite `.agents/project/handoff.md` (`keelcode handoff`) at each phase end. Follow the token habits throughout (`references/token-habits.md`).
5. Review says "Changes needed"? Fix only those findings (each with a failing test first), then verify and review again. Stop after 3 review rounds.
6. End with the result block from `AGENTS.md`.

Done when: `bash .agents/scripts/keelcode verify` prints `RESULT: PASS` and the result block is written.
Stop if: a product decision is unclear and a wrong guess means rebuilding. Ask once, with options.

Details, reasons and examples for each step: [references/guide.md](references/guide.md). Open it only when a step is unclear.
