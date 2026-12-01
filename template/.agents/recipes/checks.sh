#!/usr/bin/env bash
# Project check ladder: the ONE command that agents (keelcode-verify) and CI both run,
# so "verified" means the same thing everywhere.
#
# The keelcode-verify skill fills this in from .agents/project/profile.md and sets CONFIGURED=1.
# Keep commands non-interactive and isolated (see .agents/recipes/verify.md). Commit this file.
set -euo pipefail

CONFIGURED=0

if [ "$CONFIGURED" != 1 ]; then
  msg="KeelCode: .agents/recipes/checks.sh is not configured yet. Ask your agent to run the keelcode-verify skill."
  [ -n "${GITHUB_ACTIONS:-}" ] && echo "::warning::$msg"
  echo "$msg" >&2
  exit 0
fi

cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)"

step() { printf '\n=== %s: %s\n' "$1" "${*:2}"; "${@:2}"; }

# Uncomment and adapt the rungs this project has. Remove the ones it doesn't.
# step install    npm ci
# step format     npx prettier --check .
# step lint       npm run lint
# step typecheck  npx tsc --noEmit
# step test       npm test
# step build      npm run build
# step audit      npm audit --audit-level=high

echo
echo "All checks passed."
