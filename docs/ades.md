# ADE operations

[简体中文](ades.zh-CN.md) · [Deployment](../README.md)

Run mise tasks as the target Linux user. `ade:status` checks that the expected systemd unit owns its loopback listener and answers its health probe. `ade:health <ade> --print-port` prints the port after that check. Logs are available through `journalctl --user -u dev.mise.ade-<ade>.service`.

On accounts that need services at boot or after the last login ends, enable linger with `loginctl enable-linger <user>`. The target may require administrator assistance. For foreground operation, install tools with `mise run --skip-tools ade:deploy --tools-only` and stop the background service before running `mise run --skip-tools ade:serve <ade>`.

## Listening and pairing

For shared machines, choose an available loopback port for each service. Use `config.local.toml` in your user mise config directory for overrides.

```toml
[vars]
paseo_port = 16767
t3_port = 13773
orca_port = 16768
```

Restart the affected service when idle after changing its port. To check the running listener and print its port, use `mise run --skip-tools ade:health <ade> --print-port`. Other users on the server can connect to loopback ports, so keep the daemon password and pairing links private.

- **Paseo** expects port 6767 when connecting over SSH. For a custom port, give the desktop app a destination like `ssh://user@host?daemonPort=16767`. Set the daemon password on the target with `mise run --skip-tools ade:paseo:password`. [Paseo SSH](https://paseo.sh/docs/connectivity#ssh)
- **T3 Code** discovers a healthy service under the target account's default T3 home and reuses it as an external server. Check `ade:status` and bring the unit back up before connecting if it is down. T3's SSH launcher can start its own server when discovery fails. [T3 SSH](https://github.com/pingdotgg/t3code/blob/v0.1.14/docs/user/remote-access.md#desktop-managed-ssh) · [Server discovery](https://github.com/pingdotgg/t3code/blob/v0.1.14/packages/ssh/src/tunnel.ts#L873-L921)

### Paseo relay

Once the daemon is running with a password, enable relay and issue a pairing link on the target.

```sh
mise -C / exec -- paseo daemon pair --relay
```

Scan the QR code or paste the link into the Paseo mobile app, then enter the daemon password when prompted. The relay connects outbound while the daemon listens on loopback. Paseo saves the relay setting in its own config. You can also enable relay in **Settings → your host → Devices → Relay** from a connected desktop client. [Paseo connectivity](https://github.com/getpaseo/paseo/blob/v0.19.2/public-docs/connectivity.md#paseo-relay) · [Paseo relay configuration](https://github.com/getpaseo/paseo/blob/v0.19.2/public-docs/configuration.md#relay)

To serve the optional web UI, set `features.webUi.enabled` to `true` in Paseo's `config.json`. [Paseo web UI](https://paseo.sh/docs/web-ui.md)

### Orca Server over SSH

1. On the target, run `mise run --skip-tools ade:pair orca` to generate an access link.
2. On the client, add or import the target under **Settings → SSH**. Use a saved SSH target with no Orca-managed deployment or active worktrees.
3. Save the access link using the client CLI. On Linux the executable is `orca-ide`.

   ```sh
   orca environment add --name devbox --pairing-code '<access-link>'
   ```

4. In **Settings → Remote Orca Servers**, open the saved server's menu and choose **Connect through SSH…**. Select the SSH target and enter the server's loopback port, 6768 by default. The desktop client opens and verifies the connection.

If the advertised loopback port is already occupied on the client, generate the link with `mise run --skip-tools ade:pair orca --local-port <unused-client-port>`. Use the target's actual port in **Server port**. [Orca CLI](https://github.com/stablyai/orca/blob/v1.4.291/docs/site/content/docs/cli/reference.mdx#automations-environments-and-hooks) · [Offline pairing import](https://github.com/stablyai/orca/blob/v1.4.291/src/cli/runtime/pairing/environment-pairing-exchange.ts) · [SSH route controls](https://github.com/stablyai/orca/blob/v1.4.291/src/renderer/src/components/settings/runtime-environments/ssh-access/RuntimeSshAccessControl.tsx)

## Native data and runtimes

- **Paseo** uses `~/.paseo` by default. The module activates Node.js 24.x so Paseo's plugin installer can run `npm` through mise, and binds the npm launcher to that Node executable until Paseo is reinstalled. The official Node binary requires glibc ≥ 2.28, libatomic and `GLIBCXX_3.4.25`. A native node-pty build may need a compiler and Python. [Paseo configuration](https://paseo.sh/docs/configuration#where-config-lives) · [mise Node binding](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/backends/npm.md#node) · [Node.js requirements](https://github.com/nodejs/node/blob/main/BUILDING.md#official-binary-platforms-and-toolchains)
- **T3 Code** uses `~/.t3` with service data in `userdata/`. The standalone Linux archive includes its runtime. The managed unit discards startup stdout to keep pairing credentials out of the journal. [T3 CLI](https://github.com/pingdotgg/t3code/blob/v0.1.14/docs/user/cli.md)
- **Orca Server** uses `${XDG_CONFIG_HOME:-$HOME/.config}/orca` on Linux. Its server archive includes Node and requires glibc ≥ 2.28. The health check needs `jq`. [Server archive](https://github.com/stablyai/orca/blob/main/docs/site/content/docs/remote-servers.mdx#install-only-the-server-on-linux) · [Linux data directory](https://github.com/stablyai/orca/blob/v1.4.288/skill-guides/orca-per-workspace-env.md#L109-L122)

## Update and remove

Before a task runs, mise normally installs tool versions declared in the active config that are missing from its tool store. Use `mise run --skip-tools …` to skip this step. Deployment runs an explicit install with the download environment from `install.env`. In a project checkout, use `mise -C / run --skip-tools …` to bypass the project's tasks and environment as well. [Mirrors and proxies](network.md)

Select `tool-update` alongside the desired agent and CLI modules in `miserc.local.toml`. A full deployment starts mise's native user service, which checks once an hour for installed global tools whose `auto_update` interval has elapsed. It also covers compatible tools you opt in from your own global config. After the `upgrade.prune_after` grace period, which defaults to 24 hours, a subsequent mise command prunes replaced versions that are no longer in use. Use `journalctl --user -u dev.mise.mise-tool-update.service` and `mise doctor` to diagnose its state. If you already manage the updater in your own config, use that unit and omit the `tool-update` module. [mise automatic updates](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/index.md#scheduled-tool-updates) · [mise pruning](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/index.md#upgrade-tools)

Use `mise upgrade --global --dry-run` to preview a manual tool update. Pass individual tool names to limit the operation. ADE versions are set in the checkout. Pull the reviewed revision, install with `mise run --skip-tools ade:deploy --tools-only`, then run `mise run --skip-tools ade:restart <ade>` when the ADE is idle. Use a known-good revision and the same install and restart steps for a rollback. Apply changed service definitions with a full deploy.

Add `--prune` to `ade:restart <ade>` to remove unused installations of that ADE after its health check passes. mise honors `prune.exclude` from the user-level config in the active config environments and keeps versions referenced by tracked configs or detected running processes. Use the same environment selection to preview, for example with `mise -C / prune --tools --dry-run npm:@getpaseo/cli` for Paseo. A rollback may need to download a pruned version again. [mise prune](https://github.com/jdx/mise/blob/v2026.12.4/docs/cli/prune.md)

When updating from a checkout that declared Agent and CLI tools with `aqua:` keys, run `mise run --skip-tools ade:deploy --tools-only` after pulling to install them under their registry names. Clear any provider override pointing at an old executable so the ADE can find the command on PATH.

Keep ADE package updates in mise and manage these processes through systemd. Use the clients to connect to the running services and handle desktop-managed runtimes separately. Paseo's remote update button, for example, only installs updates for a daemon running from an npm global install. [Paseo update source](https://github.com/getpaseo/paseo/blob/v0.19.2/packages/server/src/server/session/daemon/install-origin.ts#L33-L55)

`mise bootstrap services remove ade-<ade>` stops and removes one managed unit. It also works after deselection. Remove the module from `miserc.local.toml` to keep it removed on later deploys. To remove the update service, deselect `tool-update` and use `mise bootstrap services remove mise-tool-update`. These operations retain application data and installed tools.

## User configuration

The tools and port variables use normal mise precedence. Agent and CLI modules use mise registry names in the shared user tool store. To override a module's version, use its registry key in your own mise config. Other installs for the same command can coexist, and PATH determines which one your project runs. [mise registry](https://github.com/jdx/mise/blob/v2026.12.4/docs/cli/registry.md)

Deployment applies only the selected service module files. Set systemd overrides with `systemctl --user edit dev.mise.ade-<ade>.service`. To apply your own mise unit declarations as part of the whole account configuration, use `mise -C / bootstrap linux systemd-units apply` after reviewing its dry run. For portable user services such as the updater, the account-wide command is `mise -C / bootstrap services apply`. [Service apply scope](upstream.md#mise)

## Agent providers

Add the agent modules you want to `miserc.local.toml`, then run `mise run --skip-tools ade:deploy --tools-only`. Sign in using the Linux account that runs the ADE.

| Module | Agent | Sign in on the host |
| --- | --- | --- |
| `agent-antigravity` | Antigravity | Run `mise exec -- agy` and follow the sign-in prompt. [Paseo setup](https://github.com/getpaseo/paseo/blob/v0.19.2/public-docs/supported-providers/antigravity.md#getting-started) |
| `agent-claude` | Claude Code | Run `mise exec -- claude auth login`. [Claude setup](https://code.claude.com/docs/en/setup) |
| `agent-codex` | Codex | Run `mise exec -- codex login`. On a headless host, add `--device-auth` after enabling device code login in your ChatGPT settings. [Codex authentication](https://learn.chatgpt.com/docs/auth#login-on-headless-devices) |
| `agent-copilot` | GitHub Copilot CLI | Run `mise exec -- copilot login`. [Copilot authentication](https://docs.github.com/en/copilot/how-tos/copilot-cli/set-up-copilot-cli/authenticate-copilot-cli) |
| `agent-opencode` | OpenCode 2 | Run `mise exec -- opencode` and use `/connect` to add a model provider. [OpenCode providers](https://opencode.ai/docs/providers/) |
| `agent-pi` | Pi | Run `mise exec -- pi` and use `/login` to add a model provider. [Pi quickstart](https://docs.pi.dev/latest/quickstart) |

- **Paseo** uses the installed CLIs. If `agy` is signed in over SSH but Paseo runs under systemd, check the Antigravity diagnostic report. The CLI can use separate credentials in SSH and systemd sessions. [Paseo providers](https://github.com/getpaseo/paseo/blob/v0.19.2/public-docs/providers.md) · [Antigravity sign-in troubleshooting](https://github.com/getpaseo/paseo/blob/v0.19.2/public-docs/supported-providers/antigravity.md#paseo-shows-different-models-than-agy-models)
- **T3 Code** uses **Settings → Providers** on the selected environment. Enable Claude, OpenCode and Pi there. To reuse a CLI login for Codex, add an instance through **Configure manually**. For Antigravity, set **Binary path** to `agy` and complete sign-in in T3 Code. For Copilot, choose **Add provider → Show more → Local ACP command**, name it Copilot, set the executable to `copilot` and add the argument `--acp`. [T3 provider settings](https://github.com/pingdotgg/t3code/blob/v0.1.14/docs/user/install.md#providers) · [Codex CLI login](https://github.com/pingdotgg/t3code/blob/v0.1.14/docs/user/providers-codex.md#use-an-existing-codex-login) · [Antigravity setup](https://github.com/pingdotgg/t3code/blob/v0.1.14/docs/user/providers-antigravity.md#set-up-antigravity) · [Local ACP](https://github.com/pingdotgg/t3code/blob/v0.1.14/docs/user/providers-acp.md#add-an-agent)
- **Orca Server** runs the installed CLIs on the paired server. Choose the agent from a workspace on that server. Chat UI availability depends on both the server and client. [Remote Orca Server](https://github.com/stablyai/orca/blob/v1.4.292/docs/site/content/docs/remote-servers.mdx#use-the-remote-server) · [Orca agents](https://github.com/stablyai/orca/blob/v1.4.292/docs/site/content/docs/agents/supported.mdx) · [Chat UI availability](https://github.com/stablyai/orca/blob/v1.4.292/docs/site/content/docs/agents/native-chat.mdx#availability)

The `agent-opencode` module uses mise's registry to install the standalone `opencode` binary from GitHub Releases. In Orca, select **OpenCode** and clear any command override for the old npm install or `opencode2`. [mise registry](https://github.com/jdx/mise/blob/v2026.12.4/registry/opencode.toml) · [Orca launch commands](https://github.com/stablyai/orca/blob/v1.4.293/src/main/acp/launch/acp-launch-registry.ts#L118-L140)

All agent modules opt in to mise updates. Select `tool-update` and run a full deployment to enable scheduled checks. If you use mise to update the CLI, disable Antigravity's and Copilot's own background updates with `AGY_CLI_DISABLE_AUTO_UPDATE=true` and `COPILOT_AUTO_UPDATE=false` in `runtime.env` for ADE-launched sessions. Set the same variables in your shell for direct CLI use. For Claude, set `DISABLE_AUTOUPDATER` to `"1"` under `env` in `~/.claude/settings.json`. [mise updates](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/index.md#scheduled-tool-updates) · [Antigravity updates](https://antigravity.google/docs/cli/troubleshooting/) · [Copilot environment variables](https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-command-reference#environment-variables) · [Claude updates](https://code.claude.com/docs/en/setup#disable-auto-updates)

## Project tools

ADE launchers resolve the installed ADE executables through mise. Their subprocesses use the account's usual tools and project configuration. The service PATH includes the user mise shims as a fallback.

Paseo uses the embedded aube installer for its Node binding. See the upstream notes for the strict locked mode limitation. [Upstream interfaces](upstream.md#mise)

## Switch from earlier deployments

Stop the old units before switching the checkout and selecting modules in the user-level mise config. Bring over any required port or network settings. An ADE's native instance and its mise-managed unit share the same default data, so run one service per ADE per account.

To keep earlier sessions and credentials, shut down both instances and migrate the relevant data from `~/.local/state/mise-ade` to the native directory. Keep the old copy until you have verified the new instance. If the native directory already holds data, choose which instance to keep before copying. Update any provider commands pointing to the old `machine/agents/` launchers to use the normal agent executable.
