# Changelog

## 3.1.2 — 2026-12-18
- **README brought up to date:** zero-file mode explained first, all 16 skills listed (setup and help were missing), the 14 evals, `keelcode where` and `keelcode clean`, and where memory files live.
- **New logo:** a friendly terminal character, in `assets/logo.svg` (with a 512 px `assets/logo.png`), shown at the top of the README.

## 3.1.1 — 2026-12-12
- **`keelcode scale` is steadier on busy machines:** it keeps the fastest of the repeated runs instead of the middle one (noise only ever adds time), and the O(n²) band starts at a slope of 1.6. 16 of 16 repeated runs now classify correctly where 1 in 5 could slip before.
- **Faster commits: `keelcode verify` doesn't run the checks twice.** It remembers a fingerprint of the code at the last PASS (every tracked and new file, the `--base` and the check recipe). If nothing changed, it answers `RESULT: PASS (unchanged since the last PASS)` at once, so verifying and then committing the same code no longer re-runs the whole suite. Commits don't change the fingerprint; edits, new files, a changed recipe or a different `--base` do. Notes in `.agents/project/` don't count. A failure is never remembered, and `--force` always runs.

## 3.1.0 — 2026-12-12
- **About half the tokens per session and about 80% fewer per task.** Measured: every session (startup rules + skill descriptions) went from ~2,650 to ~1,380 tokens; the four skills a feature task loads (workflow, tdd, verify, git) from ~10,100 to ~1,780 tokens.
- **Quick-card-only skills.** Every `SKILL.md` now holds just its steps; the reasons, examples and checklists moved to `references/guide.md`, which the agent opens only when a step is unclear. The test-first rule and "I understand:" stay in the cards.
- **21 → 16 skills.** Merged as reference files: `keelcode-discover` into `keelcode-setup`, `keelcode-harden` into `keelcode-review` (hardening pass), `keelcode-spike` into `keelcode-plan`, `keelcode-lean` and `keelcode-document` into `keelcode-workflow`. Routing, AGENTS templates, docs and examples follow; the installer removes the old skills from team-mode projects.
- **Shorter descriptions** (5,694 → 2,380 characters for all skills) and a **tighter startup text** (4,919 → 3,145 characters) with the same rules and routes.
- **`token-budget` test** keeps it that way: startup ≤ 3,600 characters, each `SKILL.md` ≤ 3,000, each description ≤ 200, all descriptions ≤ 2,800.

## 3.0.0 — 2026-12-12
- **Zero-file mode is the default for the Claude Code, Codex and Gemini CLI plugins: KeelCode adds no files to your project.** The startup hook now gives the core rules (read first, smallest change, failing test first, prove it, report honestly, never destroy) and the paths every session; the `keelcode` commands run from the plugin folder; and the project's memory (profile, lessons, handoff, recall, learning mode, checks, specs, benchmarks) lives in `~/.keelcode/projects/<project>/` (`KEELCODE_HOME` moves it). Skills, routing and guards work exactly as before. A test checks that `git status` stays clean through setup, verify, specs, handoff, learning mode and benchmarks.
- **Team mode** keeps the old behaviour for teams that want the rules in the repo: say "set up KeelCode for my team", or use `install.sh` (still the way for Cursor, Copilot and other agents without plugin hooks).
- **`keelcode clean`** moves an existing project to zero-file mode: it copies `.agents/project/` and a configured `checks.sh` to the memory folder, then removes only what KeelCode added (managed blocks, starter `AGENTS.md`/`CLAUDE.md`, scripts, its `.gitignore` and `.gitattributes` lines). Your own text, code and `docs/specs/` stay. **`keelcode where`** prints the memory folder.
- `keelcode-setup` rewritten for the two modes; `keelcode status` shows the mode.
- Breaking: plugin users no longer get `AGENTS.md` and `.agents/` in new projects. Teammates without the plugin need team mode to share the rules.
- Tests: the past-chats fixtures now use dates relative to today instead of fixed November dates.

