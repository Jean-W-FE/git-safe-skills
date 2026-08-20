# Git Safe

Use these commands when the user asks to update code, save changes, submit changes, publish changes, upload changes, commit, pull, or push.

The user may not understand Git. Explain what happened in plain language. Do not dump raw Git output unless it is needed.

## Trigger Aliases

Treat these user messages as direct skill invocations:

- `$git-pull-safe`, `$git-pull`, `$safe-pull`, `$拉取`, `$安全拉取`, `$同步`: run the Pull workflow.
- `$git-push-safe`, `$git-push`, `$safe-push`, `$提交`, `$安全提交`, `$发布`: run the Push workflow.

If the Agent supports native skill autocomplete, expose the native skill names `$git-pull-safe` and `$git-push-safe`. If the Agent only reads project instructions such as `AGENTS.md`, `CLAUDE.md`, or Cursor rules, still obey the aliases above when the user types them.

## Pull

Run status before pull:

```bash
git-pull-safe status
git-pull-safe pull
```

For selected repositories:

```bash
git-pull-safe status --repo <path>
git-pull-safe pull --repo <path>
```

Rules:

- Do not run destructive Git commands.
- Do not resolve conflicts automatically.
- If local edits exist, let `git-pull-safe` autostash and restore them unless the user asks otherwise.
- If conflict files appear, stop and say: "You and someone else changed the same file. I need your decision before continuing."
- If there is no upstream branch, explain that this branch has not been connected to its online copy yet.

## Push

Run status and inspect diffs before push:

```bash
git-push-safe status
git -C <repo> diff --stat
git -C <repo> diff
git-push-safe push --all-changes -m "type: concise summary"
```

Rules:

- Always run `git-push-safe status` before `git-push-safe push`.
- Do not push from `main` or `master` unless the user explicitly asks and `ALLOW_MAIN_PUSH=1` is set.
- Do not stage files unless `--all-changes` is present.
- If the repo is behind remote, run `git-pull-safe` first.
- If conflict files exist, stop and ask how to handle the content.

## Response Style

Explain results in plain language:

- already current: "The project is already up to date."
- updated: "I updated the project with the latest online changes."
- local edits restored: "Your local edits were kept and restored after updating."
- committed: "I saved your changes locally."
- pushed: "I uploaded your changes."
- behind remote: "There are newer online changes. I need to update first."
- no upstream: "This branch is not connected to an online branch yet."
- conflict: "The same file was changed in two places. I need your decision."
- failed: "This did not finish. Here is the exact next step."

Include the commit message used.
