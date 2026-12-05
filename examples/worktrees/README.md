# Worktree setup

[简体中文](README.zh-CN.md)

The [example configuration](project/) runs `mise run setup` from each new worktree. Mise uses the project's tool declarations and trust settings. The setup task runs uv to sync an existing Python project's committed `uv.lock`. For a Pixi project, use `pixi install --locked` in the same task.

Copy the relevant files into the source checkout. Review the setup task and trust the project's mise file for its worktrees from the project directory on the target.

```sh
mise trust --worktrees
```

- Paseo reads `worktree.setup` from `paseo.json`.
- In T3, import `t3.json` in **Settings → Projects → Actions** to make worktree creation wait for setup.
- Orca runs `scripts.setup` from `orca.yaml` after hook approval. Its CLI supports `--run-hooks`.
