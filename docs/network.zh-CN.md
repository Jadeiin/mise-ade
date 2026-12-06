# 镜像与代理

[English](network.md) · [部署说明](../README.zh-CN.md)

在目标账户的 mise 配置目录中配置下载和运行时网络，默认为 `~/.config/mise`。两个文件均可省略。mise 和 systemd 都会读取这些文件，每行写一个字面量 `KEY=value`，需要保留引号的值可以用单引号包住，例如 JSON。直接填写实际值，含凭据的文件由目标账户管理，权限设为 `0600`。[mise dotenv](https://github.com/jdx/mise/blob/v2026.12.0/docs/environments/index.md#env-file) · [systemd EnvironmentFile](https://www.freedesktop.org/software/systemd/man/latest/systemd.exec.html#EnvironmentFile=)

首次安装 mise 时，在下载工具中设置代理，或把已验证的发布二进制复制到目标机。下述环境文件在 mise 可用后生效。[mise 安装](https://mise.jdx.dev/installing-mise.html)

## 下载工具

将需要的变量写入 `~/.config/mise/install.env`。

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

配置 GitHub 下载地址改写前，请确认镜像提供相同的发行包路径。镜像同时提供 Release 元数据时，可加入 API 改写。aqua 后端会先查配置的注册表，再查内置注册表。不同客户端读取的代理变量大小写可能不同，按需同时设置两套。[mise URL 改写](https://mise.jdx.dev/url-replacements.html) · [aqua 注册表](https://mise.jdx.dev/dev-tools/backends/aqua.html#custom-registry)

部署任务会先读取文件，再执行 `mise install`。`--skip-tools` 跳过 mise 在任务启动前的自动安装。

```sh
mise run --skip-tools ade:deploy --tools-only
```

选中 `tool-update` 后，完整部署会安装后台更新器，同时用 systemd drop-in 让它读取同一个文件。修改文件后，用 `systemctl --user restart dev.mise.mise-tool-update.service` 重启更新器。需要对所有 mise 命令生效的设置也可以写进全局 `config.toml`，例如 `[settings.url_replacements]`。[mise URL 改写](https://mise.jdx.dev/url-replacements.html)

## ADE 运行时网络

如需运行时代理，将上面的代理变量写入 `~/.config/mise/runtime.env`，然后按需加入 ADE 或其子进程使用的设置。

```sh
# 让支持环境变量代理的 Node 进程使用代理。
NODE_USE_ENV_PROXY=1
# NODE_EXTRA_CA_CERTS=/path/to/proxy-ca.pem
# UV_DEFAULT_INDEX=https://pypi.internal.example/simple/
# UV_PYTHON_INSTALL_MIRROR=https://packages.internal.example/python-build-standalone
```

systemd 用户服务和 `mise run --skip-tools ade:serve <ade>` 都会读取 `runtime.env`。修改后在服务空闲时重启。worktree hook 继承 daemon 的环境，再按各自项目的配置运行。Pixi 和 Conda 的频道或镜像在用户或项目配置中设置。mise 下载需要附加 CA 时用 `MISE_EXTRA_CA_CERTS`，Node 进程需要时用 `NODE_EXTRA_CA_CERTS`。[mise 附加 CA](https://mise.jdx.dev/configuration/settings.html#extra_ca_certs) · [uv 环境变量](https://docs.astral.sh/uv/reference/environment/)
