<p align="center">
  <img src="assets/logo.svg" width="180" alt="KeelCode logo">
</p>

# KeelCode

*Keeps your AI on course.* An agentic engineering system for any AI coding agent.

Created by **Mark Operiano** · MIT License

A portable engineering standard for AI coding agents. Install it into any repository and Claude Code, OpenAI Codex, Gemini CLI, Cursor, GitHub Copilot, Windsurf, Cline, Aider — or any agent that reads `AGENTS.md` — will discover it and follow the same disciplined cycle:

**Discover → Specify → Plan → Test → Implement → Verify → Optimize → Document**, with evidence for every claim.

It grew out of an audit of the "factory" skills (see [AUDIT.md](AUDIT.md)): their best parts — strict TDD, honest test rules, spikes, cold multi-lens review, isolated verification — are kept, mostly word for word. Their coupling to one agent, one kanban tool and one stack is removed, and the missing phases (discovery, SDD, planning, debugging, hardening, documentation, self-improvement) are added.

## Quick start

| Your AI | Set up once, then just chat |
| --- | --- |
| **Claude Code** | `/plugin install keelcode --marketplace kenzodevz/keelcode` |
| **Codex** | `codex plugin marketplace add kenzodevz/keelcode` then `codex plugin add keelcode@keelcode` (then `/hooks` → trust) |
| **Gemini CLI** | `gemini extensions install https://github.com/kenzodevz/keelcode --auto-update` |
| **Cursor, Copilot, others** | `git clone https://github.com/kenzodevz/keelcode ~/keelcode`, then in your project `bash ~/keelcode/install.sh --target . --hooks` |

Then ask for what you want in normal words. New to the terminal? Read the step-by-step **[INSTALL.md](INSTALL.md)**.

## Contents

