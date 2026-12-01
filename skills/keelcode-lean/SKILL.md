---
name: keelcode-lean
description: Save tokens and keep context small with concise replies, targeted reading, capped command output, handoff notes and delegated searches. Use on every task as standing habits, and especially in long sessions, large repos, big logs, or when context is filling up.
---

# Lean (token habits)

## Quick card

**Read less**
1. Search before you open: `grep -rn`/`rg` for the symbol, then read only the lines around it (an offset and limit, or `sed -n '120,180p'`).
2. Never re-read a file you just wrote or edited. Your edit tool already told you if it failed.
3. Read `.agents/project/profile.md` and `facts.md` instead of exploring the tree again.

**Print less**
4. Run long commands as `bash .agents/scripts/keelcode run -- <command>`. It shows a short tail on success, and on failure the head, every error line and the tail. The full log stays in a file you can `grep`.
5. Cap anything else: `| head -50`, `| tail -50`, `git log --oneline -10`, `--quiet` flags. Never dump whole lock files, minified files, binaries or big JSON.

**Write less**
6. Reply with the result, not the journey. No restating the request, no narrating each step, no repeated summaries, no filler or apologies.
7. Show a diff or the changed lines, not whole files. Code goes in files, not in chat.

**Remember less**
8. Standard and high-risk tasks: at the end of each phase, rewrite `.agents/project/handoff.md` (`bash .agents/scripts/keelcode handoff`) in 40 lines or fewer.
9. A big search or investigation (many files)? If you can start a sub-agent, give it the question and take back only its answer.

Never trade correctness for tokens: still run the full check run, and still paste every failure with its error.

The rest of this file explains each habit. Read the part you need when one is unclear.

## Why it matters

Every token in the context is re-read on every turn. A 3,000-line log pasted once costs that much again on each later step, crowds out the instructions, and makes the model worse, not just more expensive. Small models suffer most. These habits typically cut a task's token use substantially without skipping any check. Measure your own: compare two similar tasks with and without them.

## Reading

| Instead of | Do |
| --- | --- |
| Opening a 2,000-line file to find one function | `grep -n "function name" path`, then read about 60 lines around the hit |
| Listing the whole tree | `git ls-files \| grep <area>` or read the profile's *Map* |
| Reading every test file to learn the style | Read one representative test, as the profile's *Conventions* say |
| Re-reading a file after editing it | Trust the edit tool's result. Re-read only when a later step depends on content you haven't seen |
| Reading generated files, lock files, `dist/`, `node_modules/`, minified bundles | Don't. Read the manifest (`package.json`, `pyproject.toml`) instead |

## Command output

- `keelcode run -- <cmd>` exit codes are the command's own, so scripts and decisions still work.
- Test runners: use the quiet or dot reporter when it exists (`pytest -q`, `vitest --reporter=dot`, `go test ./...` without `-v`, `cargo test -q`).
- Installers: `npm ci --silent`, `pip install -q`, `uv sync -q`.
- A failure log is long? Read the error lines `keelcode run` printed, then `grep -n -A5 "<error>" <full log>` for more. Don't print the whole log.
- **Reports still show every failure.** Paste each failing test and its error message in full, plus the full-log path. Only repeated noise around them may be cut.

## Replies

- Lead with the outcome: what changed, the evidence, and what's left. Use the result block from `AGENTS.md`.
- One line per tool step at most while working. The person watches results, not narration.
- Explain only what is non-obvious or what the person asked about.
- Don't paste back code the person can see in the diff.

## Handoff note (context shrinking)

`.agents/project/handoff.md` is the task's working memory in 40 lines or fewer: task, size and phase, done, next, decisions, files touched, open problems. Rewrite it, don't append. Then:

- A compacted, resumed or new session continues from it instead of re-reading history. The Claude Code plugin's startup hook loads it automatically when it was updated in the last 24 hours.
- Starting a new task? Run `keelcode handoff --clear` first, so the next session doesn't pick up stale state.
- Context getting long (many large tool results, or a warning that it's filling up)? Update the handoff, then suggest the person start a fresh session or `/clear`.

## Delegation

Sub-agents have their own context. Use them for work whose *process* is large but whose *answer* is small:

- "Find every place that writes to the `orders` table": give it the question and get back a list of `file:line`.
- "Why does this test fail only in CI?": get back the cause and the evidence.
- The four review lenses (`keelcode-review`) already work this way.

Give each sub-agent exactly what it needs (see `keelcode-workflow` → Delegation) and ask for a short, structured answer.
