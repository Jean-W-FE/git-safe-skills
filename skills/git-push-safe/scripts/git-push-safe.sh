#!/usr/bin/env bash
set -euo pipefail

COMMAND="${1:-status}"
[ $# -gt 0 ] && shift || true
COMMIT_MSG="${COMMIT_MSG:-}"
DRY_RUN="${DRY_RUN:-0}"
ALLOW_MAIN_PUSH="${ALLOW_MAIN_PUSH:-0}"
ALL_CHANGES=0
REPOS=()

usage() {
  cat <<'EOF'
Usage: git-push-safe [status|push] [--repo PATH] --all-changes -m "message"

Runs on the current Git repo, or direct child Git repos when the current folder is not a repo.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --repo|-r) shift; REPOS+=("${1:?--repo needs a path}") ;;
    --all-changes) ALL_CHANGES=1 ;;
    --dry-run) DRY_RUN=1 ;;
    -m|--message) shift; COMMIT_MSG="${1:?--message needs text}" ;;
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

push_repo() {
  local repo="$1" br up ahead behind
  is_repo "$repo" || { echo "FAIL $repo is not a Git repo"; return 1; }
  echo "== $repo =="
  br="$(branch "$repo")"
  if [ -n "$(conflicts "$repo")" ]; then
    echo "STOP unresolved conflicts:"
    conflicts "$repo" | sed 's/^/  /'
    return 1
  fi
  case "$br" in
    main|master)
      if [ "$ALLOW_MAIN_PUSH" != "1" ]; then
        echo "STOP on $br; set ALLOW_MAIN_PUSH=1 only if the user explicitly wants this"
        return 1
      fi
      ;;
  esac
  up="$(upstream "$repo")"
  if [ -n "$up" ]; then
    git -C "$repo" fetch --prune
    read -r ahead behind < <(ahead_behind "$repo" "$up")
    if [ "${behind:-0}" -gt 0 ]; then
      echo "STOP behind remote by $behind commit(s); run git-pull-safe first"
      return 1
    fi
  else
    ahead=0
  fi
  if dirty "$repo"; then
    [ -n "$COMMIT_MSG" ] || { echo "STOP commit message required: -m \"...\""; return 1; }
    [ "$ALL_CHANGES" = "1" ] || { echo "STOP add --all-changes after reviewing files"; git -C "$repo" status --short | sed 's/^/  /'; return 1; }
    if [ "$DRY_RUN" = "1" ]; then
      echo "[dry-run] git add -A"
      echo "[dry-run] git commit -m \"$COMMIT_MSG\""
    else
      git -C "$repo" add -A
      git -C "$repo" commit -m "$COMMIT_MSG"
    fi
    ahead=$((ahead + 1))
  fi
  if [ "${ahead:-0}" -eq 0 ] && ! dirty "$repo"; then
    echo "OK nothing to push"
    echo
    return 0
  fi
  if [ "$DRY_RUN" = "1" ]; then
    echo "[dry-run] git push"
  elif [ -n "$up" ]; then
    git -C "$repo" push
  else
    git -C "$repo" push -u origin "$br"
  fi
  echo "OK pushed"
  echo
}

FAILED=0
case "$COMMAND" in
  status) while IFS= read -r repo; do print_status "$repo" || FAILED=1; done < <(discover_repos) ;;
  push) while IFS= read -r repo; do push_repo "$repo" || FAILED=1; done < <(discover_repos) ;;
  *) echo "Unknown command: $COMMAND" >&2; usage; exit 2 ;;
esac
exit "$FAILED"
