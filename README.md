# mise-ade

用现有 SSH alias 在 Linux 主机安装你选的 ADE 和代码 Agent。支持 **Paseo、T3 Code 和 Orca Server**，以普通用户运行，客户端经 SSH 转发连接。

## 部署和连接

在根目录的 [mise.toml](mise.toml) 填写现有 SSH alias 和 `mise_env`。在本地用 mise 2026.11.16 或更新版本运行，`dev` 是清单名。

```sh
mise deploy dev
mise deploy dev --upgrade
```

一次完成安装和启动时加 `--open paseo`、`--open t3` 或 `--open orca`。已安装后可直接打开对应模块：

| ADE 模块 | 打开命令 | 回环端口 |
| --- | --- | --- |
| `ade-paseo` | `mise open dev paseo`，首次在终端设密 | `6767` |
| `ade-t3` | `mise open dev t3`，使用终端输出的配对链接 | `3773` |
| `ade-orca` | `mise open dev orca`，使用终端输出的配对链接 | `6768` |

默认清单使用 Paseo。任选或叠加其他 ADE 模块。Agent 模块为 `agent-codex`、`agent-opencode` 和 `agent-antigravity`，`tool-cli` 提供 `gh`、`rg`、`fd` 和 `jq`。工具跟随上游 `latest`。

安装需要目标机的 POSIX shell、`tar`、`mktemp`、`cksum` 和 `uname`。三个 ADE 的 Linux 二进制面向 x86_64 和 aarch64。Paseo 的 Node.js 还需 glibc ≥ 2.28、`GLIBCXX_3.4.25` 和 libatomic。其他模块的制品与后台服务条件见运行说明。 [Node.js 二进制要求](https://github.com/nodejs/node/blob/v26.x/BUILDING.md#official-binary-platforms-and-toolchains)

按目标网络在 `mise_env` 加入 `net-proxy` 或 `net-mirror`。前者使用目标机的 `127.0.0.1:7890`，后者使用 npmmirror 和清华 Node.js 镜像。部署和更新使用同一份清单。

- [运行 ADE 和登录 Agent](docs/ades.md)
- [下载网络与私有镜像](examples/network/README.md)
- [工作树任务](examples/worktrees/README.md)

[MIT](LICENSE)
