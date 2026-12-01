---
name: keelcode-verify
description: Prove a change works by running the project's full check ladder (install, lint, typecheck, tests, build, UI walk-through) in an isolated environment, and maintain the project's verification recipe. Use before calling any change done, when the recipe is missing or fails, or when the way the project runs has changed.
---

# Verify

## Quick card

1. Open `.agents/recipes/checks.sh`. Does it say `CONFIGURED=0`?
   - Fill in the `step` lines from the *Suggested check commands* in `.agents/project/facts.md` (run `bash .agents/scripts/keelcode discover --write` if that file is missing).
   - Run each command once to confirm it works.
   - Set `CONFIGURED=1`.
2. Run `bash .agents/scripts/keelcode verify`. It runs the checks, the test guard and the spec evidence.
3. `RESULT: FAIL`? Fix the cause, then run it again.
4. Is a failure also red on the base branch? Check out the base, run the same check, and report the failure as pre-existing.
5. Changed something a user sees? Run the app and capture screenshots or video (see *Driving the app* below).
6. Paste the whole `keelcode verify` output into your result.

Never: skip, delete, `.only`, retry or slow down a test; use the user's real data, ports or accounts.

The rest of this file explains each step. Read the part you need when a step is unclear.

Every project runs differently, so each project gets its own verification recipe, built by the agent that verifies it. This skill is the standard that environment must meet and the recipe format it's written down in. Build it once, reuse it on every later run, and fix it when it breaks.

## Find the recipe first

The recipe lives at `.agents/recipes/verify.md` (one per repo; a monorepo may add `.agents/recipes/verify-<package>.md`).

- **It exists:** follow it. If a step fails because the project changed (a new command, port or env var), fix the recipe in this run and say so in the result.
- **It's missing:** build the environment as below, then write the recipe using [references/recipe-template.md](references/recipe-template.md). The profile (`keelcode-discover`) gives you the commands to start from.

## The check ladder

Rungs 1–7 live in **`.agents/recipes/checks.sh`**: one script that agents run here and CI runs in `.github/workflows/keelcode-guards.yml`, so both mean the same thing by "verified". On first run it is the installer's placeholder: fill in the rungs from the profile, run it, and set `CONFIGURED=1`. When a rung's command changes, change it there and in the recipe together.

Run in this order; stop climbing at the first failure you caused and fix it.

| # | Check | Skip only when |
| --- | --- | --- |
| 1 | Install (clean, from the lock file) | never |
| 2 | Format check | project has no formatter |
| 3 | Lint | project has no linter |
| 4 | Typecheck / compile | dynamic language with no type checker |
| 5 | Unit + integration tests — **every** suite the repo has | never (no tests at all → say so under Not covered) |
| 6 | Build / package | library or script with no build step |
| 7 | Security scan the project already uses (`npm audit`, `pip-audit`, `cargo audit`, `govulncheck`, …) | project uses none; then report it under Gaps once |
| 8 | Run the app and walk through every changed screen or command | the diff changes nothing a user or caller sees |
| 9 | Spec check: `bash .agents/scripts/check-evidence.sh` (each AC of an Implemented spec has a test named `<id>:AC-n`), plus the manual QA steps for `(manual)` ACs | no spec (small/trivial) |
| 10 | Test guard: `bash .agents/scripts/guard-tests.sh --base <base>` (no focused, skipped, retried or slowed tests in the change) | never |

`npm test` may not be all of them: check package scripts, CI config and test folders. **CI config is the ground truth** for what must pass.

## What the environment must do

1. Run the project's own checks (the ladder above).
2. Start the app, and walk through every changed screen it can reach with a script. Screens behind sign-in stay Not covered until test logins work.
3. Record every UI walk-through on video when the tooling allows, with a visible cursor moving at a pace a person can follow. Screenshots at minimum.
4. Stay isolated.
5. Leave nothing behind.

## Isolation

