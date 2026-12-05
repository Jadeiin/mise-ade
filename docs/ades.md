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

Restart the affected service when idle after changing its port. To check the running listener and print its port, use `mise run --skip-tools ade:health <ade> --print-port`. Other users on the server can connect to loopback ports, so keep the daemon password and pairing links private.

- **Paseo** expects port 6767 when connecting over SSH. For a custom port, give the desktop app a destination like `ssh://user@host?daemonPort=16767`. Set the daemon password on the target with `mise run ade:paseo:password`. [Paseo SSH](https://paseo.sh/docs/connectivity#ssh)
- **T3 Code** discovers a running service under the target account's default T3 home when you add the host over SSH. Its desktop client handles authentication over that connection. [T3 SSH](https://github.com/pingdotgg/t3code/blob/v0.1.13/docs/user/remote-access.md#desktop-managed-ssh) · [Server discovery](https://github.com/pingdotgg/t3code/blob/v0.1.13/packages/ssh/src/tunnel.ts#L845-L885)

### Orca Server over SSH

1. On the target, run `mise run ade:pair orca` to generate an access link.
2. On the client, add or import the target under **Settings → SSH**. Use a saved SSH target with no Orca-managed deployment or active worktrees.
3. Save the access link using the client CLI. On Linux the executable is `orca-ide`.

   ```sh
   orca environment add --name devbox --pairing-code '<access-link>'
   ```

4. In **Settings → Remote Orca Servers**, open the saved server's menu and choose **Connect through SSH…**. Select the SSH target and enter the server's loopback port, 6768 by default. The desktop client opens and verifies the connection.

If the advertised loopback port is already occupied on the client, generate the link with `mise run ade:pair orca --local-port <unused-client-port>`. Use the target's actual port in **Server port**. [Orca CLI](https://github.com/stablyai/orca/blob/v1.4.290/docs/site/content/docs/cli/reference.mdx#automations-environments-and-hooks) · [Offline pairing import](https://github.com/stablyai/orca/blob/v1.4.290/src/cli/runtime/pairing/environment-pairing-exchange.ts) · [SSH route controls](https://github.com/stablyai/orca/blob/v1.4.290/src/renderer/src/components/settings/runtime-environments/ssh-access/RuntimeSshAccessControl.tsx)

## Native data and runtimes

- **Paseo** uses `~/.paseo` by default. Its npm launcher is bound to the exact Node.js version in its mise module. The official Node binary requires glibc ≥ 2.28, libatomic and `GLIBCXX_3.4.25`. A native node-pty build may need a compiler and Python. [Paseo configuration](https://paseo.sh/docs/configuration#where-config-lives) · [Node.js requirements](https://github.com/nodejs/node/blob/main/BUILDING.md#official-binary-platforms-and-toolchains)
- **T3 Code** uses `~/.t3` with service data in `userdata/`. The standalone Linux archive includes its runtime. The managed unit discards startup stdout to keep pairing credentials out of the journal. [T3 CLI](https://github.com/pingdotgg/t3code/blob/v0.1.13/docs/user/cli.md)
- **Orca Server** uses `${XDG_CONFIG_HOME:-$HOME/.config}/orca` on Linux. Its server archive includes Node and requires glibc ≥ 2.28. The health check needs `jq`. [Server archive](https://github.com/stablyai/orca/blob/main/docs/site/content/docs/remote-servers.mdx#install-only-the-server-on-linux) · [Linux data directory](https://github.com/stablyai/orca/blob/v1.4.288/skill-guides/orca-per-workspace-env.md#L109-L122)

## Update and remove

Before a task runs, mise normally installs tool versions declared in the active config that are missing from its tool store. For example, selecting `ade-paseo` can trigger installation of its pinned Paseo version, and selecting `agent-codex` can trigger installation of Codex. System dependencies such as Bash and curl come from the host. Use `mise run --skip-tools …` for checks, restarts and removal to skip that installation.

Select `tool-update` alongside the desired agent and CLI modules in `miserc.local.toml`. A full deployment starts mise's native user service, which checks once an hour for installed global tools whose `auto_update` interval has elapsed. It also covers compatible tools you opt in from your own global config. After the `upgrade.prune_after` grace period, which defaults to 24 hours, a subsequent mise command prunes replaced versions that are no longer in use. Use `journalctl --user -u dev.mise.mise-tool-update.service` and `mise doctor` to diagnose its state. If you already manage the updater in your own config, use that unit and omit the `tool-update` module. [mise automatic updates](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/index.md#scheduled-tool-updates) · [mise pruning](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/index.md#upgrade-tools)

Use `mise upgrade --global --dry-run` to preview a manual tool update. Pass individual tool names to limit the operation. ADE versions are set in the checkout. When the ADE is idle, pull the reviewed revision, install with `mise run ade:deploy --tools-only`, then run `mise run --skip-tools ade:restart <ade>`. Use a known-good revision and the same install and restart steps for a rollback. Apply changed service definitions with a full deploy.

`mise run --skip-tools ade:remove <ade>` stops and removes one managed unit. It also works after deselection. Remove the module from `miserc.local.toml` to keep it removed on later deploys. To remove the update service, deselect `tool-update` and use `mise bootstrap services remove mise-tool-update`. These operations retain application data and installed tools.

## Project tools

ADE launchers resolve the installed ADE executables through mise. Their subprocesses use the account's usual tools and project configuration. The service PATH includes the user mise shims as a fallback. Log in to Codex, OpenCode or other agents in the target account with the same executable that the ADE will use. Use `mise exec -- codex login --device-auth` to explicitly use the configured mise copy.

The npm modules use the embedded aube installer for per-tool Node bindings. mise 2026.12.0 supports those bindings in ordinary installs. Accounts that opt into strict locked mode need to account for the limitation in the [upstream notes](upstream.md).

## Switch from earlier deployments

Stop the old units before switching the checkout and selecting modules in the user-level mise config. Bring over any required port or network settings. An ADE's native instance and its mise-managed unit share the same default data, so run one service per ADE per account.

To keep earlier sessions and credentials, shut down both instances and migrate the relevant data from `~/.local/state/mise-ade` to the native directory. Keep the old copy until you have verified the new instance. If the native directory already holds data, choose which instance to keep before copying. Update any provider commands pointing to the old `machine/agents/` launchers to use the normal agent executable.
