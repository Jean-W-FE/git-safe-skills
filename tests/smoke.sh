#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

git config --global init.defaultBranch >/dev/null 2>&1 || true

git -C "$TMP" init --bare remote.git >/dev/null
git clone "$TMP/remote.git" "$TMP/work" >/dev/null 2>&1
git -C "$TMP/work" config user.email test@example.com
git -C "$TMP/work" config user.name "Test User"
printf 'hello\n' > "$TMP/work/file.txt"
git -C "$TMP/work" add file.txt
git -C "$TMP/work" commit -m "init" >/dev/null
git -C "$TMP/work" push -u origin HEAD >/dev/null 2>&1

"$ROOT/skills/git-pull-safe/scripts/git-pull-safe.sh" status --repo "$TMP/work" >/dev/null
"$ROOT/skills/git-push-safe/scripts/git-push-safe.sh" status --repo "$TMP/work" >/dev/null
"$ROOT/scripts/git-safe-install.sh" cursor --project "$TMP/project" >/dev/null
"$ROOT/scripts/git-safe-install.sh" claude-code --project "$TMP/project" >/dev/null
"$ROOT/scripts/git-safe-install.sh" opencode --project "$TMP/project" >/dev/null
test -f "$TMP/project/.cursor/rules/git-safe.mdc"
test -f "$TMP/project/CLAUDE.md"
test -f "$TMP/project/AGENTS.md"

git -C "$TMP/work" checkout -b feature >/dev/null
printf 'change\n' >> "$TMP/work/file.txt"
"$ROOT/skills/git-push-safe/scripts/git-push-safe.sh" push --repo "$TMP/work" --all-changes -m "test: change" >/dev/null 2>&1

test -z "$(git -C "$TMP/work" status --porcelain)"
