#!/usr/bin/env bash
# KeelCode: guard against destructive commands, for every agent that supports tool hooks.
#   Claude Code (PreToolUse, Bash)            -> asks the user to confirm
#   Codex (PreToolUse, Bash; no "ask" yet)    -> blocks, and tells the agent to ask the user
#   Gemini CLI (BeforeTool, run_shell_command) -> blocks, and tells the agent to ask the user
# Destructive = force-push, hard reset, clean, discarding all changes, deleting branches or tags,
# skipping hooks, rewriting history, deleting .git. Everything else passes untouched.
# Never fails a session: unreadable input, or any error, means "no opinion" (exit 0, no output).

input=$(cat 2>/dev/null || true)
[ -n "$input" ] || exit 0

parse='
import json, sys
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)
if not isinstance(d, dict) or d.get("tool_name") not in ("Bash", "run_shell_command"):
    sys.exit(0)
c = (d.get("tool_input") or {}).get("command", "")
agent = "gemini" if d.get("hook_event_name") == "BeforeTool" or d.get("tool_name") == "run_shell_command" else ("codex" if "turn_id" in d else "claude")
print(agent)
print(c if isinstance(c, str) else "")
'
parsed="" got=0
for py in python3 python "py -3"; do
  command -v "${py%% *}" >/dev/null 2>&1 || continue
  if parsed=$(printf '%s' "$input" | $py -I -c "$parse" 2>/dev/null); then got=1; break; fi
done
if [ "$got" = 1 ]; then
  agent=$(printf '%s\n' "$parsed" | head -n 1)
  cmd=$(printf '%s\n' "$parsed" | tail -n +2)
else
  case "$input" in
    *'"run_shell_command"'*|*'"BeforeTool"'*) agent=gemini ;;
    *'"tool_name":"Bash"'*|*'"tool_name": "Bash"'*) agent=claude; case "$input" in *'"turn_id"'*) agent=codex ;; esac ;;
    *) exit 0 ;;
  esac
  cmd=$(printf '%s' "$input" | sed -n 's/.*"command"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
fi
[ -n "${PLUGIN_ROOT:-}" ] && [ "$agent" = claude ] && agent=codex
[ -n "$cmd" ] || exit 0

G='git( -C [^ ]+| -c [^ ]+)*'
reason=""
chk() {
  [ -n "$reason" ] && return 0
  if printf '%s' "$cmd" | grep -Eq -e "$1"; then reason=$2; fi
}

chk "$G push( .*)? (--force|-f|--force-if-includes)( |\$)" \
    "Force-push overwrites history on the remote and can erase other people's commits. Safer: git push --force-with-lease on your own feature branch, never on main."
chk "$G push .*--force-with-lease.*(main|master|develop|trunk)( |\$)" \
    "Force-pushing a shared branch (main/master) rewrites history everyone depends on. Safer: make a new commit (for example git revert) instead."
chk "$G push( .*)? (--delete|-d)( |\$)" \
    "This deletes a branch on the remote. Make sure it is merged or no longer needed."
chk "$G push [^ ]+ :[^ ]" \
    "This deletes a branch on the remote. Make sure it is merged or no longer needed."
chk "$G push( .*)? --no-verify" \
    "--no-verify skips the project's safety hooks. Fix what the hook reports instead."
chk "$G reset( .*)? --hard" \
    "git reset --hard permanently discards uncommitted changes. Safer: git stash, or git switch -c backup first."
chk "$G clean( .*)? -[a-zA-Z]*f" \
    "git clean -f permanently deletes untracked files. Safer: git clean -n first to see what would be deleted."
chk "$G checkout( -f| --force)?( --)? \\.( |\$)" \
    "This discards all uncommitted changes in the working tree. Safer: git stash."
chk "$G checkout( .*)? (-f|--force)( |\$)" \
    "git checkout --force throws away local changes. Safer: git stash first."
chk "$G restore( --worktree| -W)?( --)? \\.( |\$)" \
    "This discards all uncommitted changes in the working tree. Safer: git stash."
chk "$G branch( .*)? (-D|--delete --force|-d --force)( |\$)" \
    "git branch -D deletes a branch even if its work isn't merged. Safer: git branch -d (refuses unmerged work)."
chk "$G commit( .*)? (--no-verify|-n)( |\$)" \
    "--no-verify skips the project's safety hooks (test guard, secret scan). Fix what the hook reports instead."
chk "$G stash (clear|drop)" \
    "This permanently deletes stashed work."
chk "$G (filter-branch|filter-repo)" \
    "This rewrites the whole history. Everyone with a copy must re-clone, and it can't be undone after pushing."
chk "$G (reflog expire|update-ref -d|gc( .*)? --prune=now)" \
    "This removes git's safety net for recovering lost commits."
chk "$G tag( .*)? (-d|--delete)( |\$)" \
    "Deleting a tag can break releases and other people's builds."
chk "(^|[;&| ])rm +-[a-zA-Z]*[rR][a-zA-Z]* +(.* )?(\\./)?\\.git/?( |\$)" \
    "This deletes the repository's entire history."

# Destructive database commands. Migrations that only add things are fine.
D="This can delete database data and can't be undone without a backup."
chk "prisma +migrate +reset" "$D"
chk "prisma +db +push.*(--force-reset|--accept-data-loss)" "$D"
chk "(rails|rake) +db:(drop|reset|purge|schema:load)" "$D"
chk "artisan +(migrate:fresh|migrate:reset|db:wipe)" "$D"
chk "manage\.py +(flush|reset_db|sqlflush)" "$D"
chk "(^|[;&| ])dropdb( |\$)" "$D"
chk "supabase +db +reset" "$D"
chk "(sequelize(-cli)?|typeorm|knex|drizzle-kit) +[^;&|]*(db:drop|schema:drop|migrate:rollback +.*--all|db:migrate:undo:all|drop)( |\$)" "$D"
if [ -z "$reason" ] && printf '%s' "$cmd" | grep -Eiq -e "(^|[;&| /])(psql|mysql|mariadb|sqlite3|sqlcmd|duckdb|clickhouse(-client)?|cockroach|mongo|mongosh|redis-cli)( |\$)"; then
  low=$(printf '%s' "$cmd" | tr '[:upper:]' '[:lower:]')
  if printf '%s' "$low" | grep -Eq -e "drop +(table|database|schema|collection)|truncate( +table)? +[a-z_\"\`]|flushall|flushdb|dropdatabase\(|\.drop\(\)"; then reason="$D"
  elif printf '%s' "$low" | grep -Eq -e "(delete +from|update +[a-z_.\"\`]+ +set) " && ! printf '%s' "$low" | grep -Eq -e " where "; then reason="$D It has no WHERE, so it touches every row."
  fi
fi

[ -n "$reason" ] || exit 0
reason=${reason//\\/\\\\}
reason=${reason//\"/\'}
case "$agent" in
  claude)
    printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"KeelCode: %s Run it only if the user confirms."}}\n' "$reason" ;;
  codex)
    printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"KeelCode blocked this: %s Ask the user first. If they really want it, they can run the command themselves."}}\n' "$reason" ;;
  gemini)
    printf '{"decision":"deny","reason":"KeelCode blocked this: %s Ask the user first. If they really want it, they can run the command themselves."}\n' "$reason" ;;
esac
exit 0
