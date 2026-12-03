---
name: keelcode-setup
description: Set up the current project for the KeelCode plugin or extension in Claude Code, Codex or Gemini CLI (AGENTS.md, CLAUDE.md, helper scripts, project notes, test guard). Use once per project, when the user asks to set up or install KeelCode, or when a keelcode- skill needs .agents/scripts but the project has no .agents folder.
---

# Setup (Claude Code plugin)

## Quick card

1. Check you are in the project's top folder: `git rev-parse --show-toplevel` (or `pwd` if it is not a git repo). Work from that folder.
2. Tell the user in one line what will be added: `AGENTS.md`, `CLAUDE.md`, and the `.agents/` folder (helper scripts, project notes, checks). Their own files and code are kept.
3. Run the installer that ships with this plugin:
   `bash "${CLAUDE_PLUGIN_ROOT}/install.sh" --target . --plugin --hooks`
   - The user uses a small or local model? Add `--tier small`.
   - The user wants GitHub checks? Add `--ci`.
   - Codex: add `--agents codex`. Gemini CLI: add `--agents gemini`, and use `${extensionPath}` if `${CLAUDE_PLUGIN_ROOT}` is empty.
   - Path still empty? The plugin root is two folders up from this skill's own folder (`<this skill folder>/../..`). Use that path instead.
4. Read the output. It must end with `Done.`. Report any line that starts with `!`.
5. Continue with the `keelcode-discover` skill, then `keelcode-verify`, so the project gets its profile and `checks.sh`.
6. Tell the user to commit the new files: `git add -A && git commit -m "Add KeelCode"`.

Never: delete or overwrite the user's files, or run the installer with `--uninstall` unless the user asked for it.

The rest of this file explains each step. Read the part you need when a step is unclear.

## What gets added, and why

The plugin gives Claude Code the skills and the review agents everywhere. Some things must live **in each project** because they describe that project or run in its git hooks and CI:

| Added | Purpose |
| --- | --- |
| `AGENTS.md` (managed block) | The core rules, also read by Codex, Gemini CLI, Cursor and other agents |
| `CLAUDE.md` (managed block) | Imports `AGENTS.md` into Claude Code |
| `.agents/scripts/` | `keelcode` helper (`discover`, `spec new`, `verify`), test guard, evidence check |
| `.agents/project/` | `profile.md`, `lessons.md`, and later `facts.md` |
| `.agents/recipes/checks.sh` | The project's check ladder, shared by agents and CI |
| `.git/hooks/pre-commit` (with `--hooks`) | Blocks focused, skipped, retried or slowed tests. An existing hook is never replaced. |

Existing `AGENTS.md` and `CLAUDE.md` files keep their text: the installer adds a block between `<!-- keelcode:begin -->` and `<!-- keelcode:end -->` and replaces only that block on later runs.

## Teammates using other agents

If teammates use Codex, Gemini CLI or Cursor, they need the skills inside the project too. Run instead:
`bash "${CLAUDE_PLUGIN_ROOT}/install.sh" --target . --hooks`
This copies the skills to `.agents/skills/` and links them for Claude Code as well.

## Updating and removing

- After the plugin updates, run step 3 again. It refreshes scripts and the managed blocks, and keeps the project notes.
- To remove: `bash "${CLAUDE_PLUGIN_ROOT}/install.sh" --target . --uninstall`. The project notes are kept.
