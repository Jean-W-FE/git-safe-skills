---
name: git-pull-safe
description: Safely pull latest remote changes for one Git repository or a folder of Git repositories. Use when the user invokes $git-pull-safe, $git-pull, $safe-pull, $拉取, $安全拉取, $同步, asks to sync, pull latest code, update a repo, update all local repos, or recover from being behind remote, especially for users who are not comfortable with Git.
---

# Git Pull Safe

Use `scripts/git-pull-safe.sh` to inspect and pull repositories without overwriting local work.

Trigger aliases: `$git-pull-safe`, `$git-pull`, `$safe-pull`, `$拉取`, `$安全拉取`, `$同步`.

## Workflow

1. Run status first:

```bash
git-pull-safe status
```

2. Explain the result in plain language: clean, has local edits, ahead, behind, no upstream, or conflict files.

3. Pull only when safe:

```bash
git-pull-safe pull
```

Use `--repo <path>` one or more times for selected repos. From a non-git workspace folder, the script scans direct child folders that contain `.git`.

## Rules

- Do not run destructive Git commands.
- Do not resolve conflicts automatically.
- If the script reports conflict files, list them and ask the user how to handle the content.
- If the script reports no upstream, explain that this repo has no remote tracking branch yet.
- Default autostash is allowed for local edits because the script restores the stash after pull; use `--no-autostash` when the user explicitly wants no stash.

## Commands

```bash
git-pull-safe status
git-pull-safe pull
git-pull-safe pull --repo app --repo api
git-pull-safe pull --no-autostash
git-pull-safe pull --no-rebase
```

## Delivery

Summarize each repo as one of: already current, updated, local edits restored, no upstream, conflict, or failed. Prefer plain language over Git internals.
