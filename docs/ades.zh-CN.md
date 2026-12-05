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

修改端口后，在服务空闲时重启。运行 `mise run --skip-tools ade:health <ade> --print-port` 可验证监听并打印端口。服务器上的其他用户也可访问回环端口，请私下保管守护进程密码和配对链接。

- **Paseo** 的 SSH 连接默认使用 6767。若服务使用自定义端口，可在桌面端填入 `ssh://user@host?daemonPort=16767`。在目标机用 `mise run ade:paseo:password` 设置守护进程密码。[Paseo SSH](https://paseo.sh/docs/connectivity#ssh)
- **T3 Code** 添加 SSH 主机时，会在目标账户的默认 T3 目录中查找运行中的服务器。桌面客户端通过该连接完成认证。[T3 SSH](https://github.com/pingdotgg/t3code/blob/v0.1.13/docs/user/remote-access.md#desktop-managed-ssh) · [服务发现源码](https://github.com/pingdotgg/t3code/blob/v0.1.13/packages/ssh/src/tunnel.ts#L845-L885)

### 通过 SSH 连接 Orca Server

1. 在目标机运行 `mise run ade:pair orca` 生成访问链接。
2. 在桌面客户端的 **Settings → SSH** 添加或导入目标机。选择尚无 Orca 托管部署或活动 worktree 的 SSH 目标。
3. 在客户端用 Orca CLI 保存访问链接。Linux 上的可执行文件名为 `orca-ide`。

   ```sh
   orca environment add --name devbox --pairing-code '<访问链接>'
   ```

4. 在 **Settings → Remote Orca Servers** 打开已保存服务的菜单，选择 **Connect through SSH…**。选定 SSH 目标，填写服务的回环端口，默认为 6768。桌面客户端会建立并验证连接。

若链接中的回环端口在客户端已被占用，可用 `mise run ade:pair orca --local-port <客户端空闲端口>` 生成链接。**Server port** 仍填写目标机的实际端口。[Orca CLI](https://github.com/stablyai/orca/blob/v1.4.290/docs/site/content/docs/cli/reference.mdx#automations-environments-and-hooks) · [离线导入链接](https://github.com/stablyai/orca/blob/v1.4.290/src/cli/runtime/pairing/environment-pairing-exchange.ts) · [SSH 设置源码](https://github.com/stablyai/orca/blob/v1.4.290/src/renderer/src/components/settings/runtime-environments/ssh-access/RuntimeSshAccessControl.tsx)

## 原生目录和运行时

- **Paseo** 默认使用 `~/.paseo`。npm 启动器绑定到 mise 模块中固定的 Node.js 版本。官方 Node 二进制要求 glibc ≥ 2.28、libatomic 和 `GLIBCXX_3.4.25`。如需编译 node-pty，还可能需要编译器和 Python。[Paseo 配置](https://paseo.sh/docs/configuration#where-config-lives) · [Node.js 运行要求](https://github.com/nodejs/node/blob/main/BUILDING.md#official-binary-platforms-and-toolchains)
- **T3 Code** 使用 `~/.t3`，服务数据保存在 `userdata/`。Linux 独立发行包自带运行时。托管单元丢弃启动时的 stdout，防止配对凭据写入日志。[T3 CLI](https://github.com/pingdotgg/t3code/blob/v0.1.13/docs/user/cli.md)
- **Orca Server** 在 Linux 上使用 `${XDG_CONFIG_HOME:-$HOME/.config}/orca`。服务端发行包自带 Node，要求 glibc ≥ 2.28。健康检查需要 `jq`。[服务端发行包](https://github.com/stablyai/orca/blob/main/docs/site/content/docs/remote-servers.mdx#install-only-the-server-on-linux) · [Linux 数据目录](https://github.com/stablyai/orca/blob/v1.4.288/skill-guides/orca-per-workspace-env.md#L109-L122)

## 更新与移除

mise 默认会在任务运行前安装当前配置中声明、但尚未装入 mise 工具库的版本。例如，启用 `ade-paseo` 后可能会安装固定版本的 Paseo，启用 `agent-codex` 后可能会安装 Codex。Bash 和 curl 等系统依赖由目标机提供。检查、重启和移除服务时，使用 `mise run --skip-tools …` 跳过工具安装。

在 `miserc.local.toml` 中选择所需 Agent 和 CLI 模块，并加入 `tool-update`。完整部署会启动 mise 原生用户服务，每小时检查已安装的全局工具是否到了 `auto_update` 的更新间隔，也会检查用户全局配置中主动启用更新的其他工具。`upgrade.prune_after` 宽限期默认是 24 小时，期满后，后续的 mise 命令会清理已替换且未在使用的版本。用 `journalctl --user -u dev.mise.mise-tool-update.service` 和 `mise doctor` 排查更新。如果已有自行管理的更新服务，使用该服务即可。[mise 自动更新](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/index.md#scheduled-tool-updates) · [mise 旧版本清理](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/index.md#upgrade-tools)

用 `mise upgrade --global --dry-run` 预览手动工具更新，可传入工具名称限定范围。ADE 版本由检出仓库指定。服务空闲时拉取审核过的提交，运行 `mise run ade:deploy --tools-only`，再运行 `mise run --skip-tools ade:restart <ade>`。回滚时切换到先前验证过的提交，然后执行同样的安装和重启步骤。完整部署用于应用变更的单元定义。

`mise run --skip-tools ade:remove <ade>` 停止并移除一个托管单元，取消选择模块后也可执行。从 `miserc.local.toml` 去掉该模块可避免下次部署重建。移除更新服务时，取消选择 `tool-update`，再执行 `mise bootstrap services remove mise-tool-update`。这两项操作都保留应用数据和已安装工具。

## 项目工具

ADE 启动器通过 mise 解析已安装的 ADE 可执行文件。其子进程使用账户的常规工具和项目配置，服务的 PATH 也包含作为回退的用户级 mise shims。在目标账户中用 ADE 将要调用的同一可执行文件登录 Codex、OpenCode 等 Agent。用 `mise exec -- codex login --device-auth` 可明确使用由 mise 配置的版本。

npm 模块使用内嵌 aube 为各工具绑定 Node。mise 2026.12.0 支持在普通安装中使用这些绑定。启用严格锁定模式的账户请参考[上游接口](upstream.zh-CN.md)中的限制。

## 从旧部署切换

先停止旧单元，再更换检出仓库，在用户级 mise 中选择模块，并移入仍需要的端口和网络设置。同一 ADE 的原生实例和 mise 托管单元共用默认数据目录，每个账户运行一个实例即可。

如需保留历史会话和凭据，先停止新旧实例，再将 `~/.local/state/mise-ade` 中相应的数据迁入原生目录。验证新实例前保留旧数据。若原生目录已有数据，请先选择要继续使用的实例。将原先指向 `machine/agents/` 的 Provider 命令更新为常规 Agent 可执行文件。
