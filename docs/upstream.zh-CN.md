# 上游部署接口

[English](upstream.md) · [中文首页](../README.zh-CN.md)

## mise

- `[bootstrap.services.<name>]` 支持定义用户服务，可设置 `command`、`requires_tools = true` 和 `restart = "on-failure"`。在完整的 `mise bootstrap` 中，先安装工具，再启动依赖这些工具的服务。Linux 上的单元名为 `dev.mise.<name>.service`。如果 systemd 用户管理器不可用，mise 会发出警告并跳过已定义的用户服务，因此需验证服务是否启动。见 [服务文档](https://mise.jdx.dev/bootstrap/services.html)。
- `restart_when` 可以在应用配置时对可能中断运行中单元的操作设置条件。它需要可靠的命令来判断服务是否可以重启，并支持设置超时和轮询间隔。从选择中去掉某个环境会保留已有资源。使用 `mise bootstrap services remove <name>` 可以移除已声明的用户服务。见 [服务文档](https://mise.jdx.dev/bootstrap/services.html#restart-when)和 [主机模块文档](https://mise.jdx.dev/bootstrap/modules.html)。
- 主机清单支持为各主机设置 `mise_env`、`vars`、`mise_bin` 和 `install_mise` 的目标路径。`mise bootstrap remote exec` 使用与引导流程相同的 OpenSSH 连接设置。相对路径以声明它的配置文件所在目录为基准。远程引导的默认值适用于同一配置文件声明的主机。见 [远程引导文档](https://mise.jdx.dev/bootstrap/remote.html)。
- dotfile 模板通过 `bootstrap.host.vars` 读取主机清单值。将引导任务交给私有环境中的 `mise dot apply` 时，需要传递 mise 设置的 `MISE_BOOTSTRAP_HOST`。`env._.file` 按原样读取 JSON 中的值。见 [各主机的变量](https://mise.jdx.dev/bootstrap/remote.html#per-host-values)和 [环境变量文件](https://mise.jdx.dev/environments/#env-file)。
- 远程 dry run 仍会上传临时部署目录并准备 mise。原生声明式 `bootstrap plan` 省略工具和 dotfiles，可用 `bootstrap --dry-run --only ...` 预览这两项。`bootstrap unapply` 按模块移除资源，覆盖的范围比本项目的服务移除命令更广。见 [远程 dry run](https://mise.jdx.dev/bootstrap/remote.html#first-run)、[原生 plan](https://mise.jdx.dev/cli/bootstrap/plan.html)和 [unapply](https://mise.jdx.dev/bootstrap/modules.html#remove-a-module-s-resources)。
- 内嵌的 aube 后端支持为各工具指定 `node` 版本。生成的可执行启动器通过绝对路径调用由 mise 管理的 Node，并保留子进程的 `PATH`。Node 绑定在安装时解析，在最低支持的 mise 版本中与锁定模式不兼容。见 [npm 后端文档](https://mise.jdx.dev/dev-tools/backends/npm.html#node)。

## ADE 运行时

- **Paseo** 支持在进程管理器下运行 `paseo daemon run --home <path>`。`paseo daemon set-password` 交互式读取密码，并将其哈希保存在该实例的配置中。`GET /api/health` 可在无需凭据的情况下检查服务是否存活。见 [CLI 参考](https://paseo.sh/docs/cli)和 [密码配置参考](https://paseo.sh/docs/configuration#password-authentication)。
- **T3 Code** 提供 x64 和 arm64 的 Linux 独立发行包。`t3 serve` 接受 `--base-dir`、`--host` 和 `--port`。通过 T3 自己的启动器以外的方式启动时，程序会将配对凭据输出到 stdout。原生启动器通过 IPC 表明它正在管理服务，因此单独管理的单元可通过丢弃 stdout 来保护配对凭据。T3 的配对命令会探测 `/.well-known/t3/environment`。使用官方二进制进行的回环测试确认了该端点可用，并通过 `t3 auth pairing create --base-url` 为另一个本地端口生成了配对 URL。见 [发行版](https://github.com/pingdotgg/t3code/releases)、[serve 命令与参数](https://github.com/pingdotgg/t3code/blob/main/docs/user/cli.md)、[启动输出](https://github.com/pingdotgg/t3code/blob/main/apps/server/src/serverRuntimeStartup.ts)、[配对探测](https://github.com/pingdotgg/t3code/blob/main/apps/server/src/cli/pair.ts)和 [配对 URL 选项](https://github.com/pingdotgg/t3code/blob/main/apps/server/src/cli/auth.ts)。
  原生启动器依赖 T3 自己的运行时安装状态，并可在切换版本时调整其服务单元的指向。见 [原生启动器实现](https://github.com/pingdotgg/t3code/blob/main/apps/server/src/serviceLauncher.ts)。
- **Orca** 提供仅包含服务端的 Linux 发行包，其中自带 Node.js，需要 glibc 2.28 或更高版本。原生安装器通过 `orca-ide serve --supervise --no-pairing` 监控运行时，并避免输出配对 URL。`--bind` 指定监听接口，`--pairing-address` 指定向客户端公布的地址。`orca-ide pair` 向正在运行的实例请求新的配对信息。`orca-ide status --json` 通过实例的本地 RPC 查询状态。已停止的实例也可能让命令成功退出，因此应使用 `.result.runtime.reachable` 判断可达性。仅服务端版本通过 WebSocket 提供 Orca 运行时协议。使用官方发行包的测试确认了服务仅绑定在回环地址、状态可达，并且 `pair --address 127.0.0.1:<port>` 生成的配对信息会公布指定的备用端口。见 [发行版](https://github.com/stablyai/orca/releases)、[无界面服务端文档](https://github.com/stablyai/orca/blob/main/docs/site/content/docs/remote-servers.mdx#install-only-the-server-on-linux)和 [CLI 状态参考](https://github.com/stablyai/orca/blob/main/docs/site/content/docs/cli/reference.mdx)。