- **Code:** a fresh clone or worktree of the branch when you can, never the user's working copy with uncommitted work in it.
- **Files:** scripts, videos and temp data go in a scratch folder outside the repo (`SCRATCH=$(mktemp -d)`). Nothing gets added to the repo except the recipe.
- **App state:** a new browser context per run, or a throwaway data folder and home folder for desktop apps, a throwaway database (container, in-memory, or a uniquely named schema) for services. Never the user's real app data: don't run its programs or venvs, and don't write to it. Copy real data you need into the scratch folder first.
- **Ports:** one fixed port per project, written in the recipe. If it's taken, stop and report. Never kill a process you didn't start. Never use the project's usual dev or QA ports (the profile lists them) or common defaults (3000, 5173, 8000, 8080).
- **Secrets:** only through the project's secret manager, or values a human provides. Never read `.env` files or print their values. Never create secrets or accounts. A missing secret, or a login the deployment rejects, goes in the result under Not covered.
- **Backend:** isolate it where the project allows. Where it can't be isolated (a shared dev deployment), write that in the recipe, list the commands that would write to it as off limits, and say "backend shared" in every result.

## Driving the app

| Project                         | Driver                                                                 | Evidence                                   |
| ------------------------------- | ---------------------------------------------------------------------- | ------------------------------------------ |
| Web                             | Playwright (or the project's own e2e tool: Cypress, WebdriverIO, …)    | `recordVideo` on the context, screenshots  |
| Electron                        | Playwright `_electron.launch`                                          | `recordVideo` in the launch options        |
| Mobile                          | The project's tool (Detox, Maestro, XCUITest, Espresso) on a simulator | Screen recording                           |
| HTTP API / service              | `curl`/HTTP client against the running service, or the project's API tests | Request + response pasted              |
| No screen (CLI, library)        | The commands themselves                                                | None. Paste the output.                    |
| Anything you can't reach        | Nothing. List it under Not covered.                                    | None                                       |

Use the project's own e2e tooling if it has one. Otherwise install Playwright into the scratch folder, not the repo. Close browsers in a `finally` block, so a failed run still writes its video. Your agent has a browser tool instead? Use it, and save screenshots as evidence.

## Build the recipe

1. Learn how the project runs from the profile, README, package scripts, CI config, Docker files, and the names in `.env.example`.
2. Run each step in a fresh clone, in order, and time it. Keep only the steps you saw work.
3. Find everything that isn't isolated: shared backends, real data folders, fixed ports, the secrets the app needs. Isolate each one, or write down why it can't be.
4. Write a smoke script that starts the app, signs in if the project has a test login, screenshots, and records video.
5. Run it twice. The second run must pass with nothing left over from the first.
6. Write the recipe. **Verified** means you ran it. Mark everything you didn't run as unverified.

## A verification run

Run the checks in order. Paste each command and its output as printed. Long passing output may be trimmed. Failures are never hidden: each failing test and its error in full, plus the full-log path when the log is very long (`keelcode run` prints exactly that).

- No evidence for a walk-through the environment can reach means the UI check failed. A screen it can't reach (sign-in rejected, missing data or models) goes under Not covered with the reason, and isn't a failure.
- Time box: 30 minutes for the whole run, unless the recipe gives one. Run each check on the smallest input that exercises the change, not a whole dataset or recording. On a re-verification the full suite still runs, but only the earlier findings and what the fix changed are measured again. A check that won't fit goes under Not covered with its estimated time.
- Video has no sound. Check audio by measuring it (for example the level of an exported file over the changed stretch) and paste the numbers.
- A red check that also fails on the base branch gets reported by name as pre-existing. It isn't this change's failure. Prove it: run the same check on the base.
- Never skip, delete or `.only` a test, weaken an assertion, raise a timeout, or mark a test flaky to get green.

## Result

```
Recipe: <path> (followed | fixed: <what> | new)
Install / Format / Lint / Typecheck / Tests / Build / Security / UI / Evidence / Guard: pass | fail | n/a, with counts
Spec: AC-1 ✓ <check> · AC-2 ✓ <check> · AC-3 manual: <steps>
Evidence: <every video/screenshot path>
Not covered: <screens behind sign-in, untestable platforms, with reason>
Backend: isolated | shared (<which>)
Pre-existing failures: <names, or none>
<command and output for each check>
```
