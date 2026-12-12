---
name: keelcode-setup
description: Learn a new project for KeelCode, writing nothing into it (team mode puts files in the repo). Use the first time in a project or when asked to set up KeelCode.
---

# Setup

## Quick card

Zero-file mode (the default: nothing is added to the user's project):

1. Find the KeelCode command: the startup context names it (`bash "<plugin>/template/.agents/scripts/keelcode"`). If it doesn't, the plugin root is two folders up from this skill's folder.
2. Run `<keelcode> discover --write`. It saves the project's facts, plus empty `profile.md` and `lessons.md`, in KeelCode's memory folder outside the project, and prints that folder.
3. Fill in `profile.md` in the memory folder from the facts, using `references/profile-template.md`: stack, commands (copied exactly), conventions (read 3 source files and their tests), architecture (trace one request), risky areas. Mark what you didn't confirm `(unverified)`. Details: `references/learning-the-project.md`.
4. Set up the checks with `keelcode-verify`: it fills `recipes/checks.sh` in the memory folder (`keelcode verify` creates it on first run).
5. Confirm nothing changed in the project: `git status --porcelain` must show no KeelCode files.
6. Tell the user in one line: "KeelCode learned this project; nothing was added to your folder." Then continue with their request.

Team mode (only when the user asks for KeelCode files in the repo, e.g. "set up KeelCode for my team"):

1. Tell the user what will be added: `AGENTS.md`, `CLAUDE.md` and an `.agents/` folder (scripts, project notes, checks), so teammates and CI get the same rules.
2. Run `bash "<plugin>/install.sh" --target . --plugin --hooks` (add `--agents codex` or `--agents gemini` for those agents, `--tier small` for small models, `--ci` for GitHub checks). `<plugin>` is `${CLAUDE_PLUGIN_ROOT}` in Claude Code and Codex, `${extensionPath}` in Gemini CLI. The output must end with `Done.`.
3. Do steps 3–4 above (profile in `.agents/project/`, checks in `.agents/recipes/checks.sh`), then suggest committing the new files.

Never: write KeelCode files into the project in zero-file mode, delete or overwrite the user's files, or run `--uninstall` or `keelcode clean` unless the user asked.

Details, reasons and examples for each step: [references/guide.md](references/guide.md). Open it only when a step is unclear.
