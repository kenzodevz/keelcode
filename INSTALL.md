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
| 🛠️ | Sets up each new project the first time (click **Yes** when it asks to run commands) |
| ✍️ | Understands messy prompts and replies "I understand: …" first |
| 🧠 | Remembers your corrections and lessons from past chats |
| 💰 | Saves tokens: reads only what it needs and keeps answers short |

---

## Other AIs (Codex, Gemini, Cursor…)

These need a short setup **in each project**:

1. Unzip `keelcode.zip` into your **home folder** (not inside your project).
2. Open your AI **inside your project folder**.
3. Paste this message:
   ```
   Install KeelCode from ~/keelcode
   into this project by running its install.sh with --target . --hooks
   Then run the keelcode-discover skill and the keelcode-verify skill.
   ```

💡 Small or free AI model? Add `--tier small` after `--hooks`.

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
| `learning mode on` | 🎓 Students: Claude explains what it did and why after each task |

**Tips:**
- 🆘 **Stuck? Just type `help`.** Claude explains what it can do, with examples for your project.
- Type `/clear` before a new task, so Claude starts fresh.
- Claude asks before running commands. Read it, then click **Yes**.
- `RESULT: PASS` at the end means the checks passed. ✅
- Don't want it in one project? Put an empty file named `.keelcode-off` in that project's folder.

---

## Something wrong?

- **Is it set up? What's next?** Run `bash .agents/scripts/keelcode status` in your project folder.

- **Claude doesn't follow the rules?** Type: `Read AGENTS.md and follow it.`
- **The AI can't run the install?** Copy `AGENTS.md` and the `.agents` folder from `keelcode/template/` into your project yourself.

Need more detail? See [INSTALL-DETAILED.md](INSTALL-DETAILED.md).

---

KeelCode by **Mark Operiano** · [MIT License](LICENSE)
