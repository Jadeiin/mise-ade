# ADE 运维指南

[English](ades.md) · [部署说明](../README.zh-CN.md)

在目标 Linux 账户中运行 mise 任务。`ade:status` 会检查相应 systemd 单元是否拥有回环监听端口，以及健康探测是否成功。`ade:health <ade> --print-port` 在检查通过后打印端口。用 `journalctl --user -u dev.mise.ade-<ade>.service` 查看日志。

服务需要在开机时启动或退出登录后继续运行时，请用 `loginctl enable-linger <user>` 启用 linger，必要时请管理员协助。前台使用时，先用 `mise run --skip-tools ade:deploy --tools-only` 安装工具，再停止后台服务并运行 `mise run --skip-tools ade:serve <ade>`。

## 监听和配对

在共享服务器上，为每个服务选一个可用的回环端口。使用用户 mise 配置目录中的 `config.local.toml` 设置端口。

```toml
[vars]
paseo_port = 16767
t3_port = 13773
orca_port = 16768
```

修改端口后，在服务空闲时重启。运行 `mise run --skip-tools ade:health <ade> --print-port` 可验证监听并打印端口。服务器上的其他用户也可访问回环端口，请私下保管守护进程密码和配对链接。

- **Paseo** 的 SSH 连接默认使用 6767。若服务使用自定义端口，可在桌面端填入 `ssh://user@host?daemonPort=16767`。在目标机用 `mise run --skip-tools ade:paseo:password` 设置守护进程密码。[Paseo SSH](https://paseo.sh/docs/connectivity#ssh)
- **T3 Code** 添加 SSH 主机时，会在目标账户的默认 T3 目录中发现并复用健康的外部服务。如果服务已掉线，先检查 `ade:status` 并恢复服务再连接。发现失败时，T3 的 SSH 启动器可能启动自己的服务器。[T3 SSH](https://github.com/pingdotgg/t3code/blob/v0.1.14/docs/user/remote-access.md#desktop-managed-ssh) · [服务发现源码](https://github.com/pingdotgg/t3code/blob/v0.1.14/packages/ssh/src/tunnel.ts#L873-L921)

### Paseo 中继

设置守护进程密码并启动服务后，在目标机开启中继并生成配对链接。

```sh
mise -C / exec -- paseo daemon pair --relay
```

用 Paseo 手机客户端扫描二维码或粘贴链接，按提示输入守护进程密码。中继使用出站连接，守护进程继续监听回环地址。Paseo 会在自己的配置里保存中继设置。也可在已连接的桌面客户端中通过 **Settings → 对应主机 → Devices → Relay** 开启。[Paseo 连接说明](https://github.com/getpaseo/paseo/blob/v0.19.2/public-docs/connectivity.md#paseo-relay) · [Paseo 中继配置](https://github.com/getpaseo/paseo/blob/v0.19.2/public-docs/configuration.md#relay)

需要 Paseo 自带的 Web UI 时，在 `config.json` 中将 `features.webUi.enabled` 设为 `true`。[Paseo Web UI](https://paseo.sh/docs/web-ui.md)

### 通过 SSH 连接 Orca Server

1. 在目标机运行 `mise run --skip-tools ade:pair orca` 生成访问链接。
2. 在桌面客户端的 **Settings → SSH** 添加或导入目标机。选择尚无 Orca 托管部署或活动 worktree 的 SSH 目标。
3. 在客户端用 Orca CLI 保存访问链接。Linux 上的可执行文件名为 `orca-ide`。

   ```sh
   orca environment add --name devbox --pairing-code '<访问链接>'
   ```

4. 在 **Settings → Remote Orca Servers** 打开已保存服务的菜单，选择 **Connect through SSH…**。选定 SSH 目标，填写服务的回环端口，默认为 6768。桌面客户端会建立并验证连接。

若链接中的回环端口在客户端已被占用，可用 `mise run --skip-tools ade:pair orca --local-port <客户端空闲端口>` 生成链接。**Server port** 仍填写目标机的实际端口。[Orca CLI](https://github.com/stablyai/orca/blob/v1.4.291/docs/site/content/docs/cli/reference.mdx#automations-environments-and-hooks) · [离线导入链接](https://github.com/stablyai/orca/blob/v1.4.291/src/cli/runtime/pairing/environment-pairing-exchange.ts) · [SSH 设置源码](https://github.com/stablyai/orca/blob/v1.4.291/src/renderer/src/components/settings/runtime-environments/ssh-access/RuntimeSshAccessControl.tsx)

## 原生目录和运行时

- **Paseo** 默认使用 `~/.paseo`。模块启用 Node.js 24.x，使 Paseo 插件安装器可通过 mise 运行 `npm`，并将 npm 启动器绑定到该 Node 可执行文件，直到重新安装 Paseo。官方 Node 二进制要求 glibc ≥ 2.28、libatomic 和 `GLIBCXX_3.4.25`。如需编译 node-pty，还可能需要编译器和 Python。[Paseo 配置](https://paseo.sh/docs/configuration#where-config-lives) · [mise Node 绑定](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/backends/npm.md#node) · [Node.js 运行要求](https://github.com/nodejs/node/blob/main/BUILDING.md#official-binary-platforms-and-toolchains)
- **T3 Code** 使用 `~/.t3`，服务数据保存在 `userdata/`。Linux 独立发行包自带运行时。托管单元丢弃启动时的 stdout，防止配对凭据写入日志。[T3 CLI](https://github.com/pingdotgg/t3code/blob/v0.1.14/docs/user/cli.md)
- **Orca Server** 在 Linux 上使用 `${XDG_CONFIG_HOME:-$HOME/.config}/orca`。服务端发行包自带 Node，要求 glibc ≥ 2.28。健康检查需要 `jq`。[服务端发行包](https://github.com/stablyai/orca/blob/main/docs/site/content/docs/remote-servers.mdx#install-only-the-server-on-linux) · [Linux 数据目录](https://github.com/stablyai/orca/blob/v1.4.288/skill-guides/orca-per-workspace-env.md#L109-L122)

## 更新与移除

mise 默认会在任务运行前安装当前配置中声明、但尚未装入 mise 工具库的版本。`mise run --skip-tools …` 跳过这一步，部署任务会使用 `install.env` 的下载环境显式安装。若在项目仓库里执行管理命令，用 `mise -C / run --skip-tools …` 同时绕开项目的任务和环境配置。[镜像与代理](network.zh-CN.md)

在 `miserc.local.toml` 中选择所需 Agent 和 CLI 模块，并加入 `tool-update`。完整部署会启动 mise 原生用户服务，每小时检查已安装的全局工具是否到了 `auto_update` 的更新间隔，也会检查用户全局配置中主动启用更新的其他工具。`upgrade.prune_after` 宽限期默认是 24 小时，期满后，后续的 mise 命令会清理已替换且未在使用的版本。用 `journalctl --user -u dev.mise.mise-tool-update.service` 和 `mise doctor` 排查更新。如果已有自行管理的更新服务，使用该服务即可。[mise 自动更新](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/index.md#scheduled-tool-updates) · [mise 旧版本清理](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/index.md#upgrade-tools)

用 `mise upgrade --global --dry-run` 预览手动工具更新，可传入工具名称限定范围。ADE 版本由检出仓库指定。拉取审核过的提交，运行 `mise run --skip-tools ade:deploy --tools-only`，再在服务空闲时运行 `mise run --skip-tools ade:restart <ade>`。回滚时切换到先前验证过的提交，然后执行同样的安装和重启步骤。完整部署用于应用变更的单元定义。

给 `ade:restart <ade>` 加 `--prune`，可在健康检查通过后清理该 ADE 未使用的安装。mise 遵守当前配置环境中用户级配置的 `prune.exclude`，并保留已跟踪配置引用的版本和能识别出仍在运行的版本。预览时使用与重启任务相同的环境选择，例如用 `mise -C / prune --tools --dry-run npm:@getpaseo/cli` 预览 Paseo 的候选版本。回滚时可能需要重新下载已清理的版本。[mise prune](https://github.com/jdx/mise/blob/v2026.12.4/docs/cli/prune.md)

如果先前的检出仓库用 `aqua:` 键声明 Agent 和 CLI 工具，拉取后运行 `mise run --skip-tools ade:deploy --tools-only`，按 registry 简写安装。若 Provider 用绝对路径指向旧安装，清除该覆盖后，ADE 会从 PATH 查找命令。

用 mise 安装 ADE 软件，用 systemd 管理这些进程。客户端连接到已运行的服务，桌面自带的运行时由客户端单独管理。例如，Paseo 的远端更新按钮只会更新由 npm 全局安装启动的 daemon。[Paseo 更新源码](https://github.com/getpaseo/paseo/blob/v0.19.2/packages/server/src/server/session/daemon/install-origin.ts#L33-L55)

`mise bootstrap services remove ade-<ade>` 停止并移除一个托管单元，取消选择模块后也可执行。从 `miserc.local.toml` 去掉该模块可避免下次部署重建。移除更新服务时，取消选择 `tool-update`，再执行 `mise bootstrap services remove mise-tool-update`。这两项操作都保留应用数据和已安装工具。

## 用户配置

工具和端口变量遵循 mise 的配置优先级。Agent 与 CLI 模块在账户共享的工具库中使用 mise registry 简写。要覆盖模块的工具版本，在自己的 mise 配置里使用同一个简写。同名命令可以来自不同安装，项目调用哪一个取决于 PATH。[mise registry](https://github.com/jdx/mise/blob/v2026.12.4/docs/cli/registry.md)

部署任务只应用已选模块文件中的服务。用 `systemctl --user edit dev.mise.ade-<ade>.service` 配置 systemd 覆盖。若要应用自己在 mise 中声明的单元，先预览，再运行 `mise -C / bootstrap linux systemd-units apply`。更新器等通用用户服务的账户级应用命令是 `mise -C / bootstrap services apply`。[服务应用范围](upstream.zh-CN.md#mise)

## Agent Provider

把所需 Agent 模块加入 `miserc.local.toml`，再运行 `mise run --skip-tools ade:deploy --tools-only`。使用运行 ADE 的 Linux 账户登录各 Agent。

| 模块 | Agent | 在目标机登录 |
| --- | --- | --- |
| `agent-antigravity` | Antigravity | 运行 `mise exec -- agy`，按提示登录。[Paseo 设置说明](https://github.com/getpaseo/paseo/blob/v0.19.2/public-docs/supported-providers/antigravity.md#getting-started) |
| `agent-claude` | Claude Code | 运行 `mise exec -- claude auth login`。[Claude 设置说明](https://code.claude.com/docs/en/setup) |
| `agent-codex` | Codex | 运行 `mise exec -- codex login`。无桌面的主机可先在 ChatGPT 设置中启用设备码登录，再加 `--device-auth`。[Codex 登录说明](https://learn.chatgpt.com/docs/auth#login-on-headless-devices) |
| `agent-copilot` | GitHub Copilot CLI | 运行 `mise exec -- copilot login`。[Copilot 登录说明](https://docs.github.com/en/copilot/how-tos/copilot-cli/set-up-copilot-cli/authenticate-copilot-cli) |
| `agent-opencode` | OpenCode 2 | 运行 `mise exec -- opencode`，用 `/connect` 添加模型服务。[OpenCode 模型服务](https://opencode.ai/docs/providers/) |
| `agent-pi` | Pi | 运行 `mise exec -- pi`，用 `/login` 添加模型服务。[Pi 快速入门](https://docs.pi.dev/latest/quickstart) |

- **Paseo** 使用目标机已安装的 CLI。如果 `agy` 已通过 SSH 登录，Paseo 却由 systemd 启动，请查看 Antigravity 的诊断报告。CLI 在 SSH 和 systemd 会话中可能使用不同的凭据。[Paseo Provider](https://github.com/getpaseo/paseo/blob/v0.19.2/public-docs/providers.md) · [Antigravity 登录排查](https://github.com/getpaseo/paseo/blob/v0.19.2/public-docs/supported-providers/antigravity.md#paseo-shows-different-models-than-agy-models)
- **T3 Code** 在 **Settings → Providers** 中选择目标环境，再启用 Claude、OpenCode 和 Pi。复用 Codex 的 CLI 登录时，用 **Configure manually** 添加实例。Antigravity 的 **Binary path** 填 `agy`，然后在 T3 Code 中完成登录。Copilot 选 **Add provider → Show more → Local ACP command**，名称填 Copilot，可执行文件填 `copilot`，参数填 `--acp`。[T3 Provider 设置](https://github.com/pingdotgg/t3code/blob/v0.1.14/docs/user/install.md#providers) · [复用 Codex 登录](https://github.com/pingdotgg/t3code/blob/v0.1.14/docs/user/providers-codex.md#use-an-existing-codex-login) · [Antigravity 设置](https://github.com/pingdotgg/t3code/blob/v0.1.14/docs/user/providers-antigravity.md#set-up-antigravity) · [本机 ACP](https://github.com/pingdotgg/t3code/blob/v0.1.14/docs/user/providers-acp.md#add-an-agent)
- **Orca Server** 在配对的服务器上运行已安装的 CLI。从该服务器的工作区选择 Agent。能否使用 Chat UI 取决于服务端和客户端的支持情况。[远端 Orca Server](https://github.com/stablyai/orca/blob/v1.4.292/docs/site/content/docs/remote-servers.mdx#use-the-remote-server) · [Orca Agent](https://github.com/stablyai/orca/blob/v1.4.292/docs/site/content/docs/agents/supported.mdx) · [Chat UI 支持范围](https://github.com/stablyai/orca/blob/v1.4.292/docs/site/content/docs/agents/native-chat.mdx#availability)

`agent-opencode` 通过 mise registry 从 GitHub Releases 安装独立的 `opencode` 二进制包。在 Orca 里选择 **OpenCode**，并清除指向旧 npm 安装或 `opencode2` 的命令覆盖。[mise registry](https://github.com/jdx/mise/blob/v2026.12.4/registry/opencode.toml) · [Orca 启动命令](https://github.com/stablyai/orca/blob/v1.4.293/src/main/acp/launch/acp-launch-registry.ts#L118-L140)

所有 Agent 模块都启用了 mise 自动更新。选择 `tool-update` 并完整部署后，mise 会定时检查。若由 mise 负责版本更新，可以在 `runtime.env` 中为 ADE 启动的 CLI 设置 `AGY_CLI_DISABLE_AUTO_UPDATE=true` 和 `COPILOT_AUTO_UPDATE=false`，关闭 Antigravity 和 Copilot 自带的后台更新。从 shell 直接使用时，在 shell 环境中设置相同变量。Claude 在 `~/.claude/settings.json` 的 `env` 中将 `DISABLE_AUTOUPDATER` 设为 `"1"`。[mise 更新](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/index.md#scheduled-tool-updates) · [Antigravity 更新](https://antigravity.google/docs/cli/troubleshooting/) · [Copilot 环境变量](https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-command-reference#environment-variables) · [Claude 更新](https://code.claude.com/docs/en/setup#disable-auto-updates)

## 项目工具

ADE 启动器通过 mise 解析已安装的 ADE 可执行文件。其子进程使用账户的常规工具和项目配置，服务的 PATH 也包含作为回退的用户级 mise shims。

Paseo 通过内嵌 aube 绑定 Node。严格锁定模式的限制见上游接口说明。[上游接口](upstream.zh-CN.md#mise)

## 从旧部署切换

先停止旧单元，再更换检出仓库，在用户级 mise 中选择模块，并移入仍需要的端口和网络设置。同一 ADE 的原生实例和 mise 托管单元共用默认数据目录，每个账户运行一个实例即可。

如需保留历史会话和凭据，先停止新旧实例，再将 `~/.local/state/mise-ade` 中相应的数据迁入原生目录。验证新实例前保留旧数据。若原生目录已有数据，请先选择要继续使用的实例。将原先指向 `machine/agents/` 的 Provider 命令更新为常规 Agent 可执行文件。
