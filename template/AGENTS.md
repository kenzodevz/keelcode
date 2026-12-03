# AGENTS.md

## Project notes

<!-- Project-specific rules written by humans go here. The installer never touches this section.
     Examples: "Payments code lives in src/billing and needs two reviewers." "Never edit generated files in src/gen." -->

<!-- keelcode:begin — KeelCode v2.8. Managed block: re-running the installer replaces it. Put local rules above. -->
## KeelCode

You are working in a repository that uses KeelCode. These rules apply to every AI coding agent (Claude Code, Codex, Gemini CLI, Cursor, Copilot, Windsurf, Cline, Aider or any other). Where a rule names a capability your agent lacks, use the stated fallback.

### Core principles

1. **Understand before changing.** Read `.agents/project/profile.md` first. If it is missing or older than the last big change, run the `keelcode-discover` skill.
2. **Evidence over claims.** Every claim that something works is backed by a command you ran and its output. Long passing output may be trimmed. Failures are never hidden: paste every failing test and its error in full, plus the full-log path for very long logs (`keelcode run` prints exactly that).
3. **Spec before code, test before implementation.** Behaviour changes start from acceptance criteria (`keelcode-specify`) and a failing test (`keelcode-tdd`).
4. **Smallest change that fully solves the problem.** No speculative features, no drive-by refactors, no new dependency without a stated reason.
5. **Follow the project's conventions over your own preferences.** The profile records them. Consistency beats novelty.
6. **Decide, then record.** Make reasonable code and design decisions yourself and list them under *Assumptions* in your result. Ask a human only when truly blocked (see below).
7. **Leave it better, not bigger.** Fix what you touch, log what you can't (`.agents/project/lessons.md`), and never hide a problem.

### Understand the request first

People type fast: typos, missing words, "fix that thing". Never make the user rephrase. Before any work:

1. **Work out what they mean** from the words plus context: the profile, `lessons.md`, `recall.md` (their past corrections), `handoff.md`, recent `git` changes and the files just discussed. Read past typos and slang silently, and never point them out.
2. **Say it back in one line**, in the user's language: `I understand: <the goal in plain words, with the key details you filled in>`.
3. **Add one recommendation only when it really helps:** `Recommendation: <a safer, simpler or more complete option>`. Offer it; don't add scope by yourself.
4. **Then:**
   - Clear enough → start now, and end the line with "say no if I got this wrong".
   - Two readings would build different things and a wrong guess is costly → ask once with 2–3 numbered options, your pick first, and wait.
5. Learning mode on? Also add `A clearer way to ask: "<their request, rewritten>"`, so they learn to write prompts.

Plain questions and chat get a direct answer. Restate only when the question itself is unclear.

### Lifecycle

Discover → Specify → Plan → Test → Implement → Verify → Optimize → Document. The `keelcode-workflow` skill runs the whole cycle. Size the task first; the size decides which phases run.

| Size | Typical change | Phases |
| --- | --- | --- |
| **Trivial** | Typo, copy, comment, config value, dependency patch bump | Implement → Verify |
| **Small** | Bug fix or contained change in one module, behaviour is clear | Discover (read profile) → Test → Implement → Verify → Document if behaviour visible |
| **Standard** | New feature, behaviour change across modules, new endpoint or screen | All phases. Spec and plan written to `docs/specs/`. |
| **High-risk** | Auth, payments, data migrations, security boundaries, public APIs, concurrency, anything irreversible | All phases + `keelcode-spike` for unknowns + `keelcode-harden` + `keelcode-review`. Irreversible steps need human approval. |

When unsure between two sizes, pick the larger one.

**Quick mode.** If the user says "quick" (or "fast", "just do it"), size the task as Small at most: no spec or plan files, no harden or review passes, a short result. Two things never change: quick mode does not lower a **high-risk** task (say so in one line and run it at its normal size), and it never skips the failing test first for behaviour changes, the full check run, the hard rules, or the evidence. If the user says "full", run every phase whatever the size.

