# Mirrors and proxies

[简体中文](README.zh-CN.md)

Configure network access in the target account. For downloads, set the proxy or mirror variables in the environment where you run mise. The example below sets a proxy for installation.

```sh
HTTPS_PROXY=http://proxy.example.org:3128 \
HTTP_PROXY=http://proxy.example.org:3128 \
NO_PROXY=localhost,127.0.0.1,::1 \
mise run --skip-tools ade:deploy --tools-only
```

mise also supports URL rewriting and custom aqua registries. npm downloads use the configured registry. Project commands can keep their own uv, Pixi or Conda settings. [mise URL rewriting](https://mise.jdx.dev/url-replacements.html) · [aqua registry](https://mise.jdx.dev/dev-tools/backends/aqua.html#custom-registry) · [uv environment](https://docs.astral.sh/uv/reference/environment/)

For services, make the same variables available to the systemd user manager or configure them in a unit drop-in. The background updater runs as `dev.mise.mise-tool-update.service`. ADEs run as `dev.mise.ade-<ade>.service`. Apply changes to service environment when the affected process can be restarted. Keep credential-bearing values in files managed by the target user.
