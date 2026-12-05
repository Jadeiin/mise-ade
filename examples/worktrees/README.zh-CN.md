# 配置 worktree

[English](README.md) · [中文首页](../../README.zh-CN.md)

各 ADE 在每个新 worktree 中运行 [示例配置](project/) 的 `mise run setup`。mise 会按项目配置解析工具和信任设置。setup 任务通过 uv 同步 Python 项目已提交的 `uv.lock`。Pixi 项目可在同一任务中使用 `pixi install --locked`。

将所需文件复制到源仓库的工作目录。审阅 setup 任务后，在目标机进入项目目录，信任项目的 mise 配置，使其适用于 worktree。

```sh
mise trust --worktrees
```

- Paseo 从 `paseo.json` 读取 `worktree.setup`。
- 在 T3 的 **Settings → Projects → Actions** 中导入 `t3.json`，让创建 worktree 的流程等待 setup 完成。
- Orca 在钩子获准后运行 `orca.yaml` 中的 `scripts.setup`。Orca CLI 支持 `--run-hooks`。
