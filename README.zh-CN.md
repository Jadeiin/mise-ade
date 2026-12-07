# mise-ade

[English](README.md)

**智能体开发环境（Agentic Development Environment，简称 ADE）** 在主机上运行编码智能体，并通过客户端管理会话和项目。**mise-ade** 提供一组可组合的 mise 配置模块，用于在 Linux 上部署和维护 [Paseo](https://paseo.sh/)、[T3 Code](https://t3.codes/) 和 [Orca Server](https://orca.dev/docs/remote-servers)。选中的模块加入账户现有的 mise 配置，共用用户级工具库。

## 在目标机部署

在运行服务的 Linux 账户中执行以下步骤。安装需要 mise 2026.12.4 或更高版本、Bash、curl 和 iproute2 提供的 `ss`。后台服务需要可用的 systemd 用户管理器。Orca 健康检查还需要 `jq`，可通过 `tool-cli` 模块安装。需要在退出登录后继续运行时，请为该账户启用 linger。

```sh
mise_config=${MISE_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/mise}
mkdir -p "$mise_config/conf.d"
git clone https://github.com/Jadeiin/mise-ade.git "$mise_config/conf.d/ade"
```

审阅检出的仓库。`conf.d/` 下的目录可自定义名称，也可以用指向仓库的符号链接。在 mise 配置目录的 `miserc.local.toml` 中，将所需模块加入 `env` 数组，保留已有选择。

```toml
env = ["ade-paseo", "agent-codex", "tool-update"]
```

示例选择 Paseo、Codex 和 mise 后台更新服务。同一主机还可运行 `ade-t3` 和 `ade-orca`。需要 gh、rg、fd 和 jq 时选择 `tool-cli`。将模块选择写入 `miserc.local.toml`，让后台更新服务和登录 shell 读取相同的配置。[全部 Agent 模块和设置](docs/ades.zh-CN.md#agent-provider)

部署 Paseo 时，先设置一次守护进程密码。

```sh
mise run --skip-tools ade:deploy --tools-only
mise run --skip-tools ade:paseo:password
mise run --skip-tools ade:deploy
```

仅部署 T3 或 Orca 时，直接执行 `mise run --skip-tools ade:deploy`。这个参数让部署任务使用配置好的下载环境安装用户级工具。用 `mise run --skip-tools ade:plan` 预览部署。如果当前在项目仓库中，在 `run` 前加 `-C /` 可从账户配置执行任务。

## 连接 ADE

- **Paseo** 支持通过端到端加密中继与手机配对。通过 SSH 连接时，在 **Settings → Add host → Remote SSH** 中填写 SSH 地址和守护进程密码。[Paseo 中继设置](docs/ades.zh-CN.md#paseo-中继) · [Paseo SSH](https://paseo.sh/docs/connectivity#ssh)
- **T3 Code** 先在目标机启动 mise 托管的服务，再在 **Settings → Environments → Add environment → SSH** 中填写目标账户的 SSH 地址。[T3 SSH](https://github.com/pingdotgg/t3code/blob/v0.1.14/docs/user/remote-access.md#desktop-managed-ssh)
- **Orca Server** 在桌面客户端为已配对的服务配置 SSH 路径，选择 SSH 目标和服务端口。[Orca 连接步骤](docs/ades.zh-CN.md#通过-ssh-连接-orca-server)

## 更新和运维

```sh
mise run --skip-tools ade:status
mise upgrade --global --dry-run
mise run --skip-tools ade:restart paseo
mise bootstrap services remove ade-paseo
```

可选的 `tool-update` 模块启动 mise 原生更新服务，更新启用了自动更新的全局工具。更新 ADE 时先拉取仓库，再运行 `mise run --skip-tools ade:deploy --tools-only`，空闲后重启服务。移除服务时保留应用数据。将对应模块从 `miserc.local.toml` 移除可避免后续部署重新创建服务。

移动检出仓库或给目录改名后，运行 `mise run --skip-tools ade:deploy` 更新 systemd 单元。

- [ADE 配置、升级与迁移](docs/ades.zh-CN.md)
- [镜像与代理](docs/network.zh-CN.md)
- [使用 mise 和 uv 配置 worktree](docs/worktrees.zh-CN.md)
- [上游部署接口](docs/upstream.zh-CN.md)

[MIT](LICENSE)
