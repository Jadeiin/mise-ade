# mise-ade

[简体中文](README.zh-CN.md)

Declarative, rootless provisioning of remote agentic development environments with mise.

Deploy **Paseo**, **T3 Code**, **Orca Server** and shared coding tools over SSH. Compose modules per host in the mise inventory, configure mirrors and proxies for the first deployment, and keep provisioned tools in a private store. Connect to each ADE through a loopback SSH tunnel.

## Deploy

Use a mise version that meets `min_version` on the control machine and for any `mise_bin` specified in the inventory. [Controller configuration](mise.toml)

The target needs OpenSSH, Bash, `tar`, `curl`, `ss` from iproute2, and a working systemd user manager. Orca's health check also needs `jq`, available through `tool-cli` or the host. Enable lingering for the target account if the service should survive logout or start at boot. See the [ADE guide](docs/ades.md) for Linux build and runtime requirements.

```sh
cp examples/inventory/mise.local.toml mise.local.toml
# Edit devbox to match a Host in your SSH configuration.
mise trust
```

Set `mise_env` on an inventory host or as an inventory default. Use `mise_env = []` to select no modules. Remove existing services separately with `mise run remove`.

Run `mise plan dev --bootstrap` to list the bootstrap's copy and template destinations. This connects over SSH and temporarily stages the checkout and mise on the target. Template contents are rendered during deploy.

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
mise plan dev
mise update-tools dev
mise restart dev paseo
mise run remove dev paseo
```

Restart when the ADE is idle. Remove its module from the inventory to keep it removed during subsequent deploys. Removal preserves the ADE's credentials, sessions and projects. For a machine without a systemd user manager, use `mise deploy dev --tools-only` followed by `mise serve dev <ade>`.

Optional modules include `agent-codex`, `agent-opencode`, `agent-antigravity` and `tool-cli` (gh, rg, fd and jq). Projects keep host tool precedence and can use the provisioned mise as a fallback. Configure a managed agent explicitly in the ADE when its version should follow mise-ade's updates. See [tool precedence](docs/ades.md#tool-precedence-and-agent-login).

- [ADE setup, upgrades and rollback](docs/ades.md)
- [Combine mirrors, proxies and host-local overrides](examples/network/README.md)
- [Worktree hooks for mise and uv](examples/worktrees/README.md)
- [Upstream deployment interfaces](docs/upstream.md)

[MIT](LICENSE)
