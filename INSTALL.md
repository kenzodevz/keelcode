# Install

## Claude Code: one setup, then no typing ✅ (recommended)

**1.** Open Claude Code (type `claude` in a terminal) and type this **once**:

```
/plugin install keelcode --marketplace kenzodevz/keelcode
```

**2.** Restart Claude Code.

**That's it. You never set it up again, and you never type skill names.**

From now on, in **every** project, Claude does all of this by itself:

| | Automatic |
| --- | --- |
| 🧭 | Picks the right skills for your request |
| 🛠️ | Learns each new project the first time (click **Yes** when it asks to run commands) |
| 📁 | Adds **no files** to your project: its notes live in `~/.keelcode` on your computer |
| ✍️ | Understands messy prompts and replies "I understand: …" first |
| 🧠 | Remembers your corrections and lessons from past chats |
| 💰 | Saves tokens: reads only what it needs and keeps answers short |

---

## Codex or Gemini CLI: one setup too ✅

Type these **once** in a terminal:

| Your AI | Type |
| --- | --- |
| Codex | `codex plugin marketplace add kenzodevz/keelcode` then `codex plugin add keelcode@keelcode` |
| Gemini CLI | `gemini extensions install https://github.com/kenzodevz/keelcode --auto-update` |

**Codex only:** open Codex, type `/hooks`, and trust the KeelCode hooks (once).

Restart your AI. Now it works like Claude Code: it picks skills by itself, learns each new project the first time, and adds no files to it.

---

## Other AIs (Cursor, Copilot, Windsurf…) or without a plugin

These need a short setup **in each project**.

🪟 **Windows:** install [Git for Windows](https://git-scm.com/download/win) first. Then use the **Git Bash** app for the commands below, or in PowerShell type `powershell -ExecutionPolicy Bypass -File "$HOME\keelcode\install.ps1"` instead of `bash ~/keelcode/install.sh`.

**1. Download KeelCode (once):**
```
git clone https://github.com/kenzodevz/keelcode ~/keelcode
```

**2. Add it to your project** (go to your project folder first, `cd my-project`):

| Your AI | Type |
| --- | --- |
| Codex | `bash ~/keelcode/install.sh --target . --agents codex --hooks` |
| Gemini CLI | `bash ~/keelcode/install.sh --target . --agents gemini --hooks` |
| Cursor, Copilot, several AIs | `bash ~/keelcode/install.sh --target . --agents all --hooks` |

These AIs have no plugin hooks, so this way adds KeelCode's files (`AGENTS.md`, `.agents/`) to your project. With the Codex or Gemini plugin above, nothing is added.

**3. Open your AI in the project and type (first time only):**
```
Run the keelcode-discover skill, then the keelcode-verify skill.
```

Then just ask for what you want in normal words, as below.

💡 Small or free AI model? Add `--tier small` at the end of step 2.
🔄 Update later: `git -C ~/keelcode pull`, then repeat step 2. Your notes and lessons are kept. `keelcode status` tells you when a new version is out.

---

## How to use it

Just type what you want, in normal words. Typos are fine:

```
You:  the save button crashes when title empty fix pls
AI:   I understand: saving with an empty title crashes the app. I'll find the cause,
      add a test that shows it, then fix it. Say no if I got this wrong.
      ...
      Fixed: the title wasn't checked before saving. New test added, all 42 tests pass. ✅
```

**Optional words** (you never *need* them):

| Start with | When |
| --- | --- |
| `quick:` | A small change, like text or colours |
| `full:` | A big or important change |
| *"it's slow, make it faster"* | ⚡ Speeds up and cleans up the code, with before → after numbers |
| *"what's the Big O of this?"* | 🧮 Picks a faster algorithm and measures how it grows |
| *"is my app safe?"* | 🔒 Security check: leaked keys, risky packages and code, fixed with tests |
| *"add a column to users"* | 🗄️ Safe database changes that never lose data |
| `learning mode on` | 🎓 Students: Claude explains what it did and why after each task |

**Tips:**
- 🆘 **Stuck? Just type `help`.** Claude explains what it can do, with examples for your project.
- Type `/clear` before a new task, so Claude starts fresh.
- Claude asks before running commands. Read it, then click **Yes**.
- 🛡️ Risky git commands that could delete work always ask you first, with a safer option. Your secrets (`.env`, keys) are kept out of git.
- `RESULT: PASS` at the end means the checks passed. ✅
- Don't want it in one project? Put an empty file named `.keelcode-off` in that project's folder.

---

## Updating 🔄

When something new is added to KeelCode, type this in a terminal:

| Your AI | Type |
| --- | --- |
| Claude Code | `claude plugin marketplace update keelcode` then `claude plugin update keelcode@keelcode` |
| Codex | `codex plugin marketplace upgrade keelcode` then `codex plugin add keelcode@keelcode` |
| Gemini CLI | `gemini extensions update keelcode` |
| Others | `git -C ~/keelcode pull`, then repeat step 2 in your project |

Then restart your AI. That's all: each project updates its own KeelCode files the next time you open it. Your notes and lessons are kept.

💡 Not sure if there's a new version? Run `bash .agents/scripts/keelcode status`.

---

## Something wrong?

- **Is it set up? What's next?** Run `bash .agents/scripts/keelcode status` in your project folder.

- **Claude doesn't follow the rules?** Type: `Read AGENTS.md and follow it.`
- **The AI can't run the install?** Copy `AGENTS.md` and the `.agents` folder from `keelcode/template/` into your project yourself.

Need more detail? See [INSTALL-DETAILED.md](INSTALL-DETAILED.md).

---

KeelCode by **Mark Operiano** · [MIT License](LICENSE)
