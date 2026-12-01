# 运行 ADE

在仓库根目录运行 `mise open dev paseo`、`mise open dev t3` 或 `mise open dev orca`。终端保持前台进程和 SSH 转发，按 Ctrl-C 结束。连接后台服务时，在同一命令后加 `--tunnel-only`。

## Paseo

首次在终端设置密码，启动后在本地打开 [http://localhost:6767/](http://localhost:6767/)。重新运行会沿用已有密码。

如需后台运行，先设密并结束前台进程。目标机的 systemd 用户管理器可访问时，运行：

```sh
mise remote dev bootstrap linux systemd-units apply
mise open dev paseo --tunnel-only
```

`mise deploy dev --upgrade` 会重启正在运行的 mise-ade Paseo 用户服务。跨退出登录运行需启用 lingering。

## T3 Code

`ade-t3` 安装带运行时的官方 Linux CLI 归档，需要 glibc。运行 `mise open dev t3` 后，用终端输出的配对链接连接。已有 Node.js 时也可用官方的 `npx t3@latest` 试用。 [T3 官方安装方式](https://github.com/pingdotgg/t3code/blob/main/docs/user/install.md)

后台服务使用 T3 原生命令。在目标机的 `~/.local/state/mise-ade/t3/service.env` 设置 `T3CODE_HOST=127.0.0.1` 和 `T3CODE_PORT=3773`。结束前台进程后，在本地运行：

```sh
mise run remote -- dev exec -- sh -c 'exec t3 service install --base-dir "$HOME/.local/state/mise-ade/t3"'
mise open dev t3 --tunnel-only
```

Linux 后台运行需要 systemd 用户管理器和 lingering。 [T3 用户服务](https://github.com/pingdotgg/t3code/blob/main/docs/user/background-service.md)

## Orca Server

`ade-orca` 安装官方 server-only 归档，需要 glibc ≥ 2.28。运行 `mise open dev orca` 后，将终端输出的配对链接添加到 Orca 的 **Settings → Remote Orca Servers**。 [Orca Server 制品与命令](https://github.com/stablyai/orca/blob/main/docs/site/content/docs/remote-servers.mdx#install-only-the-server-on-linux)

后台服务使用 Orca 原生命令。结束前台进程并确保 systemd 用户管理器可访问，然后运行：

```sh
mise run remote -- dev exec -- sh -c '
  export ORCA_USER_DATA_PATH="$HOME/.local/state/mise-ade/orca"
  exec orca-ide serve service install --command "$(command -v orca-ide)" \
    --bind 127.0.0.1 --port 6768 --pairing-address 127.0.0.1
'
mise open dev orca --tunnel-only
```

后台运行 T3 或 Orca 时，升级后重跑各自的 `service install` 切换到新的工具路径。配对链接是访问凭据，请通过私密渠道使用。

## 登录 Agent

已有的目标机登录会继续使用。首次登录可直接在当前终端运行所选 Agent。

```sh
mise run remote -- dev exec -- codex login --device-auth
mise run remote -- dev exec -- opencode       # 在 TUI 输入 /connect
mise run remote -- dev exec -- agy
```
