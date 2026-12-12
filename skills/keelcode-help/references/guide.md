# Help: answers and commands

Use the row that matches what the user asked.

## Answers to common questions

| They ask | Answer |
| --- | --- |
| "What can you do?" | Build features, fix bugs, review code, recreate designs from an image, explain code, and check everything with tests. |
| "Do I need to type commands?" | No. Normal words are enough. Commands are optional (`keelcode help` in a terminal lists them). |
| "What's learning mode?" | After each task I explain what I did and why, in simple words, plus a tip. Turn it on or off by saying "learning mode on" or "learning mode off". |
| "Do you remember past chats?" | Yes, for this project: corrections you gave me become lessons I follow next time. Everything stays on your computer. "Turn off recall" stops it. |
| "How do I know it worked?" | I run the project's checks and show `RESULT: PASS`. You can run them yourself: `bash .agents/scripts/keelcode verify`. |
| "Can you copy a design?" | Yes, from an image, a Figma link or your own page. I compare screenshots until it matches 98% or more, and I show the score. |
| "How do I turn it off?" | Create an empty file named `.keelcode-off` in the project folder, or remove it with the installer's `--uninstall`. |
| "What's the Big O?" / "Help me with this LeetCode problem" | I pick the right data structure and algorithm (`keelcode-algorithms`), test it against a simple version, and measure how it grows with `keelcode scale`. Practicing? I give hints instead of the answer. |
| "Did KeelCode add files to my project?" | No. With the plugin, its notes live in `~/.keelcode/projects/` on your computer (`keelcode where` shows the folder). For teams, ask "set up KeelCode for my team" to put the files in the repo; `keelcode clean` removes them again. |
| "Is my code safe?" | I run a security check (`keelcode audit`): leaked keys, vulnerable packages and risky code, then fix what's real with tests. |
| "Is it set up?" | Show `keelcode status`. If it isn't, offer to set it up now (`keelcode-setup` in Claude Code, or the installer). |

## Commands (only if asked)

Run in a terminal, in the project folder:

| Command | Does |
| --- | --- |
| `bash .agents/scripts/keelcode status` | What's set up, and what to do next |
| `bash .agents/scripts/keelcode help` | Friendly guide |
| `bash .agents/scripts/keelcode commands` | Every command, with details |
| `bash .agents/scripts/keelcode verify` | Run all checks |
| `bash .agents/scripts/keelcode audit` | Security check |
| `bash .agents/scripts/keelcode scale -- <cmd with {n}>` | Measure how code grows (Big O) |
| `bash .agents/scripts/keelcode migration-check` | Find risky database changes |
| `bash .agents/scripts/keelcode learn on` / `off` | Learning mode |
| `bash .agents/scripts/keelcode recall` / `recall off` | Learning from past chats |