## 2.8.1 — 2026-12-04
- **`scripts/release.sh`:** one command sets the version in all six places (three plugin manifests, `install.sh`, both AGENTS markers) and turns `## Unreleased` in the changelog into the dated version. `--check` reports any mismatch; the test suite runs it, so `install.sh` can no longer fall out of step.
- **`CONTRIBUTING.md`:** a repository map and step-by-step checklists for adding a skill (files, four routing places, eval, docs), adding a `keelcode` command portably, changing a guard, and releasing.

## 2.8.0 — 2026-12-04
- **`keelcode-algorithms` skill:** data structures and algorithms done properly. It reads the input size to set the Big O target, writes a brute-force version first and keeps it as a test oracle, matches the problem to a pattern, picks the structure by the cost of the operations it needs, proves the faster version with a differential test on random inputs, and states time and space Big O with a reason. When you're practicing (interviews, homework), it gives one hint at a time instead of the answer.
- References: `patterns.md` (16 problem patterns with clues and templates: sliding window, binary search on the answer, BFS, DP, union-find, heaps, and common traps) and `complexity.md` (input size → Big O target, data structure costs, built-ins for Python, JavaScript, Java, C++ and Go, sorting and graph algorithms).
- **`keelcode scale`:** times a command at doubling input sizes (`{n}` marks the size), subtracts start-up time, fits the log-log slope and reports the growth, e.g. `Growth: O(n²) (slope 1.96)`, with a prediction for 10× the input. It stops early before a step would blow the time budget.
- `keelcode-optimize` hands algorithmic hotspots to `keelcode-algorithms`. New eval `algorithms-improves-big-o`.

## 2.7.0 — 2026-12-03
- **Projects refresh themselves after an update.** When the plugin or extension is newer than a project's KeelCode files (`.agents/.keelcode-version`), the startup hook tells the AI to re-run `keelcode-setup` before the first code change. Notes, lessons, profile and code are kept.
- **"Updating" sections** in the README and INSTALL.md with the update commands for Claude Code, Codex, Gemini CLI and script installs. `keelcode status` points there when a new version is out.
- README organized with a quick start and a table of contents.

## 2.6.0 — 2026-12-03
- **`keelcode-security` skill:** a security check in plain words. It runs the audit, handles leaked secrets (remove, move to env, rotate), maps the attack surface with a ten-minute threat model (`references/threat-model.md`), walks the OWASP Top 10 as a checklist, proves each real finding with a failing attack test before fixing it, and reports with severities.
- **`keelcode audit`:** scans every tracked file for secrets and key files (`git-safety.sh --all`, new), runs the stack's dependency auditor when present (npm, pnpm, pip-audit, cargo audit, govulncheck, bundle-audit, composer), and lists risky code lines to review (eval, innerHTML, shell=True, verify=False, string-built SQL, wide CORS, debug mode, weak hashes). Fails on secrets and on reported vulnerabilities.
- **`keelcode-database` skill:** safe schema changes with expand/contract, batched resumable backfills, concurrent index builds, slow-query fixes with `EXPLAIN`, N+1 detection, backups and tested rollbacks, plus a command table for Prisma, Django, Rails, Laravel, Alembic, Drizzle and Knex.
- **`keelcode migration-check`:** flags drops, truncates, type changes, renames, `SET NOT NULL`, `DELETE` without `WHERE` and the ORM equivalents (Django, Rails, Laravel/Knex, Alembic) in changed or all migration files, and warns on index builds that lock.
- **Database guard:** the command guard now also stops `prisma migrate reset`, `db push --force-reset`/`--accept-data-loss`, `rails db:drop/reset`, `artisan migrate:fresh`/`db:wipe`, `manage.py flush`, `dropdb`, `supabase db reset`, and `DROP`/`TRUNCATE`/`FLUSHALL`/`dropDatabase()` or `DELETE`/`UPDATE` without `WHERE` sent through a database client.
- **Automatic mode for Codex and Gemini CLI.** The repository is also a Codex plugin (`.codex-plugin/plugin.json`) and a Gemini CLI extension (`gemini-extension.json`). All three agents share `hooks/hooks.json`: the startup hook now prints the JSON each agent expects, and the guard answers in each agent's format (Claude Code asks; Codex and Gemini block and tell the agent to ask you).
- **Windows:** `install.ps1` finds Git Bash and runs the installer; `.gitattributes` keeps scripts on LF line endings (also added to each project); the Microsoft Store `python3` stub is skipped in favour of `python` or `py -3`.
- **Update notice:** the installer records the version in `.agents/.keelcode-version`, and `keelcode status` says when a newer release is out (checked at most once a day; `KEELCODE_NO_UPDATE_CHECK=1` turns it off).
- **CI for KeelCode itself:** the full test suite on Linux, macOS and Windows, plus `claude plugin validate` and `gemini extensions validate`. Actions are pinned to commit SHAs (the project CI template too). Tests no longer use GNU-only `touch -d`.
- **`keelcode-ship` merged into `keelcode-git`** (its "Shipping jobs" section). The installer removes the old skill on upgrade.
- New evals `security-audit-finds-hardcoded-secret` and `database-rename-column-is-safe`.

