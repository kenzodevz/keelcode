---
name: keelcode-optimize
description: Make code faster and cleaner, proven with before/after numbers. Use when it's slow, laggy or heavy, or asked to optimize, clean up or refactor.
---

# Optimize

## Quick card

1. **Pin the goal.** What should get better, and for whom? Fast (response or load time), smooth (no lag or jank when scrolling, typing or animating), light (memory, bundle size) or clean (easy to read and change)? Write one line: `Goal: <metric> on <screen/endpoint/function>`.
2. **Get a safety net.** Run the full suite (`keelcode verify`). Is the code you'll touch untested? Write tests that lock in its current behaviour first (`keelcode-tdd`).
3. **Measure before.** `bash .agents/scripts/keelcode bench --name <goal> -- <command>`, or the stack's tool from [references/playbook.md](references/playbook.md). No number, no optimization.
4. **Find the real cost.** Profile, or time the parts, and list the top 1–3 hotspots. Fix the biggest one first. Never guess. Is the hotspot a loop that grows badly with the data (nested loops, `includes` in a loop)? Use `keelcode-algorithms` for it.
5. **Change one thing at a time,** with the smallest change. Re-run the same measurement. Keep it only if it clearly helps (about 10% or more, or a fixed lag) and every test stays green. Otherwise undo it.
6. **Clean the code you touched** with the maintainability checklist in references/guide.md: clearer names, small focused functions, no duplication or dead code, project conventions. Behaviour must not change.
7. **Verify:** `keelcode verify` → `RESULT: PASS`.
8. **Report** a before → after table with the commands, plus what you chose not to change and why.

Never: optimize without measuring, change what the code does, add a cache without a clear rule for when it empties, rewrite a whole module for a small gain, or trade correctness, security or accessibility for speed.

Details, reasons and examples for each step: [references/guide.md](references/guide.md). Open it only when a step is unclear.
