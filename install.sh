#!/usr/bin/env bash
# KeelCode installer.
# Installs the universal core (AGENTS.md block + .agents/) and thin adapters for each AI coding agent.
# Safe to re-run: managed parts are replaced, your own content and project memory are never touched.
set -euo pipefail

VERSION="3.1.0"
SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
TPL="$SRC/template"
SKILLS_SRC="$SRC/skills"
AGENTS_SRC="$SRC/agents"
ADP="$SRC/adapters"
ALL_AGENTS="claude codex gemini cursor copilot windsurf cline aider"
BEGIN_MARK="<!-- keelcode:begin"
END_MARK="<!-- keelcode:end -->"
# Blocks from earlier names (Keel 2.0 "keel:", 1.x "ae:") are recognised and replaced.
has_block() { grep -qE "^<!-- (keelcode|keel|ae):begin" "$1" 2>/dev/null; }

TARGET="."
AGENTS=""
DRY=0
COPY=0
UNINSTALL=0
HOOKS=0
CI=0
TIER="standard"
PLUGIN=0

usage() {
  cat <<EOF
KeelCode installer v$VERSION

Usage: install.sh [options]

  -t, --target DIR     Project to install into (default: current directory)
  -a, --agents LIST    Comma-separated: $(echo "$ALL_AGENTS" | tr ' ' ','),all
                       Default: claude,codex,gemini plus any agent whose config already exists
      --copy           Copy skills into .claude/skills instead of symlinking
      --hooks          Install a git pre-commit hook that blocks focused/skipped/retried tests
      --ci             Create .github/workflows/keelcode-guards.yml (once; yours to edit afterwards)
      --plugin         Project setup when KeelCode is installed as a plugin or extension (Claude
                       Code, Codex, Gemini CLI): skills and agents come from the plugin, so only
                       AGENTS.md, the agent's adapter and .agents/ (scripts, notes, checks) are
                       written. Defaults to --agents claude; pass --agents codex or gemini.
      --tier T         standard (default) or small: a compact, strictly step-by-step AGENTS.md
                       for smaller or local models. Re-run with the other tier to switch.
      --dry-run        Print what would change; write nothing
      --uninstall      Remove managed files and blocks; keep .agents/project and .agents/recipes
  -h, --help           Show this help
EOF
}

say()  { printf '  %s\n' "$*"; }
warn() { printf '  ! %s\n' "$*" >&2; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }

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

while [ $# -gt 0 ]; do
  case "$1" in
    -t|--target) TARGET=${2:?--target needs a directory}; shift 2 ;;
    -a|--agents) AGENTS=${2:?--agents needs a list}; shift 2 ;;
    --copy) COPY=1; shift ;;
    --hooks) HOOKS=1; shift ;;
    --ci) CI=1; shift ;;
    --plugin) PLUGIN=1; shift ;;
    --tier) TIER=${2:?--tier needs standard or small}; shift 2 ;;
    --dry-run) DRY=1; shift ;;
    --uninstall) UNINSTALL=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "unknown option: $1" ;;
  esac
done

[ -d "$TARGET" ] || die "target directory does not exist: $TARGET"
case "$TIER" in
  standard) AGENTS_TPL="$TPL/AGENTS.md" ;;
  small)    AGENTS_TPL="$TPL/AGENTS.small.md" ;;
  *) die "unknown tier: $TIER (use standard or small)" ;;
esac
[ -d "$TPL/.agents" ] && [ -d "$SKILLS_SRC" ] || die "template or skills not found next to installer: $SRC"
TARGET=$(cd "$TARGET" && pwd)

# ---------- agent selection ----------
detect_agents() {
  local list="claude codex gemini"
  [ -d "$TARGET/.cursor" ] && list="$list cursor"
  [ -f "$TARGET/.github/copilot-instructions.md" ] && list="$list copilot"
  [ -d "$TARGET/.windsurf" ] && list="$list windsurf"
  [ -e "$TARGET/.clinerules" ] && list="$list cline"
  [ -f "$TARGET/.aider.conf.yml" ] && list="$list aider"
  echo "$list"
}

