# How to Install KeelCode

### A step-by-step guide for students and beginners

This guide shows you how to add the **KeelCode** to your coding project. Once it's added, AI coding helpers such as **Claude Code, Codex, Gemini CLI or Cursor** follow good habits: they plan first, write tests first, check their work, and explain what they did.

You don't need to be an expert. Follow the steps in order. Setup takes about **10 minutes**.

---

## Before you start: words you will see

| Word | What it means |
| --- | --- |
| **Project folder** | The folder that holds your code, for example `my-website` or `school-app`. |
| **Terminal** | A window where you type commands instead of clicking. |
| **Command** | A line of text you type in the terminal and run by pressing **Enter**. |
| **Path** | The address of a folder on your computer, like `/Users/sara/projects/my-app`. |
| **AI agent** | An AI coding helper that can read and change your code (Claude Code, Codex, Gemini CLI, Cursor…). |
| **Hidden files** | Files or folders whose names start with a dot, like `.agents`. Computers hide them by default. |
| **git** | A tool that saves versions of your project, so you can go back if something goes wrong. |

---

## What you need

- ✅ A computer running **Mac, Windows or Linux**
- ✅ Your **project folder** (the code you want help with)
- ✅ An **AI coding agent** installed (Claude Code, Codex, Gemini CLI, Cursor, or similar)
- ✅ The file **`keelcode.zip`**
- ✅ **Windows only:** *Git for Windows*, free from **https://git-scm.com**. It includes **Git Bash**, the terminal used in this guide.

---

## Step 1: Unzip the system in a safe place

1. Find `keelcode.zip`, usually in your **Downloads** folder.
2. Double-click it to unzip it. You now have a folder called **`keelcode`**.
3. **Move that folder to your home folder:**
   - **Mac:** your home folder is `/Users/your-name`. In Finder, press `Cmd + Shift + H` to open it.
   - **Windows:** your home folder is `C:\Users\your-name`.
   - **Linux:** your home folder is `/home/your-name`.

> ⚠️ **Important:** do **NOT** put this folder inside your project. Keep it separate. It's your "master copy" that you can use for many projects.

✅ **Check:** you can open `keelcode` and see `install.sh`, `README.md` and a `template` folder inside it.

---

## Step 2: Open a terminal in your project folder

