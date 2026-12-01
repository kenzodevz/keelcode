#!/usr/bin/env bash
# KeelCode spec evidence: every acceptance criterion of an Implemented spec is referenced by a test.
#
#   check-evidence.sh                       all specs with "Status: Implemented" under docs/specs
#   check-evidence.sh --specs-dir DIR       same, under DIR (when the profile names another location)
#   check-evidence.sh path/to/spec.md ...   these specs, whatever their status
#
# A spec in docs/specs/<id>-<slug>/spec.md has rows like "| AC-3 | ... |". Its tests reference
# the qualified ID "<id>:AC-3" in a test name or comment. An AC whose row contains "(manual)" is
# proven by a manual QA step instead and is skipped. Only files that look like tests count.
#
# Exit 0 = every AC has a test, 1 = some are missing, 2 = usage error.
set -uo pipefail

specs_dir="docs/specs"
explicit=()
while [ $# -gt 0 ]; do
  case "$1" in
    --specs-dir) specs_dir=${2:-}; [ -n "$specs_dir" ] || { echo "check-evidence: --specs-dir needs a path" >&2; exit 2; }; shift 2 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    -*) echo "check-evidence: unknown option $1" >&2; exit 2 ;;
    *) explicit+=("$1"); shift ;;
  esac
done

TEST_PATH='(^|/)(tests?|__tests__|spec|e2e|testing)/|(^|/)test_[^/]*\.py$|_test\.(go|py|exs?)$|[._-](test|spec)s?\.[A-Za-z0-9]+$|Tests?\.(java|kt|cs|swift|php)$'
NOT_TEST='(^|/)(docs|\.agents|node_modules|vendor|dist|build|target)/|\.(md|mdx|txt|rst)$'

# Specs to check
specs=()
if [ ${#explicit[@]} -gt 0 ]; then
  for s in "${explicit[@]}"; do
    [ -f "$s" ] || { echo "check-evidence: no such spec: $s" >&2; exit 2; }
    specs+=("$s")
  done
elif [ -d "$specs_dir" ]; then
  while IFS= read -r s; do
    grep -Eq '^Status:[[:space:]]*Implemented' "$s" && specs+=("$s")
  done < <(find "$specs_dir" -mindepth 2 -maxdepth 2 -name spec.md | sort)
fi

if [ ${#specs[@]} -eq 0 ]; then
  echo "OK: no implemented specs to check"
  exit 0
fi

# Candidate test files
if git rev-parse --git-dir >/dev/null 2>&1; then
  files=$(git ls-files --cached --others --exclude-standard)
else
  files=$(find . -type f -not -path './.git/*' | sed 's#^\./##')
fi
tests=$(printf '%s\n' "$files" | grep -E "$TEST_PATH" | grep -Ev "$NOT_TEST" || true)

missing=0 checked=0
for s in "${specs[@]}"; do
  dir=$(basename "$(dirname "$s")")
  id=${dir%%-*}
  while IFS= read -r ac; do
    [ -n "$ac" ] || continue
    checked=$((checked + 1))
    qid="$id:$ac"
    found=""
    if [ -n "$tests" ]; then
      while IFS= read -r f; do
        [ -f "$f" ] || continue
        if grep -Eq "(^|[^A-Za-z0-9])${id}:${ac}([^0-9]|$)" "$f"; then found=$f; break; fi
      done <<< "$tests"
    fi
    if [ -z "$found" ]; then
      echo "MISSING $qid"
      missing=$((missing + 1))
    fi
  done < <(grep -E '^\|[[:space:]]*AC-[0-9]+[[:space:]]*\|' "$s" | grep -v '(manual)' | sed -E 's/^\|[[:space:]]*(AC-[0-9]+).*/\1/')
done

if [ "$missing" -gt 0 ]; then
  echo
  echo "KeelCode evidence: $missing of $checked acceptance criteria have no test referencing them."
  echo "Name each test after its criterion, e.g. test('142:AC-3 rejects expired token'), or mark the AC row (manual)."
  exit 1
fi
echo "OK: $checked acceptance criteria in ${#specs[@]} spec(s) each have a test"
exit 0
