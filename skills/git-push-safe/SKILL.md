---
name: git-push-safe
description: Safely review, commit, and push local Git changes for one repository or a folder of Git repositories. Use when the user invokes $git-push-safe, $git-push, $safe-push, $提交, $安全提交, $发布, asks to save changes, commit, push, publish code, upload changes to GitHub, or handle Git safely without knowing Git commands.
---

# Git Push Safe

Use `scripts/git-push-safe.sh` to review, commit, and push changes with guardrails.

Trigger aliases: `$git-push-safe`, `$git-push`, `$safe-push`, `$提交`, `$安全提交`, `$发布`.

## Workflow

1. Run status first:

```bash
git-push-safe status
```

2. Inspect diffs for repos with local edits:

```bash
git -C <repo> diff --stat
git -C <repo> diff
```

3. Confirm the files belong in the requested change, then push:

```bash
git-push-safe push --all-changes -m "feat: concise change summary"
```

Use `--repo <path>` one or more times for selected repos. From a non-git workspace folder, the script scans direct child folders that contain `.git`.

## Rules

- Always run `status` before `push`.
- Do not push directly from `main` or `master` unless the user explicitly asks and `ALLOW_MAIN_PUSH=1` is set.
- Do not stage files unless `--all-changes` is present.
- Do not pull, rebase, merge, or resolve conflicts inside this push workflow. If the repo is behind remote, run `git-pull-safe` first.
- If conflict files exist, stop and ask the user how to handle the content.

## Commands

```bash
git-push-safe status
git-push-safe push --all-changes -m "fix: update checkout copy"
git-push-safe push --repo app --all-changes -m "feat: add settings view"
DRY_RUN=1 git-push-safe push --all-changes -m "chore: preview push"
ALLOW_MAIN_PUSH=1 git-push-safe push --all-changes -m "docs: update readme"
```

## Delivery

Summarize each repo as one of: clean, committed, pushed, behind remote, conflict, no remote, or failed. Include the commit message used.