### On Mac
1. Open **Finder** and find your project folder.
2. Right-click the folder.
3. Choose **Services → New Terminal at Folder**.
   *(Don't see it? Open the **Terminal** app, type `cd `, with a space after it, drag your project folder into the window, then press **Enter**.)*

### On Windows
1. Open **File Explorer** and go **inside** your project folder.
2. Right-click an empty space.
3. Choose **Open Git Bash here**. *(On Windows 11, first click **Show more options**.)*

### On Linux
1. Open your project folder in the file manager.
2. Right-click and choose **Open in Terminal**.

✅ **Check:** type this command and press **Enter**:

```bash
ls
```

You should see your project's files (for example `src`, `package.json`, `index.html`). If you do, you're in the right place. 🎉

---

## Step 3: Save a backup of your project

This lets you undo everything if you change your mind.

Type these two commands one at a time, pressing **Enter** after each:

```bash
git init
```

```bash
git add -A && git commit -m "Backup before installing KeelCode"
```

> 💡 If you see a message like *"Reinitialized existing Git repository"*, that's fine. Your project already used git.
>
> 💡 If git asks *"Please tell me who you are"*, run these two commands with your own name and email, then repeat the commit command:
> ```bash
> git config --global user.name "Your Name"
> git config --global user.email "you@example.com"
> ```

✅ **Check:** you see a line containing `Backup before installing KeelCode`.

---

## Step 4: Run the installer

Still in the same terminal, type the command for your computer. Replace **`your-name`** with your real user name.

**Mac:**
```bash
bash /Users/your-name/keelcode/install.sh --target . --hooks
```

**Windows (Git Bash):**
```bash
bash ~/keelcode/install.sh --target . --hooks
```

**Linux:**
```bash
bash /home/your-name/keelcode/install.sh --target . --hooks
```

> 💡 **Easy trick for the path:** type `bash ` with a space, then **drag `install.sh`** from the folder into the terminal window. The full path appears. Then type ` --target . --hooks` and press **Enter**.

### What the parts of the command mean

| Part | Meaning |
| --- | --- |
| `bash` | "Run this script" |
| `.../install.sh` | The installer program |
| `--target .` | Install into **this** folder. The dot `.` means "the folder I'm in now." |
| `--hooks` | Stop me from saving code where a test has been switched off or skipped |

### Optional extras

Add these at the end of the command if you need them:

| Add this | When |
| --- | --- |
| `--tier small` | You use a **small or free AI model** (for example a local model, Haiku, Flash or mini). It gives the AI shorter, simpler instructions. |
| `--agents all` | You use **Cursor, Copilot, Windsurf, Cline or Aider** |
| `--dry-run` | You only want to **see** what it would do, without changing anything |

Example with extras:

```bash
bash ~/keelcode/install.sh --target . --hooks --tier small
```

✅ **Check:** the terminal prints many lines like `write AGENTS.md` and ends with:

```
Done. Next: open the project in your agent and ask it to run the keelcode-discover skill.
  OK: 13 skills valid
```

> 🔒 **Your files are safe.** The installer never changes your code. If you already have an `AGENTS.md` or `CLAUDE.md`, it **adds** its part at the end and keeps your text.

---

## Step 5: Check that the new files are in the right place

First, show hidden files:
- **Mac:** in Finder, press `Cmd + Shift + .` (Command, Shift, full stop)
- **Windows:** File Explorer → **View → Show → Hidden items**
- **Linux:** press `Ctrl + H` in the file manager

Your project folder should now look like this:

```
my-project/
├── src/              ← your code (unchanged)
├── package.json      ← your files (unchanged)
├── AGENTS.md         ← NEW: main instructions for every AI
├── CLAUDE.md         ← NEW: for Claude Code
├── .agents/          ← NEW: skills, helper scripts, project notes
├── .claude/          ← NEW: for Claude Code
└── .gemini/          ← NEW: for Gemini CLI
```

> ⚠️ **Wrong?** If you see a folder called `keelcode` **inside** your project, you copied the whole folder instead of running the installer. Delete that inner folder, then repeat **Step 4**.

---

## Step 6: Let the AI learn your project

1. Open your AI agent **inside your project folder**:
   - **Claude Code:** in the terminal, type `claude`
   - **Codex:** type `codex`
   - **Gemini CLI:** type `gemini`
   - **Cursor:** File → Open Folder → choose your project
2. Type this message to the AI:

```
Run the keelcode-discover skill, then the keelcode-verify skill to set up checks.sh.
```

The AI will:
- 📖 study your project: language, tools, folders and code style
- 📝 save what it learned in `.agents/project/profile.md`
- ✅ write your project's test and check commands in `.agents/recipes/checks.sh`

3. Open `.agents/project/profile.md` and read it. If something is wrong, fix it or tell the AI.

✅ **Check:** `profile.md` no longer says **PLACEHOLDER** at the top.

---

## Step 7: Save the setup

Back in the terminal (you can open a new one in your project folder), type:

```bash
git add -A && git commit -m "Add KeelCode"
```

🎉 **You're done!** Your project is ready.

---

## Step 8: Use it every day

Ask the AI for things in normal words:

```
Add a dark mode button to the settings page.
```

The AI decides how careful it needs to be. You can also tell it:

| You type | What happens |
| --- | --- |
| `quick: fix the spelling on the home page` | A short, simple process for small changes |
| `full: add user login` | The full careful process: plan, tests, review |
| `Use keelcode-debug: the app crashes when I click Save` | It finds the **cause** before fixing anything |
| `Use keelcode-review` | It checks the work for bugs and problems |
| `Use keelcode-improve` | It writes down lessons so it makes fewer mistakes next time |

**Check the AI's work yourself** at any time:

```bash
bash .agents/scripts/keelcode verify
```

- `RESULT: PASS` ✅ means the checks passed.
- `RESULT: FAIL` ❌ means something is broken. Show the output to the AI and ask it to fix the cause.

### 💡 Tips for small or free AI models

- Give **one step at a time**:
  1. `Do the keelcode-specify quick card for: <your task>`
  2. `Now do keelcode-plan`
  3. `Now do keelcode-tdd for task 1`
  4. `Now run keelcode verify`
- Use a **fresh chat** for each big task.
- If the AI gets confused, ask: `Read AGENTS.md again and follow it.`

---

## Problems and solutions

| Problem | Solution |
| --- | --- |
| `No such file or directory` | The path to `install.sh` is wrong. Drag `install.sh` into the terminal to get the correct path. |
| `Permission denied` | Put `bash` in front of the command, as in this guide. |
| `target directory does not exist` | You typed the project path wrong. Use `--target .` while the terminal is **inside** your project. |
| `not a git repository` (warning) | Run `git init` in your project folder, then repeat Step 4. |
| `bash: command not found` (Windows) | You're in Command Prompt or PowerShell. Use **Git Bash** instead (Step 2). |
| I can't see `.agents` | It's hidden. See Step 5 to show hidden files. |
| The AI ignores the rules | Tell it: `Read AGENTS.md and follow it.` For small models, reinstall with `--tier small`. |
| `git commit` is blocked with `BLOCKED ... skips a test` | The safety check found a switched-off or skipped test. Ask the AI to fix the test instead of skipping it. |
| I want to undo everything | Run the installer again with `--uninstall` at the end, or go back to your backup: `git reset --hard HEAD~1`. ⚠️ This also deletes any other changes you made since the backup. |

---

## Updating to a new version

1. Unzip the new version and **replace** the old `keelcode` folder in your home folder.
2. Open a terminal in your project and run **Step 4** again.

Your notes and settings (`profile.md`, `lessons.md`, `checks.sh`) are **kept**.

## Removing it

```bash
bash ~/keelcode/install.sh --target . --uninstall
```

This removes the system but keeps your own files and project notes.

---

## Quick summary (for next time)

```bash
cd my-project                                                     # 1. go to your project
git add -A && git commit -m "backup"                              # 2. save a backup
bash ~/keelcode/install.sh --target . --hooks   # 3. install
# 4. open your AI and type:  Run the keelcode-discover skill, then the keelcode-verify skill.
git add -A && git commit -m "Add KeelCode"      # 5. save
```

Happy coding! 🚀