if [ "$PLUGIN" = 1 ] && [ -z "$AGENTS" ]; then
  SELECTED="claude"
elif [ "$PLUGIN" = 1 ]; then
  SELECTED=$(echo "$AGENTS" | tr ',' ' ')
  for a in $SELECTED; do
    case " $ALL_AGENTS " in *" $a "*) ;; *) die "unknown agent: $a (valid: $ALL_AGENTS)" ;; esac
  done
elif [ -z "$AGENTS" ]; then
  SELECTED=$(detect_agents)
elif [ "$AGENTS" = "all" ]; then
  SELECTED=$ALL_AGENTS
else
  SELECTED=$(echo "$AGENTS" | tr ',' ' ')
  for a in $SELECTED; do
    case " $ALL_AGENTS " in *" $a "*) ;; *) die "unknown agent: $a (valid: $ALL_AGENTS)" ;; esac
  done
fi
has() { case " $SELECTED " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }

# ---------- primitives (all honour --dry-run) ----------
mkdirp() { [ "$DRY" = 1 ] || mkdir -p "$1"; }

write_file() { # write_file SRC DEST : overwrite a managed file
  say "write  ${2#"$TARGET"/}"
  [ "$DRY" = 1 ] && return 0
  mkdir -p "$(dirname "$2")"; cp "$1" "$2"
}

seed_file() { # seed_file SRC DEST : create only if missing (project memory)
  if [ -e "$2" ]; then say "keep   ${2#"$TARGET"/}"; return 0; fi
  write_file "$1" "$2"
}

remove() {
  [ -e "$1" ] || [ -L "$1" ] || return 0
  say "remove ${1#"$TARGET"/}"
  [ "$DRY" = 1 ] || rm -rf "$1"
}

# upsert_block FILE BLOCKFILE [NEWFILE_TEMPLATE]
# Replace the keelcode:begin..keelcode:end block in FILE, append it if absent, or create FILE.
upsert_block() {
  local file=$1 block=$2 newtpl=${3:-$2}
  if [ ! -f "$file" ]; then write_file "$newtpl" "$file"; return 0; fi
  say "update ${file#"$TARGET"/}"
  [ "$DRY" = 1 ] && return 0
  local tmp; tmp=$(mktemp)
  if has_block "$file"; then
    awk -v bf="$block" '
      BEGIN { while ((getline l < bf) > 0) blk = blk l "\n" }
      /^<!-- (keelcode|keel|ae):begin/ { if (!done) printf "%s", blk; done = 1; skip = 1; next }
      skip && /^<!-- (keelcode|keel|ae):end -->/ { skip = 0; next }
      !skip { print }' "$file" > "$tmp"
  else
    { cat "$file"; [ -n "$(tail -c1 "$file")" ] && echo; echo; cat "$block"; } > "$tmp"
  fi
  cat "$tmp" > "$file"; rm -f "$tmp"
}

# strip_block FILE : remove the managed block; delete FILE if nothing else remains
strip_block() {
  local file=$1
  [ -f "$file" ] && has_block "$file" || return 0
  say "strip  ${file#"$TARGET"/}"
  [ "$DRY" = 1 ] && return 0
  local tmp; tmp=$(mktemp)
  awk '
    /^<!-- (keelcode|keel|ae):begin/ { skip = 1; next }
    skip && /^<!-- (keelcode|keel|ae):end -->/ { skip = 0; next }
    !skip { print }' "$file" > "$tmp"
  if grep -q '[^[:space:]]' "$tmp"; then cat "$tmp" > "$file"; else rm -f "$file"; fi
  rm -f "$tmp"
}

hook_path() { # prints the pre-commit hook path, or fails if TARGET is not a git work tree
  git -C "$TARGET" rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 1
  local p; p=$(git -C "$TARGET" rev-parse --git-path hooks/pre-commit) || return 1
  case "$p" in /*) echo "$p" ;; *) echo "$TARGET/$p" ;; esac
}

# Skills copied into projects. keelcode-setup only makes sense inside the Claude Code plugin.
skill_names() { for d in "$SKILLS_SRC"/keelcode-*/; do n=$(basename "$d"); [ "$n" = keelcode-setup ] || echo "$n"; done; }

