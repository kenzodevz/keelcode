#!/usr/bin/env bash
# KeelCode test guard: blocks added lines in test files that focus, skip, retry or slow down tests.
#
#   guard-tests.sh                 check staged changes (pre-commit hook)
#   guard-tests.sh --base <ref>    check <ref>...HEAD (CI on a pull request)
#   guard-tests.sh --worktree      check all uncommitted changes, staged or not
#
# Exit 0 = clean, 1 = blocked, 2 = usage or git error.
# A line containing "keelcode-allow: <reason>" is let through, so a human can make a deliberate,
# reviewable exception. Deleted test files are reported as warnings for the reviewer.
set -uo pipefail

mode=staged base=""
while [ $# -gt 0 ]; do
  case "$1" in
    --base) base=${2:-}; [ -n "$base" ] || { echo "guard-tests: --base needs a ref" >&2; exit 2; }; mode=base; shift 2 ;;
    --staged) mode=staged; shift ;;
    --worktree) mode=worktree; shift ;;
    -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
    *) echo "guard-tests: unknown option $1" >&2; exit 2 ;;
  esac
done

git rev-parse --git-dir >/dev/null 2>&1 || { echo "guard-tests: not a git repository" >&2; exit 2; }

if [ "$mode" = base ]; then
  git rev-parse --verify -q "$base^{commit}" >/dev/null || { echo "guard-tests: unknown ref $base" >&2; exit 2; }
  range=("$base...HEAD")
elif [ "$mode" = worktree ]; then
  if git rev-parse --verify -q HEAD >/dev/null; then range=(HEAD); else range=(--cached); fi
else
  range=(--cached)
fi

# Paths that are tests. Docs and KeelCode files never are.
TEST_PATH='(^|/)(tests?|__tests__|spec|e2e|testing)/|(^|/)test_[^/]*\.py$|_test\.(go|py|exs?)$|[._-](test|spec)s?\.[A-Za-z0-9]+$|Tests?\.(java|kt|cs|swift|php)$'
NOT_TEST='(^|/)(docs|\.agents)/|\.(md|mdx|txt|rst)$'

# What an added line must not do. No \b or \s, so it works with BSD and GNU grep.
B='(^|[^A-Za-z0-9_])'
FOCUS="\.only[[:space:]]*\(|${B}f(it|describe|context)[[:space:]]*\("
SKIP="\.skip[[:space:]]*\(|${B}x(it|describe|context|test)([[:space:]]*\(|[[:space:]]+['\"])|@pytest\.mark\.(skip|skipif|xfail)|pytest\.skip[[:space:]]*\(|@unittest\.skip|${B}t\.Skip(f|Now)?[[:space:]]*\(|#\[ignore\]|@(Disabled|Ignore)([^A-Za-z]|$)|markTestSkipped"
TIMEOUT="jest\.setTimeout|testTimeout|hookTimeout|this\.timeout[[:space:]]*\(|test\.setTimeout[[:space:]]*\(|@pytest\.mark\.timeout|setDefaultTimeout"
RETRY="@pytest\.mark\.flaky|jest\.retryTimes|${B}retries[[:space:]]*:|\.retries[[:space:]]*\(|@RepeatedTest|@Flaky"

blocked=0

# Added lines as "path<TAB>line<TAB>content".
while IFS=$'\t' read -r path line content; do
  [ -n "$path" ] || continue
  printf '%s' "$path" | grep -Eq "$TEST_PATH" || continue
  printf '%s' "$path" | grep -Eq "$NOT_TEST" && continue
  case "$content" in *"keelcode-allow:"*|*"keel-allow:"*|*"ae-allow:"*) continue ;; esac
  why=""
  if printf '%s' "$content" | grep -Eq "$FOCUS"; then why="focuses a test (others stop running)"
  elif printf '%s' "$content" | grep -Eq "$SKIP"; then why="skips a test"
  elif printf '%s' "$content" | grep -Eq "$TIMEOUT"; then why="raises a test timeout"
  elif printf '%s' "$content" | grep -Eq "$RETRY"; then why="retries or marks a test flaky"
  fi
  if [ -n "$why" ]; then
    printf 'BLOCKED %s:%s %s\n    %s\n' "$path" "$line" "$why" "$(printf '%s' "$content" | sed 's/^[[:space:]]*//')"
    blocked=1
  fi
done < <(git diff "${range[@]}" -U0 --no-color --no-ext-diff --src-prefix=a/ --dst-prefix=b/ --diff-filter=AMR | awk '
  /^\+\+\+ / { path = substr($0, 7); next }
  /^@@ /     { split($3, a, ","); ln = substr(a[1], 2) + 0; next }
  /^\+/      { printf "%s\t%d\t%s\n", path, ln, substr($0, 2); ln++; next }
')

while IFS= read -r path; do
  [ -n "$path" ] || continue
  if printf '%s' "$path" | grep -Eq "$TEST_PATH" && ! printf '%s' "$path" | grep -Eq "$NOT_TEST"; then
    echo "WARN deleted test file: $path (reviewer: confirm the behaviour it covered is gone or tested elsewhere)"
    [ -n "${GITHUB_ACTIONS:-}" ] && echo "::warning file=$path::deleted test file"
  fi
done < <(git diff "${range[@]}" --name-only --no-color --diff-filter=D)

if [ "$blocked" = 1 ]; then
  cat <<'EOF'

KeelCode guard: tests must not be focused, skipped, retried or given longer timeouts to get green.
Fix the cause instead. If the exception is deliberate and reviewed, add  keelcode-allow: <reason>  on that line.
EOF
  exit 1
fi
exit 0
