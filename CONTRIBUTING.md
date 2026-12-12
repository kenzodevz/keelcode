# Contributing to KeelCode

How to change KeelCode without breaking it. Every change follows the same loop: write or update a test, make the change, run `bash tests/run.sh`, then push. CI runs the same tests on Linux, macOS and Windows.

## Contents

- [Repository map](#repository-map)
- [Two modes](#two-modes)
- [Add a new skill](#add-a-new-skill)
- [Change an existing skill](#change-an-existing-skill)
- [Add a `keelcode` command](#add-a-keelcode-command)
- [Change a guard](#change-a-guard)
- [Release a new version](#release-a-new-version)
- [Rules that keep it working](#rules-that-keep-it-working)

## Repository map

| Path | What it is |
| --- | --- |
| `skills/keelcode-*/SKILL.md` | The skills. The installer copies them into projects; the plugins load them from here. `keelcode-setup` is plugin-only. |
| `skills/keelcode-*/references/` | Longer material a skill links to. Loaded only when needed, so it costs no tokens up front. |
| `hooks/session-start.sh` | Startup hook for Claude Code, Codex and Gemini CLI. Holds the routing rules that pick skills automatically, and in zero-file mode the core rules and the memory-folder paths. |
| `hooks/git-guard.sh` | Stops destructive git and database commands before they run. |
| `hooks/hooks.json` | One hook file shared by all three agents. |
| `template/AGENTS.md`, `template/AGENTS.small.md` | The rules block installed into each project (standard and small-model tiers). Also hold routing. |
| `template/.agents/scripts/keelcode` | The `keelcode` command (verify, audit, scale, status…). |
| `template/.agents/scripts/` | Helper scripts it uses (git-safety, recall, design-diff, validators). |
| `install.sh`, `install.ps1` | Project installer (and its Windows wrapper). |
| `agents/` | Review sub-agents for Claude Code. |
| `adapters/` | Git hooks and CI templates installed into projects. |
| `evals/` | Behaviour tests: does the AI follow the skills? Run with `claude plugin eval`. |
| `tests/run.sh` | The test suite. |
| `scripts/release.sh` | Sets the version everywhere and dates the changelog. |
| `.claude-plugin/`, `.codex-plugin/`, `gemini-extension.json` | Plugin manifests for each agent. |

## Two modes

- **Zero-file (plugin default):** nothing is written to the user's project. The hook gives the rules and paths; `keelcode` runs from the plugin folder; memory, checks and specs live in `~/.keelcode/projects/<project>/` (`$KEELCODE_HOME`).
- **Team:** `install.sh` (or "set up KeelCode for my team") puts `AGENTS.md`, `CLAUDE.md` and `.agents/` in the repo.

Skills keep writing paths like `.agents/project/lessons.md`; in zero-file mode the hook tells the agent they mean the memory folder. Any new `keelcode` command that writes data must use `$AGENTS_DIR`, never a path inside the project, and the `zero-file-mode` test must stay green (`git status` clean).

## Add a new skill

Use `keelcode-algorithms` or `keelcode-security` as a model. Tick every box; a skill missing from routing is never used automatically.

1. **Test first.** In `tests/run.sh`, add a test like `algorithms-skill-routing` that checks the files and routing below exist, and raise the two skill counts (`expected N skills`).
2. **`skills/keelcode-<name>/SKILL.md`:**
   - Front matter: `name` (same as the folder) and a `description` that says what it does and **when to use it**, with the words users actually type ("slow", "Big O", "is it safe"). The description decides when agents pick it.
   - A `## Quick card` within the first 12 lines of the body, 30 lines at most, as numbered steps a small model can follow. Name the verification step and the command that proves it.
   - A "Never:" line for the dangerous shortcuts.
   - Nothing after the card except one line pointing to `references/guide.md`. Reasons, examples, tables and templates go in `references/` (loaded only when needed).
3. **Routing, in four places** (keep the wording short):
   - `hooks/session-start.sh`: one line under the routes list.
   - `template/AGENTS.md`: one row in the skills table.
   - `template/AGENTS.small.md`: add to an existing route line. The managed block must stay at **70 lines or fewer**.
   - `skills/keelcode-workflow/SKILL.md`: one line in the routing step.
4. **Neighbours:** if another skill overlaps (optimize and algorithms, harden and security), add a one-line hand-off in each.
5. **Help and docs:** a row in `skills/keelcode-help/SKILL.md`, the skills table and a short section in `README.md` (plus the contents list), and a row in INSTALL.md's "what you can say" table.
6. **Eval:** `evals/<skill>-<behaviour>/` with `case.yaml`, `fixture.sh`, `prompt.md` (a realistic, messy prompt) and `graders/` (at least a `tool_used` grader for the skill and one for its command, plus an `llm` grader). Add a row to `evals/README.md`.
7. **Check:** `sh template/.agents/scripts/validate-skills.sh skills` and `bash tests/run.sh`.
8. **Changelog:** a line under `## Unreleased` in `CHANGELOG.md`.

## Change an existing skill

- Keep the Quick card within 30 lines; move detail into the body or `references/`.
- If you change a command name or output a skill mentions, update the skill, the tests and the README demo together.
- Re-read the description: does it still match what users type?

## Add a `keelcode` command

1. Test first in `tests/run.sh` (use `ae_rc "$R" <command>` and check `/tmp/keelcode-cli.log`).
2. Add a function in `template/.agents/scripts/keelcode`, a usage line in the comment block at the top (and raise the line count in `usage()`), and a `case` entry in the dispatcher.
3. Portable shell only: it must run on bash 3.2 (macOS), GNU and BSD tools, and Git Bash on Windows. No `sed -i`, `date -d`, `touch -d`, `readlink -f`, `grep -P` or `timeout` without a check that it exists. Use `pick_python` / `$PY` for Python, never a bare `python3`.
4. Document it in `skills/keelcode-help/SKILL.md` and the README command list.

## Change a guard

- `hooks/git-guard.sh`: add a pattern with `chk "<regex>" "<reason>"`. Add the command to the guard tests, plus a **safe** look-alike that must stay allowed (for example `rails db:migrate` next to `rails db:drop`).
- The guard always exits 0 and answers in each agent's format; test all three (`guard-per-agent-format`).
- `template/.agents/scripts/git-safety.sh`: write fake secrets in tests and fixtures split in two (`"sk_""live_…"`), so this repository never holds a string that looks real.

## Release a new version

While you work, write what changed under `## Unreleased` at the top of `CHANGELOG.md`. Then:

```bash
bash scripts/release.sh 2.9.0     # sets the version in all 6 places, turns "Unreleased" into "2.9.0 — today"
bash tests/run.sh
git add -A && git commit -m "chore: release v2.9.0" && git push
```

`bash scripts/release.sh --check` shows whether every version matches; the test suite runs it too. Use [semantic versioning](https://semver.org): a fix raises the last number (2.8.1), a new skill or command the middle (2.9.0), a change that breaks existing projects the first (3.0.0).

Users see the new version through `keelcode status`, and the plugins refresh each project's files on the next start.

## Rules that keep it working

- **Test first.** No change without a test that failed before it.
- **Size budgets** (the `token-budget` test enforces them): zero-file startup context ≤ 3,600 characters, each `SKILL.md` ≤ 3,000, each description ≤ 200 and all descriptions together ≤ 2,800, small-tier managed block ≤ 70 lines, quick cards ≤ 30 lines. Tokens spent here are spent in every session of every user. Before adding a skill, ask whether it can be a reference file in an existing one.
- **One source of truth:** skills live only in `skills/`; hooks only in `hooks/`. Don't copy them elsewhere.
- **Plain words.** Users include students and beginners. Short sentences, real examples, no jargon without a one-line explanation.
- **Commits:** [Conventional Commits](https://www.conventionalcommits.org) (`feat:`, `fix:`, `docs:`, `test:`, `chore:`).
- **Evals before big routing changes:** `claude plugin eval . --scaffold --allow-tools Edit Write Bash` (needs a Claude login).