# Files from earlier names: Keel 2.0 ("keel-" skills, "keel" script) and 1.x ("ae-", "ae").
remove_legacy() {
  local n p old
  for n in $(skill_names) keelcode-setup; do
    for p in ae keel; do
      old="$p-${n#keelcode-}"
      remove "$TARGET/.agents/skills/$old"
      remove "$TARGET/.claude/skills/$old"
    done
  done
  for f in "$TARGET"/.claude/agents/ae-review-*.md "$TARGET"/.claude/agents/keel-review-*.md; do remove "$f"; done
  # Skills that were merged into others
  for old in keelcode-ship keelcode-discover keelcode-harden keelcode-spike keelcode-lean keelcode-document; do remove "$TARGET/.agents/skills/$old"; remove "$TARGET/.claude/skills/$old"; done
  remove "$TARGET/.agents/scripts/ae"
  remove "$TARGET/.agents/scripts/keel"
  for old in agentic-engineering keel; do
    remove "$TARGET/.cursor/rules/$old.mdc"
    remove "$TARGET/.windsurf/rules/$old.md"
    [ -d "$TARGET/.clinerules" ] && remove "$TARGET/.clinerules/$old.md"
  done
  return 0
}

# Block extracted from the template AGENTS.md
AGENTS_BLOCK=$(mktemp)
trap 'rm -f "$AGENTS_BLOCK"' EXIT
sed -n "/^$BEGIN_MARK/,/^$END_MARK/p" "$AGENTS_TPL" > "$AGENTS_BLOCK"

# ---------- uninstall ----------
if [ "$UNINSTALL" = 1 ]; then
  echo "Uninstalling KeelCode from $TARGET"
  remove_legacy
  for n in $(skill_names); do
    remove "$TARGET/.agents/skills/$n"
    remove "$TARGET/.claude/skills/$n"
  done
  for s in keelcode design-diff.py recall.py validate-skills.sh guard-tests.sh git-safety.sh check-evidence.sh; do remove "$TARGET/.agents/scripts/$s"; done
  if hook=$(hook_path) && [ -f "$hook" ] && grep -qE '^# (keelcode|keel|ae)-guard' "$hook"; then remove "$hook"; fi
  wf="$TARGET/.github/workflows/keelcode-guards.yml"
  if [ -f "$wf" ] && cmp -s "$wf" "$ADP/github/keelcode-guards.yml"; then remove "$wf"
  elif [ -f "$wf" ]; then say "kept   .github/workflows/keelcode-guards.yml (you edited it; delete it yourself if unwanted)"; fi
  remove "$TARGET/.agents/README.md"
  remove "$TARGET/.agents/.keelcode-version"
  for f in "$TARGET"/.claude/agents/keelcode-review-*.md; do remove "$f"; done
  remove "$TARGET/.cursor/rules/keelcode.mdc"
  remove "$TARGET/.windsurf/rules/keelcode.md"
  [ -d "$TARGET/.clinerules" ] && remove "$TARGET/.clinerules/keelcode.md"
  [ -f "$TARGET/.clinerules" ] && strip_block "$TARGET/.clinerules"
  strip_block "$TARGET/AGENTS.md"
  strip_block "$TARGET/CLAUDE.md"
  strip_block "$TARGET/.github/copilot-instructions.md"
  say "kept   .agents/project/ and .agents/recipes/ (your project memory)"
  say "manual: remove AGENTS.md from .gemini/settings.json and .aider.conf.yml if you added them only for KeelCode"
  echo "Done."
  exit 0
fi

# ---------- install ----------
echo "Installing KeelCode v$VERSION into $TARGET"
[ "$DRY" = 1 ] && echo "(dry run: nothing will be written)"
echo "Agents: $SELECTED   Tier: $TIER"

