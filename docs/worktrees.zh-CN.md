# 配置 worktree

[English](worktrees.md) · [部署说明](../README.zh-CN.md)

让 ADE 创建 worktree 时执行 `mise run setup`。mise 会按项目配置选择工具和信任设置。已有 `uv.lock` 的 Python 项目可在仓库的 `mise.toml` 加入下列任务。Pixi 项目可将命令改为 `pixi install --locked`。

```toml
[tasks.setup]
description = "Sync Python dependencies from the committed lockfile"
run = "uv sync --locked"
```

审阅任务后，在目标机的仓库目录运行 `mise trust --worktrees`。

## Paseo

在仓库的 `paseo.json` 加入 `worktree.setup`。

```json
{
  "worktree": {
    "setup": ["mise run setup"]
  }
}
```

## T3 Code

在 **Settings → Projects → Actions** 中导入以下 JSON。创建 worktree 时会等待此操作完成。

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

在仓库的 `orca.yaml` 中加入 `scripts.setup`，然后批准 setup 钩子。CLI 支持 `--run-hooks`。

```yaml
scripts:
  setup: mise run setup
```
