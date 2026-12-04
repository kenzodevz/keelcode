#!/usr/bin/env bash
# Release helper for the KeelCode repository.
#
#   bash scripts/release.sh 2.9.0                  set the new version everywhere and date the changelog
#   bash scripts/release.sh 2.9.0 --date 2026-12-31
#   bash scripts/release.sh --check                check that every version number matches
#
# Version numbers live in: .claude-plugin/plugin.json, .codex-plugin/plugin.json, gemini-extension.json,
# install.sh (VERSION=) and the managed-block markers in template/AGENTS.md and template/AGENTS.small.md
# (major.minor only). Write changes under "## Unreleased" in CHANGELOG.md as you work; the release
# turns that heading into the version and date.
set -u
cd "$(dirname "$0")/.." || exit 2

JSONS=".claude-plugin/plugin.json .codex-plugin/plugin.json gemini-extension.json"
json_ver() { sed -n 's/^[[:space:]]*"version":[[:space:]]*"\([^"]*\)".*/\1/p' "$1" | head -n1; }
inst_ver() { sed -n 's/^VERSION="\(.*\)"/\1/p' install.sh | head -n1; }
marker_ver() { sed -n 's/.*keelcode:begin — KeelCode v\([0-9][0-9]*\.[0-9][0-9]*\).*/\1/p' "$1" | head -n1; }

check() {
  local want bad=0 f v
  want=$(inst_ver)
  echo "install.sh: $want"
  for f in $JSONS; do
    v=$(json_ver "$f"); echo "$f: $v"
    [ "$v" = "$want" ] || { echo "  ❌ $f has $v, install.sh has $want"; bad=1; }
  done
  for f in template/AGENTS.md template/AGENTS.small.md; do
    v=$(marker_ver "$f"); echo "$f: v$v"
    [ "$v" = "${want%.*}" ] || { echo "  ❌ $f marker says v$v, expected v${want%.*}"; bad=1; }
  done
  if [ "$bad" = 1 ]; then echo "Versions differ. Fix them with: bash scripts/release.sh <version>"; return 1; fi
  echo "All versions match ($want)."
}

newer() { awk -v a="$1" -v b="$2" 'BEGIN { split(a, x, "."); split(b, y, "."); for (i = 1; i <= 3; i++) { if (x[i] + 0 > y[i] + 0) exit 0; if (x[i] + 0 < y[i] + 0) exit 1 } exit 1 }'; }
sub_file() { # sub_file FILE SED_EXPR (portable in-place edit)
  sed "$2" "$1" > "$1.tmp" && cat "$1.tmp" > "$1" && rm -f "$1.tmp"
}

case "${1:-}" in
  --check) check; exit $? ;;
  ""|-h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
esac

new=$1; shift
date=$(date +%Y-%m-%d)
while [ $# -gt 0 ]; do
  case "$1" in
    --date) date=${2:-}; shift 2 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done
printf '%s' "$new" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || { echo "Version must look like 2.9.0 (got: $new)" >&2; exit 2; }
old=$(inst_ver)
newer "$new" "$old" || { echo "New version $new must be higher than the current $old." >&2; exit 2; }

for f in $JSONS; do sub_file "$f" "s/\"version\":[[:space:]]*\"[^\"]*\"/\"version\": \"$new\"/"; done
sub_file install.sh "s/^VERSION=\".*\"/VERSION=\"$new\"/"
for f in template/AGENTS.md template/AGENTS.small.md; do
  sub_file "$f" "s/KeelCode v[0-9][0-9]*\.[0-9][0-9]*/KeelCode v${new%.*}/"
done

if grep -q '^## Unreleased' CHANGELOG.md; then
  sub_file CHANGELOG.md "s/^## Unreleased.*/## $new — $date/"
  note="CHANGELOG: \"## Unreleased\" is now \"## $new — $date\"."
else
  awk -v h="## $new — $date" 'NR == 1 { print; print ""; print h; print "- TODO: describe what changed."; next } { print }' CHANGELOG.md > CHANGELOG.md.tmp && mv CHANGELOG.md.tmp CHANGELOG.md
  note="CHANGELOG: added \"## $new — $date\". Replace the TODO line with what changed."
fi

echo "Released $old → $new."
echo "$note"
check >/dev/null || { echo "Something didn't update; run: bash scripts/release.sh --check" >&2; exit 1; }
echo
echo "Next:"
echo "  bash tests/run.sh"
echo "  git add -A && git commit -m \"chore: release v$new\" && git push"