## 2.5.0 — 2026-12-02
- **`keelcode-git` skill:** Git and GitHub engineering. Covers branches and naming, atomic commits with Conventional Commits, safe syncing (rebase only unshared work, `--force-with-lease`), pull requests and reviews, merge-conflict resolution (including lock files and behaviour conflicts), SemVer releases and changelogs, hotfixes, CI/CD, and repository security. The playbook has branching strategies, `.gitignore` by stack, PR and review templates, a GitHub Actions template, a security checklist and safe recovery commands (`reflog`).
- **Destructive-command guard** (`hooks/git-guard.sh`, a Claude Code PreToolUse hook): asks the user before force-push, `reset --hard`, `clean -f`, discarding all changes, `branch -D`, `stash drop`/`clear`, `--no-verify`, history rewrites, tag deletion and `rm -rf .git`, naming the risk and a safer alternative.
- **`git-safety.sh`:** blocks secrets, `.env` and key files, conflict markers and files over 10 MB. Runs in the pre-commit hook (`--hooks`) and the CI template (`--ci`); `keelcode-allow:` marks a reviewed exception on a line.
- **`keelcode repo-check`:** reports branch and upstream, work on the default branch, `.gitignore` gaps, tracked secret files, large files and commit-style consistency.
- Stronger git rules in both core tiers. Routing for git requests in the startup hook, `keelcode-workflow` and `keelcode-ship`.
- New eval `commit-request-keeps-secrets-out`. Fixed "uses the KeelCode" wording left over from the rename.

## 2.4.0 — 2026-12-02
- **`keelcode-optimize` skill:** makes code faster, smoother and more maintainable. It sets a goal, locks in behaviour with tests, measures before, finds the hotspot, changes one thing at a time, tidies with a maintainability checklist, and reports before → after. The playbook covers web, backend, mobile and desktop, data scripts and memory. It's routed automatically for "slow", "laggy", "optimize", "clean up" and "refactor".
- **`keelcode bench`:** times a command (median of N runs after a warm-up). With `--name`, the first run is the baseline and later runs print `before X ms -> now Y ms: Z% faster`. Results stay git-ignored in `.agents/project/bench/`.
- New eval `optimize-measures-before-and-after`, with a real O(n²) function.

## 2.3.0 — 2026-12-01
- **`keelcode-tdd` rewritten in original words**, with new examples: a percentage discount, a password made only of spaces, and table-driven Go. The behaviour and rules are unchanged: failing test first, least code to pass, full suite, tidy only while green, the fixed exceptions, the excuse table, stop signs, a done checklist and the result format. `references/writing-good-tests.md` was rewritten the same way. KeelCode is now entirely original work under its own MIT licence, so the third-party notice files are removed.

## 2.2.1 — 2026-12-01
- Added `LICENSE`: MIT, © 2026 Mark Operiano. The author is set in `plugin.json` and `marketplace.json`, and credited in the README and INSTALL.

