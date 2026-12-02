# Installation and runtime network

[简体中文](README.zh-CN.md)

Add `net-mirror`, `net-proxy` or both to a host's `mise_env`. The mirror supplies npm and Node.js downloads. The proxy profile respects the SSH environment and falls back to `http://127.0.0.1:7890`. [Mirror defaults](../../machine/network/mirror.dotenv) · [Proxy defaults](../../machine/network/proxy.dotenv)

Set non-sensitive environment variables in the inventory. Use a table of string values for each phase. The first deployment renders these tables on the target before installing tools. Use `[bootstrap.remote.vars]` to define defaults for hosts declared in the same inventory file. A host can replace either table.

```toml
[bootstrap.remote.hosts.dev.vars.install_env]
HTTP_PROXY = "http://proxy.internal.example:3128"
HTTPS_PROXY = "http://proxy.internal.example:3128"
NO_PROXY = "localhost,127.0.0.1,::1"
http_proxy = "http://proxy.internal.example:3128"
https_proxy = "http://proxy.internal.example:3128"
no_proxy = "localhost,127.0.0.1,::1"
MISE_URL_REPLACEMENTS = '{"https://nodejs.org/dist/":"https://packages.internal.example/node/","https://github.com/":"https://packages.internal.example/github/","https://api.github.com/":"https://packages.internal.example/github-api/"}'
MISE_AQUA_REGISTRIES = "https://packages.internal.example/aqua/registry.yaml"

[bootstrap.remote.hosts.dev.vars.runtime_env]
UV_DEFAULT_INDEX = "https://pypi.internal.example/simple/"
UV_PYTHON_INSTALL_MIRROR = "https://packages.internal.example/python-build-standalone"
```

Use URLs served by your infrastructure. A GitHub mirror must serve the asset paths it rewrites. Include the API rule only if the mirror also serves GitHub release metadata. Mise's aqua backend uses a bundled registry by default and can search a custom registry before it. The proxy can carry traffic for endpoints a mirror doesn't serve. [Mise URL replacements](https://github.com/jdx/mise/blob/v2026.12.0/docs/url-replacements.md) · [Mise aqua backend](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/backends/aqua.md#custom-registry) · [uv settings](https://docs.astral.sh/uv/reference/environment/)

The installation environment applies mirror defaults, proxy defaults, `install_env` from inventory, then `~/.config/mise-ade/install.env`. Runtime applies `runtime_env` from inventory, then `~/.config/mise-ade/runtime.env`. Overrides apply by variable name. Set both forms of a proxy variable when overriding a profile that sets both. Use the target-local files for passwords, tokens, and host-specific overrides. Keep them mode `0600`. Inventory values can appear in the remote bootstrap command line. [Install override example](install.env.example) · [Runtime override example](runtime.env.example)

Set `mise_bin` in the private inventory to upload a verified mise 2026.12.0 or later binary for the target OS and architecture. This works when the target cannot fetch mise. [mise SSH bootstrap](https://github.com/jdx/mise/blob/v2026.12.0/docs/bootstrap/remote.md#get-mise-onto-the-host)

Run `mise deploy dev --tools-only` to apply changes to inventory values. Applying the checkout's dotfiles directly on the target without inventory context can replace the generated JSON files with empty objects. Restart a running service when its runtime settings should take effect. For Pixi and Conda, configure channels and mirrors in the host or project tool configuration.
