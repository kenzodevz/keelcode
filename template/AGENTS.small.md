# AGENTS.md

## Project notes

<!-- Project-specific rules written by humans go here. The installer never touches this section. -->

<!-- keelcode:begin — KeelCode v2.8 (compact tier). Managed block: re-running the installer replaces it. Put local rules above. -->
## KeelCode (compact)

Follow these steps for EVERY task. Do one step at a time. Do not skip a step.

0. **Understand.** Messy prompt? Work out the meaning from context (profile, lessons, recent changes). Reply first with `I understand: <goal>`, plus `Recommendation: <better option>` only if one really helps. Clear enough → start. Two different readings and a costly mistake → ask once, 2–3 options, your pick first.
1. **Read** `.agents/project/profile.md` and `.agents/project/lessons.md`. If the profile says PLACEHOLDER, do the `keelcode-discover` skill first.
2. **Size** the task. Pick the FIRST line that matches:
   - **High-risk:** it touches login, auth, passwords, sessions, tokens, permissions, payments, billing, money, data migrations, deleting data, encryption, secrets, or a public API.
   - **Standard:** it adds a feature, endpoint, screen or command, or changes more than one module.
   - **Trivial:** it only changes text, comments, docs, styling, or a config value.
   - **Small:** anything else.
   - The user said "quick"? Use Small, unless the task is High-risk. The user said "full"? Use Standard or High-risk.
3. **Open each skill's file** at `.agents/skills/<name>/SKILL.md` (Claude Code plugin users: use the skill by name), follow its **Quick card**, then move to the next skill:
   - Trivial: `keelcode-verify`
   - Small: `keelcode-tdd` → `keelcode-verify`
   - Standard: `keelcode-specify` → `keelcode-plan` → `keelcode-tdd` → `keelcode-verify` → `keelcode-review` → `keelcode-document`
   - High-risk: `keelcode-specify` → `keelcode-spike` (only if something is unproven) → `keelcode-plan` → `keelcode-tdd` → `keelcode-verify` → `keelcode-harden` → `keelcode-review` → `keelcode-document`
   - A failure you cannot explain: `keelcode-debug` first.
   - Design or Figma: `keelcode-design-match`. Slow, laggy, or "clean up": `keelcode-optimize`. Big O, data structures, algorithms: `keelcode-algorithms`.
   - Security, secrets, login: `keelcode-security`. Database, migration, SQL: `keelcode-database`.
   - Commit, branch, PR, merge conflict, release, CI: `keelcode-git`.
   - "help" / "what can you do?": `keelcode-help`.
4. **Test first.** Write the test. Run it. See it FAIL. Then write the code. Run the test again. Then run ALL tests.
5. **Verify.** Run `bash .agents/scripts/keelcode verify`. It must print `RESULT: PASS`. Paste its output.
6. **Report** with the result block below.

### Helper commands

| Command | Does |
| --- | --- |
| `bash .agents/scripts/keelcode discover --write` | Lists stack, commands, tests, CI and risky folders into `.agents/project/facts.md` |
| `bash .agents/scripts/keelcode spec new <id> <slug> "<Title>"` | Creates a spec and plan from the templates |
| `bash .agents/scripts/keelcode verify` | Runs all checks, the test guard and the spec evidence, then prints the result |

### Token habits

- Search with `grep` first. Read only the lines you need. Don't re-read files you just edited.
- Run long commands as `bash .agents/scripts/keelcode run -- <command>`. Never print huge files or logs.
- Reply short: the result and the evidence, no narration or repeats.
- Big task? Update `.agents/project/handoff.md` (`keelcode handoff`) after each step.

### Learning mode

If `.agents/project/learning-mode` exists, end each task with **Learn**: up to 6 plain-word bullets on what you did and why, new terms explained, one tip to try, and `A clearer way to ask: "…"`.

### Never

- Never touch production, real accounts, real payments or shared servers. Never drop, reset, truncate or wipe a database without approval.
- Never print, log or commit secrets. Read only the *names* in `.env.example`.
- Never skip, `.only`, delete or loosen a test, add retries, or raise a timeout to get green.
- Never use `--no-verify`, force-push, `reset --hard`, `clean -f` or `branch -D`, or merge, without a human's approval. Work on a branch, not main.
- Never write code before its failing test. (Exceptions: docs, text, styling or config-only changes.)
- Never invent a command. Use the commands in the profile or `facts.md`.

### When stuck

For anything you decided yourself, list it under Assumptions. If you are stuck after 3 tries, stop. Say what failed, paste the output, and say what a human must do.

### Result block

```
Summary: 2–4 plain sentences.
Changed: files, one line each.
Evidence: the `keelcode verify` output, and each RED test run.
Not covered: what you could not check, and why.
Assumptions: decisions you made without asking.
Follow-ups: problems you saw but did not fix.
```
<!-- keelcode:end -->
