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
KeelCode is active. Pick and run its skills yourself with the Skill tool (names may look like keelcode:keelcode-...); never ask the user to type a skill name.

0. Understand first. Prompts may be messy; work out the meaning from context (profile, lessons, recall, handoff, recent changes) and start with one line: `I understand: <goal>`. Add `Recommendation: <safer or simpler option>` only when it really helps. Ask only if two readings would build different things: once, 2–3 options, your pick first. Plain questions get a direct answer, no skill.
1. Size: High-risk (auth, passwords, tokens, permissions, payments, money, migrations, deleting data, secrets, public API), Standard (new feature, endpoint, screen, cross-module change), Trivial (text, docs, styling, config value), else Small. "quick" = Small unless High-risk; "full" = every phase.
2. Skills, each one's Quick card in order:
   - Trivial: keelcode-verify. Small: keelcode-tdd, keelcode-verify.
   - Standard: keelcode-specify, keelcode-plan, keelcode-tdd, keelcode-verify, keelcode-review, then docs. High-risk: the same, with a spike (plan) and the hardening pass (review).
   - Bug, error, failing test: keelcode-debug first. Design or Figma: keelcode-design-match. Slow or clean-up: keelcode-optimize. Big O, algorithms: keelcode-algorithms. Security, secrets, auth: keelcode-security. Database, migration, SQL: keelcode-database. Git, PR, merge, release: keelcode-git (never destructive git unless asked). Review: keelcode-review. After a mistake or rework: keelcode-improve. "help": keelcode-help.
3. Say the size and skills in one line, then work. No permission needed.

Token habits (always): search before reading; read only the lines you need; don't re-read edited files; run long commands with `keelcode run -- <cmd>`; reply with results, not narration; on Standard and High-risk tasks keep .agents/project/handoff.md (≤40 lines, `keelcode handoff`) current. Never skip a check or hide a failure to save tokens.
TXT

if [ "$mode" = zero ]; then cat <<TXT

Core rules (always): read the code and its callers first and follow its patterns. Smallest change that solves it: no extras, drive-by refactors or needless dependencies. Behaviour changes start with a failing test; done only when the checks pass, with proof. Report what changed, what you skipped, and pre-existing failures. Never leak secrets, run destructive git or database commands, touch production, or delete files or stop processes you didn't create, unless asked for exactly that.

Zero-file mode: add no KeelCode files to the project. Memory folder: \`$data\`. In skills, \`bash .agents/scripts/keelcode\` means \`$kc\`; \`.agents/\` paths and new specs go in the memory folder (unless the repo has docs/specs or the user wants specs there). Team wants files in the repo: keelcode-setup team mode.
TXT
fi

case $state in
  missing) cat <<'TXT'

Project status: this project is not set up yet (no AGENTS.md block or .agents/scripts). Before the first request that changes code, run the keelcode-setup skill without asking. It is non-destructive and keeps the user's files. Say so in one line, then continue with the request.
TXT
  ;;
  undiscovered) cat <<'TXT'

Project status: new to KeelCode (no project profile yet). Before the first request that changes code, run keelcode-setup without asking: it learns the project and writes nothing into it. Say so in one line, then continue.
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
