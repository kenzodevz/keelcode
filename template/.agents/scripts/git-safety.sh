#!/usr/bin/env bash
# KeelCode git safety: blocks changes that should never reach a repository.
#
#   git-safety.sh                 check staged changes (pre-commit hook)
#   git-safety.sh --base <ref>    check <ref>...HEAD (CI on a pull request)
#   git-safety.sh --worktree      check every uncommitted change, staged or not
#   git-safety.sh --all           check every tracked file as it is now (full-repository audit)
#
# Blocks: merge-conflict markers, secrets (cloud keys, tokens, private keys), .env files and
# key files, and files larger than KEELCODE_MAX_FILE_MB (default 10). Found secrets are never
# printed in full. A line with "keelcode-allow: <reason>" is let through, so a deliberate
# exception (a documented fake key) stays visible in review.
# Exit 0 = clean, 1 = blocked, 2 = usage or git error.
set -uo pipefail

mode=staged base=""
while [ $# -gt 0 ]; do
  case "$1" in
    --base) base=${2:-}; [ -n "$base" ] || { echo "git-safety: --base needs a ref" >&2; exit 2; }; mode=base; shift 2 ;;
    --staged) mode=staged; shift ;;
    --worktree) mode=worktree; shift ;;
    --all) mode=all; shift ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    *) echo "git-safety: unknown option $1" >&2; exit 2 ;;
  esac
done
git rev-parse --git-dir >/dev/null 2>&1 || { echo "git-safety: not a git repository" >&2; exit 2; }

if [ "$mode" = base ]; then
  git rev-parse --verify -q "$base^{commit}" >/dev/null || { echo "git-safety: unknown ref $base" >&2; exit 2; }
  range=("$base...HEAD"); blob_of() { echo "HEAD:$1"; }
elif [ "$mode" = worktree ] && git rev-parse --verify -q HEAD >/dev/null; then
  range=(HEAD); blob_of() { echo ""; }
else
  range=(--cached); blob_of() { echo ":$1"; }
fi

max_mb=${KEELCODE_MAX_FILE_MB:-10}
blocked=0
block() { printf 'BLOCKED %s  %s\n' "$1" "$2"; blocked=1; }
mask() { printf '%s' "$1" | sed -E 's/^[[:space:]]*//' | cut -c1-12 | sed 's/$/… (hidden)/'; }

SECRETS=(
  'AKIA[0-9A-Z]{16}|AWS access key'
  'ASIA[0-9A-Z]{16}|AWS temporary access key'
  '-----BEGIN ([A-Z]+ )*PRIVATE KEY-----|private key'
  'gh[pousr]_[A-Za-z0-9]{36,}|GitHub token'
  'github_pat_[A-Za-z0-9_]{40,}|GitHub fine-grained token'
  '(sk|rk)_live_[0-9A-Za-z]{20,}|Stripe live key'
  'xox[baprs]-[0-9A-Za-z-]{10,}|Slack token'
  'AIza[0-9A-Za-z_-]{35}|Google API key'
  'sk-ant-[A-Za-z0-9_-]{20,}|Anthropic API key'
  'sk-proj-[A-Za-z0-9_-]{20,}|OpenAI API key'
  'glpat-[A-Za-z0-9_-]{20,}|GitLab token'
  'npm_[A-Za-z0-9]{36}|npm token'
)