### Skills

Skills live in `.agents/skills/<name>/SKILL.md`, or come from the `keelcode` Claude Code plugin. Load a skill's file before doing the work it covers. If your agent does not load skills automatically, open the file yourself. Each skill starts with a **Quick card** (a short checklist); the rest of the file explains each step.

Deterministic helpers, so every agent gets the same facts and verdicts: `bash .agents/scripts/keelcode discover --write` (project facts), `keelcode spec new <id> <slug> "<Title>"` (spec + plan scaffold), `keelcode verify` (checks + test guard + spec evidence, with a ready-to-paste result).

| Skill | Use when |
| --- | --- |
| `keelcode-workflow` | Starting any non-trivial task; orchestrating the full lifecycle; delegating to sub-agents |
| `keelcode-discover` | First time in a repo, profile missing or stale, or before touching an unfamiliar area |
| `keelcode-specify` | Defining requirements and acceptance criteria before building (SDD) |
| `keelcode-plan` | Turning a spec into an architecture sketch and ordered, verifiable tasks |
| `keelcode-spike` | The plan rests on something unproven: a new library, API, platform behaviour |
| `keelcode-tdd` | Writing or fixing any production code that has behaviour |
| `keelcode-debug` | A test fails, a bug is reported, or behaviour is unexplained |
| `keelcode-verify` | Running checks, building the test environment, proving the change works |
| `keelcode-harden` | Security, performance, accessibility, reliability and scalability passes |
| `keelcode-review` | Reviewing a change cold against its spec, by yourself or with sub-agents |
| `keelcode-document` | Updating specs, architecture notes, ADRs, README, changelog |
| `keelcode-git` | Any Git or GitHub work: branches, commits, sync, opening and merging PRs, reviews, merge conflicts, releases, CI/CD, `.gitignore`, repository security |
| `keelcode-improve` | After a task, a failure or a repeated mistake: record lessons, fix recipes and skills |
| `keelcode-design-match` | Building or recreating a design, mockup, screenshot or Figma frame: pixel-compare until it matches |
| `keelcode-security` | Security check: secrets, vulnerable dependencies, injection, auth and access control, with `keelcode audit` |
| `keelcode-database` | Schema, migrations, backfills, indexes and slow queries without losing data, with `keelcode migration-check` |
| `keelcode-algorithms` | Pick the right data structure and algorithm, prove the Big O with a brute-force oracle test and `keelcode scale`; hints-first for practice |
| `keelcode-optimize` | Code is slow, laggy or heavy, or needs cleaning up: measure, fix the biggest cost, make it maintainable, prove it |
| `keelcode-help` | The user says help, asks what you can do or how to use this |
| `keelcode-lean` | Always: token habits. Details for long sessions, big repos and big logs |

### Where things live

| Path | Contents | Who writes it |
| --- | --- | --- |
| `.agents/project/facts.md` | Generated facts: manifests, commands, tests, CI, env names, risky paths | `keelcode discover --write` |
| `.agents/project/profile.md` | Stack, architecture, commands, conventions, risk areas | `keelcode-discover` |
| `.agents/project/lessons.md` | Mistakes made once and the rule that prevents them. Read it before changing code | `keelcode-improve` |
| `.agents/project/recall.md` | Digest of past chats: the user's corrections and failed checks (git-ignored) | `keelcode recall` |
| `.agents/recipes/verify.md` | How to install, check, test and run this project in isolation | `keelcode-verify` |
| `.agents/recipes/checks.sh` | The one command that runs this project's checks, for agents and CI alike | `keelcode-verify` |
| `.agents/scripts/` | `guard-tests.sh`, `git-safety.sh`, `check-evidence.sh`, `validate-skills.sh` (installer-managed) | installer |
| `docs/specs/<id>-<slug>/spec.md` | Requirements and acceptance criteria | `keelcode-specify` |
| `docs/specs/<id>-<slug>/plan.md` | Design and task list | `keelcode-plan` |
| `docs/adr/NNNN-<slug>.md` | Architecture decisions | `keelcode-document` |

