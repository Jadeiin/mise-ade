# ADE operations

[简体中文](ades.zh-CN.md) · [Deployment](../README.md)

Run mise tasks as the target Linux user. `ade:status` checks that the expected systemd unit owns its loopback listener and answers its health probe. `ade:health <ade> --print-port` prints the port after that check. Logs are available through `journalctl --user -u dev.mise.ade-<ade>.service`.

On accounts that need services at boot or after the last login ends, enable linger with `loginctl enable-linger <user>`. The target may require administrator assistance. For foreground operation, install tools with `ade:deploy --tools-only` and stop the background service before running `ade:serve <ade>`.

## Listening and pairing

For shared machines, choose an available loopback port for each service. Use `config.local.toml` in your user mise config directory for overrides.

```toml
[vars]
paseo_port = 16767
t3_port = 13773
orca_port = 16768
```

Restart the affected service when idle after changing its port, then reopen the SSH tunnel. Other users on the server can connect to loopback ports, so use each ADE's explicit password or pairing task. For example, with T3 on the default target port, open the tunnel on the client:

```sh
ssh -N -o ExitOnForwardFailure=yes -L 127.0.0.1:13773:127.0.0.1:3773 devbox
```

Then on the target, run `mise run --skip-tools ade:pair t3 --local-port 13773`. Use the same flow for `orca` with its ports. Keep the pairing links private. Paseo uses the password set with `mise run --skip-tools ade:paseo:password`.

- **Paseo** uses `~/.paseo` by default. Its npm launcher is bound to the exact Node.js version in its mise module. The official Node binary requires glibc ≥ 2.28, libatomic and `GLIBCXX_3.4.25`. A native node-pty build may need a compiler and Python. [Paseo configuration](https://paseo.sh/docs/configuration#where-config-lives) · [Node.js requirements](https://github.com/nodejs/node/blob/main/BUILDING.md#official-binary-platforms-and-toolchains)
- **T3 Code** uses `~/.t3` with service data in `userdata/`. The standalone Linux archive includes its runtime. The managed unit discards startup stdout to keep pairing credentials out of the journal. [T3 CLI](https://github.com/pingdotgg/t3code/blob/v0.1.13/docs/user/cli.md)
- **Orca Server** uses `${XDG_CONFIG_HOME:-$HOME/.config}/orca` on Linux. Its server archive includes Node and requires glibc ≥ 2.28. The health check needs `jq`. [Server archive](https://github.com/stablyai/orca/blob/main/docs/site/content/docs/remote-servers.mdx#install-only-the-server-on-linux) · [Linux data directory](https://github.com/stablyai/orca/blob/v1.4.288/skill-guides/orca-per-workspace-env.md#L109-L122)

## Update and remove

Select `tool-update` alongside the desired agent and CLI modules in `miserc.local.toml`. A full deployment starts mise's native user service, which checks once an hour for installed global tools whose `auto_update` interval has elapsed. It also covers compatible tools you opt in from your own global config. The service keeps replaced tool versions installed. Use `journalctl --user -u dev.mise.mise-tool-update.service` and `mise doctor` to diagnose its state. If you already manage the updater in your own config, use that unit and omit the `tool-update` module. [mise automatic updates](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/index.md#scheduled-tool-updates)

Use `mise upgrade --global --no-prune --dry-run` to preview a manual tool update. Pass individual tool names to limit the operation. ADE versions are set in the checkout. When the ADE is idle, pull the reviewed revision, install with `mise run --skip-tools ade:deploy --tools-only`, then run `mise run --skip-tools ade:restart <ade>`. Use a known-good revision and the same install and restart steps for a rollback. Apply changed service definitions with a full deploy.

`mise run --skip-tools ade:remove <ade>` stops and removes one managed unit. It also works after deselection. Remove the module from `miserc.local.toml` to keep it removed on later deploys. To remove the update service, deselect `tool-update` and use `mise bootstrap services remove mise-tool-update`. These operations retain application data and installed tools.

## Project tools

ADE launchers resolve the installed ADE executables through mise. Their subprocesses use the account's usual tools and project configuration. The service PATH includes the user mise shims as a fallback. Log in to Codex, OpenCode or other agents in the target account with the same executable that the ADE will use. Use `mise exec -- codex login --device-auth` to explicitly use the configured mise copy.

The npm modules use the embedded aube installer for per-tool Node bindings. mise 2026.12.0 supports those bindings in ordinary installs. Accounts that opt into strict locked mode need to account for the limitation in the [upstream notes](upstream.md).

## Switch from earlier deployments

Stop the old units before switching the checkout and selecting modules in the user-level mise config. Bring over any required port or network settings. An ADE's native instance and its mise-managed unit share the same default data, so run one service per ADE per account.

To keep earlier sessions and credentials, shut down both instances and migrate the relevant data from `~/.local/state/mise-ade` to the native directory. Keep the old copy until you have verified the new instance. If the native directory already holds data, choose which instance to keep before copying. Update any provider commands pointing to the old `machine/agents/` launchers to use the normal agent executable.
