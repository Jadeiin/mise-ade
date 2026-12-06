# Worktree setup

[简体中文](worktrees.zh-CN.md) · [Deployment](../README.md)

Configure your ADE to run `mise run setup` when it creates a worktree. mise uses the project's tool declarations and trust settings. For a Python project with a committed `uv.lock`, add this task to the repository's `mise.toml`. For a Pixi project, use `pixi install --locked` as the command.

```toml
[tasks.setup]
description = "Sync Python dependencies from the committed lockfile"
run = "uv sync --locked"
```

Review the setup task and run `mise trust --worktrees` in the repo on the target.

## Paseo

Add `worktree.setup` to `paseo.json` in the repository.

```json
{
  "worktree": {
    "setup": ["mise run setup"]
  }
}
```

## T3 Code

Import this JSON under **Settings → Projects → Actions**. The action completes before worktree creation continues.

```json
{
  "scripts": [
    {
      "name": "Setup worktree",
      "command": "mise run setup",
      "icon": "configure",
      "runOnWorktreeCreate": true,
      "async": false
    }
  ]
}
```

## Orca

Add `scripts.setup` to `orca.yaml` in the repository and approve the setup hook. The CLI supports `--run-hooks`.

```yaml
scripts:
  setup: mise run setup
```
