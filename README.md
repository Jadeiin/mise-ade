# mise-ade

[简体中文](README.zh-CN.md)

An **agentic development environment (ADE)** runs coding agents on a host and gives you a client to work with their sessions and projects. **mise-ade** provides a declarative Linux setup for [Paseo](https://paseo.sh/), [T3 Code](https://t3.codes/) and [Orca Server](https://orca.dev/docs/remote-servers). It uses the account's existing mise installation to manage ADE user services and optionally keep agent CLIs and developer tools up to date.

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

For Paseo, set the daemon password before the first full deployment.

```sh
mise run ade:deploy --tools-only
mise run ade:paseo:password
mise run ade:deploy
```

For T3 or Orca alone, start with `mise run ade:deploy`. To preview a deployment before installing tools, run `mise run --skip-tools ade:plan`.

## Connect from the desktop app

- **Paseo** uses **Settings → Add host → Remote SSH**. Enter the SSH destination and the daemon password. [Paseo SSH](https://paseo.sh/docs/connectivity#ssh)
- **T3 Code** uses **Settings → Environments → Add environment → SSH**. Enter the target account's SSH destination with the mise-managed service already running. [T3 SSH](https://github.com/pingdotgg/t3code/blob/v0.1.13/docs/user/remote-access.md#desktop-managed-ssh)
- **Orca Server** uses the desktop app's SSH route for a paired server. Follow the steps to save the pairing and select an SSH target and server port. [Orca connection steps](docs/ades.md#orca-server-over-ssh)

## Update and manage

```sh
mise run --skip-tools ade:status
mise upgrade --global --dry-run
mise run --skip-tools ade:restart paseo
mise run --skip-tools ade:remove paseo
```

The optional `tool-update` module starts mise's native updater for opted-in global tools. To update an ADE, pull the checkout, run `mise run ade:deploy --tools-only` and restart the ADE when idle. Service removal retains the application's data. Remove the ADE module from `miserc.local.toml` to prevent a later deploy from recreating the service.

- [ADE configuration, updates and migration](docs/ades.md)
- [Mirrors and proxies](docs/network.md)
- [Worktree setup with mise and uv](docs/worktrees.md)
- [Upstream deployment interfaces](docs/upstream.md)

[MIT](LICENSE)
