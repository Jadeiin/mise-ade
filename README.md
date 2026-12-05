# mise-ade

[简体中文](README.zh-CN.md)

Deploy **Paseo**, **T3 Code** and **Orca Server** as systemd user services on Linux. Install optional agents and CLI tools in the same user-level mise store. Connect to each ADE over an OpenSSH loopback tunnel.

## Deploy on the target

Run these steps in the Linux account that will run the services. Installation requires mise 2026.12.0 or later, Bash, curl, iproute2's `ss` and a working systemd user manager for background services. Orca health checks also need `jq`, which the optional `tool-cli` module can install. Enable linger on accounts that need services to survive logout.

```sh
mise_config=${MISE_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/mise}
mkdir -p "$mise_config/conf.d"
git clone https://github.com/Jadeiin/mise-ade.git "$mise_config/conf.d/mise-ade"
```

Review the checkout and keep it at this location or link it here. Add the desired modules to the `env` array in your mise config directory's `miserc.local.toml`, preserving any existing selections.

```toml
env = ["ade-paseo", "agent-codex", "tool-update"]
```

The example selects Paseo, Codex and mise's background updater. Other modules are `ade-t3`, `ade-orca`, `agent-opencode`, `agent-antigravity` and `tool-cli` (gh, rg, fd and jq). Multiple ADEs can run on the same host. Persist the selection in `miserc.local.toml` so the updater and login shells see the same tools.

```sh
mise run --skip-tools ade:plan
mise run --skip-tools ade:deploy --tools-only
mise run --skip-tools ade:paseo:password
mise run --skip-tools ade:deploy
```

Paseo needs the password step once. For T3 or Orca you can start with `ade:deploy`. Use `--skip-tools` with these tasks so installation happens in the explicit deploy step. For foreground use, install with `ade:deploy --tools-only` and run `mise run --skip-tools ade:serve <ade>`.

## Connect

Check the service and find its port on the target.

```sh
mise run --skip-tools ade:health paseo --print-port
```

On the client, open a tunnel using the target's SSH host and verified port.

```sh
ssh -N -o ExitOnForwardFailure=yes -L 127.0.0.1:6767:127.0.0.1:6767 devbox
```

| ADE | Default port |
| --- | --- |
| Paseo | 6767 |
| T3 Code | 3773 |
| Orca Server | 6768 |

For T3 and Orca, run `mise run --skip-tools ade:pair <ade> --local-port <client-port>` on the target while the tunnel is open. For Paseo, use the daemon password when connecting to the forwarded address.

## Update and manage

```sh
mise run --skip-tools ade:status
mise upgrade --global --no-prune --dry-run
mise run --skip-tools ade:restart paseo
mise run --skip-tools ade:remove paseo
```

The optional `tool-update` module starts mise's native updater for opted-in global tools. To update an ADE, pull the checkout, run `ade:deploy --tools-only` and restart the ADE when idle. Service removal retains the application's data. Remove the ADE module from `miserc.local.toml` to prevent a later deploy from recreating the service.

- [ADE configuration, updates and migration](docs/ades.md)
- [Mirrors and proxies](examples/network/README.md)
- [Worktree setup with mise and uv](examples/worktrees/README.md)
- [Upstream deployment interfaces](docs/upstream.md)

[MIT](LICENSE)
