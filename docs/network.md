# Mirrors and proxies

[简体中文](network.zh-CN.md) · [Deployment](../README.md)

Configure downloads and runtime traffic in the target account's mise config directory, normally `~/.config/mise`. You can leave out either file. Use one literal `KEY=value` assignment per line, with single quotes for values that need them, such as JSON. Both mise and systemd read these files. Use explicit values in each file and keep credentials in target-owned files with mode `0600`. [mise dotenv](https://github.com/jdx/mise/blob/v2026.12.0/docs/environments/index.md#env-file) · [systemd EnvironmentFile](https://www.freedesktop.org/software/systemd/man/latest/systemd.exec.html#EnvironmentFile=)

For the initial mise installation, supply the proxy to your downloader or put a verified release binary on the target. The files below take effect once mise is available. [mise installation](https://mise.jdx.dev/installing-mise.html)

## Tool downloads

Save the needed variables in `~/.config/mise/install.env`.

```sh
HTTP_PROXY=http://proxy.internal.example:3128
HTTPS_PROXY=http://proxy.internal.example:3128
NO_PROXY=localhost,127.0.0.1,::1,.internal.example
http_proxy=http://proxy.internal.example:3128
https_proxy=http://proxy.internal.example:3128
no_proxy=localhost,127.0.0.1,::1,.internal.example
# NPM_CONFIG_REGISTRY=https://npm.internal.example/
# npm_config_registry=https://npm.internal.example/
# MISE_AQUA_REGISTRIES=https://packages.internal.example/aqua/registry.yaml
# MISE_URL_REPLACEMENTS='{"https://nodejs.org/dist/":"https://packages.internal.example/node/","https://github.com/":"https://packages.internal.example/github/","https://api.github.com/":"https://packages.internal.example/github-api/"}'
# MISE_EXTRA_CA_CERTS=/path/to/proxy-ca.pem
```

Use a GitHub asset rewrite only if the mirror serves the corresponding release paths. Add the API rewrite if it also serves release metadata. The aqua backend searches configured registries before its bundled registry. Upper- and lowercase proxy variables support clients that honor different forms. [mise URL rewriting](https://mise.jdx.dev/url-replacements.html) · [aqua registries](https://mise.jdx.dev/dev-tools/backends/aqua.html#custom-registry)

Deploy with the task that loads this file before calling `mise install`. The task flag skips mise's earlier automatic install.

```sh
mise run --skip-tools ade:deploy --tools-only
```

A full deploy with `tool-update` selected installs the updater and a systemd drop-in that reads the same file. Restart a running updater with `systemctl --user restart dev.mise.mise-tool-update.service` after changing the file. You can also put mise settings such as `[settings.url_replacements]` in your global `config.toml` if they should apply to all mise commands. [mise URL rewriting](https://mise.jdx.dev/url-replacements.html)

## ADE runtime traffic

For a runtime proxy, place the proxy lines above in `~/.config/mise/runtime.env`. Add settings for tools the ADE or its child commands use.

```sh
# Node processes that support environment-based proxying.
NODE_USE_ENV_PROXY=1
# NODE_EXTRA_CA_CERTS=/path/to/proxy-ca.pem
# UV_DEFAULT_INDEX=https://pypi.internal.example/simple/
# UV_PYTHON_INSTALL_MIRROR=https://packages.internal.example/python-build-standalone
```

The systemd units and `mise run --skip-tools ade:serve <ade>` both read `runtime.env`. Restart affected services when idle after changing it. Worktree hooks inherit the daemon's environment and still load their own project configuration. For Pixi and Conda, configure channels and mirrors in the account or project config. Use `MISE_EXTRA_CA_CERTS` for the installer and `NODE_EXTRA_CA_CERTS` for Node processes that need additional roots. [mise additional CAs](https://mise.jdx.dev/configuration/settings.html#extra_ca_certs) · [uv environment variables](https://docs.astral.sh/uv/reference/environment/)
