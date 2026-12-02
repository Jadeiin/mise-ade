# ADE 运维指南

[English](ades.md) · [中文首页](../README.zh-CN.md)

目标主机需运行 Linux，并提供 systemd 用户管理器。即使 SSH 会话没有设置 `XDG_RUNTIME_DIR`，也可以在控制端用下列命令检查用户管理器。

```sh
ssh devbox 'XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" systemctl --user list-units'
```

如果服务需要在开机时启动并在退出登录后继续运行，请在目标主机上执行 `loginctl enable-linger <user>`，为部署账户启用 linger。需要时请由管理员协助。

`mise status dev` 检查 systemd 服务是否处于活动状态，并确认对应单元拥有预期的监听套接字，且在配置的服务端口上仅绑定到回环地址。`mise open dev <ade>` 在转发前执行同样的检查。Paseo 探测 `/api/health`，T3 探测 `/.well-known/t3/environment`，Orca 使用 `jq` 检查 `orca-ide status --json` 返回的 `.result.runtime.reachable`。部署和重启时，每项服务约有一分钟的就绪等待时间。

共享主机的其他用户也能连接回环端口，请使用 ADE 的密码或配对流程。在目标主机上用 `journalctl --user -u dev.mise.ade-<ade>.service` 查看日志。各服务均使用 `Restart=on-failure`，Orca 还会监控自己的运行时。

## 配置监听端口

在控制端的主机清单里指定可用的回环端口。共享同一服务器的账户须为各自运行的 ADE 分配不同的端口。只需填写想要修改的端口。

```toml
[bootstrap.remote.hosts.dev.vars]
paseo_port = 16767
t3_port = 13773
orca_port = 16768
```

目标端 `~/.local/share/mise-ade/machine/mise.local.toml` 中的 `[vars]` 优先。首次部署前设置端口。如果 ADE 已经运行，先用 `mise deploy dev --tools-only` 写入清单变更，再等它空闲时执行 `mise restart dev <ade>` 并重新打开隧道。使用 `open` 或 `serve` 时，可以通过 `--local-port` 指定控制端监听的端口。配对 T3 和 Orca 时，给 `pair` 传入相同的 `--local-port`。

## Paseo

每个目标账户都需要交互式设置一次 Paseo 密码。

```sh
mise deploy dev --tools-only
mise remote dev paseo:password
mise deploy dev
mise open dev paseo
```

