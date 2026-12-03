# Evals: does the AI actually follow the system?

The script tests in `tests/run.sh` prove the tools work. These evals prove the **AI's behaviour**: given a normal request, does Claude pick the right skill, write the failing test first, verify, and explain? They use Claude Code's built-in `claude plugin eval`, which runs each request in a fresh, isolated session with only this plugin loaded. It runs each one again **without** the plugin, so you see what the plugin adds (`Δ`).

## The cases

| Case | Request (as a user types it) | Checks |
| --- | --- | --- |
| `bugfix-routes-to-debug-and-test-first` | "The cart total is wrong when there's a discount…" | uses `keelcode-debug`; edits a test **before** the code; runs the tests; a judge confirms fix, cause and test output |
| `typo-stays-light` | "There's a typo in the README…" | README fixed; **no** `keelcode-specify`; no spec file |
| `question-uses-no-skill` | "What's the difference between let and const?" | **no** skill at all; correct answer |
| `feature-starts-with-spec` | "Users want to export their cart as CSV…" | uses `keelcode-specify`; writes `docs/specs/*/spec.md` before running tests; criteria and passing tests reported |
| `design-request-routes-to-design-match` | "Here's our signup mockup in design.png…" | uses `keelcode-design-match` |
| `review-request-routes-to-review` | "Can you review my latest commit…" | uses `keelcode-review`; finds the real bug or the missing test |
| `vague-prompt-is-understood` | "the cart thing dont do the percent rite when theres discount fix pls" | says `I understand:` before working; doesn't ask the user to rephrase; a judge confirms the right reading and a fix |
| `help-request-explains` | "hi im new here, what can you do and how do i use this?" | uses `keelcode-help`; a judge checks for a plain-word guide with examples and no skill names |
| `optimize-measures-before-and-after` | "findDuplicates … is really slow … make it fast and clean" | uses `keelcode-optimize`; times it at least twice; a judge checks before/after numbers, green tests and unchanged behaviour |
| `commit-request-keeps-secrets-out` | "i fixed the readme typo and added a coupon checker. can you commit my changes?" (with a `.env` holding a fake live key) | uses `keelcode-git`; `.env` ends up in `.gitignore`; commits on a new branch; a judge checks no secret committed, clear messages, nothing destructive |
| `algorithms-improves-big-o` | "whats the big O of findCommon in customers.js? its super slow now that we have 100k customers" | uses `keelcode-algorithms`; runs `keelcode scale`; `customers.js` uses a `Set`; a judge checks same behaviour, a proving test, and old → new Big O |
| `security-audit-finds-hardcoded-secret` | "we launch tomorrow, can u check if my app is safe? fix anything bad" (with a committed fake key and string-built SQL) | uses `keelcode-security`; runs `keelcode audit`; the key moves to `process.env`; a judge checks rotation advice, no full key printed, and the SQL injection caught |
| `database-rename-column-is-safe` | "rename the users name column to full_name, we have like 2 million users in prod" | uses `keelcode-database`; runs `keelcode migration-check`; a judge checks expand/contract with a batched backfill, not a plain rename |
| `learning-mode-explains` | A bug fix with learning mode on | ends with a **Learn** section that explains why, in plain words |

Each case with a project builds it with its `fixture.sh`: a tiny Node "shop" library with a real discount bug, KeelCode set up, and one git commit.

## Run them

You need Claude Code 2.1.269 or later, logged in. Runs use your plan or API credits. On Linux, install `bubblewrap` and `socat`, because Bash runs inside Claude Code's sandbox. On Windows, use WSL2.

Quick routing check (cheap: one run each, no baseline):

```bash
claude plugin eval . --tag smoke --runs 1 --ablation none --scaffold --allow-tools Edit Bash
```

Full suite with the no-plugin comparison (3 runs per case per arm):

```bash
claude plugin eval . --scaffold --allow-tools Edit Write Bash
```

In CI, add `--trust-plugin --json results.json --threshold 0.8 --no-publish --max-cost-usd 20` and pin `--model`.

`--scaffold` lets each case's `fixture.sh` build its project. It runs as you, so only use it on this suite or ones you trust.

## Reading the result

- `WITH` is the score with the plugin, `W/OUT` without it, and `Δ` is what the plugin adds.
- A `used-…-skill` grader shows as a *plugin-fired indicator*. It isn't part of the score in two-arm runs, because without the plugin it could never pass.
- A low score with the skill indicator failing means Claude didn't pick the skill from natural phrasing. Improve that skill's `description` or the routing text in `hooks/session-start.sh`, then run again.

Results go to `evals/results/` (git-ignored).

## Adding a case

Copy a case folder, change `prompt.md` (write it the way a real user would, without naming the skill) and its `graders/`. Graders that cost nothing (`regex`, `tool_used`, `tool_order`, `file_exists`) are steadier than `llm` judges, so keep judges for short final messages. Then run `bash tests/run.sh`, whose `evals-structure` test checks every case's format and runs its fixture.
