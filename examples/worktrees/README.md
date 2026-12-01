# 工作树任务

将 [project](project/) 中的配置纳入 Git 项目。审阅配置后，在源 checkout 的项目根目录运行：

```sh
mise trust --worktrees
```

新建工作树继承同一仓库中对这个配置路径的授权。ADE 在工作树中运行 `mise run setup`，示例任务显示当前工作树和分支。可将 `setup` 改为项目的依赖安装或初始化命令。

- Paseo 从 `paseo.json` 读取 `worktree.setup`。
- T3 在 **Settings → Projects → Actions** 中导入 `t3.json`，让新工作树等待 Setup 动作完成。
- Orca 从 `orca.yaml` 读取 `scripts.setup`。在批准工作树运行钩子后执行，CLI 可用 `--run-hooks`。
