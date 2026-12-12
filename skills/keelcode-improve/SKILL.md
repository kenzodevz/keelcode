---
name: keelcode-improve
description: Learn from the task: lessons, recipe and profile fixes, tech debt. Use at the end of a task, after a failure or rework, or when a mistake repeats.
---

# Improve

## Quick card

0. Learning from past chats: run `bash .agents/scripts/keelcode recall`, read `.agents/project/recall.md`, and turn every correction the user made **more than once** (or one that cost real rework) into a one-line rule in `lessons.md`. Skip one-offs.
1. Answer 3 questions in one line each:
   - What took too long?
   - What did I get wrong first?
   - What did I see that is broken but out of scope?
2. Put each answer in the right place:
   - how to run or test → `.agents/recipes/verify.md` or `checks.sh`
   - a fact about the code → `.agents/project/profile.md`
   - a mistake and its rule → `.agents/project/lessons.md` (`rule — because — date`)
   - out-of-scope problem → `lessons.md` under *Debt*, with a severity
3. Never put project rules into `keelcode-*` skill files. They are replaced on reinstall.
4. Keep `lessons.md` under 60 lines. Delete lessons that are no longer true.

Details, reasons and examples for each step: [references/guide.md](references/guide.md). Open it only when a step is unclear.
