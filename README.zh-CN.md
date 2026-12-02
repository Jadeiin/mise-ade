# mise-ade

[English](README.md)

使用 mise 以声明式配置在远程 Linux 主机上部署智能体开发环境（ADE），无需 root 权限。

通过 SSH 部署 **Paseo**、**T3 Code**、**Orca Server** 及共享的开发工具。在 mise 主机清单（inventory）中为各主机组合模块，配置首次部署所需的镜像和代理，并将部署的工具存放在独立目录中。通过绑定到回环地址的 SSH 隧道连接各 ADE。

## 部署

控制端的 mise 以及主机清单中指定的 `mise_bin` 都需要满足 `min_version`。见[控制端配置](mise.toml)。

目标主机需要 OpenSSH、Bash、`tar`、`curl`、iproute2 提供的 `ss`，以及可用的 systemd 用户管理器。Orca 的健康检查还需要 `jq`，可使用宿主机上的版本或由 `tool-cli` 模块安装。若要让服务在退出登录后继续运行，或随主机开机启动，请为目标账户启用 linger。各 ADE 的 Linux 发行包和运行要求见 [ADE 运维指南](docs/ades.zh-CN.md)。

```sh
cp examples/inventory/mise.local.toml mise.local.toml
# 将 devbox 改为 SSH 配置中的 Host 别名。
mise trust
```

在主机条目中设置 `mise_env`，也可将它设为清单默认值。用 `mise_env = []` 表示不选择任何模块。已有服务通过 `mise run remove` 单独移除。

运行 `mise plan dev --bootstrap` 可查看引导时复制文件和生成模板文件的目标路径。该命令会通过 SSH 将部署目录和 mise 临时上传到目标主机。模板内容在部署时渲染。

示例清单启用了 Paseo。先安装工具并设置守护进程密码，再部署服务并打开隧道。

```sh
mise deploy dev --tools-only
mise remote dev paseo:password
mise deploy dev
mise open dev paseo
```

使用 T3 或 Orca 时，选择 `ade-t3` 或 `ade-orca`，然后运行 `mise deploy dev`。同一主机可以选择多个 ADE。

| 模块 | 隧道命令 | 默认监听端口 |
| --- | --- | --- |
| `ade-paseo` | `mise open dev paseo` | 6767 |
| `ade-t3` | `mise open dev t3` | 3773 |
| `ade-orca` | `mise open dev orca` | 6768 |

在共享服务器上，请为每个 ADE 配置一个可用的远端回环端口。`open`、`serve` 和 `pair` 默认在控制端使用相同的端口号。用 `--local-port` 指定控制端端口时，配对 T3 或 Orca 也要传入相同的值。见 [配置监听端口](docs/ades.zh-CN.md#配置监听端口)。

在连接期间保持隧道开启。在另一个终端运行 `mise pair dev t3` 或 `mise pair dev orca` 来配对客户端。

## 管理服务

```sh
mise status dev
mise plan dev
mise update-tools dev
mise restart dev paseo
mise run remove dev paseo
```

请在 ADE 空闲时重启。移除服务后，从主机清单中取消选择相应模块，以免后续部署再次安装服务。移除服务会保留 ADE 的凭据、会话和项目。如果目标主机没有 systemd 用户管理器，先运行 `mise deploy dev --tools-only`，再用 `mise serve dev <ade>` 前台运行。

可选模块包括 `agent-codex`、`agent-opencode`、`agent-antigravity` 和 `tool-cli`（gh、rg、fd 和 jq）。项目命令优先使用宿主机工具，也可回退到随部署提供的 mise。如需让 Agent 版本跟随 mise-ade 更新，请在 ADE 中明确配置管理版启动器。见 [工具优先级与登录](docs/ades.zh-CN.md#工具优先级与登录)。

- [ADE 配置、升级与回滚](docs/ades.zh-CN.md)
- [镜像、代理与目标主机本地覆盖](examples/network/README.zh-CN.md)
- [使用 mise 和 uv 配置 worktree 钩子](examples/worktrees/README.zh-CN.md)
- [上游部署接口](docs/upstream.zh-CN.md)

[MIT](LICENSE)
