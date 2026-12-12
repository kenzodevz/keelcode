# Setup: details

The reasons and examples behind each step of the `keelcode-setup` quick card. Read only the part you need.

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
