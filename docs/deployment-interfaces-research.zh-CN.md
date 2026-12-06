# PR #6 的 mise 部署接口核查

[上游接口](upstream.zh-CN.md) · [部署说明](../README.zh-CN.md)

截至 2026-12-05，仓库最低支持版本 mise **2026.12.0** 和公开版 **2026.12.3** 的相关接口相同。按名称或按声明文件应用服务、在单个任务声明中关闭启动前安装，都需要 mise 新增接口。当前部署用单文件配置限定服务应用范围，用 `mise run --skip-tools` 将安装留给显式部署步骤。 [项目任务](../mise.toml) · [2026.12.3 发行版](https://github.com/jdx/mise/releases/tag/v2026.12.3)

## 服务应用范围

- `mise bootstrap services apply` 接收 `--dry-run`、`--yes` 和 `--force-restart`，统一应用当前配置解析出的系统服务和用户服务。命令缺少名称、声明文件或配置根目录筛选。已有的 `services remove <name>` 可按名称移除用户服务。原生 `bootstrap --only services` 选择的是模块，`-E` 选择的是配置环境，两者仍会纳入其他已加载文件的服务。Linux 专用的 `bootstrap linux systemd-units apply` 也以全部已加载的对应单元为范围。 [2026.12.0 apply 源码](https://github.com/jdx/mise/blob/v2026.12.0/src/cli/bootstrap.rs#L5375-L5390) · [2026.12.3 apply](https://github.com/jdx/mise/blob/v2026.12.3/docs/cli/bootstrap/services/apply.md) · [单服务移除](https://github.com/jdx/mise/blob/v2026.12.0/docs/cli/bootstrap/services/remove.md) · [Linux 专用 apply](https://github.com/jdx/mise/blob/v2026.12.3/docs/cli/bootstrap/linux/systemd-units/apply.md)
- PR 按模块将 `MISE_GLOBAL_CONFIG_FILE` 指向对应 TOML，临时关闭普通系统配置，并从文件系统根执行。前者替换普通的全局文件、`conf.d`、全局环境变体和 override 层。系统配置和从当前目录向上查找的项目配置各有自己的路径，仍需分别处理。单文件模式下，常规全局文件的 `config_root` 默认是账户主目录。把作用域限制在 apply 子进程内，可让登录 shell、安装任务以及随后启动的 systemd 单元继续按普通用户配置解析。 [项目的 apply 任务](../mise.toml) · [全局与系统配置](https://github.com/jdx/mise/blob/v2026.12.0/docs/configuration.md#global-and-system-config-global-config) · [2026.12.0 配置查找源码](https://github.com/jdx/mise/blob/v2026.12.0/src/config/mod.rs#L4484-L4539)
- 在临时用户目录中，用 PR 的三个作用域设置运行 `mise -C / bootstrap services status --json`，结果只包含指定文件的服务。改为从主目录下的 checkout 执行时，普通 `config.toml`、本地覆盖和 `conf.d` 片段又被当作祖先目录配置加载。服务状态输出可用于核对生效的声明及来源。 [服务状态实现](https://github.com/jdx/mise/blob/v2026.12.0/src/cli/bootstrap.rs#L5418-L5438) · [配置查找优先级](https://github.com/jdx/mise/blob/v2026.12.0/docs/configuration.md)

## 任务启动前的工具安装

- `mise run --skip-tools <task>` 在任务名之前传入，跳过该次运行的工具安装阶段。用户也可用 `[settings] task.run_auto_install = false` 或在启动 mise 之前设置 `MISE_TASK_RUN_AUTO_INSTALL=false`，关闭常规的任务自动安装。2026.12.0 和 2026.12.3 的任务声明均缺少逐任务设置。任务自己的 `env` 和脚本在启动前安装阶段之后生效，适合配置命令及其子进程。 [2026.12.0 run](https://github.com/jdx/mise/blob/v2026.12.0/docs/cli/run.md) · [2026.12.3 run](https://github.com/jdx/mise/blob/v2026.12.3/docs/cli/run.md) · [安装阶段源码](https://github.com/jdx/mise/blob/v2026.12.0/src/cli/run.rs#L1353-L1384) · [任务属性](https://github.com/jdx/mise/blob/v2026.12.3/docs/tasks/task-configuration.md)
- 在临时配置中给任务设 `env = { MISE_TASK_RUN_AUTO_INSTALL = "false" }`，所缺的合成工具仍在任务启动前安装。改为 `--skip-tools` 或在启动 mise 前导出同一个变量后，任务正常运行且工具保持未安装。预览、状态和重启在最外层调用使用 `--skip-tools`。移除可直接用 `mise bootstrap services remove`。只给任务内部的子命令加该标志无法控制外层。对于显式调用 `mise install` 的部署任务，外层加标志还能让安装统一从任务所选的目录执行。 [项目部署与预览任务](../mise.toml) · [任务工具安装顺序](https://github.com/jdx/mise/blob/v2026.12.0/src/cli/run.rs#L1520-L1531) · [自动安装设置](https://github.com/jdx/mise/blob/v2026.12.0/settings.toml#L4706-L4711)

## 下载配置和服务环境

- `[env] _.file` 为 mise 托管的任务及子进程配置环境。读取进程环境的下载设置应在 mise 启动前导出，或在有对应项时使用原生 `[settings]`。试验用 `http:` 安装器从本机临时镜像下载合成归档，只在 `_.file` 设置 `MISE_URL_REPLACEMENTS` 时仍访问原地址。启动 mise 前导出同一规则，或改用 `[settings.url_replacements]`，均能命中镜像。嵌入式 aube 也读取实际进程环境，其下载配置可来自该环境或用户的 `~/.npmrc`，每工具 `install_env` 对嵌入式安装器无效。 [dotenv 文档](https://github.com/jdx/mise/blob/v2026.12.0/docs/environments/index.md#env-file) · [URL 改写设置](https://github.com/jdx/mise/blob/v2026.12.0/docs/url-replacements.md) · [npm 元数据环境](https://github.com/jdx/mise/blob/v2026.12.0/src/backend/npm_registry.rs#L1-L33) · [aube 安装环境](https://github.com/jdx/mise/blob/v2026.12.0/src/backend/npm.rs#L3042-L3057)
- 通用 `[bootstrap.services.<name>]` 支持 `environment`，在 Linux 写成单元的 `Environment=`。`mise bootstrap status --json` 渲染的临时服务定义保留了 `command` 中的 Tera 表达式原文，`environment_file` 被报告为未知字段。Linux 专用 `[bootstrap.linux.systemd.units]` 支持 `environment_file` 和 Tera 渲染，内置 `tool-update` 则由通用服务声明提供。因此 ADE 可直接在单元上声明 `environment_file`，内置更新器可通过 systemd drop-in 读取。更新服务每轮从文件系统根目录启动子进程，使用其原始进程环境与普通全局配置。项目目录中的 dotenv 和部署终端临时导出的变量无法代替单元的启动环境。 [通用服务配置](https://github.com/jdx/mise/blob/v2026.12.0/crates/mise-config/src/services_common.rs#L77-L123) · [Linux 单元生成](https://github.com/jdx/mise/blob/v2026.12.0/crates/mise-system/src/user_services.rs#L205-L224) · [模板范围](https://github.com/jdx/mise/blob/v2026.12.0/docs/bootstrap.md#templates) · [Linux 专用单元](https://github.com/jdx/mise/blob/v2026.12.0/docs/bootstrap/systemd.md#set-the-environment) · [更新进程环境](https://github.com/jdx/mise/blob/v2026.12.0/src/cli/tool_update.rs#L354-L400)
- 部署和预览任务用 `env._.file` 读取 `install.env`，让其中的变量成为子进程 `mise install` 或 `mise bootstrap` 的启动环境。完整部署用 mise dotfiles 写入更新器的 `EnvironmentFile=` drop-in。前台任务及 Linux ADE 单元读取 `runtime.env`。共享文件使用两种解析器都支持的字面赋值。 [仓库网络说明](network.zh-CN.md) · [systemd 环境文件](https://www.freedesktop.org/software/systemd/man/latest/systemd.exec.html#EnvironmentFile=)

## 上游改动的优先级

1. 建议为 `services apply` 和 `systemd-units apply` 加入服务名参数，并让 `--dry-run` 使用同样的筛选。在普通配置加载完成后按服务名选择，可保留用户的设置、变量和配置合并规则，省去项目逐模块启动 mise 和临时改写其配置来源。按来源筛选对批量管理还有用途，但当前每个模块的服务名都固定，按名已经覆盖此 PR。 [现有应用入口](https://github.com/jdx/mise/blob/v2026.12.3/src/cli/bootstrap.rs#L5386-L5400) · [项目的模块循环](../mise.toml)
2. 建议上游提供在任务声明中关闭启动前安装的选项，并为混合执行及依赖任务说明生效范围。这能让 `ade:plan` 和状态等入口在省略 CLI 标志时也保留相同语义。账户级禁用会影响其他项目的任务。 [安装阶段源码](https://github.com/jdx/mise/blob/v2026.12.0/src/cli/run.rs#L1353-L1384) · [上游任务自动安装讨论](https://github.com/jdx/mise/discussions/4173)
3. 通用用户服务的 `environment_file` 可作为单独改进，尤其适用于内置 updater。安装镜像先用原生设置、用户 `.npmrc` 或启动环境，服务环境先沿用 drop-in。把任意任务 dotenv 提升到 mise 自身的设置初始化阶段，涉及比本项目更广的作用域和优先级。 [Linux 现有环境文件选项](https://github.com/jdx/mise/blob/v2026.12.0/docs/bootstrap/systemd.md#set-the-environment) · [mise 设置环境层](https://github.com/jdx/mise/blob/v2026.12.0/src/config/settings.rs#L175-L185)

配置查找、任务安装和下载环境用 2026.12.0 二进制和本机合成归档验证。2026.12.3 以发布的文档和源码为依据。仓库的 SSH 集成检查覆盖用户单元、镜像、自动升级和宽限期清理。 [仓库约定](../AGENTS.md)
