---
name: keelcode-improve
description: Learn from each task by recording lessons, repairing recipes and profiles, logging technical debt, and proposing improvements to these skills. Use at the end of a task, after any failure or rework, when the same mistake happens twice, or when asked to improve the workflow.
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

The rest of this file explains each step. Read the part you need when a step is unclear.

The system gets better only if mistakes become rules. This skill turns what happened in a task into a durable fix in the smallest right place.

## After every task (2 minutes)

Answer three questions in your result's *Follow-ups* or in the lessons file:

1. What took longer than it should have, and why?
2. What did you get wrong first, and what made you notice?
3. What did you find that's broken or risky but out of scope?

## Where each lesson goes

Put the fix where the next agent will actually read it. Prefer the most specific place.

| Lesson is about… | Goes in | Example |
| --- | --- | --- |
| How to run/test this project | `.agents/recipes/verify.md` | "Integration tests need `docker compose up db` first" |
| Facts about this codebase | `.agents/project/profile.md` | "Dates are stored UTC; display layer converts" |
| A mistake an agent made here and the rule that prevents it | `.agents/project/lessons.md` | "Don't import from `src/legacy`; use `src/core` wrappers" |
| A rule humans want enforced in this repo | `AGENTS.md` → *Project notes* (above the managed block) | "Two reviewers on `src/billing`" |
| Debt or risk found but not fixed | `.agents/project/lessons.md` → *Debt* (or the issue tracker if the project uses one) | "No rate limit on `/login`. Severity High." |
| A gap in an KeelCode skill itself (applies to every project) | A proposed edit to `.agents/skills/keelcode-*/SKILL.md`, flagged for a human | "keelcode-verify should mention monorepo filters" |

A lesson is worth writing when it would have saved time on this task and will plausibly happen again. One line each: the rule, then "because" and what happened. Format in [references/lessons-template.md](references/lessons-template.md).

## Learning from past chats

AI coding agents keep chat histories on the user's machine: Claude Code in `~/.claude/projects/`, Codex in `~/.codex/sessions/`. `keelcode recall` reads only this project's sessions from the last 30 days (`--days N` to change) and writes `.agents/project/recall.md`, which lists:

- **Your corrections:** messages like "no, …", "you forgot …", "that's not what I asked …", newest first. These are the best lessons, because the user had to repeat themselves.
- **Checks that failed:** sessions where `keelcode verify`, the test guard or the spec evidence failed.
- **Recent requests:** the first request of each session.

With the Claude Code plugin this runs at every session start, and corrections not yet in `lessons.md` are shown to the AI, so it learns without being asked. Other agents: run `keelcode recall` at the start of a task.

Rules:
- Write the *rule*, not the quote: "Use spaces, never tabs — because the user corrected it twice — 2026-11-30".
- One correction is not a pattern, unless it cost real rework.
- `recall.md` quotes the user, so the installer git-ignores it. Never copy personal or secret content from chats into `lessons.md`, which is committed.
- The user can turn it off with `keelcode recall off`.

## Promoting and pruning

- A lesson that has prevented a mistake twice and applies broadly → promote it to the profile or *Project notes*, and delete it from lessons.
- A lesson the code no longer makes true → delete it.
- Keep `lessons.md` under ~60 lines. Long lists stop being read.

## Changing the skills

The `keelcode-*` skills are shared across projects and replaced when KeelCode is reinstalled. So:

- **Project-specific** behaviour never goes into an `keelcode-*` skill. Use the profile, lessons, recipe or *Project notes*.
- **General** improvements: make the edit, run `.agents/scripts/validate-skills.sh`, and list it in your result under *Skill changes* so a human can upstream it. Keep each skill's description starting with *what it does* and *when to use it* — agents match on it.
- Test a skill change the way `writing-good-tests.md` says documents for agents are tested: by an agent's behaviour on a real task, not by grepping the text.

## Technical debt

When a task is about reducing debt, or the human asks for an improvement pass:

1. List candidates from `lessons.md` → *Debt*, TODO/FIXME clusters, files with frequent bug-fix commits (`git log --format= --name-only | sort | uniq -c | sort -rn | head`), and `keelcode-harden` follow-ups.
2. Rank by (risk × how often the code changes) ÷ effort.
3. Each item becomes a normal task: spec'd if behaviour changes, otherwise a refactor under `keelcode-tdd` with characterization tests first.

## Result

```
Lessons: <added n, promoted n, pruned n> (paths)
Recipe/profile fixes: <what>
Skill changes: <file — change — why, or none>
Debt logged: <severity — item>
```
