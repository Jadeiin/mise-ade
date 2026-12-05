# ADE 运维指南

[English](ades.md) · [部署说明](../README.zh-CN.md)

在目标 Linux 账户中运行 mise 任务。`ade:status` 会检查相应 systemd 单元是否拥有回环监听端口，以及健康探测是否成功。`ade:health <ade> --print-port` 在检查通过后打印端口。用 `journalctl --user -u dev.mise.ade-<ade>.service` 查看日志。

服务需要在开机时启动或退出登录后继续运行时，请用 `loginctl enable-linger <user>` 启用 linger，必要时请管理员协助。前台使用时，先用 `ade:deploy --tools-only` 安装工具，再停止后台服务并运行 `ade:serve <ade>`。

## 监听和配对

在共享服务器上，为每个服务选一个可用的回环端口。使用用户 mise 配置目录中的 `config.local.toml` 设置端口。

```toml
[vars]
paseo_port = 16767
t3_port = 13773
orca_port = 16768
```

修改端口后，在服务空闲时重启，再重新打开 SSH 隧道。服务器上的其他用户也可访问回环端口，请通过各 ADE 的密码或配对任务签发凭据。以目标机使用默认端口的 T3 为例，在客户端打开隧道。

```sh
ssh -N -o ExitOnForwardFailure=yes -L 127.0.0.1:13773:127.0.0.1:3773 devbox
```

然后在目标机运行 `mise run --skip-tools ade:pair t3 --local-port 13773`。Orca 使用相同流程，替换 ADE 名和端口。请私下保管链接。Paseo 使用 `mise run --skip-tools ade:paseo:password` 设置的密码。

- **Paseo** 默认使用 `~/.paseo`。npm 启动器绑定到 mise 模块中固定的 Node.js 版本。官方 Node 二进制要求 glibc ≥ 2.28、libatomic 和 `GLIBCXX_3.4.25`。如需编译 node-pty，还可能需要编译器和 Python。[Paseo 配置](https://paseo.sh/docs/configuration#where-config-lives) · [Node.js 运行要求](https://github.com/nodejs/node/blob/main/BUILDING.md#official-binary-platforms-and-toolchains)
- **T3 Code** 使用 `~/.t3`，服务数据保存在 `userdata/`。Linux 独立发行包自带运行时。托管单元丢弃启动时的 stdout，防止配对凭据写入日志。[T3 CLI](https://github.com/pingdotgg/t3code/blob/v0.1.13/docs/user/cli.md)
- **Orca Server** 在 Linux 上使用 `${XDG_CONFIG_HOME:-$HOME/.config}/orca`。服务端发行包自带 Node，要求 glibc ≥ 2.28。健康检查需要 `jq`。[服务端发行包](https://github.com/stablyai/orca/blob/main/docs/site/content/docs/remote-servers.mdx#install-only-the-server-on-linux) · [Linux 数据目录](https://github.com/stablyai/orca/blob/v1.4.288/skill-guides/orca-per-workspace-env.md#L109-L122)

## 更新与移除

在 `miserc.local.toml` 中选择所需 Agent 和 CLI 模块，并加入 `tool-update`。完整部署会启动 mise 原生用户服务，每小时检查已安装的全局工具是否到了 `auto_update` 的更新间隔，也会检查用户全局配置中主动启用更新的其他工具。被替换的工具版本仍保留。用 `journalctl --user -u dev.mise.mise-tool-update.service` 和 `mise doctor` 排查更新。如果已有自行管理的更新服务，使用该服务即可。[mise 自动更新](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/index.md#scheduled-tool-updates)

用 `mise upgrade --global --no-prune --dry-run` 预览手动工具更新，可传入工具名称限定范围。ADE 版本由检出仓库指定。服务空闲时拉取审核过的提交，运行 `mise run --skip-tools ade:deploy --tools-only`，再运行 `mise run --skip-tools ade:restart <ade>`。回滚时切换到先前验证过的提交，然后执行同样的安装和重启步骤。完整部署用于应用变更的单元定义。

`mise run --skip-tools ade:remove <ade>` 停止并移除一个托管单元，取消选择模块后也可执行。从 `miserc.local.toml` 去掉该模块可避免下次部署重建。移除更新服务时，取消选择 `tool-update`，再执行 `mise bootstrap services remove mise-tool-update`。这两项操作都保留应用数据和已安装工具。

## 项目工具

ADE 启动器通过 mise 解析已安装的 ADE 可执行文件。其子进程使用账户的常规工具和项目配置，服务的 PATH 也包含作为回退的用户级 mise shims。在目标账户中用 ADE 将要调用的同一可执行文件登录 Codex、OpenCode 等 Agent。用 `mise exec -- codex login --device-auth` 可明确使用由 mise 配置的版本。

npm 模块使用内嵌 aube 为各工具绑定 Node。mise 2026.12.0 支持在普通安装中使用这些绑定。启用严格锁定模式的账户请参考[上游接口](upstream.zh-CN.md)中的限制。

## 从旧部署切换

先停止旧单元，再更换检出仓库，在用户级 mise 中选择模块，并移入仍需要的端口和网络设置。同一 ADE 的原生实例和 mise 托管单元共用默认数据目录，每个账户运行一个实例即可。

如需保留历史会话和凭据，先停止新旧实例，再将 `~/.local/state/mise-ade` 中相应的数据迁入原生目录。验证新实例前保留旧数据。若原生目录已有数据，请先选择要继续使用的实例。将原先指向 `machine/agents/` 的 Provider 命令更新为常规 Agent 可执行文件。
