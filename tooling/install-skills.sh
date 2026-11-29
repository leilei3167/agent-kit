#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SKILLS_SOURCE="$REPO_ROOT/skills"
TARGET_SKILL="${1:-}"

if [ ! -d "$SKILLS_SOURCE" ]; then
  echo "Skills directory not found: $SKILLS_SOURCE" >&2
  exit 1
fi

TARGETS=(
  "$HOME/.agents/skills"
  "$HOME/.gemini/config/skills"
)

for target in "${TARGETS[@]}"; do
  mkdir -p "$target"
done

for dir in "$SKILLS_SOURCE"/*/; do
  [ -d "$dir" ] || continue
  name="$(basename "$dir")"
  if [ -n "$TARGET_SKILL" ] && [ "$name" != "$TARGET_SKILL" ]; then
    continue
  fi
  if [ ! -f "$dir/SKILL.md" ]; then
    echo "Skipping $name: missing SKILL.md" >&2
    continue
  fi
  for target in "${TARGETS[@]}"; do
    rm -rf "${target:?}/$name"
    cp -R "$dir" "$target/$name"
    echo "Installed [$name] -> $target/$name"
  done
done
