# Installation and runtime network

Add `net-mirror`, `net-proxy` or both to a host's `mise_env`. The mirror supplies npm and Node.js downloads. GitHub downloads continue to use GitHub and can use the HTTPS proxy. [Mirror defaults](../../machine/network/mirror.dotenv) · [Proxy defaults](../../machine/network/proxy.dotenv)

The installation environment applies mirror defaults first, then proxy defaults, then the target's `~/.config/mise-ade/install.env`. The proxy profile respects the SSH environment and falls back to `http://127.0.0.1:7890`. Use [install.env.example](install.env.example) for a different proxy, private registry, or bypass list. Leaving both profiles out uses the host connection and any `install.env`.

Set `mise_bin` in the private inventory to upload a verified mise 2026.12.0 or later binary for the target OS and architecture. This works when the target cannot fetch mise. [mise SSH bootstrap](https://github.com/jdx/mise/blob/v2026.12.0/docs/bootstrap/remote.md#get-mise-onto-the-host)

Paseo, T3 and Orca load the optional `~/.config/mise-ade/runtime.env` on launch. Use [runtime.env.example](runtime.env.example) to set runtime proxies and project tool mirrors. Restart a running service when its runtime settings should take effect. Use mode `0600` for local env files with credentials.
