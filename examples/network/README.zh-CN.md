# 镜像与代理

[English](README.md)

在目标账户配置网络访问。在运行 mise 的环境中设置安装所需的代理或镜像变量。

```sh
HTTPS_PROXY=http://proxy.example.org:3128 \
HTTP_PROXY=http://proxy.example.org:3128 \
NO_PROXY=localhost,127.0.0.1,::1 \
mise run --skip-tools ade:deploy --tools-only
```

mise 支持 URL 改写和自定义 aqua 注册表，npm 下载使用配置的注册表。项目命令可保留自己的 uv、Pixi 或 Conda 设置。[mise URL 改写](https://mise.jdx.dev/url-replacements.html) · [aqua 注册表](https://mise.jdx.dev/dev-tools/backends/aqua.html#custom-registry) · [uv 环境变量](https://docs.astral.sh/uv/reference/environment/)

后台进程从 systemd 用户管理器或单元的 drop-in 读取环境。更新服务单元为 `dev.mise.mise-tool-update.service`，ADE 单元为 `dev.mise.ade-<ade>.service`。在相关进程可重启时应用环境变更。含凭据的变量应由目标用户在本地文件中管理。