if [ "$mode" = all ]; then
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    name=${path##*/}
    case "$name" in
      .env.example|.env.sample|.env.template|.env.dist) ;;
      .env|.env.*) block "$path" ".env file is tracked: git rm --cached it, add it to .gitignore, and rotate what it held" ;;
      *.pem|*.p12|*.pfx|*.key|id_rsa|id_dsa|id_ecdsa|id_ed25519) block "$path" "key or certificate file is tracked: remove it from git and rotate it" ;;
    esac
  done < <(git ls-files)
  if git rev-parse --verify -q HEAD >/dev/null; then
    while IFS= read -r line; do
      [ -n "$line" ] && block "${line%% *}" "file is ${line#* } MB (limit ${max_mb} MB): use Git LFS or keep it out of the repository"
    done < <(git ls-tree -r -l HEAD | awk -v m=$((max_mb * 1024 * 1024)) '$4 != "-" && $4 > m { print $5 " " int($4/1048576) }')
  fi
  while IFS= read -r hit; do
    [ -n "$hit" ] || continue
    case "$hit" in *"keelcode-allow:"*) continue ;; esac
    block "$(printf '%s' "$hit" | cut -d: -f1,2)" "merge-conflict marker left in the file"
  done < <(git grep -n -I -E -e '^(<<<<<<<|>>>>>>>)( |$)' 2>/dev/null || true)
  for entry in "${SECRETS[@]}"; do
    pat=${entry%|*}; what=${entry##*|}
    while IFS= read -r hit; do
      [ -n "$hit" ] || continue
      case "$hit" in *"keelcode-allow:"*) continue ;; esac
      loc=$(printf '%s' "$hit" | cut -d: -f1,2)
      block "$loc" "$what found ($(mask "$(printf '%s' "$hit" | cut -d: -f3- | grep -Eo -e "$pat" | head -n1)")): remove it, rotate it, and load it from an environment variable or secret manager"
    done < <(git grep -n -I -E -e "$pat" 2>/dev/null || true)
  done
  if [ "$blocked" = 1 ]; then
    printf '\nKeelCode git safety: the repository contains things that must not be in git.\nRemove them, and rotate every secret: it stays in the history even after deletion.\n'
    exit 1
  fi
  exit 0
fi

# Files that should never be committed, whatever they contain
while IFS= read -r path; do
  [ -n "$path" ] || continue
  name=${path##*/}
  case "$name" in
    .env.example|.env.sample|.env.template|.env.dist) ;;
    .env|.env.*) block "$path" ".env file: keep it out of git (add it to .gitignore; commit .env.example with names only)" ;;
    *.pem|*.p12|*.pfx|*.key|id_rsa|id_dsa|id_ecdsa|id_ed25519) block "$path" "key or certificate file: never commit it" ;;
  esac
  b=$(blob_of "$path")
  if [ -n "$b" ]; then size=$(git cat-file -s "$b" 2>/dev/null || echo 0)
  else size=$(wc -c < "$path" 2>/dev/null || echo 0); fi
  if [ "${size:-0}" -gt $((max_mb * 1024 * 1024)) ]; then
    block "$path" "file is $((size / 1024 / 1024)) MB (limit ${max_mb} MB): use Git LFS or keep it out of the repository"
  fi
done < <(git diff "${range[@]}" --name-only --no-color --diff-filter=AMR)

# Added lines: conflict markers and secrets
while IFS=$'\t' read -r path line content; do
  [ -n "$path" ] || continue
  case "$content" in *"keelcode-allow:"*) continue ;; esac
  if printf '%s' "$content" | grep -Eq '^(<<<<<<<|>>>>>>>)( |$)'; then
    block "$path:$line" "merge-conflict marker left in the file: resolve the conflict first"
    continue
  fi
  for entry in "${SECRETS[@]}"; do
    pat=${entry%|*}; what=${entry##*|}
    if printf '%s' "$content" | grep -Eq -e "$pat"; then
      block "$path:$line" "$what found ($(mask "$(printf '%s' "$content" | grep -Eo -e "$pat" | head -n1)")): remove it, rotate it, and load it from an environment variable or secret manager"
      break
    fi
  done
done < <(git diff "${range[@]}" -U0 --no-color --no-ext-diff --src-prefix=a/ --dst-prefix=b/ --diff-filter=AMR | awk '
  /^\+\+\+ / { path = substr($0, 7); next }
  /^@@ /     { split($3, a, ","); ln = substr(a[1], 2) + 0; next }
  /^\+/      { printf "%s\t%d\t%s\n", path, ln, substr($0, 2); ln++; next }
')

if [ "$blocked" = 1 ]; then
  cat <<'EOF'

KeelCode git safety: these changes must not be committed. Fix them; don't bypass with --no-verify.
A secret that was ever committed or pushed must be rotated (replaced) even after you remove it.
A deliberate, reviewed exception on one line: add  keelcode-allow: <reason>  to that line.
EOF
  exit 1
fi
exit 0