# Core: skills (managed, replaced whole so stale files disappear)
remove_legacy
[ "$PLUGIN" = 1 ] && say "plugin skills and review agents come from the Claude Code plugin; not copied"
for n in $( [ "$PLUGIN" = 1 ] || skill_names ); do
  remove "$TARGET/.agents/skills/$n" >/dev/null
  say "write  .agents/skills/$n/"
  if [ "$DRY" = 0 ]; then mkdir -p "$TARGET/.agents/skills"; cp -R "$SKILLS_SRC/$n" "$TARGET/.agents/skills/$n"; fi
done
for s in keelcode design-diff.py recall.py validate-skills.sh guard-tests.sh git-safety.sh check-evidence.sh; do
  write_file "$TPL/.agents/scripts/$s" "$TARGET/.agents/scripts/$s"
  [ "$DRY" = 1 ] || chmod +x "$TARGET/.agents/scripts/$s"
done
write_file "$TPL/.agents/README.md" "$TARGET/.agents/README.md"
[ "$DRY" = 1 ] || printf '%s\n' "$VERSION" > "$TARGET/.agents/.keelcode-version"

# Project memory: seeded once, never overwritten
seed_file "$TPL/.agents/project/profile.md" "$TARGET/.agents/project/profile.md"
seed_file "$TPL/.agents/project/lessons.md" "$TARGET/.agents/project/lessons.md"
seed_file "$TPL/.agents/recipes/README.md" "$TARGET/.agents/recipes/README.md"
seed_file "$TPL/.agents/recipes/checks.sh" "$TARGET/.agents/recipes/checks.sh"
[ "$DRY" = 1 ] || chmod +x "$TARGET/.agents/recipes/checks.sh"

# Scripts must keep Unix line endings in every clone, Windows included
ga="$TARGET/.gitattributes"
if ! { [ -f "$ga" ] && grep -qxF ".agents/** text eol=lf" "$ga"; }; then
  say "update .gitattributes (.agents/** keeps LF line endings)"
  [ "$DRY" = 1 ] || { { [ -s "$ga" ] && [ -n "$(tail -c1 "$ga")" ] && echo; echo ".agents/** text eol=lf"; } >> "$ga"; }
fi

# Past-chat digests quote the user: keep them out of git
gi="$TARGET/.gitignore"
if ! { [ -f "$gi" ] && grep -qxF ".agents/project/recall.md" "$gi"; }; then
  say "update .gitignore (ignore .agents/project/recall.md)"
  [ "$DRY" = 1 ] || { { [ -s "$gi" ] && [ -n "$(tail -c1 "$gi")" ] && echo; echo ".agents/project/recall.md"; } >> "$gi"; }
fi

# Entry point
upsert_block "$TARGET/AGENTS.md" "$AGENTS_BLOCK" "$AGENTS_TPL"