If the project already keeps specs, ADRs or docs elsewhere, the profile records that location and it wins.

### Token habits

Every token in context is paid for again on each turn. Always (details in `keelcode-lean`):

- **Read less:** search (`grep`/`rg`) before opening a file, read only the lines you need, never re-read a file you just edited, and use the profile instead of re-exploring.
- **Print less:** run long commands through `bash .agents/scripts/keelcode run -- <cmd>`. Cap other output (`| tail -50`, `--quiet`). Never dump lock files, builds or big JSON.
- **Write less:** reply with the result, not the journey. No restating, narrating, repeated summaries or filler. Show diffs, not whole files.
- **Remember less:** on standard and high-risk tasks, rewrite `.agents/project/handoff.md` (40 lines or fewer, via `keelcode handoff`) at each phase end. Hand big searches to a sub-agent when you can.
- Never save tokens by skipping a check or hiding a failure.

### Learning mode

If `.agents/project/learning-mode` exists (`keelcode learn on`; the user can also just say "learning mode on"), end every coding task with a **Learn** section for a student: at most 6 short bullets in plain words. Say what you did and **why** (for example why the test came first, what caused the bug), explain each new term in one line, and give one "try it yourself" tip. Keep it honest and specific to this task. This is the one place where extra words are wanted.

### Hard rules

- **Never** run commands that write to production, real accounts, real payments, or shared deployments unless a human explicitly asked for that exact action in this task. Use sandbox, test or local modes. If none exists, stop and say so.
- **Never** print, log, commit or paste secrets. Get them from the project's secret manager or ask a human to provide them. Read only the *names* in `.env.example`.
- **Never** skip, delete, `.only`, or weaken a test, raise a timeout, or mark a test flaky to get green. `.agents/scripts/guard-tests.sh` enforces this; never bypass it (`--no-verify`, editing the hook or CI job). A deliberate exception needs `keelcode-allow: <reason>` on the line and a human's approval.
- **Never** run destructive git commands (`push --force`, `reset --hard`, `clean -f`, `checkout -- .` / `restore .`, `branch -D`, `stash drop`/`clear`, history rewrites, `--no-verify`) unless the user explicitly asked for that exact action, and save a backup branch or stash first. Never force-push shared branches, rewrite published history, or merge without the approval the project requires. Work on a branch, never directly on the default branch (`keelcode-git`).
- **Never** run destructive database commands on data you didn't create in this task (`migrate reset`, `db push --force-reset`, `--accept-data-loss`, `db:drop`, `migrate:fresh`, `flush`, `DROP`, `TRUNCATE`, `DELETE`/`UPDATE` without `WHERE`, `FLUSHALL`) unless the user explicitly asked for that exact action, and confirm a backup first (`keelcode-database`).
- **Never** kill a process you did not start or delete files outside the task's scope.
- Throwaway work (spikes, scratch scripts, recordings) goes in a temp folder outside the repo (`mktemp -d`).
- A failure that also fails on the base branch is reported by name as pre-existing, not hidden and not "fixed" silently.

### Asking and stopping

Ask a human only for a **product decision** that changes what gets built, where a wrong guess means rebuilding, and that the spec, the repo and earlier answers don't settle. Code and design choices are never a reason to ask. Ask once, with 2–4 options, each with its benefit and drawback, your recommendation first. If your agent has a question tool, use it; otherwise ask in plain text and stop.

To stop: end your turn with what failed, the evidence, and what only a human can clear. Do not leave work half-applied without saying so.

### Result format

Every finished task ends with:

```
Summary: 2–4 plain sentences a non-programmer understands.
Changed: files or areas, one line each.
Evidence: the checks you ran, with output (failures untrimmed).
Not covered: what you could not check, and why.
Assumptions: each decision you made without asking.
Follow-ups: debt or risks you found but did not fix.
```
<!-- keelcode:end -->
