# ADE operations

Use a Linux target with a systemd user manager. Run this from the control machine to check the user manager even when SSH omits `XDG_RUNTIME_DIR`.

```sh
ssh devbox 'XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" systemctl --user list-units'
```

If the account should start its services at boot and keep them running after logout, enable lingering for the deployment account using `loginctl enable-linger <user>` on the target, with administrator help if required.

`mise status dev` checks systemd activity and verifies that the matching unit owns the loopback listener. Paseo and T3 also use HTTP endpoints. Orca uses a TCP connection check. Deploy and restart allow about a minute per service for readiness. View service logs with `journalctl --user -u dev.mise.ade-<ade>.service` on the host. Each service uses `Restart=on-failure`, and Orca also supervises its own runtime.

## Configure listening ports

Choose available ports in `~/.local/share/mise-ade/machine/mise.local.toml` on the target. Each account using the same server needs distinct ports for its running ADEs. Set only the ports you want to change.

```toml
[vars]
paseo_port = 16767
t3_port = 13773
orca_port = 16768
```

Set the ports before running `mise deploy dev`. For an already running ADE, use `mise restart dev <ade>` once it is idle to apply a port change. Reopen any existing tunnel after the change. Use `--local-port` with `open` or `serve` to bind a different port on the control machine. For T3 and Orca, pass the same `--local-port` to `pair`.

## Paseo

Paseo requires one interactive password setup per target account.

```sh
mise deploy dev --tools-only
mise remote dev paseo:password
mise deploy dev
mise open dev paseo
```

Open the local address printed by `mise open` in your browser and enter the daemon password. Paseo runs with Node.js 24 LTS and writes to `~/.local/state/mise-ade/paseo`. The official Node binary needs glibc ≥ 2.28, libatomic and `GLIBCXX_3.4.25`. The npm install may require a compiler and Python if a compatible node-pty prebuild is unavailable. [Node.js binary requirements](https://github.com/nodejs/node/blob/v24.x/BUILDING.md#official-binary-platforms-and-toolchains)

## T3 Code

Select `ade-t3` to install the official standalone Linux archive. It includes the runtime and needs glibc.

```sh
mise deploy dev
mise open dev t3 --local-port 13773
# In another terminal
mise pair dev t3 --local-port 13773
```

Open the generated pairing link privately. T3 uses `~/.local/state/mise-ade/t3`. The background launcher discards stdout because foreground startup prints a pairing credential there. [T3 CLI](https://github.com/pingdotgg/t3code/blob/v0.1.13/docs/user/cli.md)

## Orca Server

Select `ade-orca` to install the server-only Linux archive. It includes its own Node and needs glibc ≥ 2.28.

```sh
mise deploy dev
mise open dev orca --local-port 16768
# In another terminal
mise pair dev orca --local-port 16768
```

Add the pairing link in Orca under **Settings → Remote Orca Servers**. Orca uses `~/.local/state/mise-ade/orca`. Treat pairing links as credentials. [Orca remote server documentation](https://github.com/stablyai/orca/blob/v1.4.285/docs/site/content/docs/remote-servers.mdx)

## Update, rollback and remove

- `mise update dev` updates tools within their configured versions and ranges. Existing versions stay installed and running services keep their processes. Once work has finished, use `mise restart dev <ade>` to pick up new tools or a changed `runtime.env`.
- The registry uses exact stable ADE versions, a Node.js LTS major and `latest` for optional agent and CLI tools. For a repeatable deployment, put exact tool versions in the target's `~/.local/share/mise-ade/machine/mise.local.toml`. Copy each tool's original table, including options such as archive layout or allowed npm builds, and set `version` to the desired value. For rollback, set the earlier version, run `mise deploy dev --tools-only`, then restart the affected service. Use `latest` in the same override to opt in to tracking upstream updates.
- For artifact and npm dependency locks, set `lockfile = true` under `[settings]` in the target override and generate the locks with `mise run remote -- dev lock`. Keep the generated lockfiles and `.mise/locks/` sidecars with their matching configs in your deployment copy. Copy host-local locks with their host-local configs. Set `locked = true` under `[settings]` to require the locks during deployment. [Mise lockfiles](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/mise-lock.md)
- Use `mise run remove dev <ade>` to stop and remove that ADE's managed unit, then remove the corresponding `ade-*` entry from the inventory. The command also works after deselection. `mise status dev` reports deselected units that remain installed.
- Migrate the old mise-managed Paseo service when it is idle. Deploying its changed unit can restart the daemon. When T3 or Orca was installed with its original native service installer, uninstall that service using its native command before deploying the mise-managed replacement. Keep the existing state directories. [T3 service commands](https://github.com/pingdotgg/t3code/blob/v0.1.13/docs/user/background-service.md) · [Orca service commands](https://github.com/stablyai/orca/blob/v1.4.285/docs/site/content/docs/remote-servers.mdx)

## Foreground use and agent login

`mise serve dev <ade>` runs the selected ADE in the SSH foreground on the same loopback port. Stop the background service before using this mode. The command forwards a local port while the SSH session is open and accepts the same `--local-port` option as `mise open`. Paseo uses its saved password. For T3 and Orca, issue a pairing link for your tunnel using `mise pair`.

```sh
mise remote dev exec -- codex login --device-auth
mise remote dev exec -- opencode
mise remote dev exec -- agy
```

Existing agent credentials are read from the target user's home directory. The ADE receives the host command search path with mise-ade's optional tools appended. The management mise and its Node installation stay outside the project toolchain.

Mise uses the host account's default cache and state directories for the initial SSH bootstrap invocation. This can update its bootstrap last-applied record. Tool installations and subsequent service operations use the private mise-ade directories. Keep the host’s normal mise on PATH when bootstrap prints a PATH hint for the private executable.
