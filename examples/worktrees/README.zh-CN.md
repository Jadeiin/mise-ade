# 配置 worktree

[English](README.md) · [中文首页](../../README.zh-CN.md)

示例会在每个新建 worktree 中运行 `mise run setup`。ADE 优先使用宿主机的 mise。回退到随部署提供的 mise 二进制时，仍沿用常规的项目配置和信任设置。示例的 setup 任务通过宿主机上的 uv，按已有 Python 项目提交的 `uv.lock` 同步依赖。Pixi 项目可在同一任务中改用 `pixi install --locked`。见 [示例配置](project/)。

将所需文件复制到源仓库的工作目录。审阅 setup 任务后，在目标主机上信任项目的 mise 配置，使其适用于 worktree。如果目标主机登录时的 `PATH` 中没有 mise，可从控制端先运行 `mise remote dev exec -- sh`，再进入项目目录执行以下命令。

```sh
mise trust --worktrees
```

- Paseo 从 `paseo.json` 读取 `worktree.setup`。
- 在 T3 的 **Settings → Projects → Actions** 中导入 `t3.json`，让创建 worktree 的流程等待 setup 完成。
- Orca 在钩子获准后运行 `orca.yaml` 中的 `scripts.setup`。Orca CLI 支持 `--run-hooks`。
