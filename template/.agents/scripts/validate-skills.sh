#!/usr/bin/env sh
# Validate Agent Skills: frontmatter shape, name/dir match, description length, relative links.
# Usage: validate-skills.sh [skills-dir]   (default: the skills/ folder next to this script's parent)
# Exit 0 when every skill is valid, 1 otherwise.
set -u

here=$(cd "$(dirname "$0")" && pwd)
dir=${1:-"$here/../skills"}
fail=0
count=0

err() { printf 'FAIL %s: %s\n' "$1" "$2"; fail=1; }

if [ ! -d "$dir" ]; then
  if [ -z "${1:-}" ]; then
    echo "OK: no .agents/skills folder here (skills come from a plugin)"
    exit 0
  fi
  echo "FAIL: skills directory not found: $dir"
  exit 1
fi

for skill in "$dir"/*/; do
  [ -d "$skill" ] || continue
  skill=${skill%/}
  base=$(basename "$skill")
  file="$skill/SKILL.md"
  count=$((count + 1))

  if [ ! -f "$file" ]; then err "$base" "missing SKILL.md"; continue; fi

  first=$(head -n 1 "$file")
  if [ "$first" != "---" ]; then err "$base" "first line must be '---'"; continue; fi

  # Frontmatter = lines between the first and second '---'.
  fm=$(awk 'NR==1{next} /^---[[:space:]]*$/{exit} {print}' "$file")
  closed=$(awk 'NR>1 && /^---[[:space:]]*$/{print "yes"; exit}' "$file")
  if [ "$closed" != "yes" ]; then err "$base" "frontmatter not closed with '---'"; continue; fi

  name=$(printf '%s\n' "$fm" | sed -n 's/^name:[[:space:]]*//p' | head -n 1 | tr -d '\r')
  desc=$(printf '%s\n' "$fm" | sed -n 's/^description:[[:space:]]*//p' | head -n 1 | tr -d '\r')

  if [ -z "$name" ]; then err "$base" "missing name"; fi
  if [ -n "$name" ] && [ "$name" != "$base" ]; then err "$base" "name '$name' does not match directory"; fi
  if [ -n "$name" ] && ! printf '%s' "$name" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$'; then
    err "$base" "name must be lowercase letters, digits and single hyphens"
  fi
  if [ ${#name} -gt 64 ]; then err "$base" "name longer than 64 characters"; fi
  if [ -z "$desc" ]; then err "$base" "missing description"; fi
  if [ ${#desc} -gt 1024 ]; then err "$base" "description longer than 1024 characters (${#desc})"; fi
  case "$desc" in *'<'*|*'>'*) err "$base" "description must not contain angle brackets";; esac

  # Quick card: a short checklist near the top, so small models can follow the skill
  # without reading the whole file. Must start within 12 lines after the frontmatter
  # and be at most 30 lines long (up to the next "## " heading).
  card=$(awk '
    NR==1 { next }
    !fmdone && /^---[[:space:]]*$/ { fmdone = 1; body = 0; next }
    !fmdone { next }
    { body++ }
    /^## Quick card[[:space:]]*$/ && !start { start = body; next }
    start && !end && /^## / { end = body }
    END {
      if (!start) { print "missing"; exit }
      if (!end) end = body + 1
      print start, end - start - 1
    }' "$file")
  if [ "$card" = "missing" ]; then
    err "$base" "missing '## Quick card' section"
  else
    set -- $card
    if [ "$1" -gt 12 ]; then err "$base" "quick card starts at body line $1; move it to the top (within 12 lines)"; fi
    if [ "$2" -gt 30 ]; then err "$base" "quick card is $2 lines; keep it at 30 or fewer"; fi
  fi

  # Relative Markdown links inside the skill must resolve.
  links=$(grep -o '](\([^)#:]*\))' "$file" | sed 's/^](//; s/)$//' | grep -v '^$' || true)
  for link in $links; do
    case "$link" in http*|/*) continue;; esac
    if [ ! -e "$skill/$link" ]; then err "$base" "broken link: $link"; fi
  done
done

if [ "$count" -eq 0 ]; then echo "FAIL: no skills found in $dir"; exit 1; fi
if [ "$fail" -eq 0 ]; then echo "OK: $count skills valid"; fi
exit "$fail"
