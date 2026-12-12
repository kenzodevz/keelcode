---
name: keelcode-setup
description: Get a project ready for the KeelCode plugin or extension in Claude Code, Codex or Gemini CLI. By default it writes nothing into the project; it learns the project and keeps the memory outside. Use the first time KeelCode meets a project, when the user asks to set up KeelCode, or (team mode) when they want KeelCode's files in the repo for teammates.
---

# Setup

## Quick card

Zero-file mode (the default: nothing is added to the user's project):

1. Find the KeelCode command: the startup context names it (`bash "<plugin>/template/.agents/scripts/keelcode"`). If it doesn't, the plugin root is two folders up from this skill's folder.
2. Run `<keelcode> discover --write`. It saves the project's facts, plus empty `profile.md` and `lessons.md`, in KeelCode's memory folder outside the project, and prints that folder.
3. Fill in `profile.md` in the memory folder with the `keelcode-discover` skill (stack, commands, conventions, risky areas). Replace every PLACEHOLDER.
4. Set up the checks with `keelcode-verify`: it fills `recipes/checks.sh` in the memory folder (`keelcode verify` creates it on first run).
5. Confirm nothing changed in the project: `git status --porcelain` must show no KeelCode files.
6. Tell the user in one line: "KeelCode learned this project; nothing was added to your folder." Then continue with their request.

Team mode (only when the user asks for KeelCode files in the repo, e.g. "set up KeelCode for my team"):

1. Tell the user what will be added: `AGENTS.md`, `CLAUDE.md` and an `.agents/` folder (scripts, project notes, checks), so teammates and CI get the same rules.
2. Run `bash "<plugin>/install.sh" --target . --plugin --hooks` (add `--agents codex` or `--agents gemini` for those agents, `--tier small` for small models, `--ci` for GitHub checks). `<plugin>` is `${CLAUDE_PLUGIN_ROOT}` in Claude Code and Codex, `${extensionPath}` in Gemini CLI. The output must end with `Done.`.
3. Continue with `keelcode-discover` and `keelcode-verify`, then suggest committing the new files.

Never: write KeelCode files into the project in zero-file mode, delete or overwrite the user's files, or run `--uninstall` or `keelcode clean` unless the user asked.

The rest of this file explains the two modes. Read it when a step is unclear.

## The two modes

| | Zero-file (default) | Team |
| --- | --- | --- |
| Files in the project | None | `AGENTS.md`, `CLAUDE.md`, `.agents/` |
| Rules | Given by the plugin's startup hook every session | Also in `AGENTS.md`, read by any agent |
| Memory (profile, lessons, handoff, specs) | `~/.keelcode/projects/<project>/` on this computer | `.agents/project/` and `docs/specs/`, shared through git |
| Who gets KeelCode | Everyone who installs the plugin | Everyone who clones the repo, even without the plugin, plus CI |

`KEELCODE_HOME` moves the memory folder. `keelcode where` prints it.

## Switching

- Zero-file → team: run the team-mode steps. The memory folder isn't copied automatically; move `profile.md` and `lessons.md` into `.agents/project/` if the user wants them shared.
- Team → zero-file: `<keelcode> clean`. It copies `.agents/project/` and a configured `checks.sh` to the memory folder, then removes only the files KeelCode added (managed blocks, scripts, its `.gitignore` and `.gitattributes` lines). The user's code and docs, including `docs/specs/`, stay.

## Updating

Plugin users update the plugin; zero-file projects need nothing else. Team projects get their files refreshed by re-running the team-mode install, which keeps the project notes.