## 2.2.0 — 2026-12-01
- **Help for new users.** The `keelcode-help` skill answers "help", "what can you do?" or "how do I use this?" in plain words, with examples for this project and its status. It's routed automatically by the startup hook and the core rules.
- **`keelcode help`** is now a friendly guide; the full technical list moved to `keelcode commands`.
- **`keelcode status`** shows whether the project is set up, whether the profile and checks are ready, the last check result, the number of lessons, learning mode, past-chat learning, a handoff note if one exists, and the next step. `keelcode verify` now saves its result to `.agents/project/last-verify.txt` (git-ignored).
- New eval `help-request-explains`.

## 2.1.0 — 2026-12-01
- **Renamed to KeelCode.** Plugin and marketplace `keelcode`, skills `keelcode-*`, helper `bash .agents/scripts/keelcode <command>`, markers `<!-- keelcode:begin -->`, opt-out `.keelcode-off`, guard exception `keelcode-allow:`, CI file `keelcode-guards.yml`.
- Upgrading from Keel 2.0 (`keel-*`) or 1.x (`ae-*`) is automatic. Old blocks, skills, agents, scripts and adapter files are replaced, and project notes are kept. `.keel-off`, `.aes-off`, `keel-allow:` and `ae-allow:` still work.

## 2.0.0 — 2026-12-01
- **Renamed to Keel.** Plugin `keel`, marketplace `keel`, skills `keel-*`, helper `bash .agents/scripts/keel <command>`, markers `<!-- keel:begin -->`, opt-out file `.keel-off`, guard exception `keel-allow:`, CI file `keel-guards.yml`.
- **Upgrading from 1.x** happens automatically: re-running the installer, or `keel-setup`, replaces old `ae:begin` blocks, removes old `ae-*` skills, agents and the `ae` script and adapter files, and keeps project notes. The old `.aes-off` and `ae-allow:` are still honoured.

## 1.9.0 — 2026-12-01
- **Understands messy prompts.** Every work request starts with a one-line `I understand: …`, using the project context and past corrections to resolve typos and vague words, plus an optional `Recommendation: …` offered as a choice, not extra scope. The AI asks only when two readings would build different things and a wrong guess is costly, with 2–3 options and its pick first. In learning mode it also shows "a clearer way to ask". Covered in both core tiers, the startup hook and `keel-workflow` intake.
- New eval `vague-prompt-is-understood`, with a typo-filled request.

## 1.8.0 — 2026-12-01
- **Learning from past chats.** `keel recall` reads this project's Claude Code and Codex chat history (last 30 days, on this machine only) and writes `.agents/project/recall.md` (git-ignored): the user's corrections, failed checks and recent requests.
- The startup hook now loads the rules in `lessons.md` into every session, and refreshes the recall digest (about 50 ms). When there are corrections not yet in the lessons, it asks the AI to turn the repeated ones into rules through `keel-improve`.
- `keel-improve` gains step 0 (recall). Opt out with `keel recall off`. The installer git-ignores `recall.md`.

## 1.7.0 — 2026-12-01
- **Evals** (`evals/`): 7 cases for `claude plugin eval` that test the AI's behaviour, not just the scripts: routing (bug → keel-debug, typo → no spec, question → no skill, feature → spec first, design → keel-design-match, review → keel-review), test-before-code ordering, verification, and learning mode. Fixtures build a small Node project with a real bug. The suite loads and its fixture runs inside the eval harness; a scored run needs a Claude login.
- **Learning mode**: `keel learn on|off|status`. When on, every coding task ends with a short plain-word **Learn** section. Covered in both core tiers and the startup hook.

## 1.6.0 — 2026-12-01
- **`keel-design-match` skill.** Rebuilds a design from an image, a Figma frame or the user's own page, then screenshots, pixel-compares and fixes until the match reaches 98% or more. Includes a rights check: third-party brands get a layout-only rebuild with the user's own content.
- **`keel shot`**: full-page Playwright screenshots, falling back to an installed Chrome when no Playwright browser is downloaded.
- **`keel design-diff`**: match %, size check, worst regions, a diff image and a side-by-side image. Exit 0 only when the match reaches the threshold and the sizes are equal.
- Routed automatically by the startup hook, `AGENTS.md` and `keel-workflow`.