# ---------- adapters ----------
if has claude; then
  upsert_block "$TARGET/CLAUDE.md" "$ADP/claude/CLAUDE.block.md"
  [ "$PLUGIN" = 1 ] || mkdirp "$TARGET/.claude/skills"
  for n in $( [ "$PLUGIN" = 1 ] || skill_names ); do
    dest="$TARGET/.claude/skills/$n"
    remove "$dest" >/dev/null
    if [ "$COPY" = 0 ]; then
      say "link   .claude/skills/$n -> ../../.agents/skills/$n"
      if [ "$DRY" = 0 ] && ! ln -s "../../.agents/skills/$n" "$dest" 2>/dev/null; then
        warn "symlink failed; copying instead (re-run the installer after editing skills)"
        cp -R "$TARGET/.agents/skills/$n" "$dest"
      fi
    else
      say "copy   .claude/skills/$n/"
      [ "$DRY" = 1 ] || cp -R "$TARGET/.agents/skills/$n" "$dest"
    fi
  done
  [ "$PLUGIN" = 1 ] || for f in "$AGENTS_SRC"/*.md; do write_file "$f" "$TARGET/.claude/agents/$(basename "$f")"; done
fi

if has codex; then
  say "codex  nothing to add: reads AGENTS.md and .agents/skills natively"
fi

if has gemini; then
  gs="$TARGET/.gemini/settings.json"
  if [ ! -f "$gs" ]; then
    write_file "$ADP/gemini/settings.json" "$gs"
  elif grep -q '"AGENTS.md"' "$gs"; then
    say "keep   .gemini/settings.json (already loads AGENTS.md)"
  elif pick_python; then
    say "update .gemini/settings.json (add AGENTS.md to context.fileName)"
    if [ "$DRY" = 0 ]; then
      $PY -I - "$gs" <<'PY' || warn "could not parse .gemini/settings.json; add \"AGENTS.md\" to context.fileName by hand"
import json, sys
p = sys.argv[1]
with open(p, encoding="utf-8") as f:
    data = json.load(f)
ctx = data.setdefault("context", {})
names = ctx.get("fileName", "GEMINI.md")
names = [names] if isinstance(names, str) else list(names)
if "AGENTS.md" not in names:
    names.insert(0, "AGENTS.md")
if "GEMINI.md" not in names:
    names.append("GEMINI.md")
ctx["fileName"] = names
with open(p, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
PY
    fi
  else
    warn "Python 3 not found: add \"AGENTS.md\" to context.fileName in .gemini/settings.json by hand"
  fi
fi

if has cursor; then
  write_file "$ADP/cursor/keelcode.mdc" "$TARGET/.cursor/rules/keelcode.mdc"
fi

if has copilot; then
  mkdirp "$TARGET/.github"
  upsert_block "$TARGET/.github/copilot-instructions.md" "$ADP/copilot/copilot-instructions.block.md"
fi

if has windsurf; then
  write_file "$ADP/windsurf/keelcode.md" "$TARGET/.windsurf/rules/keelcode.md"
fi

if has cline; then
  if [ -f "$TARGET/.clinerules" ]; then
    upsert_block "$TARGET/.clinerules" "$ADP/cline/keelcode.block.md"
  else
    write_file "$ADP/cline/keelcode.md" "$TARGET/.clinerules/keelcode.md"
  fi
fi

if has aider; then
  ac="$TARGET/.aider.conf.yml"
  if [ ! -f "$ac" ]; then
    write_file "$ADP/aider/aider.conf.yml" "$ac"
  elif grep -q 'AGENTS.md' "$ac"; then
    say "keep   .aider.conf.yml (already reads AGENTS.md)"
  else
    warn "aider: .aider.conf.yml exists; add AGENTS.md to its 'read:' list by hand (not editing your YAML)"
  fi
fi

# ---------- guards ----------
if [ "$HOOKS" = 1 ]; then
  if ! hook=$(hook_path); then
    warn "--hooks: $TARGET is not a git repository; skipped the pre-commit hook"
  elif [ -f "$hook" ] && ! grep -qE '^# (keelcode|keel|ae)-guard' "$hook"; then
    warn "--hooks: a pre-commit hook already exists and is not ours; left untouched."
    warn "         Add this line to it (or to your husky/pre-commit/lefthook config):"
    warn "         bash .agents/scripts/guard-tests.sh --staged"
  else
    say "write  pre-commit hook ($hook)"
    if [ "$DRY" = 0 ]; then mkdir -p "$(dirname "$hook")"; cp "$ADP/git/pre-commit" "$hook"; chmod +x "$hook"; fi
  fi
fi

if [ "$CI" = 1 ]; then
  seed_file "$ADP/github/keelcode-guards.yml" "$TARGET/.github/workflows/keelcode-guards.yml"
fi

echo "Done. Next: open the project in your agent and ask it to run the keelcode-setup skill."
if [ "$DRY" = 0 ] && [ -d "$TARGET/.agents/skills" ]; then
  sh "$TARGET/.agents/scripts/validate-skills.sh" "$TARGET/.agents/skills" | sed 's/^/  /' || true
fi
