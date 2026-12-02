# mise-ade

Deploy rootless **Paseo**, **T3 Code** and **Orca Server** services to Linux over SSH. Select ADEs and agent tools with mise environments and connect via a loopback SSH tunnel.

## Deploy

Use mise **2026.12.0 or later** on the control machine. If you specify `mise_bin` in the inventory, use a binary that meets the same minimum.

The target needs OpenSSH, Bash, `tar`, `curl`, `ss` from iproute2, and a working systemd user manager. Enable lingering for the target account if the service should survive logout or start at boot. Supported upstream Linux builds and runtime requirements are listed in the [ADE guide](docs/ades.md).

```sh
cp examples/inventory/mise.local.toml mise.local.toml
# Edit devbox to match a Host in your SSH configuration.
mise trust
```

Set `mise_env` on an inventory host or as an inventory default. Use `mise_env = []` to select no modules. Remove existing services separately with `mise run remove`.

The example selects Paseo. Start by setting its daemon password, then deploy and open the tunnel.

```sh
mise deploy dev --tools-only
mise remote dev paseo:password
mise deploy dev
mise open dev paseo
```

For T3 or Orca, select `ade-t3` or `ade-orca` and start with `mise deploy dev`. You can select several ADEs on the same host.

| Module | Tunnel | Default listening port |
| --- | --- | --- |
| `ade-paseo` | `mise open dev paseo` | 6767 |
| `ade-t3` | `mise open dev t3` | 3773 |
| `ade-orca` | `mise open dev orca` | 6768 |

On shared servers, configure an available remote loopback port for each ADE. `open`, `serve`, and `pair` use that port on the client by default. Use `--local-port` to override the client port and pass the same value when pairing T3 or Orca. [Configuring ports](docs/ades.md#configure-listening-ports)

Keep the tunnel open while connected. Run `mise pair dev t3` or `mise pair dev orca` from a second terminal to pair the client.

## Manage services

```sh
mise status dev
mise update dev
mise restart dev paseo
mise run remove dev paseo
```

Restart when the ADE is idle. Remove its module from the inventory to keep it removed during subsequent deploys. Removal preserves the ADE's credentials, sessions and projects. For a machine without a systemd user manager, use `mise deploy dev --tools-only` followed by `mise serve dev <ade>`.

Optional modules include `agent-codex`, `agent-opencode`, `agent-antigravity` and `tool-cli` (gh, rg, fd and jq). Installation uses a private mise and tool store on the target. Project commands use the host's normal mise, Node and other tooling when present.

- [ADE setup, upgrades and rollback](docs/ades.md)
- [Combine mirrors, proxies and host-local overrides](examples/network/README.md)
- [Worktree hooks for mise and uv](examples/worktrees/README.md)

[MIT](LICENSE)
