# 下载网络

在根目录的主机清单内给 `mise_env` 追加一个网络选项，然后运行 `mise deploy dev` 或 `mise deploy dev --upgrade`。

- `net-proxy` 使用目标机已运行的 HTTP 代理 `127.0.0.1:7890`。 [代理预设](../../machine/network/proxy.dotenv)
- `net-mirror` 使用 npmmirror 和清华 Node.js 镜像。GitHub 制品的下载与 API 继续走官方地址。 [镜像预设](../../machine/network/mirror.dotenv) · [npmmirror](https://npmmirror.com/) · [清华 Node.js 镜像](https://mirrors.tuna.tsinghua.edu.cn/help/nodejs-release/)
- `net-direct` 使用目标用户的默认网络。

用内网镜像、自定义代理或私有 CA 时，把下载环境变量放在目标机的 `~/.config/mise-ade/install.env`，清单省略内置网络选项。该文件也兼容此前部署保存的下载配置。控制端若需从内网取得目标 mise，可在清单中指定 `mise_bin`。 [mise SSH 部署](https://mise.jdx.dev/bootstrap/remote.html#get-mise-onto-the-host)

## Paseo 运行时出站

在目标机使用 [runtime.env 示例](runtime.env.example) 配置 `~/.config/mise-ade/runtime.env`。Paseo 的前台和后台入口都加载此文件。涉及凭据的文件用 `chmod 600` 保存。
