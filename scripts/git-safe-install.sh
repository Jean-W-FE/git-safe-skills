#!/usr/bin/env bash
set -euo pipefail

AGENT="${1:-}"
[ $# -gt 0 ] && shift || true
PROJECT_DIR="$PWD"

usage() {
  cat <<'EOF'
Usage: git-safe-install <agent> [--project PATH]

Agents:
  codex        copy native skills to ${CODEX_HOME:-~/.codex}/skills
  cursor       write .cursor/rules/git-safe.mdc
  claude-code  update CLAUDE.md
  opencode     update AGENTS.md
  workbuddy    update AGENTS.md
  generic      update AGENTS.md
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --project|-p) shift; PROJECT_DIR="${1:?--project needs a path}" ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 2 ;;
  esac
  shift
done

[ -n "$AGENT" ] || { usage; exit 2; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
INSTRUCTIONS="$PKG_DIR/agent-instructions/git-safe.md"
START="<!-- git-safe-skills:start -->"
END="<!-- git-safe-skills:end -->"

copy_codex() {
  local dest="${CODEX_HOME:-$HOME/.codex}/skills"
  mkdir -p "$dest"
  cp -R "$PKG_DIR/skills/"* "$dest/"
  echo "Installed Codex skills to $dest"
}

write_block() {
  local file="$1" body tmp
  mkdir -p "$(dirname "$file")"
  body="$(cat "$INSTRUCTIONS")"
  tmp="$(mktemp)"
  if [ -f "$file" ]; then
    awk -v start="$START" -v end="$END" '
      $0 == start {skip=1; next}
      $0 == end {skip=0; next}
      !skip {print}
    ' "$file" > "$tmp"
  fi
  {
    cat "$tmp"
    printf '\n%s\n%s\n%s\n' "$START" "$body" "$END"
  } > "$file"
  echo "Installed Git Safe instructions to $file"
}

write_cursor() {
  local file="$PROJECT_DIR/.cursor/rules/git-safe.mdc" tmp
  mkdir -p "$(dirname "$file")"
  tmp="$(mktemp)"
  {
    printf '%s\n' '---'
    printf '%s\n' 'description: Use safe Git pull and push helpers for non-destructive repository updates.'
    printf '%s\n' 'alwaysApply: false'
    printf '%s\n\n' '---'
    cat "$INSTRUCTIONS"
  } > "$tmp"
  mv "$tmp" "$file"
  echo "Installed Cursor rule to $file"
}

case "$AGENT" in
  codex) copy_codex ;;
  cursor) write_cursor ;;
  claude|claude-code) write_block "$PROJECT_DIR/CLAUDE.md" ;;
  opencode|workbuddy|generic|agents) write_block "$PROJECT_DIR/AGENTS.md" ;;
  *) echo "Unknown agent: $AGENT" >&2; usage; exit 2 ;;
esac
