#!/usr/bin/env bash
# KeelCode: PreToolUse guard for Claude Code's Bash tool.
# Commands that can destroy work (force-push, hard reset, clean, discarding all changes, deleting
# branches, skipping hooks, rewriting history) are not run silently: Claude Code asks the user to
# confirm, with the risk and a safer alternative. Everything else passes untouched.
# Never fails a session: unreadable input, or any error, means "no opinion" (exit 0, no output).

input=$(cat 2>/dev/null || true)
[ -n "$input" ] || exit 0

cmd=""
if command -v python3 >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | python3 -I -c '
import json, sys
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)
if not isinstance(d, dict) or d.get("tool_name") != "Bash":
    sys.exit(0)
c = (d.get("tool_input") or {}).get("command", "")
print(c if isinstance(c, str) else "")
' 2>/dev/null)
else
  case "$input" in
    *'"tool_name":"Bash"'*|*'"tool_name": "Bash"'*)
      cmd=$(printf '%s' "$input" | sed -n 's/.*"command"[[:space:]]*:[[:space:]]*"\(.*\)".*/\1/p') ;;
  esac
fi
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

[ -n "$reason" ] || exit 0
reason=${reason//\"/\'}
printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"KeelCode: %s Run it only if the user confirms."}}\n' "$reason"
exit 0