在浏览器中打开 `mise open` 打印的本地地址，输入守护进程密码。Paseo 使用由 mise 管理的 Node.js 运行时，数据存放在 `~/.local/state/mise-ade/paseo`。Node.js 官方二进制需要 glibc ≥ 2.28、libatomic 和 `GLIBCXX_3.4.25`。如果没有兼容的 node-pty 预编译包，npm 安装可能需要编译器和 Python。见 [Node.js 二进制运行要求](https://github.com/nodejs/node/blob/main/BUILDING.md#official-binary-platforms-and-toolchains)。

Paseo Desktop 可通过 **Add host → Remote SSH** 连接已运行的服务。填入 SSH 地址和 daemon 密码。服务使用自定义端口时，可填 `ssh://devbox?daemonPort=16767`。见 [Paseo SSH 连接](https://paseo.sh/docs/connectivity#ssh)。

## T3 Code

选择 `ade-t3` 以安装官方 Linux 独立发行包。该包自带运行时，并依赖 glibc。

```sh
mise deploy dev
mise open dev t3 --local-port 13773
# 在另一个终端中执行。
mise pair dev t3 --local-port 13773
```

请私下打开生成的配对链接。T3 使用 `~/.local/state/mise-ade/t3` 存放数据。由 mise 管理的后台启动器将 stderr 保留在 journal 中，并丢弃 stdout，以免启动时输出的配对凭据进入日志。T3 原生服务通过自己的启动器抑制配对输出。见 [T3 CLI 文档](https://github.com/pingdotgg/t3code/blob/main/docs/user/cli.md)。

## Orca Server

选择 `ade-orca` 以安装仅包含服务端的 Linux 发行包。该包自带 Node.js，并需要 glibc ≥ 2.28。

```sh
mise deploy dev
mise open dev orca --local-port 16768
# 在另一个终端中执行。
mise pair dev orca --local-port 16768
```

在 Orca 的 **Settings → Remote Orca Servers** 中添加配对链接。Orca 使用 `~/.local/state/mise-ade/orca` 存放数据。请像保管凭据一样保管配对链接。自行建立 SSH 隧道时，也可以在目标端用部署账户调用 Orca CLI，给 `--address` 填入控制端的转发端口。见 [Orca 原生配对](https://github.com/stablyai/orca/blob/main/docs/site/content/docs/remote-servers.mdx#pair-without-restarting-the-server)。

```sh
orca=$("$HOME/.local/share/mise-ade/machine/mise-scope" which orca-ide)
ORCA_USER_DATA_PATH="$HOME/.local/state/mise-ade/orca" "$orca" pair --address 127.0.0.1:16768
```

## 更新、回滚与移除

- `mise plan dev` 使用上次部署写入的主机清单值和目标主机当前的本地覆盖，调用 mise 原生 dry run 预览工具和服务。`mise plan dev --bootstrap` 列出文件复制和模板的目标路径，也适用于新主机。部署时才会渲染模板内容。
- `mise update-tools dev` 在已配置的版本或版本范围内更新工具，保留原有安装和运行中的服务进程。`mise run update dev` 仍可作为别名使用。待工作结束后，执行 `mise restart dev <ade>` 以使用新运行时或更新后的运行环境设置。
- Renovate 会为 mise 管理的依赖创建版本更新 PR，涵盖 ADE 模块。次版本和补丁版本可自动合并，主版本升级由人工审查并合并。要部署新的 ADE 固定版本，先运行 `mise deploy dev --tools-only`，待服务空闲后重启。完整部署可能在单元定义变更时重启服务。`--tools-only` 跳过应用服务定义，同时更新部署配置、工具和启动器。见 [Renovate 的 mise 管理器](https://docs.renovatebot.com/modules/manager/mise/)。
- `mise remote dev ls` 显示安装版本和当前配置的版本声明。加上 `--current` 可只查看当前选择的工具。运行中的版本请在所连接的 ADE 中查看，特别是安装新版本后尚未重启时。见 [mise 工具列表](https://mise.jdx.dev/cli/ls.html)。
- 仓库固定了各 ADE 的稳定版本和 Node.js 的 LTS 主版本，可选 Agent 和 CLI 工具则使用 `latest`。如需重复部署相同版本，请在目标主机的 `~/.local/share/mise-ade/machine/mise.local.toml` 中指定精确版本。复制各工具原有的配置表，保留包内目录布局、允许执行的 npm 构建等选项，再将 `version` 设为所需值。回滚时先填入旧版本，再运行 `mise deploy dev --tools-only` 并重启受影响的服务。可在同一覆盖文件中使用 `latest` 来跟踪上游更新。
- 如需锁定发行包和 npm 依赖，请在目标主机覆盖配置的 `[settings]` 中设置 `lockfile = true`，然后运行 `mise run remote -- dev lock` 生成锁文件。将生成的锁文件和 `.mise/locks/` 附属文件与对应配置一并保存在部署副本中。复制主机本地配置时也要复制其对应锁文件。在 `[settings]` 中设置 `locked = true`，可要求部署时使用锁文件。见 [mise 锁文件文档](https://mise.jdx.dev/dev-tools/mise-lock.html)。
- 用 `mise run remove dev <ade>` 停止并移除对应的受管理单元，再从主机清单中移除对应的 `ade-*` 条目。该命令在取消选择模块后也可用。`mise status dev` 会列出已取消选择但仍安装的单元。`mise open dev <ade>` 仍会检查并转发取消选择后继续运行的服务。如果当前工具配置已无法解析该 ADE 的运行时，请先重新选择模块再重启。
- 如果原生 ADE 服务占用了配置的端口，先用原生命令停止该服务，再部署由 mise 管理的服务。保留原有状态目录。见 [T3 服务命令](https://github.com/pingdotgg/t3code/blob/main/docs/user/background-service.md)和 [Orca 服务命令](https://github.com/stablyai/orca/blob/main/docs/site/content/docs/remote-servers.mdx)。

## 前台运行

`mise serve dev <ade>` 在 SSH 会话的前台运行所选 ADE，使用同一个回环端口。使用前请停止后台服务。SSH 会话存续期间，该命令转发本地端口，并支持与 `mise open` 相同的 `--local-port` 选项。Paseo 使用已保存的密码。T3 和 Orca 可用 `mise pair` 为该隧道生成配对链接。

## 工具优先级与登录

ADE 使用部署时安装的运行时。ADE 启动命令时，先搜索服务或 SSH 会话的宿主机 `PATH`，再搜索目标账户的 `~/.local/bin`（如果它尚未在 `PATH` 中），最后搜索私有目录中的 Agent 和 CLI 工具。用 mise 运行项目命令时，会读取项目的 mise 配置并使用项目选定的工具。如果目标主机的 `PATH` 中找不到 mise，则使用随部署提供的 mise 二进制，读取用户常规的 mise 配置、数据和信任设置。见 [worktree 示例](../examples/worktrees/README.zh-CN.md)。

选择 `agent-*` 模块会安装对应工具。要让 Provider 随 mise-ade 更新，请把它的命令指向 `~/.local/share/mise-ade/machine/agents/` 下对应启动器的绝对路径。对应设置是 Paseo 的 Provider 命令、T3 的 **Binary path** 或 Orca 的 **Command**。每次调用启动器时，都会解析当前托管版本，并保留项目的工作目录和环境。如果登录也要使用同一托管版本，请显式调用启动器。

```sh
mise remote dev exec -- .local/share/mise-ade/machine/agents/codex login --device-auth
```

如果登录时使用宿主机优先的常规查找顺序，可以直接运行以下命令。

```sh
mise remote dev exec -- codex login --device-auth
mise remote dev exec -- opencode
mise remote dev exec -- agy
```

已有 Agent 凭据从目标用户的主目录读取。

首次通过 SSH 引导时，mise 使用目标账户默认的缓存和状态目录，可能更新该账户的最近一次引导记录。安装工具和后续服务操作使用 mise-ade 私有目录。如果引导过程提示将私有 mise 二进制加入 `PATH`，继续让宿主机原有的 mise 保持在 `PATH` 中。
