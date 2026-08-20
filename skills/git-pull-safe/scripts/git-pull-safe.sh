#!/usr/bin/env bash
set -euo pipefail

COMMAND="${1:-status}"
[ $# -gt 0 ] && shift || true
REBASE=1
AUTOSTASH=1
REPOS=()

usage() {
  cat <<'EOF'
Usage: git-pull-safe [status|pull] [--repo PATH] [--no-autostash] [--no-rebase]

Runs on the current Git repo, or direct child Git repos when the current folder is not a repo.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --repo|-r) shift; REPOS+=("${1:?--repo needs a path}") ;;
    --no-autostash) AUTOSTASH=0 ;;
    --no-rebase) REBASE=0 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 2 ;;
  esac
  shift
done

is_repo() { git -C "$1" rev-parse --is-inside-work-tree >/dev/null 2>&1; }
branch() { git -C "$1" branch --show-current 2>/dev/null || echo "detached"; }
upstream() { git -C "$1" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || true; }
dirty() { [ -n "$(git -C "$1" status --porcelain)" ]; }
conflicts() { git -C "$1" diff --name-only --diff-filter=U; }

discover_repos() {
  if [ "${#REPOS[@]}" -gt 0 ]; then printf '%s\n' "${REPOS[@]}"; return; fi
  if is_repo "."; then pwd; return; fi
  find . -mindepth 2 -maxdepth 2 -name .git -type d -prune | sed 's#/\?\.git$##' | sort
}

ahead_behind() {
  local repo="$1" up="$2"
  git -C "$repo" rev-list --left-right --count "HEAD...$up" 2>/dev/null | awk '{print $1, $2}'
}

print_status() {
  local repo="$1" up ab cf
  is_repo "$repo" || { echo "FAIL $repo is not a Git repo"; return 1; }
  up="$(upstream "$repo")"
  cf="$(conflicts "$repo")"
  echo "== $repo =="
  echo "branch: $(branch "$repo")"
  if [ -n "$up" ]; then
    ab="$(ahead_behind "$repo" "$up")"
    echo "upstream: $up"
    echo "ahead/behind: ${ab:-0 0}"
  else
    echo "upstream: none"
  fi
  if [ -n "$cf" ]; then echo "$cf" | sed 's/^/conflict: /'; fi
  if dirty "$repo"; then
    echo "local changes:"
    git -C "$repo" status --short | sed 's/^/  /'
  else
    echo "local changes: none"
  fi
  echo
}

pull_repo() {
  local repo="$1" up stash_made=0
  is_repo "$repo" || { echo "FAIL $repo is not a Git repo"; return 1; }
  echo "== $repo =="
  if [ -n "$(conflicts "$repo")" ]; then
    echo "STOP unresolved conflicts:"
    conflicts "$repo" | sed 's/^/  /'
    return 1
  fi
  git -C "$repo" fetch --prune
  up="$(upstream "$repo")"
  if [ -z "$up" ]; then echo "SKIP no upstream branch"; echo; return 0; fi
  if dirty "$repo"; then
    if [ "$AUTOSTASH" != "1" ]; then
      echo "STOP local changes exist; rerun without --no-autostash or commit first"
      git -C "$repo" status --short | sed 's/^/  /'
      return 1
    fi
    git -C "$repo" stash push -u -m "git-pull-safe autostash $(date +%Y%m%d-%H%M%S)"
    stash_made=1
  fi
  if [ "$REBASE" = "1" ]; then git -C "$repo" pull --rebase; else git -C "$repo" pull; fi
  if [ "$stash_made" = "1" ]; then
    if git -C "$repo" stash pop; then
      echo "OK updated and restored local changes"
    else
      echo "STOP conflicts while restoring local changes:"
      conflicts "$repo" | sed 's/^/  /'
      return 1
    fi
  else
    echo "OK updated"
  fi
  echo
}

FAILED=0
case "$COMMAND" in
  status) while IFS= read -r repo; do print_status "$repo" || FAILED=1; done < <(discover_repos) ;;
  pull) while IFS= read -r repo; do pull_repo "$repo" || FAILED=1; done < <(discover_repos) ;;
  *) echo "Unknown command: $COMMAND" >&2; usage; exit 2 ;;
esac
exit "$FAILED"
