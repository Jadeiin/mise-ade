# Worktree setup

[简体中文](README.zh-CN.md)

The [example configuration](project/) runs `mise run setup` from each new worktree. ADEs use the host's mise when available and fall back to the provisioned mise binary with normal project config and trust. The setup task uses the host's uv to sync an existing Python project's committed `uv.lock`. For a Pixi project, use `pixi install --locked` in the same task.

Copy the relevant files into the source checkout. Review the task and trust the project's mise file for its worktrees on the target. If mise isn't on the target's login PATH, run the trust command through `mise remote dev exec -- sh` from the control machine and change into the project directory first.

```sh
mise trust --worktrees
```

- Paseo reads `worktree.setup` from `paseo.json`.
- In T3, import `t3.json` in **Settings → Projects → Actions** to make worktree creation wait for setup.
- Orca runs `scripts.setup` from `orca.yaml` after hook approval. Its CLI supports `--run-hooks`.
