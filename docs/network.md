# Mirrors and proxies

[简体中文](network.zh-CN.md) · [Deployment](../README.md)

Configure downloads and runtime traffic on the target account. The examples use the default mise config directory, `~/.config/mise`. Replace the example endpoints with your own.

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

Run installation from a shell that exports the file's variables.

```sh
(
    set -a
    . "$HOME/.config/mise/install.env"
    mise run ade:deploy --tools-only
)
```

Give the background updater the same file with a drop-in at `~/.config/systemd/user/dev.mise.mise-tool-update.service.d/network.conf`. Create the drop-in before the first full deploy if its first update needs the proxy.

```ini
[Service]
EnvironmentFile=%h/.config/mise/install.env
```

## ADE runtime traffic

For a runtime proxy, place the proxy lines above in `~/.config/mise/runtime.env`. Add settings for tools the ADE or its child commands use.

```sh
# Node processes that support environment-based proxying.
NODE_USE_ENV_PROXY=1
# NODE_EXTRA_CA_CERTS=/path/to/proxy-ca.pem
# UV_DEFAULT_INDEX=https://pypi.internal.example/simple/
# UV_PYTHON_INSTALL_MIRROR=https://packages.internal.example/python-build-standalone
```

Point a drop-in under `dev.mise.ade-<ade>.service.d/` at `%h/.config/mise/runtime.env` instead of the install file. For Pixi and Conda, configure channels and mirrors in the account or project config. After changing a drop-in, run `systemctl --user daemon-reload` and restart the relevant unit when idle. Store private values in target-owned files with mode `0600`. [systemd EnvironmentFile](https://www.freedesktop.org/software/systemd/man/latest/systemd.exec.html#EnvironmentFile=) · [uv environment variables](https://docs.astral.sh/uv/reference/environment/)
