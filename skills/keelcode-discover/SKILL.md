---
name: keelcode-discover
description: Analyze a codebase's stack, structure, architecture, commands and conventions and write the project profile. Use when entering a repo for the first time, when .agents/project/profile.md is missing or stale, or before changing an unfamiliar area.
---

# Discover

## Quick card

1. Run `bash .agents/scripts/keelcode discover --write`. It writes `.agents/project/facts.md`.
2. Open `references/profile-template.md`.
3. Fill `.agents/project/profile.md` from the facts. Copy commands exactly as they appear in the facts.
4. Open 3 source files and their tests in the area you will change. Write what you see under *Conventions*: naming, errors, test style.
5. Trace one request from its entry point through the layers. Write 3–6 lines under *Architecture*.
6. Mark anything you did not confirm with `(unverified)`.
7. Write the date and `git rev-parse --short HEAD` on the *Verified* line.

Done when: `profile.md` has no `<...>` placeholders left in Stack, Commands and Conventions.
Never: read `.env` values, run deploy or migrate commands, or guess a command you did not see.

The rest of this file explains each step. Read the part you need when a step is unclear.

Learn the project once, write it down, and let every later task start from facts instead of guesses. The output is `.agents/project/profile.md`, in the shape of [references/profile-template.md](references/profile-template.md).

## When

- Profile missing, or still the installer's placeholder.
- Profile's `Verified` commit is far behind, or a dependency file, build config or CI config changed since.
- The task touches a directory the profile's Map doesn't describe: run a **scoped** discovery of that area and add a section.

## Steps

Read, don't guess. Every line in the profile must come from a file you opened or a command you ran.

1. **Inventory.** List the top two levels of the tree (excluding `node_modules`, `.git`, `vendor`, build output). Note monorepo/workspace layout.
2. **Stack.** Read the manifest and lock files that exist (`package.json`, `pyproject.toml`, `requirements*.txt`, `go.mod`, `Cargo.toml`, `pom.xml`, `build.gradle*`, `*.csproj`, `Gemfile`, `composer.json`, `mix.exs`, `pubspec.yaml`, …). Record languages, runtime versions (`.nvmrc`, `.python-version`, `.tool-versions`, `engines`), frameworks, database and ORM, test frameworks, package manager (from the lock file, not your preference).
3. **Commands.** From scripts, `Makefile`, `justfile`, `Taskfile`, CI config (`.github/workflows`, `.gitlab-ci.yml`, …), `Dockerfile`/`compose`, README: how to install, build, lint, format, typecheck, run each test suite, run the app. CI is the ground truth for what must pass. Don't run them yet; `keelcode-verify` will, and will record timings.
4. **Architecture.** Find the entry points and follow one request or command through the layers. Name the modules and what each owns, where boundaries are (API, DB, queue, external services), and how data flows. Keep it to what a newcomer needs.
5. **Conventions.** Read 3–5 representative files in the area you'll change and their tests. Record: naming, file layout, error handling, logging, dependency injection, state management, test style (unit vs integration, fixtures, mocking library), formatting and lint configs, commit message style (`git log --oneline -20`), branch naming.
6. **Environment and risk.** Names in `.env.example` (never values), external services, shared backends, data folders, ports used, anything that writes to shared systems. Mark security-sensitive areas (auth, payments, PII, crypto, permissions) and fragile areas (no tests, frequent bug fixes in `git log`, TODO/FIXME clusters).
7. **Docs and decisions.** Where specs, ADRs, API docs and changelogs live, if anywhere. If the project already has a convention, it overrides the KeelCode default paths.
8. **Write the profile.** Use the template. Mark anything you inferred but didn't confirm as `(unverified)`. Put the date and `git rev-parse --short HEAD` at the top.

Time box: 15 minutes for a full discovery, 5 for a scoped one. Large repo? Profile the areas the task needs and list the rest under *Not yet profiled*.

## Adapting to what you find

The profile drives decisions; don't import habits from other stacks.

- Use the project's package manager, test runner and assertion style, even if you'd pick another.
- No tests at all? Say so in the profile. `keelcode-tdd` still applies: the first task adds the runner the ecosystem standard suggests, as its own small, reviewed change.
- No linter or typechecker? Don't add one uninvited; note it under *Gaps* for the human to decide.
- Conflicting conventions (old and new style)? Follow the style of the newest code in the same module and note the split.

## Result

```
Profile: .agents/project/profile.md (new | updated: <sections>)
Stack: <one line>
Verify with: <the commands the next step will run>
Risk areas: <list>
Gaps: <missing tests, lint, types, docs — or none>
```
