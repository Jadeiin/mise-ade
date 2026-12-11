# 上游部署接口

[English](upstream.md) · [中文首页](../README.zh-CN.md)

## mise

最低支持的 mise 版本为 2026.12.4。此版本的 registry 从 GitHub Releases 安装 OpenCode 2.2.0 及后续版本。[mise 2026.12.4 发布说明](https://github.com/jdx/mise/releases/tag/v2026.12.4)

- 用户配置的 `conf.d/` 子目录会加载其根目录的 `mise.toml` 和已选中的 `mise.<env>.toml`。该目录也可链接到检出仓库。用户现有配置可覆盖片段，在用户级 `miserc.local.toml` 保存模块选择。[目录片段](https://github.com/jdx/mise/blob/v2026.12.0/docs/configuration.md#confd-folders-conf-d-folders) · [配置环境](https://github.com/jdx/mise/blob/v2026.12.0/docs/configuration/environments.md)
- `mise run --skip-tools` 跳过任务的自动安装。mise 在该步骤之后解析任务的 `env`，也没有逐任务关闭自动安装的参数。`mise bootstrap --dry-run --only tools` 预览工具安装。[任务命令](https://github.com/jdx/mise/blob/v2026.12.4/docs/cli/run.md) · [任务启动次序](https://github.com/jdx/mise/blob/v2026.12.4/src/cli/run.rs#L1570-L1612)
- 两种服务应用命令都会处理其类型下所有已加载的声明。部署任务为每个选中的模块单独启动 apply，仅使用模块文件，用户 mise 配置里的服务声明覆盖也不会参与。单元运行时继续读取正常的用户配置，systemd drop-in 照常生效。两种 Linux 用户单元的名称都是 `dev.mise.<name>.service`，均可用 `mise bootstrap services remove <name>` 移除。[用户服务](https://github.com/jdx/mise/blob/v2026.12.0/docs/bootstrap/services.md) · [Linux 用户单元](https://github.com/jdx/mise/blob/v2026.12.0/docs/bootstrap/systemd.md)
- ADE 单元使用 Linux 专用的 `environment_file` 读取 `runtime.env`。内置更新器来自通用服务声明，通过 mise 管理的 systemd drop-in 读取 `install.env`。[Linux 服务环境](https://github.com/jdx/mise/blob/v2026.12.0/docs/bootstrap/systemd.md#set-the-environment)
- `builtin = "tool-update"` 用户服务定期升级已安装且启用 `auto_update` 的全局工具，遵守版本声明并保留精确固定的版本。服务运行时读取用户级配置。mise 本身的更新由 `self_update.auto` 和 `tool_update.self_update_first` 另外配置。[自动工具更新](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/index.md)
- `mise prune --tools <tool>` 扫描指定工具的用户级安装，保留已跟踪配置、工具桩或可识别的运行中进程仍需使用的版本。`--yes` 确认清理。`ade:restart <ade> --prune` 在 `/` 下执行并继承任务的当前配置环境，让 mise 读取用户的 `prune.exclude` 设置。[清理命令](https://github.com/jdx/mise/blob/v2026.12.4/docs/cli/prune.md) · [配置环境](https://github.com/jdx/mise/blob/v2026.12.4/docs/configuration/environments.md)
- 内嵌 aube 生成的 npm 启动器使用对应 mise Node 的绝对路径，保留子进程的 PATH。Node 绑定在安装时解析，需要非锁定模式。[Node 绑定](https://github.com/jdx/mise/blob/v2026.12.4/docs/dev-tools/backends/npm.md#node)

## ADE 运行时

- **Paseo** 支持在进程管理器下运行 `paseo daemon run`。`paseo daemon set-password` 交互式读取密码，并将其哈希保存在该实例的配置中。`GET /api/health` 可在无需凭据的情况下检查服务是否存活。见 [CLI 参考](https://paseo.sh/docs/cli)和 [密码配置参考](https://paseo.sh/docs/configuration#password-authentication)。
- **T3 Code** 提供 x64 和 arm64 的 Linux 独立发行包。`t3 serve` 接受 `--base-dir`、`--host` 和 `--port`。通过 T3 自己的启动器以外的方式启动时，程序会将配对凭据输出到 stdout。原生启动器通过 IPC 表明它正在管理服务，因此单独管理的单元可通过丢弃 stdout 来保护配对凭据。T3 的配对命令会探测 `/.well-known/t3/environment`。使用官方二进制进行的回环测试确认了该端点可用，并通过 `t3 auth pairing create --base-url` 为另一个本地端口生成了配对 URL。见 [发行版](https://github.com/pingdotgg/t3code/releases)、[serve 命令与参数](https://github.com/pingdotgg/t3code/blob/main/docs/user/cli.md)、[启动输出](https://github.com/pingdotgg/t3code/blob/main/apps/server/src/serverRuntimeStartup.ts)、[配对探测](https://github.com/pingdotgg/t3code/blob/main/apps/server/src/cli/pair.ts)和 [配对 URL 选项](https://github.com/pingdotgg/t3code/blob/main/apps/server/src/cli/auth.ts)。
  原生启动器依赖 T3 自己的运行时安装状态，并可在切换版本时调整其服务单元的指向。见 [原生启动器实现](https://github.com/pingdotgg/t3code/blob/main/apps/server/src/serviceLauncher.ts)。
- **Orca** 提供仅包含服务端的 Linux 发行包，其中自带 Node.js，需要 glibc 2.28 或更高版本。原生安装器通过 `orca-ide serve --supervise --no-pairing` 监控运行时，并避免输出配对 URL。`--bind` 指定监听接口，`--pairing-address` 指定向客户端公布的地址。`orca-ide pair` 向正在运行的实例请求新的配对信息。`orca-ide status --json` 通过实例的本地 RPC 查询状态。已停止的实例也可能让命令成功退出，因此应使用 `.result.runtime.reachable` 判断可达性。仅服务端版本通过 WebSocket 提供 Orca 运行时协议。使用官方发行包的测试确认了服务仅绑定在回环地址、状态可达，并且 `pair --address 127.0.0.1:<port>` 生成的配对信息会公布指定的备用端口。见 [发行版](https://github.com/stablyai/orca/releases)、[无界面服务端文档](https://github.com/stablyai/orca/blob/main/docs/site/content/docs/remote-servers.mdx#install-only-the-server-on-linux)和 [CLI 状态参考](https://github.com/stablyai/orca/blob/main/docs/site/content/docs/cli/reference.mdx)。