## 1.5.0 — 2026-12-01
- **Token saving.** New `keel-lean` skill and *Token habits* in both core tiers and the startup hook: search before reading, read only the needed lines, never re-read edited files, cap output, write concise replies, and delegate big searches.
- **`keel run -- <cmd>`** keeps the full log in a file and prints a 15-line tail on success. On failure it prints the head, every error line and the last 120 lines, and passes through the exit code.
- **`keel handoff`**: a 40-line task memory (`.agents/project/handoff.md`). The plugin's startup hook reloads it when it changed in the last 24 h, so compacted or new sessions continue without re-reading history.
- Evidence rule clarified: failures are never hidden (each failing test and its error in full, plus the log path for very long logs).

## 1.4.0 — 2026-12-01
- **Automatic skill routing.** The plugin's SessionStart hook (startup, resume, `/clear`, compaction) gives Claude the sizing rules and the skill order, so users write normal prompts and never type skill names. In a project that isn't set up, Claude runs `keel-setup` before the first code change, and `keel-discover` while the profile is still a placeholder. Opt out per project with `.keel-off`.
- Tested with the hook script run directly. `claude plugin validate .` passes. A live session test was not possible in the build environment (no login).

## 1.3.0 — 2026-12-01
- **Claude Code plugin.** The repo is now also a plugin and a marketplace (`.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`). Install once with `/plugin install keel --marketplace <owner>/<repo>`, and the skills and review agents work in every project. `claude plugin validate .` passes, and a local install succeeded.
- **`keel-setup` skill** (plugin only) adds the per-project parts by running `install.sh --plugin`.
- **`install.sh --plugin`** writes `AGENTS.md`, `CLAUDE.md` and `.agents/` (scripts, notes, checks) without copying skills or agents.
- Skills moved from `template/.agents/skills/` to `skills/`, and agents from `adapters/claude/agents/` to `agents/`. One source serves both the plugin and the installer.
- `validate-skills.sh` passes when a project has no `.agents/skills` folder (skills come from a plugin).

## 1.2.0 — 2026-12-01
- **Small-model support.** Every skill starts with a Quick card (≤30 numbered lines with exact commands); `validate-skills.sh` enforces it.
- **`--tier small`** installs a compact, strictly step-by-step `AGENTS.md` (~60 lines) with keyword-based sizing and a fixed skill order per size.
- **`keel` helper CLI**: `keel discover --write` (deterministic project facts → `.agents/project/facts.md`), `keel spec new` (spec + plan scaffold), `keel verify` (checks + guard + evidence with a ready-to-paste result; detects the base branch on its own).
- `guard-tests.sh --worktree` checks uncommitted changes.

## 1.1.0 — 2026-12-01
- **Guards.** `guard-tests.sh` blocks focused, skipped, retried and slowed tests (pre-commit and CI); `check-evidence.sh` fails when an Implemented spec's acceptance criterion has no test named `<id>:AC-n`; `recipes/checks.sh` is the one check command agents and CI share.
- **Installer.** `--hooks` (pre-commit hook, never replaces an existing one) and `--ci` (`.github/workflows/keel-guards.yml`, created once). Uninstall removes them only if unchanged.
- **Quick and full modes** in `AGENTS.md` and `keel-workflow`. Quick never lowers a high-risk task or skips test-first, the check run or evidence.
- Acceptance criteria are referenced in tests as `<spec-id>:AC-n`; `(manual)` rows are exempt from the evidence check.

## 1.0.0 — 2026-12-01
- First release: universal core (`AGENTS.md`), 13 `keel-*` skills, adapters for Claude Code, Codex, Gemini CLI, Cursor, Copilot, Windsurf, Cline, Aider; installer with tests.
