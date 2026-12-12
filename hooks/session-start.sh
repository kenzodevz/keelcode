#!/usr/bin/env bash
# KeelCode: SessionStart hook.
# Prints short routing rules that Claude Code adds to the session context, so Claude picks
# the right keelcode- skill from a normal prompt and the user never has to type a skill name.
# Runs on startup, resume, /clear and after compaction. Always exits 0 and never blocks a session.
# Opt out per project: create an empty file named .keelcode-off in the project root.

dir=${CLAUDE_PROJECT_DIR:-${GEMINI_PROJECT_DIR:-$PWD}}
{ [ -e "$dir/.keelcode-off" ] || [ -e "$dir/.keel-off" ] || [ -e "$dir/.aes-off" ]; } && exit 0
# Python 3 finder: python3, python or "py -3" (Windows), skipping Microsoft Store placeholders.
PY=""
pick_python() {
  [ -n "$PY" ] && return 0
  local c
  for c in python3 python "py -3"; do
    command -v "${c%% *}" >/dev/null 2>&1 || continue
    if $c -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' >/dev/null 2>&1; then PY=$c; return 0; fi
  done
  return 1
}
input=$(cat 2>/dev/null || true)
session_id=$(printf '%s' "$input" | sed -n 's/.*"session_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)

here=$(cd "$(dirname "$0")/.." 2>/dev/null && pwd)
# Team mode: the project has its own .agents/ folder. Zero-file mode (default): nothing is written to
# the project; memory, checks and specs live in ~/.keelcode/projects/<project>/ (KEELCODE_HOME moves it).
if [ -d "$dir/.agents/project" ] || [ -f "$dir/.agents/scripts/keelcode" ]; then
  mode=team; data="$dir/.agents"; kc="bash .agents/scripts/keelcode"; scripts="$dir/.agents/scripts"
else
  mode=zero
  root=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null || (cd "$dir" 2>/dev/null && pwd) || printf '%s' "$dir")
  data="${KEELCODE_HOME:-$HOME/.keelcode}/projects/$(printf '%s' "$root" | sed 's#[^A-Za-z0-9._]#-#g')"
  scripts="$here/template/.agents/scripts"; kc="bash \"$scripts/keelcode\""
fi
state="set-up"
if [ "$mode" = team ] && { [ ! -f "$dir/AGENTS.md" ] || ! grep -q '<!-- keelcode:begin' "$dir/AGENTS.md" 2>/dev/null || [ ! -f "$dir/.agents/scripts/keelcode" ]; }; then
  state="missing"
elif [ ! -f "$data/project/profile.md" ] || grep -q 'PLACEHOLDER' "$data/project/profile.md" 2>/dev/null; then
  state="undiscovered"
fi

