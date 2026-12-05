# 镜像与代理

[English](network.md) · [部署说明](../README.zh-CN.md)

在目标账户配置下载和运行时网络。以下示例使用默认 mise 配置目录 `~/.config/mise`。请将示例地址替换为自己的服务地址。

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

在导出这些变量的 shell 中安装工具。

```sh
(
    set -a
    . "$HOME/.config/mise/install.env"
    mise run ade:deploy --tools-only
)
```

在 `~/.config/systemd/user/dev.mise.mise-tool-update.service.d/network.conf` 添加 drop-in，让后台更新服务读取同一个文件。若第一次更新就需要代理，请在首次完整部署前创建 drop-in。

```ini
[Service]
EnvironmentFile=%h/.config/mise/install.env
```

## ADE 运行时网络

如需运行时代理，将上面的代理变量写入 `~/.config/mise/runtime.env`，然后按需加入 ADE 或其子进程使用的设置。

```sh
# 让支持环境变量代理的 Node 进程使用代理。
NODE_USE_ENV_PROXY=1
# NODE_EXTRA_CA_CERTS=/path/to/proxy-ca.pem
# UV_DEFAULT_INDEX=https://pypi.internal.example/simple/
# UV_PYTHON_INSTALL_MIRROR=https://packages.internal.example/python-build-standalone
```

在 `dev.mise.ade-<ade>.service.d/` 下创建同样的 drop-in，将 `EnvironmentFile` 指向 `%h/.config/mise/runtime.env`。Pixi 和 Conda 的频道或镜像在用户或项目配置中设置。修改 drop-in 后运行 `systemctl --user daemon-reload`，再在服务空闲时重启。含凭据的文件由目标账户管理，权限设为 `0600`。[systemd EnvironmentFile](https://www.freedesktop.org/software/systemd/man/latest/systemd.exec.html#EnvironmentFile=) · [uv 环境变量](https://docs.astral.sh/uv/reference/environment/)
