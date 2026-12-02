# 安装与运行时网络

[English](README.md) · [中文首页](../../README.zh-CN.md)

在主机的 `mise_env` 中加入 `net-mirror`、`net-proxy`，或同时启用两者。镜像配置用于下载 npm 包和 Node.js。代理配置优先沿用 SSH 会话中的设置，默认回退到 `http://127.0.0.1:7890`。见 [镜像默认值](../../machine/network/mirror.dotenv)和 [代理默认值](../../machine/network/proxy.dotenv)。

在主机清单中设置非敏感环境变量。安装和运行阶段分别使用一张以字符串为值的配置表。首次部署时，mise 会先在目标主机上渲染这两张表，再安装工具。用 `[bootstrap.remote.vars]` 可为同一清单文件中声明的主机设置默认值。单个主机可以覆盖其中任意一张表。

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

请将示例 URL 替换为自己的基础设施提供的地址。GitHub 镜像须提供对应规则所改写的发行包路径。只有镜像也提供 GitHub Release 元数据时，才添加 API 改写规则。mise 的 aqua 后端默认使用内置注册表，可配置优先搜索自定义注册表。镜像未覆盖的地址可经代理访问。见 [mise URL 改写](https://github.com/jdx/mise/blob/v2026.12.0/docs/url-replacements.md)、[mise aqua 后端](https://github.com/jdx/mise/blob/v2026.12.0/docs/dev-tools/backends/aqua.md#custom-registry)和 [uv 环境变量](https://docs.astral.sh/uv/reference/environment/)。

安装环境依次应用镜像默认值、代理默认值、主机清单的 `install_env` 和目标主机上的 `~/.config/mise-ade/install.env`。运行环境先读取主机清单的 `runtime_env`，再读取 `~/.config/mise-ade/runtime.env`。同名变量以后读取的值为准。若要覆盖同时设置了大小写两种代理变量的配置，请同时设置这两种变量。密码、令牌和目标主机专用的覆盖值应存放在目标主机的本地文件中，权限设为 `0600`。主机清单中的值可能出现在远端引导命令的参数中。见 [安装环境覆盖示例](install.env.example)和 [运行环境覆盖示例](runtime.env.example)。

可在私有的主机清单中配置 `mise_bin`，上传经过验证且符合目标系统和架构的 mise 2026.12.0 或更高版本二进制。目标主机无法自行下载 mise 时也可以使用此方式。见 [mise SSH 引导文档](https://github.com/jdx/mise/blob/v2026.12.0/docs/bootstrap/remote.md#get-mise-onto-the-host)。

修改主机清单后，运行 `mise deploy dev --tools-only` 以应用变更。在目标主机上直接应用部署目录中的 dotfiles 时，如果缺少主机清单上下文，已生成的 JSON 文件可能被替换为空对象。运行环境变更在重启服务后生效。Pixi 和 Conda 的频道和镜像由宿主机或项目的工具配置管理。