- [Quick start](#quick-start)
- [See it work](#see-it-work)
- [Overview](#overview)
  - [How it works](#how-it-works)
  - [The skills](#the-skills)
- [Install](#install)
  - [Claude Code plugin](#claude-code-plugin)
  - [Codex plugin or Gemini CLI extension](#codex-plugin-or-gemini-cli-extension)
  - [Into a project (any agent)](#into-a-project-any-agent)
  - [What each adapter does](#what-each-adapter-does)
- [Updating](#updating)
- [Using KeelCode](#using-keelcode)
  - [Everyday use and commands](#everyday-use-and-commands)
  - [Examples](#examples)
- [Features](#features)
  - [Guards: rules agents can't talk their way around](#guards-rules-agents-cant-talk-their-way-around)
  - [Version control that never loses work](#version-control-that-never-loses-work)
  - [Faster, smoother, cleaner code](#faster-smoother-cleaner-code)
  - [Data structures and algorithms](#data-structures-and-algorithms)
  - [Security and databases](#security-and-databases)
  - [Understands messy prompts](#understands-messy-prompts)
  - [Saving tokens](#saving-tokens)
  - [Learning from past chats](#learning-from-past-chats)
  - [Learning mode (for students)](#learning-mode-for-students)
  - [Small and local models](#small-and-local-models)
  - [Evals: proof that the AI follows it](#evals-proof-that-the-ai-follows-it)
- [For maintainers](#for-maintainers)
  - [Customising for a project](#customising-for-a-project)
  - [Maintaining this repo](#maintaining-this-repo)
- [Licence](#licence)

## See it work

Real output from a small project with two classic mistakes: a live key in the code and SQL built from user input. (The examples show the team-mode path `.agents/scripts/keelcode`; with the plugin, the AI runs the same `keelcode` command from the plugin's folder.)

**You:** *"we launch tomorrow, is my app safe?"* The AI routes to `keelcode-security` and runs the audit:

```text
$ bash .agents/scripts/keelcode audit
Security audit for shop

Secrets in tracked files:
  ❌ src/pay.js:1  Stripe live key found (sk_live_51Hx… (hidden)): remove it, rotate it, and load it from an environment variable or secret manager
  → Remove them, then rotate every one (replace the key at its provider): they stay in git history.

Dependencies:
  ·  no lock file found (nothing to check)

Code to review (common risky patterns; check each one, many are fine in context):
  🔎 src/orders.js:2  SQL built from a string (injection risk); use parameters
  ⚠️  .gitignore doesn't cover .env

RESULT: FAIL (1 problem(s), 2 to review)
```

**You:** *"rename users.name to full_name"*. `keelcode-database` writes the migration, and the check catches the risky shortcut:

```text
$ bash .agents/scripts/keelcode migration-check
Migration check
  ❌ migrations/002.sql:1  RENAME COLUMN: rename breaks code that still uses the old name

  → Make it safe with expand/contract (add new, copy, switch, remove old later), batched backfills and a tested rollback.
RESULT: FAIL (1 destructive, 0 to review)
```

**The AI tries `git reset --hard`.** The guard stops it before it runs. Claude Code asks you; Codex and Gemini block it:

```text
KeelCode: git reset --hard permanently discards uncommitted changes.
Safer: git stash, or git switch -c backup first. Run it only if the user confirms.
```

**You:** *"help"* or `keelcode status`:

```text
KeelCode status for shop

  📁 Mode: zero-file (nothing added to your project; memory in ~/.keelcode/projects/-home-you-shop)
  ✅ Set up: yes
  ⚠️  Project profile: not yet
  ⚠️  Checks: not configured
  ·  Last check: never
  ·  Lessons: 0 saved
  ·  Learning mode: OFF
  🧠 Learning from past chats: ON

Next step: just ask your AI for something: it learns your project first (keelcode-setup)
```

## Overview

### How it works

**With the plugin (Claude Code, Codex, Gemini CLI): zero-file mode, the default.** Nothing is added to your project:

```
plugin folder (installed once)
├── hooks/session-start.sh     ← every session: core rules, skill routing, lessons, handoff (~1,400 tokens)
├── hooks/git-guard.sh         ← stops commands that destroy work or data
├── skills/keelcode-*/         ← 16 skills, each a short quick card; details in references/, loaded only when needed
└── keelcode command           ← verify, audit, scale, handoff, recall… run from here

~/.keelcode/projects/<your-project>/   ← the project's memory, on your computer only
├── project/                   ← profile, lessons, facts, handoff, recall, last check
├── recipes/checks.sh          ← the one check command for this project
└── specs/                     ← feature specs and plans (or docs/specs/ if your repo already has it)
```

**Team mode** (say *"set up KeelCode for my team"*, or use `install.sh` for Cursor, Copilot and others) puts the same system in the repo, so teammates and CI share it:

```
your-project/
├── AGENTS.md                  ← always loaded: principles, lifecycle, sizing, hard rules (~130 lines; ~70 in the small tier)
├── .agents/
│   ├── skills/keelcode-*/SKILL.md   ← 16 skills, loaded only when needed (open Agent Skills format)
│   ├── scripts/               ← keelcode (helper CLI), guard-tests.sh, check-evidence.sh, validate-skills.sh
│   ├── project/profile.md     ← what this project is — written by the agent (keelcode-setup)
│   ├── project/lessons.md     ← mistakes turned into rules (keelcode-improve)
│   ├── recipes/verify.md      ← how to check and run this project in isolation (keelcode-verify)
│   └── recipes/checks.sh      ← the one check command agents and CI both run (keelcode-verify)
├── docs/specs/<id>-<slug>/    ← spec.md + plan.md per feature (keelcode-specify, keelcode-plan)
└── thin adapters              ← CLAUDE.md, .claude/, .gemini/settings.json, .cursor/rules/, …
```

Two layers, one source of truth:

1. **Core**: the rules and skills. Agent-neutral, plain Markdown. Everything is written in terms of capabilities ("if you can start sub-agents… otherwise…"), never vendor tool names.
2. **Adapters**: a few lines per agent that point it at the core. No instructions are duplicated in them.

Project knowledge (profile, lessons, recipes, specs) is kept per project, in the memory folder or in the repo in team mode, so the system gets smarter with each task. `keelcode where` shows where it is; `keelcode clean` moves an older team-mode setup out of the repo.

### The skills

| Skill | Phase | Origin |
| --- | --- | --- |
| `keelcode-setup` | Learns the project once (stack, commands, conventions) and saves the profile; also switches between zero-file and team mode | new |
| `keelcode-workflow` | Orchestrates the whole cycle, task sizing, delegation, fix loop, token habits, documentation and ADRs | `building.md` (generalised) |
| `keelcode-specify` | SDD: requirements, Given/When/Then acceptance criteria, non-goals | new |
| `keelcode-plan` | Design + ordered tasks with *Done when*, plus a plan-cutting review and spikes for unknowns | new (plan-writer/plan-reviewer roles) |
| `keelcode-tdd` | Test first: red, green, tidy, plus rules for honest tests | `factory-tdd` + `writing-good-tests.md` (rewritten) |
| `keelcode-debug` | Reproduce → hypothesize → prove cause → test → fix | new |
| `keelcode-verify` | Check ladder, isolated environment, recipe, UI evidence | `factory-test-env` (generalised) |
| `keelcode-review` | Cold review: 4 lenses in parallel, lead verifies, max 3 rounds, plus a hardening pass for risky code | `review.md` (generalised) |
| `keelcode-git` | Professional Git and GitHub: branches, commit conventions, sync, opening and merging PRs with approval gates, reviews, merge conflicts, releases, CI/CD, repository security, without ever losing work | `ready.md` + `merging.md`, extended |
| `keelcode-improve` | Lessons, recipe repair, debt log, skill improvements | new |
| `keelcode-design-match` | Rebuild a design from an image, a Figma frame or your own page; screenshot, pixel-compare and fix until the match is 98% or more | new |
| `keelcode-security` | Security check: leaked secrets, vulnerable dependencies, injection, auth and access control (OWASP Top 10 in plain words), each real finding proved with a test. `keelcode audit` does the scanning | new |
| `keelcode-database` | Safe schema changes, migrations, batched backfills, indexes and slow-query fixes; destructive database commands are guarded | new |
| `keelcode-algorithms` | Data structures and algorithms: picks the right structure and pattern, proves the Big O with a brute-force oracle test and `keelcode scale` measurements, and gives hints instead of answers when you're practicing | new |
| `keelcode-optimize` | Faster, smoother, cleaner code: measure, fix the biggest cost, tidy for maintainability, prove it with before → after numbers | new |
| `keelcode-help` | Answers "how do I…?" about KeelCode and shows the status and next step | new |

That's all 16. Each `SKILL.md` is a short quick card; longer guides sit in its `references/` folder. Task size decides how much of the cycle runs: a typo goes straight to implement-and-verify; a payments change gets every phase plus a spike, hardening and review. See the table in `AGENTS.md`.

## Install

### Claude Code plugin

The skills and review agents install once into Claude Code and work in **every** project. **Nothing is ever added to your project folders** (zero-file mode).

```
/plugin install keelcode --marketplace kenzodevz/keelcode
```

That one-step command needs Claude Code 2.1.275 or later. On older versions, use two commands:

```
/plugin marketplace add kenzodevz/keelcode
/plugin install keelcode@keelcode
```

**Fully automatic.** A startup hook (`hooks/session-start.sh`) loads short routing rules into every Claude Code session: size the request, then run the matching `keelcode-` skills. So users write normal prompts and never type skill names. The rules are loaded again after `/clear` and after compaction, so they don't fade in long chats. The first time it meets a project, Claude runs `keelcode-setup`: it learns the project and saves what it learned (profile, lessons, checks, handoff notes, specs) in `~/.keelcode/projects/<project>/` on your computer, never in the project. The core rules come from the hook, and the `keelcode` commands run from the plugin's own folder. To turn it off in one project, add an empty `.keelcode-off` file there.

**Zero-file or team mode.** Zero-file is the default. If you want KeelCode's files in the repo so teammates without the plugin and CI get the same rules, say *"set up KeelCode for my team"* (team mode: `AGENTS.md`, `CLAUDE.md` and an `.agents/` folder). Already have those files from an older version? `keelcode clean` moves the memory out and removes them. `keelcode where` shows the memory folder.

Publishing your own fork? Replace `kenzodevz` with your GitHub user name in `.claude-plugin/plugin.json` and the commands above. Check the plugin with `claude plugin validate .`.

### Codex plugin or Gemini CLI extension

The same repository is also a Codex plugin and a Gemini CLI extension, with the same skills and the same startup and safety hooks, so these agents route automatically too.

```bash
# OpenAI Codex
codex plugin marketplace add kenzodevz/keelcode
codex plugin add keelcode@keelcode
# then, in Codex, run /hooks once and trust the KeelCode hooks

# Gemini CLI
gemini extensions install https://github.com/kenzodevz/keelcode --auto-update
```

| | Claude Code | Codex | Gemini CLI |
| --- | --- | --- | --- |
| Manifest | `.claude-plugin/plugin.json` | `.codex-plugin/plugin.json` | `gemini-extension.json` |
| Startup routing | `SessionStart` hook | `SessionStart` hook | `SessionStart` hook |
| Risky command guard | `PreToolUse` → asks you | `PreToolUse` → blocks and explains | `BeforeTool` → blocks and explains |

Codex and Gemini can't pause to ask inside a hook, so the guard blocks the command and tells the agent to ask you; you can still run it yourself. All three share `hooks/hooks.json`.

### Into a project (any agent)

**New to the terminal? Follow the beginner guide: [INSTALL.md](INSTALL.md).**

Requirements: `bash` and standard Unix tools; `python3` (or `python`/`py`) for a few helpers.

**Windows:** install [Git for Windows](https://git-scm.com/download/win), which brings Git Bash. Run the commands below in Git Bash, or from PowerShell with `powershell -ExecutionPolicy Bypass -File "$HOME\keelcode\install.ps1" --target . --hooks` (it finds Git Bash for you). Scripts keep Unix line endings through `.gitattributes`, and the Microsoft Store `python3` stub is skipped. CI runs the full test suite on Windows, macOS and Linux.

```bash
git clone https://github.com/kenzodevz/keelcode ~/keelcode   # once
cd path/to/your-project
bash ~/keelcode/install.sh --target . --hooks                 # each project
```

Per agent:

```bash
bash ~/keelcode/install.sh --target . --agents codex --hooks    # OpenAI Codex
bash ~/keelcode/install.sh --target . --agents gemini --hooks   # Gemini CLI
bash ~/keelcode/install.sh --target . --agents all --hooks      # every supported agent
```

Then, in your AI, once per project: *"Run the keelcode-setup skill, then the keelcode-verify skill."* Update later with `git -C ~/keelcode pull`, then run the install line again; project notes are kept.

Options:

| Option | Effect |
| --- | --- |
| `-a, --agents LIST` | `claude,codex,gemini,cursor,copilot,windsurf,cline,aider` or `all`. Default: claude, codex, gemini, plus any agent whose config folder already exists |
| `--copy` | Copy skills into `.claude/skills/` instead of symlinking |
| `--hooks` | Install a git pre-commit hook running the test guard (never replaces a hook you already have; prints the line to add instead) |
| `--plugin` | Per-project setup for Claude Code plugin users: skills and agents come from the plugin, so only `AGENTS.md`, `CLAUDE.md` and `.agents/` are written (what `keelcode-setup` runs) |
| `--tier small` | Install the compact core for smaller or local models (see below). `--tier standard` switches back |
| `--ci` | Create `.github/workflows/keelcode-guards.yml` once: test guard on PRs, spec evidence, skill validation, and `checks.sh` |
| `--dry-run` | Show every file it would write; write nothing |
| `--uninstall` | Remove managed files and blocks; keep your profile, lessons and recipes |

What the installer guarantees (all covered by `tests/run.sh`):

- **Your content is never overwritten.** Existing `AGENTS.md`, `CLAUDE.md`, `copilot-instructions.md` and `.clinerules` get a marked block (`<!-- keelcode:begin -->…<!-- keelcode:end -->`) appended; your text stays.
- **Re-running upgrades cleanly.** The managed block and `keelcode-*` skills are replaced; stale files disappear; no duplicates.
- **Project memory is seeded once.** `profile.md`, `lessons.md` and `recipes/` are created only if missing.
- **Other skills are untouched.** Only `keelcode-*` names are managed.
- **Configs it can't edit safely are left alone with a message** (an existing `.aider.conf.yml`, an unparsable `.gemini/settings.json`).

Commit the result. The team and every agent now share it.

### What each adapter does

| Agent | What gets installed | How it finds the system |
| --- | --- | --- |
| **Codex** (CLI, IDE, app) | nothing | Reads `AGENTS.md` and `.agents/skills/` natively |
| **Gemini CLI** | `.gemini/settings.json` → `context.fileName: ["AGENTS.md","GEMINI.md"]` | Loads `AGENTS.md`; discovers `.agents/skills/` natively |
| **Claude Code** | `CLAUDE.md` block with `@AGENTS.md`; `.claude/skills/keelcode-*` → symlinks to `.agents/skills/`; `.claude/agents/keelcode-review-*.md` (the 4 review lenses + lead as sub-agents) | Imports `AGENTS.md`; native skill discovery |
| **Cursor** | `.cursor/rules/keelcode.mdc` (always applied pointer) | Rule points to `AGENTS.md` and skills |
| **GitHub Copilot** | block in `.github/copilot-instructions.md` | Pointer to `AGENTS.md` and skills |
| **Windsurf** | `.windsurf/rules/keelcode.md` (always on) | Pointer |
| **Cline** | `.clinerules/keelcode.md` (or a block if `.clinerules` is a file) | Pointer |
| **Aider** | `.aider.conf.yml` with `read: [AGENTS.md]` (only if you have none) | Loaded read-only each session; skills opened on demand |
| **Anything else** | nothing | Point it at `AGENTS.md` once ("read AGENTS.md and follow it") |

Agents without automatic skill loading still work: `AGENTS.md` lists every skill with its path and trigger, and instructs the agent to open the file before each phase.

## Updating

When new skills or fixes are added to this repository, update the copy your AI uses. `keelcode status` tells you when a newer version is out.

| You installed it as | Update with (in a terminal) |
| --- | --- |
| **Claude Code plugin** | `claude plugin marketplace update keelcode` then `claude plugin update keelcode@keelcode`, then restart Claude Code |
| **Codex plugin** | `codex plugin marketplace upgrade keelcode` then `codex plugin add keelcode@keelcode`, then restart Codex |
| **Gemini CLI extension** | `gemini extensions update keelcode` (automatic if you installed with `--auto-update`) |
| **Script install** (Cursor, Copilot, others) | `git -C ~/keelcode pull`, then run your install line again in each project |

**Nothing else to do.** In zero-file mode (the plugin default) the update is all there is. Projects in team mode refresh their KeelCode files on the next start; your notes, lessons, profile and code are always kept.

## Using KeelCode

### Everyday use and commands

With the plugin, setup is automatic: the first time you ask for something in a project, the AI runs `keelcode-setup` by itself. With a script install, start once with:

```
Run the keelcode-setup skill.
```

Then just describe the work. The core instructs the agent to size the task and pick phases; you can also name a skill to force it:

```
Use keelcode-workflow: add CSV export to the invoices page.
Use keelcode-debug: the nightly job fails with "connection reset" since Tuesday.
Use keelcode-review on branch feature/csv-export against main.
Use keelcode-review on src/auth with the hardening pass: security and reliability lenses.
Use keelcode-improve: we keep breaking the migrations; work out why and fix the process.
```

Helper commands any agent (or you) can run. The AI runs them for you; the paths below are for team mode (`keelcode where` shows the memory folder in zero-file mode):

```bash
bash .agents/scripts/keelcode help                    # friendly guide for new users
bash .agents/scripts/keelcode status                  # set up? learning mode, lessons, last check, next step
bash .agents/scripts/keelcode discover --write        # project facts → project/facts.md in the memory folder
bash .agents/scripts/keelcode spec new 142 csv-export "Invoice CSV export"
bash .agents/scripts/keelcode verify                  # checks + guard + evidence → RESULT: PASS/FAIL (instant if the code hasn't changed since the last PASS; --force runs anyway)
bash .agents/scripts/keelcode run -- npm test         # short output; full log kept in a file
bash .agents/scripts/keelcode handoff                 # the task's 40-line memory for the next session
bash .agents/scripts/keelcode repo-check              # git hygiene: branch, .gitignore, tracked secrets, big files, commit style
bash .agents/scripts/keelcode recall                  # learn from past chats
bash .agents/scripts/keelcode bench --name search -- node scripts/search.js   # time it; run again after a change → before/after
bash .agents/scripts/keelcode audit                   # security: secrets in tracked files, vulnerable dependencies, risky code
bash .agents/scripts/keelcode migration-check         # destructive database migrations (drop, truncate, rename, type change…)
bash .agents/scripts/keelcode scale -- python3 solve.py {n}   # time it at growing n → "Growth: O(n²)"
bash .agents/scripts/keelcode shot http://localhost:5173 build.png --width 1440
bash .agents/scripts/keelcode design-diff design.png build.png   # Match: 98.7% … RESULT: PASS
bash .agents/scripts/keelcode where                   # where this project's memory is kept
bash .agents/scripts/keelcode clean                   # team mode → zero-file: move memory out, remove KeelCode's files
```

Explicit invocation syntax per agent: Claude Code `/keelcode-workflow`, Codex `$keelcode-workflow`, Gemini CLI via `/skills` or by name, others by name in plain text.

**Quick and full modes.** Say "quick" to keep a task light (no spec or plan files, no review pass). A high-risk task stays at its full size anyway, and the failing test first, the full check run and the evidence are never skipped. Say "full" to force every phase.

```
quick: rename the "Invoices" tab to "Billing"
full: change how coupon totals are rounded
```

**Running unattended** (CI agents, background tasks): the core already covers it. The agent decides what it can, lists *Assumptions*, asks only for true product blockers, and stops with evidence rather than guessing at irreversible steps.

### Examples

| Example | Shows |
| --- | --- |
| [01 — Next.js feature](examples/01-web-feature-nextjs.md) | Standard size: full spec with ACs, plan + review cut, TDD, verify recipe, review rounds |
| [02 — Python bug fix](examples/02-bugfix-python-api.md) | Small size: inline ACs, systematic debugging, pre-existing failure proven on base, lesson recorded |
| [03 — Go CLI with a spike](examples/03-spike-go-cli.md) | High-risk: spike brief and *Partly* answer changing the plan, reliability hardening, Not covered |
| [04 — Legacy PHP repo](examples/04-adopting-legacy-repo.md) | Adoption: discovery of gaps, characterization tests in a repo with none, debt log |

## Features

### Guards: rules agents can't talk their way around

Instructions can be ignored; scripts can't. These checks back up the most important rules:

| Guard | Fails when | Runs in |
| --- | --- | --- |
| `.agents/scripts/guard-tests.sh` | A change adds `.only`, `skip`, `xit`, `@pytest.mark.skip`, `t.Skip`, `#[ignore]`, `@Disabled`, raised test timeouts, retries or flaky markers to a test file (JS/TS, Python, Go, Rust, Ruby, Java/Kotlin, C#, PHP, Swift). Deleted test files are flagged as warnings for the reviewer. | pre-commit hook (`--hooks`), CI on PRs, `keelcode-verify`, `keelcode-review` |
| `.agents/scripts/check-evidence.sh` | An acceptance criterion of an `Implemented` spec has no test that names it as `<spec-id>:AC-n` (rows marked `(manual)` are exempt) | CI, `keelcode-verify`, `keelcode-review` |
| `.agents/recipes/checks.sh` | Any rung of the project's own check ladder fails. Agents and CI run the *same* script. | CI, `keelcode-verify` |
| `.agents/scripts/git-safety.sh` | A commit or PR adds secrets, `.env` or key files, conflict markers or files over 10 MB. `--all` scans every tracked file. | pre-commit hook, CI on PRs, `keelcode audit` |
| `hooks/git-guard.sh` | The agent tries a command that destroys work or data: force-push, `reset --hard`, `clean -f`, `branch -D`, `--no-verify`, history rewrites, or database resets, drops, truncates and unbounded deletes | Claude Code, Codex and Gemini CLI plugins, before every shell command |
| `keelcode migration-check` | A migration drops, truncates, renames, changes a type, adds `NOT NULL` or deletes without `WHERE` | `keelcode-database`, `keelcode-review` |

A deliberate exception is written on the line itself — `it.skip('flaky upstream', …) // keelcode-allow: tracked in #88` — so it shows up in review instead of hiding. `checks.sh` starts as a placeholder that only warns; the first `keelcode-verify` run fills it in for your stack.

### Version control that never loses work

`keelcode-git` makes every AI follow clean, professional Git and GitHub practice: work on a branch, small focused commits with clear messages (Conventional Commits by default), safe syncing, readable pull requests, careful conflict resolution, SemVer releases with changelogs, least-privilege CI and a secure repository setup. Its playbook covers branching strategies, `.gitignore` by stack, PR and review templates, release steps, GitHub Actions and a repository-security checklist.

Three safety nets back it up:

| Safety net | What it does |
| --- | --- |
| **Destructive-command guard** (Claude Code plugin) | Before `push --force`, `reset --hard`, `clean -f`, `checkout -- .`, `branch -D`, `stash clear`, `--no-verify`, history rewrites or `rm -rf .git`, Claude Code **asks you first**, with the risk and a safer alternative. Safe commands run as normal. |
| **`git-safety.sh`** (pre-commit hook with `--hooks`, and CI with `--ci`) | Blocks commits containing secrets (cloud keys, GitHub/Stripe/Slack/Google/OpenAI/Anthropic tokens, private keys), `.env` and key files, merge-conflict markers, or files over 10 MB. Found secrets are never printed in full. |
| **`keelcode repo-check`** | One command for repository health: branch and upstream, uncommitted work on the default branch, `.gitignore` gaps for your stack, tracked secret files, large files, and commit-style consistency. |

### Faster, smoother, cleaner code

Say "it's slow", "this page lags" or "clean up this code", and `keelcode-optimize` takes over:

1. It sets a clear goal (fast load, fast response, smooth scrolling and typing, low memory, or clean code) and checks it from the slow user's side: a mid-range phone, a slow network, big data.
2. It locks in current behaviour with tests, then **measures before** with `keelcode bench` or the stack's profiler.
3. It finds the real hotspot, makes one change at a time, and keeps a change only if it measurably helps and every test stays green.
4. It tidies the touched code for maintainability: clear names, small functions, no duplication or dead code, the project's conventions.
5. It reports a **before → after** table, for example `findDuplicates: 1545 ms → 45 ms (97% faster)`.

The playbook covers web frontends, backends and APIs, mobile and desktop apps, data scripts and memory.

### Data structures and algorithms

Ask *"what's the Big O of this?"*, *"why does this get slow with a lot of users?"* or *"help me with this LeetCode problem"*, and `keelcode-algorithms` takes over. It checks the input size to know how fast the code must be, writes a simple brute-force version first, matches the problem to a pattern (hash map, two pointers, sliding window, binary search, BFS/DFS, heap, union-find, dynamic programming…), and proves the faster version with a test that compares it to the brute force on hundreds of random inputs.

Then it measures, instead of guessing (real output for a nested loop):

```text
$ bash .agents/scripts/keelcode scale --start 150 -- python3 q.py {n}
Scaling: python3 q.py {n} (fastest of 3 runs; start-up 13 ms subtracted)
  …
  n=1200           75 ms
  n=2400          265 ms
  n=4800          955 ms
  n=9600         3755 ms
Growth: O(n²) (slope 1.96 on a log-log fit)
At n=96000 expect about 6 min.
```

Practicing for interviews or homework? It gives one hint at a time instead of the full answer. References: [patterns](skills/keelcode-algorithms/references/patterns.md) and [complexity tables](skills/keelcode-algorithms/references/complexity.md).

### Security and databases

Say *"is my app safe?"* and `keelcode-security` runs `keelcode audit`: it scans every tracked file for secrets and key files, runs your stack's dependency auditor, and lists risky code (eval, `innerHTML`, `shell=True`, string-built SQL, wide CORS). Leaked keys are removed and flagged for rotation, and each real finding is proved with a failing attack test before it's fixed.

Ask for a schema change and `keelcode-database` uses expand/contract, batched backfills, non-locking indexes and tested rollbacks. `keelcode migration-check` flags drops, truncates, renames, type changes and `DELETE` without `WHERE`, and the command guard stops database resets and drops until you approve.

### Understands messy prompts

You don't need perfect prompts. Typos, half sentences and "fix that thing" are all fine. Before working, the AI works out what you mean from the project's context and your past corrections, then says it back in one line:

```
You:  the cart thing dont do the percent rite when theres discount fix pls
AI:   I understand: the cart total should take the discount as a percentage (10 → 10% off),
      but it subtracts it as an amount. I'll fix it with a test first. Say no if I got this wrong.
      Recommendation: also reject discounts below 0 or above 100.
```

It asks only when two readings would build different things and a wrong guess would be costly, and then it gives you 2–3 options to pick from. In learning mode it also shows *a clearer way to ask*, so students learn to write better prompts.

### Saving tokens

Every token in the context is paid for again on every turn, so KeelCode keeps its own footprint small and builds token-saving habits into the agent.

**What KeelCode itself costs** (about 4 characters per token; tests keep these budgets):

| | v3.0 | Now |
| --- | --- | --- |
| Every session: startup rules + skill descriptions | ~2,650 tokens | **~1,380 tokens** |
| A typical feature task: workflow + tdd + verify + git skills | ~10,100 tokens | **~1,780 tokens** |

How: each `SKILL.md` holds only its quick card (the steps). The reasons, examples and checklists sit in the skill's `references/` and load only when a step is unclear. Sixteen skills with short descriptions instead of twenty-one, and no `AGENTS.md` to read in zero-file mode. The steps themselves (failing test first, full checks, proof) are never cut.

**Habits the agent follows:**

| Habit | How it's enforced |
| --- | --- |
| **Read less:** search first, read only the needed lines, never re-read an edited file, use the profile instead of re-exploring | `AGENTS.md` *Token habits*, `keelcode-workflow` (token-habits reference), the startup hook |
| **Print less:** long commands go through `keelcode run -- <cmd>`, which shows a 15-line tail on success; on failure it shows the head, every error line and the tail, and keeps the full log in a file | `bash .agents/scripts/keelcode run` |
| **Write less:** results, not narration; diffs, not whole files | Core rules and the result block |
| **Remember less:** a 40-line `handoff.md` per task, rewritten at each phase end. The plugin's startup hook reloads it after `/clear`, compaction or a new session | `keelcode handoff`, plus the startup hook |
| **Delegate:** big searches go to sub-agents, which return only the answer | `keelcode-workflow` |

The line is drawn at correctness: no check is skipped and no failure is hidden to save tokens.

### Learning from past chats

The system gets better the more you use it:

- **Lessons are always loaded.** At every session start, the rules in `lessons.md` (in the memory folder, or `.agents/project/` in team mode) go straight into the AI's context, so a mistake corrected once stays corrected.
- **Past chats are mined.** `keelcode recall` reads this project's chat history from Claude Code (`~/.claude/projects/`) and Codex (`~/.codex/sessions/`), from the last 30 days. It finds your corrections ("no, …", "you forgot …", "that's not what I asked …") and the checks that failed, and writes a short digest to `recall.md` next to the lessons.
- **Automatic with the Claude Code plugin.** At each start the digest is refreshed. If you've corrected the AI in ways that aren't in `lessons.md` yet, it's asked to turn the repeated ones into one-line rules (via `keelcode-improve`) before working.

Everything stays on your machine. `recall.md` quotes you, so it's never committed (git-ignored in team mode). Turn it off with `keelcode recall off`.

### Learning mode (for students)

Turn it on with `bash .agents/scripts/keelcode learn on`, or just tell the AI "learning mode on". After every coding task the AI then adds a short **Learn** section: what it did and *why* (for example why the test came first, or what caused the bug), each new term explained in one line, and one thing to try yourself. Turn it off with `keelcode learn off`.

### Small and local models

The system works with smaller models (for example the Haiku/Flash/mini classes, or 7–32B open-weight models run locally), but they need more structure and fewer judgment calls. Four things make that work:

| Problem with small models | What KeelCode does |
| --- | --- |
| Lose the thread in long instructions | Every skill starts with a **Quick card**: at most 30 numbered lines with exact commands. The validator enforces the length, so cards stay short as skills evolve. |
| Misjudge task size | `--tier small` installs a compact `AGENTS.md` (~70 lines) with keyword rules for sizing ("touches login, payments, migrations… → High-risk") and a fixed skill order per size. |
| Invent commands or skim the repo | `keelcode discover --write` gathers the facts mechanically: manifests, package manager, suggested check commands, test folders, CI files, env var *names*, risky paths. The model copies them instead of guessing. |
| Claim success without proof | `keelcode verify` runs the checks, the test guard and the spec evidence, then prints `RESULT: PASS/FAIL` with the output. The model pastes it. The guards block the usual shortcuts (`.only`, skips, retries). |

Install:

```bash
~/keelcode/install.sh --target path/to/project --tier small --hooks
```

Tips that matter more for small models:

- **One phase per prompt.** "Do the keelcode-specify quick card for: …", then "Now keelcode-plan", then "Now keelcode-tdd for task 1". Small models do much better with one step at a time than with the whole cycle in one turn.
- **Give enough context.** 32k tokens or more is comfortable. The compact core is under 1k tokens; each skill's quick card adds well under 1k more.
- **Keep the hooks on.** `--hooks` and `--ci` catch what a small model forgets.
- **Mix models if you can.** Let the small model build and a stronger model run `keelcode-review`. Cold review is where a stronger model adds the most.
- **Run `keelcode discover --write` yourself** after big dependency changes, so the facts stay current even if the model forgets.

### Evals: proof that the AI follows it

`evals/` holds 14 realistic requests, for example a bug report, a typo, a plain question, a vague prompt, a feature, a design, a review request, a security check, a database rename, a slow algorithm, and a fix with learning mode on. Each has checks on what the AI actually did: which skill it used, whether it edited the test before the code, whether it ran the tests, and whether a spec file appeared. They run with Claude Code's `claude plugin eval`, which also runs each request without the plugin to show the difference. See [evals/README.md](evals/README.md).

## For maintainers

### Customising for a project

In zero-file mode the `.agents/project/` and `.agents/recipes/` files below live in the memory folder (`keelcode where`); `AGENTS.md` exists only in team mode.

| You want to… | Put it in |
| --- | --- |
| Add a project rule for every agent | `AGENTS.md`, **above** the managed block (*Project notes*) |
| Correct a fact about the project | `.agents/project/profile.md` |
| Change how the project is tested or run | `.agents/recipes/verify.md` and `.agents/recipes/checks.sh` |
| Add a project-specific skill | `.agents/skills/<your-name>/SKILL.md` (any name not starting with `keelcode-`) |
| Use your own spec/ADR locations | The profile's *Docs locations* — skills follow it |
| Improve a `keelcode-*` skill for everyone | Edit it here in the KeelCode repo, run `tests/run.sh`, reinstall |

### Maintaining this repo

**Adding a skill, a command or a guard, or releasing a version? Follow [CONTRIBUTING.md](CONTRIBUTING.md).** It has the checklist of every file to touch and `scripts/release.sh`, which sets the version everywhere.

```bash
tests/run.sh                                           # installer, guard, evidence, validator, plugin and eval-format tests
claude plugin eval . --tag smoke --runs 1 --ablation none --scaffold --allow-tools Edit Bash   # AI behaviour (needs login)
sh template/.agents/scripts/validate-skills.sh skills  # frontmatter, names, links, quick cards
bash scripts/release.sh --check                        # every version number matches
bash scripts/release.sh 3.2.0                          # release: set the version everywhere, date the changelog
claude plugin validate .                               # Claude Code plugin + marketplace manifests
```

Skill authoring rules: each `description` starts with what the skill does and when to use it (agents match on it, and some truncate it); keep `SKILL.md` focused and move long checklists and templates into `references/`; write instructions in terms of capabilities, never one vendor's tool names; test a skill change by running an agent on a real task with it.

## Licence

KeelCode is © 2026 Mark Operiano and released under the [MIT License](LICENSE): free to use, change and share, as long as the copyright notice stays.
