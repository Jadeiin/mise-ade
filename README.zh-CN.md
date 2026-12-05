# mise-ade

[English](README.md)

在 Linux 上将 **Paseo**、**T3 Code** 和 **Orca Server** 部署为 systemd 用户服务。可选的 Agent 和 CLI 工具共用用户级 mise。客户端通过 OpenSSH 隧道访问回环端口。

## 在目标机部署

在运行服务的 Linux 账户中执行以下步骤。安装需要 mise 2026.12.0 或更高版本、Bash、curl 和 iproute2 提供的 `ss`。后台服务需要可用的 systemd 用户管理器。Orca 健康检查还需要 `jq`，可通过 `tool-cli` 模块安装。需要在退出登录后继续运行时，请为该账户启用 linger。

```sh
mise_config=${MISE_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/mise}
mkdir -p "$mise_config/conf.d"
git clone https://github.com/Jadeiin/mise-ade.git "$mise_config/conf.d/mise-ade"
```

审阅检出的仓库，将它保留在该路径或链接到该路径。在 mise 配置目录的 `miserc.local.toml` 中，将所需模块加入 `env` 数组，保留已有选择。

```toml
env = ["ade-paseo", "agent-codex", "tool-update"]
```

示例选择 Paseo、Codex 和 mise 后台更新服务。还可以选择 `ade-t3`、`ade-orca`、`agent-opencode`、`agent-antigravity` 和 `tool-cli`（gh、rg、fd 和 jq）。同一主机可运行多个 ADE。将模块选择写入 `miserc.local.toml`，让后台更新服务和登录 shell 读取相同的配置。

```sh
mise run --skip-tools ade:plan
mise run --skip-tools ade:deploy --tools-only
mise run --skip-tools ade:paseo:password
mise run --skip-tools ade:deploy
```

Paseo 需要先设置一次密码。T3 和 Orca 可直接运行 `ade:deploy`。任务使用 `--skip-tools`，让工具安装由部署步骤显式执行。前台使用时，先运行 `ade:deploy --tools-only`，再运行 `mise run --skip-tools ade:serve <ade>`。

## 连接

在目标机检查服务并获取端口。

```sh
mise run --skip-tools ade:health paseo --print-port
```

在客户端用目标机的 SSH 主机名和已验证的端口建立隧道。

```sh
ssh -N -o ExitOnForwardFailure=yes -L 127.0.0.1:6767:127.0.0.1:6767 devbox
```

| ADE | 默认端口 |
| --- | --- |
| Paseo | 6767 |
| T3 Code | 3773 |
| Orca Server | 6768 |

使用 T3 或 Orca 时，保持隧道打开，在目标机运行 `mise run --skip-tools ade:pair <ade> --local-port <客户端端口>`。使用 Paseo 时，在转发后的地址输入守护进程密码。

## 更新和运维

```sh
mise run --skip-tools ade:status
mise upgrade --global --no-prune --dry-run
mise run --skip-tools ade:restart paseo
mise run --skip-tools ade:remove paseo
```

可选的 `tool-update` 模块启动 mise 原生更新服务，更新启用了自动更新的全局工具。更新 ADE 时先拉取仓库，再运行 `ade:deploy --tools-only`，空闲后重启服务。移除只影响服务，应用数据保留。将对应模块从 `miserc.local.toml` 移除可避免后续部署重新创建服务。

- [ADE 配置、升级与迁移](docs/ades.zh-CN.md)
- [镜像与代理](examples/network/README.zh-CN.md)
- [使用 mise 和 uv 配置 worktree](examples/worktrees/README.zh-CN.md)
- [上游部署接口](docs/upstream.zh-CN.md)

[MIT](LICENSE)