emit() {
cat <<'TXT'
<keelcode>
KeelCode plugin is active. The user writes normal requests and never types skill names: you choose and run the skills yourself, through the Skill tool (names may appear as keelcode:keelcode-...). Do this on every coding request, and never ask the user to type a skill name.

0. Understand the request first. Users type fast, with typos, missing words or "fix that thing". Never make them rephrase. Work out the meaning from context (profile, lessons.md, recall.md, handoff.md, recent git changes, files just discussed), then start your reply with one line: `I understand: <the goal in plain words>`. Add `Recommendation: <a safer, simpler or more complete option>` only when it really helps, as an offer, not extra scope. If it's clear enough, go ahead and add "say no if I got this wrong". If two readings would build different things and a wrong guess is costly, ask once with 2–3 options, your pick first. Plain questions get a direct answer.
1. Size the request:
   - High-risk: touches login, auth, passwords, sessions, tokens, permissions, payments, billing, money, data migrations, deleting data, encryption, secrets, or a public API.
   - Standard: a new feature, endpoint, screen or command, or a change across modules.
   - Trivial: only text, comments, docs, styling or a config value.
   - Small: anything else.
   - "quick" in the request means Small, unless it is High-risk. "full" means every phase.
2. Run the matching skills in order, each one's Quick card first:
   - Trivial: keelcode-verify
   - Small: keelcode-tdd, then keelcode-verify
   - Standard: keelcode-specify, keelcode-plan, keelcode-tdd, keelcode-verify, keelcode-review, keelcode-document
   - High-risk: keelcode-specify, keelcode-spike (only for unknowns), keelcode-plan, keelcode-tdd, keelcode-verify, keelcode-harden, keelcode-review, keelcode-document
   - Bug, crash, error or failing test: keelcode-debug first, then keelcode-tdd and keelcode-verify.
   - Build, recreate or match a design, mockup, screenshot or Figma frame: keelcode-design-match (with keelcode-tdd for behaviour).
   - Slow, laggy, heavy, or "optimize / clean up / refactor / improve quality": keelcode-optimize.
   - Big O, data structures, algorithms, LeetCode or interview practice, code that slows down as data grows: keelcode-algorithms.
   - Security check, secrets, auth, permissions, vulnerabilities: keelcode-security. Database, schema, migration, SQL, slow query: keelcode-database.
   - Git or GitHub work (commit, branch, push, PR, merge conflict, release, tag, CI, .gitignore, repo security): keelcode-git. Work on a branch, protect uncommitted work, and never run destructive git commands unless the user asked for exactly that.
   - "help", "what can you do?", "how do I use this?": keelcode-help.
   - Request for a review: keelcode-review. For a broad quality pass: keelcode-harden. For a PR or merge: keelcode-git. After a mistake or rework: keelcode-improve.
3. Tell the user the size and the skills in one short line, then do the work. Don't ask for permission to use a skill.
4. Questions, explanations and non-coding chat need no skill. Answer normally.

Token habits (always; details in keelcode-lean): search before reading, and read only the lines you need. Don't re-read files you just edited. Run long commands with `keelcode run -- <cmd>` and cap other output. Reply with results, not narration. On standard and high-risk tasks, rewrite .agents/project/handoff.md (40 lines or fewer, via `keelcode handoff`) at each phase end. Never skip a check or hide a failure to save tokens.
TXT

if [ "$mode" = zero ]; then cat <<TXT

Core rules (always): read the code and its callers before changing it, and follow the project's patterns. Make the smallest change that fully solves it: no extra features, drive-by refactors or unneeded dependencies. Behaviour changes start with a failing test; finish only when the project's checks pass, and show the proof. Report what changed, what you didn't do, and failures that already existed. Never print or commit secrets, run destructive git or database commands, touch production, or delete files or stop processes you didn't create, unless the user asked for that exact action.

Zero-file mode: add no KeelCode files to the project. Its memory folder is \`$data\`. In skills, \`bash .agents/scripts/keelcode\` means \`$kc\`, and \`.agents/\` paths (project/, recipes/checks.sh) and new specs go in the memory folder, unless the project already has docs/specs or the user asks for specs in the repo. If the user wants KeelCode files in the repo for a team, run keelcode-setup in team mode.
TXT
fi

case $state in
  missing) cat <<'TXT'

Project status: this project is not set up yet (no AGENTS.md block or .agents/scripts). Before the first request that changes code, run the keelcode-setup skill without asking. It is non-destructive and keeps the user's files. Say so in one line, then continue with the request.
TXT
  ;;
  undiscovered) cat <<'TXT'

Project status: new to KeelCode (no project profile yet). Before the first request that changes code, run keelcode-setup without asking: it learns the project (keelcode-discover) and writes nothing into it. Say so in one line, then continue.
TXT
  ;;
  *)
    newv=$(sed -n 's/^VERSION="\(.*\)"/\1/p' "$here/install.sh" 2>/dev/null | head -n1)
    oldv=$(cat "$dir/.agents/.keelcode-version" 2>/dev/null)
    if [ "$mode" = team ] && [ -n "$newv" ] && [ "$oldv" != "$newv" ]; then cat <<TXT

KeelCode was updated (${oldv:-older} → $newv). Before the first request that changes code, run the keelcode-setup skill without asking to refresh this project's KeelCode files. It keeps the user's notes, lessons and code. Say so in one line.
TXT
    fi
    cat <<TXT

Project status: set up. Read .agents/project/profile.md before changing code. Verify with: $kc verify
TXT
  ;;
esac
# Lessons learned in earlier sessions: always in context, so they are actually followed.
lessons="$data/project/lessons.md"
if [ "$state" != missing ] && [ -f "$lessons" ]; then
  rules=$(sed -n '/^## Rules/,/^## /p' "$lessons" | grep -E '^- ' | grep -v '<rule>' | head -n 15)
  if [ -n "$rules" ]; then
    echo
    echo "Lessons from past work in this project (.agents/project/lessons.md). Follow them:"
    printf '%s\n' "$rules"
  fi
fi

# Learning from past chats: refresh the digest of corrections, and surface ones not yet in lessons.
if [ "$state" != missing ] && [ -f "$data/project/profile.md" ] && [ ! -f "$data/project/recall-off" ] && [ -f "$scripts/recall.py" ] && pick_python; then
  tm=""; command -v timeout >/dev/null 2>&1 && tm="timeout 8"
  rc="$data/project/recall.md"
  $tm $PY "$scripts/recall.py" --root "$dir" --out "$rc" --quiet ${session_id:+--exclude-session "$session_id"} >/dev/null 2>&1 || true
  new=$(sed -n 's/.*New corrections since lessons.md was last updated: \([0-9]*\).*/\1/p' "$rc" 2>/dev/null | head -n 1)
  if [ -n "$new" ] && [ "$new" -gt 0 ]; then
    echo
    echo "Past chats: $new correction(s) the user gave in earlier sessions are not in lessons yet. Before the first task, read .agents/project/recall.md and use keelcode-improve to turn repeated ones into one-line rules in lessons.md (skip one-offs), then continue. Latest:"
    sed -n '/^## Your corrections/,/^$/p' "$rc" | grep -E '^- ' | head -n 5
  fi
fi

if [ -f "$data/project/learning-mode" ]; then
  echo
  echo "Learning mode is ON (a student is learning). End every coding task with a short **Learn** section: at most 6 plain-word bullets on what you did and why (for example why the test came first, or what caused the bug), each new term explained in one line, one 'try it yourself' tip, and a clearer way to ask: \"<their request, rewritten>\" so they learn to write prompts. Turn it off with: keelcode learn off"
fi
handoff="$data/project/handoff.md"
if [ -f "$handoff" ] && [ -n "$(find "$handoff" -mmin -1440 2>/dev/null)" ]; then
  echo
  echo "Handoff from the previous session (updated in the last 24 h). Continue from it instead of re-reading history; clear it with \`keelcode handoff --clear\` when the task is done:"
  head -n 40 "$handoff"
fi
echo "</keelcode>"
}

# Every agent accepts this JSON form (Gemini CLI accepts nothing else).
out=$(emit)
[ -n "$out" ] || exit 0
esc=$(printf '%s' "$out" | awk 'BEGIN { ORS = "" } { gsub(/\\/, "\\\\"); gsub(/"/, "\\\""); gsub(/\t/, "\\t"); gsub(/\r/, ""); if (NR > 1) print "\\n"; print }')
printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}}\n' "$esc"
exit 0
