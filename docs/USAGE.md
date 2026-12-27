# Z-Studio 2.15 使用说明

## 2.15 Flux Workbench 新界面（图标轨 + 重设计弹窗）

- **主壳布局**：左侧 76px 图标导航轨分“资料库”（全部资料、Demo、仓库、模型、知识、项目、动态）与“工作台”（依赖库、项目接入、AI / MCP、联系人、设置），活跃项为渐变图标瓦片；顶部 64px 命令栏含动态 ticker、搜索胶囊（`Ctrl+K` 聚焦）、联系人未读徽标、主题切换、刷新与菜单图标按钮。中间为 62px 行高的列表卡（38px 排序分段按钮）与右侧 Hero 详情卡（最多 6 张 3 列预览图、结构化 Inspector、66px 动作栏）；底部 28px 状态栏，任务执行时出现任务 Dock。
- **搜索与操作**：点击搜索胶囊或按 `Ctrl+K` 后输入过滤当前分类；双击条目或点击主按钮执行；详情底部图标按钮随条目类型变化（一键运行 / 下载仓库 / 项目+模型 / 打开链接等），次按钮为仅下载仓库、打开仓库或复制链接。
- **联系人工作区**：顶栏“联系人”图标按钮进入；64px 命令头（contacts 图标、标题、状态胶囊、刷新 / 网页版 / 返回应用），左侧 176px 白卡导航含消息、好友、在线、动态推送、联系老张五项与底部登录 / 账号卡；操作方式同 2.14。
- **弹窗**：设置、项目接入向导、依赖库中心、AI 助手 / MCP、预览图查看器均为 84px 渐变图标头 + 圆角卡片 + 底部图标按钮；依赖库中心三页签（预置资产 / Python·Torch / 任意 URL）改为自绘卡片页签与圆角列表，空闲时不显示进度条；向导三段表单、设置路径输入框右侧均有图标浏览按钮。
- **图标与主题**：`assets/icons/ui/` 随包提供 72 个 64px PNG 图标（白 / 深 / 浅三套）；浅色 / 深色主题在顶栏主题图标切换并持久化到 `settings.ini [ui] theme`。
- **安装包**：`dist/ZStudio-Setup-2.15.0.exe`（57,747,412 字节，SHA-256 `ebbbba02d56cfd1d1e28ebf2aa99de9e8da281eeadbe8afcbff3440aea281712`），安装后含 `ZStudio.exe`、`zstudio-cli.exe`、`assets/icons/ui/`、`agenthub/`、`tools/` 与文档；首次安装自动生成 `agenthub/z_agenthub.json`（已有配置不覆盖）。

## 2.14 联系人中心（站内消息 / 好友 / 在线 / 文件 / 推送）（历史）

- **打开方式**：顶栏“联系人”按钮或侧栏“联系人中心”进入全页工作区；左侧为消息、好友、在线、动态推送、联系老张五个页签，顶部显示登录身份与连接状态，底部状态栏显示最近一次操作结果。
- **登录**：支持“账号密码”与“应用令牌”两种方式；登录成功后保存网站应用令牌到 `%LOCALAPPDATA%\ZStudio\community-token.txt`，下次启动自动校验并恢复登录；可随时退出并清除本机令牌。令牌与账号由 zpascal.net 统一管理，桌面端不保存网站密码。
- **消息**：左侧会话列表显示未读数与最近时间；右侧聊天区显示消息气泡、文件卡片与推送卡片；好友会话可直接输入文字发送、点击“发文件（需好友）”上传单个 ≤20 MB 文件，点击“推送卡片”填写标题 / 摘要 / 链接发送结构化推送卡片；每 15 秒自动轮询刷新会话与未读。
- **好友**：顶部搜索框按用户名或昵称搜索站内用户并发送好友请求；左侧列表显示待处理请求（接受 / 拒绝）、已发送请求与我的好友；选中用户后在右侧详情卡查看资料与操作（发消息 / 接受请求 / 拒绝 / 删除好友）。
- **在线**：显示当前在线的站点用户列表与在线概览（当前在线、站点总在线、好友在线）；可刷新、搜索并加好友、发消息或打开网页版 `im.html`。
- **动态推送**：无需登录即可浏览官方公告与站点动态；登录后首次投稿需阅读并同意《Z 系推送许可协议》，随后可填写标题与正文提交 Demo / 工具 / 文章投稿，右侧实时显示协议状态与投稿入口。
- **联系老张**：无需登录，填写称呼、邮箱（选填）、主题与内容后提交留言，按 IP 限流。
- **安装包**：`dist/ZStudio-Setup-2.14.0.exe`（52,474,519 字节，SHA-256 `6b21b8d524f41a4a292a2254055d1127261383b525a2379c075831e91b1edd4c`），安装后含 `ZStudio.exe`、`zstudio-cli.exe`、`agenthub/`、`tools/`、`assets/` 与文档；首次安装自动生成 `agenthub/z_agenthub.json`（已有配置不覆盖）。

## 2.13 渲染式主界面与社区中心（历史）

- **主界面**：启动后先看到居中脉冲加载遮罩，后台同步完成自动进入主壳；顶栏中间动态 ticker 滚动显示站点公告与最新提交，右上角依次是“社区”按钮、刷新、深浅色切换与来源切换，“菜单 ▾”仍提供依赖库、项目接入、AI 助手 / MCP、一键传播、设置等入口。
- **导航**：左侧栏分为“资料库”（全部资料、Demo 演示、开源仓库、模型资源、知识文档、站点项目、更新动态，带数量）与“工作台”（依赖库中心、项目接入、AI / MCP 助手、社区中心、设置）；底部卡片显示当前下载源 GitHub / Gitee 与 zpascal.net 在线状态。右侧搜索框支持实时过滤当前分类，双击结果或点击主按钮执行对应动作。
- **详情与预览图**：点击任意条目后右侧显示类型胶囊、就绪徽章、标题、文件短名、最多 6 张项目预览图（3 列排布，自动裁切铺满）与键值信息块；底部主动作按条目类型变化（一键运行 / 下载仓库 / 项目+模型 / 打开链接等），次动作为仅下载仓库、打开仓库或复制链接。
- **社区中心**：点击顶栏“社区”或侧栏“社区中心”打开模态，含三个页签：
  - **消息**：未登录时显示登录卡片，可选“账号密码”或“应用令牌”；登录后创建并保存本机专用访问令牌（`%LOCALAPPDATA%\ZStudio\community-token.txt`），登录后可查看站内会话、消息列表、刷新、标记已读与发送消息。
  - **动态推送**：无需登录即可查看 zpascal.net 官方公告与站点动态，点击“查看 ↗”打开原文；登录且网站账号为 verified 身份后可填写标题与正文提交 Demo / 工具 / 文章投稿。
  - **联系老张**：无需登录，填写称呼、邮箱（选填）、主题与内容后提交留言；公开留言接口按 IP 限流（每小时约 12 次），返回结果显示在底部 toast。
- **动态与主题**：顶栏 ticker、在线圆点、就绪徽章、任务进度条与启动加载均有轻量动效；右上角主题按钮在浅色 / 深色间切换并写入 `settings.ini [ui] theme`。
- **键盘与输入**：搜索、登录、消息、投稿与留言输入框在获得焦点时显示在渲染壳对应位置；按 `Esc` 关闭社区中心或弹窗，任务执行时底部 dock 显示进度条与取消按钮。
- **边界**：社区登录 / 站内消息 / 投稿 / 留言依赖真实 zpascal.net 账号与网络；公共公告与动态接口无需登录即可读取。自动验收未发送真实测试留言，也未使用真实账号做消息往返测试。
- **安装包**：`dist/ZStudio-Setup-2.13.0.exe`（50,287,557 字节，SHA-256 `5c3ddd8c7b43109258a2fc9f3d4ef1f6e07c16b8a578b2baa40bc449d9abfeb4`），安装后含 `ZStudio.exe`、`zstudio-cli.exe`、`agenthub/`、`tools/`、`assets/` 与文档；首次安装自动生成 `agenthub/z_agenthub.json`（已有配置不覆盖）。

## 2.12 MCP / AI 助手 / Z-AgentHub（历史）

- **AI 操作入口**：启动 Z-Studio → 右上角 `菜单 ▾` 顶部点 `AI 助手 / MCP 接入…`，在弹窗里查看 Z-AgentHub 是否就绪，点“打开 Z-AgentHub”启动（安装包已随装）；弹窗还可一键复制 stdio 命令、通用 `mcpServers` JSON 与 HTTP 端点，供其他 MCP 客户端接入。
- **自然语言操作**：在 Z-AgentHub 里直接说需求，例如「搜索语音相关 Demo 并运行」「下载 Z-Opus 并准备 Python 环境」「把 zExpression 接入我的工程」。Z-AgentHub 通过 `agenthub/z_agenthub.json` 预置的 `zstudio` MCP 连接（`{app}\zstudio-cli.exe --mcp`）自动调用 18 个 `zstudio_*` 工具完成搜索、下载、环境准备、构建、运行与工程接入；工具语义与 GUI 按钮/CLI 命令一致。
- **模型配置**：预置配置不写入云模型密钥。可在 Z-AgentHub 设置里选择 provider/model 并填 API Key；或本机启动 LM Studio（OpenAI 兼容端点 `http://127.0.0.1:1234/v1`）并加载模型；没有模型时仍可在 Z-AgentHub 里查看与手动调用已注册的 Z-Studio 工具。
- **命令行直连**：`zstudio-cli.exe --mcp`（stdio）；`zstudio-cli.exe --mcp-http --mcp-host=127.0.0.1 --mcp-port=18765 --mcp-token=<token>`（HTTP，`POST /mcp`、`GET /healthz`）；`zstudio-cli.exe --run-demo <demo-id>` 一键运行 Demo。
- **安装包**：`dist/ZStudio-Setup-2.12.0.exe`（52,648,222 字节，SHA-256 `2203d35feace0cae5a3aec4a65d7fa8e851ffd0c1d1093c432c440ba51654f4d`）；安装后目录含 `ZStudio.exe`、`zstudio-cli.exe`、`agenthub/`、`tools/`、`assets/` 与文档；首次安装自动生成 `agenthub/z_agenthub.json`（已有配置不覆盖），并创建桌面/开始菜单的 Z-Studio 与 Z-Studio AI 助手快捷方式。
- **数据与自带包不变**：目录与截图仍由启动时的网站 bootstrap 决定，Git / curl / 7-Zip / Python 3.12 / pmmake 继续随包自带，后台任务、项目接入、依赖库中心、一键传播全部保留。

## 2.11 数据来源与启动流程（历史）

- **启动**：Z-Studio 每次启动先从 `https://zpascal.net/api/zstudio/bootstrap.json` 下载运行数据（目录、在线截图索引、下载包与依赖资产规则），解析进 `%LOCALAPPDATA%\ZStudio\zstudio.db`（Schema 6）；断网时自动改用上次缓存 `runtime-cache.json`，界面状态栏与右上角 `菜单 ▾ → 同步站点数据`（或工具条“刷新”）会提示来源。
- **截图**：Demo 预览图墙与放大查看器直接访问网站 `https://zpascal.net/assets/zstudio/demo/<id>.<ext>`，本机缓存位于 `%LOCALAPPDATA%\ZStudio\image-cache\`；客户端不再内嵌任何预览图。
- **下载什么由网站决定**：依赖库下载中心 23 项资产、三渠道下载登记（Z-Studio / Z-Chart）全部来自网站下发的规则；仓库与 Demo 的源码地址、可执行文件名、配套模型同样来自网站目录。
- **离线**：命令行加 `--offline` 只用缓存；全新机器首次启动需要联网。
- **安装包**：`dist/ZStudio-Setup-2.11.0.exe`（48,199,861 字节，SHA-256 `ad12c56d091ecacc3910d3ffd163c28a35848f5428d36532abdf0add4fd3a273`），安装后目录为 `ZStudio.exe`、`assets/` 与 `tools/`（Git / curl / 7-Zip / Python 3.12 / pmmake），**不含** `data/zstudio.db`。

## 定位

Z-Studio 是数据库驱动的 Z 系本地体验启动器，Windows 桌面，使用 Lazarus + FPC（LCL）实现。它把 Z 系开源仓库、Demo、ModelScope 模型、知识条目，以及 zpascal.net 的站点项目与更新动态收进 SQLite 数据库，提供统一检索、一键下载仓库、一键下载模型、一键运行 Demo、Python 依赖环境准备、C++ 工具链构建、知识查询与本机 Markdown 导入、站点数据在线同步。2.6 起以安装版分发，安装包内嵌 Git、curl、7-Zip、Python 3.12（含 venv/pip）与 pmmake；支持 GitHub / Gitee 下载源切换与失败自动回退、项目与配套模型组合下载、ModelScope 模型下载、多阶段任务进度卡；2.7 新增“项目接入”，通过 PascalMake 把本机已下载或克隆的 Pascal 仓库一键接入用户现有或新建的本地工程，并给出“已接入，现在可以用仓库代码了”的结果页；2.9 把全部界面改为标准 Lazarus `.lfm` + `.pas` 成对窗体与原生 LCL 控件；2.10 为全部 935 个 Demo 内嵌预览图（1588 张图片、3808 条关联，随 SQLite 种子库分发，点击 Demo 显示预览图墙并可打开放大查看器/保存 JPG），并把基础字号下调到约 9.75pt、统一按钮宽度与行高、修复文字截断与控件拥挤。公开种子数据库是 `data/zstudio.db`（Schema 5，约 46.2 MB，构建产物不提交 Git），本机运行副本默认位于 `%LOCALAPPDATA%\ZStudio\zstudio.db`。

## 三套一键下载通道

Demo、仓库与站点项目详情页在命中已配置下载包时，会在正文顶部显示三枚“一键下载”按钮，点击即由默认浏览器打开对应直链开始下载。当前 `Z_DOWNLOAD_PACKAGES` 登记了两个已三处核验的包：

- Z-Chart 快速包：`https://zpascal.net/download/zchart-quickstart-win64-v1.0.0.zip`、`https://github.com/PassByYou888/Z-Chart/releases/download/v1.0.0/zchart-quickstart-win64-v1.0.0.zip`、`https://gitee.com/passbyyou888/Z-Chart/releases/download/v1.0.0/zchart-quickstart-win64-v1.0.0.zip`（11,672,201 字节，含 285 十一宫格）。
- Z-Studio 安装器 2.13.0：`https://zpascal.net/download/ZStudio-Setup-2.13.0.exe`、`https://github.com/PassByYou888/Z-Studio/releases/download/v2.13.0/ZStudio-Setup-2.13.0.exe`、`https://gitee.com/passbyyou888/Z-Studio/releases/download/v2.13.0/ZStudio-Setup-2.13.0.exe`（50,287,557 字节，SHA256 `5c3ddd8c7b43109258a2fc9f3d4ef1f6e07c16b8a578b2baa40bc449d9abfeb4`）。

规范要求：所有面向用户的二进制/SDK 直接下载入口必须同时给出三套一键直链；Gitee 不可用时至少保留 zpascal.net + GitHub 两套。新包须先把同一文件上传三处并核验大小/哈希一致，再在 `src/zstudio.online.pas` 的 `Z_DOWNLOAD_PACKAGES` 中登记；其他 Demo 仍可点“一键运行”自动下载仓库并定位/构建。`tools/audit_downloads.py` 可把全量仓库的源码/二进制 Release 缺口写入知识库的《Z系软件Release与下载渠道台账》。全仓库 Release 硬规范：除 Python 仓库外，所有公开仓库都必须有自己的 Release 并附带 demo/工具/依赖/SDK 分发包；仓库没有现成可执行物时，运行 `python tools/publish_release_bundles.py --out-dir <本地输出目录> --publish`（可先用 `--build-only` 检查、`--reuse-built` 复用已生成 zip）生成并上传 `<slug>-sdk-<tag>.zip`。Python 仓库豁免，依赖由 Z-Studio 走国内 PyPI 镜像自动安装。

## 构建

在仓库根目录执行：

```powershell
pmmake pmmake.pms --dry-run
pmmake pmmake.pms
pmmake pmmake.pms --build --mode=Release
```

- 需要 PascalMake、Lazarus 与 FPC；Release 构建命令为 `lazbuild src\zstudio.lpi --build-mode=Release`（需 Lazarus 4.8 + FPC 3.2.2）。
- `src/zstudio.lpi` 由 `pmmake.pms` 生成，不手工写盘符绝对路径。
- 生成物在 `bin/ZStudio.exe`。重建数据库：`python tools\build_db.py --seed-dir data\seed --out data\zstudio.db --image-cache <可选图片缓存目录>`；该脚本会先编译目录数据，再自动调用 `tools\build_demo_images.py` 从 `gallery.json` 与仓库截图/预览卡生成 `images`、`demo_images` 并写入 1588 张内嵌图（加 `--skip-demo-images` 可跳过）。
- 界面由五个 `.lfm` + `.pas` 成对窗体实现（`zstudio.main`、`zstudio.settingsform`、`zstudio.projectwizard`、`zstudio.depsform`、`zstudio.imageviewer`）；可在 Lazarus 设计器打开 `.lfm` 或文本修改后重新 Release 构建；旧 `zstudio.render.pas` / `zstudio.gdiplus.pas` 已移出编译列表。

重建数据库（维护数据体系时使用）：

```powershell
python tools/sync_site.py --base https://zpascal.net --out-dir data/seed
python tools/collect_assets.py --kb-dir "<KbDir>" --demo-root "<DemoRoot>" --out-dir data/seed
python tools/build_db.py --seed-dir data/seed --out data/zstudio.db
```

- 站点同步脚本输出 `data/seed/site_projects.json`、`site_updates.json`、`site_meta.json`，分别保存站点项目、更新动态与同步元信息。
- 采集脚本输出四份 Z 系资源种子 JSON：`data/seed/repos.json`、`demos.json`、`models.json`、`knowledge.json`。
- 编译脚本输出 SQLite Schema 3 的 `data/zstudio.db`；公开种子只写公开字段与相对路径。
- 日常使用不需要重新采集，直接随仓库分发 `data/zstudio.db`。
- 只想刷新本机站点数据时，可直接用桌面端“同步站点数据”按钮或命令行 `--sync-site`；它只更新本机数据库副本，不修改公开种子。

## 安装版（2.9）

普通用户直接运行官方安装包 `ZStudio-Setup-2.13.0.exe`：

1. 双击安装包，按向导完成安装（默认安装到当前用户目录，不需要管理员权限；可选是否创建桌面快捷方式）。
2. 安装向导完成后可勾选“立即启动 Z-Studio”，或从开始菜单 / 桌面快捷方式启动。
3. 安装目录中已包含 `ZStudio.exe`、`data/zstudio.db`、`assets/` 与 `tools/`（MinGit、curl、7-Zip、Python 3.12 含 venv/pip、pmmake）；程序会自动优先使用 `tools` 下的内嵌工具，无需用户预装 Git、curl、Python。
4. 用户配置、仓库、模型与日志仍写入 `%LOCALAPPDATA%\ZStudio`，卸载程序不会删除该目录。

源码维护者可用 `tools/build_installer.ps1` 重新编译安装包：

```powershell
powershell -ExecutionPolicy Bypass -File tools/build_installer.ps1 -ToolsDir "<BundledToolsDir>" -InnoCompiler "<InnoSetupDir>\ISCC.exe"
```

## 启动与首次运行（源码目录）

直接运行：

```powershell
bin/ZStudio.exe
```

首次启动时，程序会把仓库内的 `data/zstudio.db` 复制到 `%LOCALAPPDATA%\ZStudio\zstudio.db`；之后的检索、任务记录、本机状态、导入知识、站点同步结果都写入该用户目录副本。要重新初始化本机库，可删除该文件或传入 `--reset-db`。

已有 Schema 2 本机库在打开时会原地迁移到 Schema 3：新增 `site_projects`、`site_updates` 表，为 `search_index` 补充 `url` 列并回填仓库、Demo、模型、知识链接，更新元数据版本；`local_state` 与已导入知识保留不变。

默认本机目录：

- 仓库下载目录：`%LOCALAPPDATA%\ZStudio\repos`
- 模型下载目录：`%LOCALAPPDATA%\ZStudio\models`
- 托管工具目录：`%LOCALAPPDATA%\ZStudio\tools\modelscope-venv`（缺失 ModelScope CLI 时自动创建）
- 本机知识与日志：`%LOCALAPPDATA%\ZStudio\logs`
- 设置文件：`%LOCALAPPDATA%\ZStudio\settings.ini`（`[ui] theme` 保存主题偏好）

## 设置层与环境诊断

点击主界面右上角“设置”，可配置七项：

- Demo 根目录：已有本机 Demo 可执行文件的根目录，例如包含 `TTSPascal_Demo`、`Chart_Demo` 等目录的位置。
- 仓库下载目录：一键下载仓库的目标目录。
- 模型目录：ModelScope 模型下载目标目录。
- 本地知识目录：可选，程序启动时会尝试把该目录下的 Markdown 导入本机数据库。
- `pmmake` 可执行文件：仓库构建使用；留空时在 PATH 中查找。
- `modelscope` 可执行文件：模型下载使用；留空时在 PATH 中查找。
- Python 可执行文件：Python 依赖安装与托管 ModelScope 引导使用；留空时优先使用内嵌 `tools\python\python.exe`，再按 PATH / `py.exe` 探测。

设置层下方固定显示三行环境诊断：Python 状态与路径、C++（MSVC / Visual Studio / CMake 或 MinGW 等）、ModelScope（系统 CLI 或 Z-Studio 托管环境）。右侧“准备模型环境”按钮会保存设置并在后台创建/检查托管 ModelScope 虚拟环境。

路径解析优先级：命令行参数高于环境变量，高于设置文件，高于默认目录。支持的环境变量：

- `ZSTUDIO_DEMO_ROOT`
- `ZSTUDIO_INSTALL_ROOT`
- `ZSTUDIO_MODELS_ROOT`
- `ZSTUDIO_KNOWLEDGE_ROOT`
- `ZSTUDIO_PMMAKE`
- `ZSTUDIO_MODELSCOPE`
- `ZSTUDIO_PYTHON`
- `ZSTUDIO_PIP_MIRROR`（`auto|tsinghua|aliyun|tencent|ustc|huawei|pypi|https://...`）
- `ZSTUDIO_TOOLS`（覆盖内嵌工具目录；也可用 `--tools-dir=<dir>`）

环境准备机制：

- Python 依赖：仅当仓库根目录或一层子目录出现 `requirements.txt`、`pyproject.toml` 或 `setup.py` 时，在项目内创建 `.venv` 并执行 `pip install`；成功后写 `.venv/.zstudio-ready` 指纹，未变化时再次运行自动跳过。
- Python 依赖镜像：Python 解释器优先使用内嵌运行时；`pip` 安装与托管 `modelscope` 环境全部走镜像。`pip_mirror=auto`（默认）时用 curl 实测清华 TUNA、阿里云、腾讯云、中科大 USTC、华为云与 PyPI 官方 `/simple/pip/` 速度，国内健康镜像按速度降序优先，PyPI 只作最后兜底；每次安装写入所选镜像日志，失败自动切换到下一候选。设置面板右上角“pip 镜像”胶囊循环切换，或修改 `settings.ini` 的 `[python] pip_mirror`；命令行 `--probe-pip` 输出测速 JSON，`--pip-mirror=...` 为本次运行指定镜像。
- C++ 构建：有 `CMakeLists.txt` 的仓库自动依次尝试 Visual Studio 生成器、MinGW Makefiles、Ninja，输出到 `build\zstudio-vs|zstudio-mingw|zstudio-ninja`；同时支持 MSBuild 与 Make。
- 模型环境：优先使用已有 `modelscope` CLI；缺失时用内嵌 Python（或本机 Python）创建 `%LOCALAPPDATA%\ZStudio\tools\modelscope-venv` 并安装 `modelscope`，后续下载自动使用该环境。新机器首次准备约需 1–2 分钟，只需一次。

## 主界面操作

- 顶部统计：显示数据库中的仓库、Demo、模型、知识、站点项目、更新动态数量；工具条仅保留“刷新”按钮，点击重新同步网站数据并刷新列表。
- 右上角单个 `菜单 ▾` 按钮弹出菜单：依赖库与项目环境中心…、项目接入向导…、一键传播、设置…、同步站点数据、下载源：GitHub / Gitee、切换到深色 / 切换到浅色。
- 结果列表：`TStringGrid` 三列——名称 / 用途（第一行主标题 + 第二行 8pt 灰字简短用途，过长尾部省略）、类型 / 仓库（如“Demo · ZAnalysis ▾”，点击弹出菜单访问 GitHub 或 Gitee 对应仓库）、更新时间（`yyyy-mm-dd hh:nn`，仅日期数据补 ` 00:00`）；不画表格线，使用奇偶行阶梯底色，已就绪可运行 Demo 深色加粗，待下载 Demo 普通字色；点击任意表头可切换升序/降序并显示 ▲/▼；默认最多显示 300 条，列表顶部显示总命中数，支持选中、滚动条与鼠标滚轮。启动时窗口先显示“正在从网站读取数据…”提示层，后台线程完成网站数据下载与入库后自动进入结果列表。
- 详情区：展示类型与状态胶囊、真实截图（如有）、标题、副标题、结构化分段正文、依赖、仓库或模型路径、本机状态；Demo / 仓库还会展示“配套模型”与“模型状态”。Demo / 仓库详情右上角提供“下载源 · GitHub / Gitee”胶囊，点击切换并写入 `settings.ini` 的 `[download] source`。无截图条目自动收紧头部，不留大块空白；正文可滚动。Demo 状态显示“本机就绪”“需下载后运行”或“需下载模型”。
- 主题切换：右上角 `菜单 ▾ → 切换到深色 / 切换到浅色` 一键换肤，界面即时重绘并写入 `%LOCALAPPDATA%\ZStudio\settings.ini` 的 `[ui] theme`，重启后保持上次选择；深色保留 Aurora 视觉，浅色使用浅蓝白底、白色卡片与高对比深色文字。
- 主按钮：随条目类型变化。
  - Demo：固定显示“一键运行”，按钮旁按本机状态显示“已就绪，可直接运行”（绿色）、“需下载后才能运行”或“需下载项目和模型”（琥珀色）。本机 Demo 根或已下载仓库找到可执行文件且模型就绪时直接启动；找不到 exe 时后台下载仓库、准备 Python 依赖、定位或构建 exe；存在推荐配套模型但未就绪时先下载模型再启动。
  - 仓库：有推荐配套模型时主按钮为“项目+模型”/“更新+模型”，次按钮为“下载配套模型”；无模型时为“一键下载仓库 / 更新仓库”。下载按当前源优先 `git clone --depth 1`，失败自动清理并切换另一源，最后回退 ZIP + 7-Zip 解压；构建时自动准备 Python 依赖与 C++ 工具链。
  - 模型：“一键下载模型”。调用 ModelScope CLI（缺失时自动引导托管环境）下载到本机模型目录。
  - 知识：“复制正文”。
  - 站点项目：“打开项目页”。
  - 更新动态：“打开原文”。
- 次级按钮：
  - Demo：有推荐模型时为“下载模型”（单独下载配套模型）；否则为“仅下载仓库”。
  - 仓库：有推荐模型时为“下载配套模型”；无模型时为“运行代表 Demo”。没有代表 Demo 的仓库在命令行 `--run-repo` 下会改为下载并构建。
  - 模型：“复制命令”。
  - 知识：“复制链接”（仅当来源是 http 链接）。
  - 站点项目：“复制项目链接”。
  - 更新动态：“复制摘要”。
- “打开目录”：打开本机已存在的 Demo 所在目录、仓库目录或模型目录。
- “打开链接”：用系统浏览器打开仓库地址、ModelScope 页面、知识来源、站点项目仓库或动态原文；更新动态的该按钮为“复制链接”。
- “同步站点”：位于主界面工具条右侧，通过 WinHTTP 拉取 `https://zpascal.net/api/site/projects.json` 与 `updates.json`，在事务内更新 `site_projects`、`site_updates` 与搜索索引；完成后刷新统计、分类与列表，并尽量保留当前选中项。
- 后台任务卡：按钮执行后进入后台线程，底部任务卡显示任务图标、标题、多阶段步骤节点（项目 / 模型 / 环境 / 启动等，当前步骤脉冲高亮、完成步骤打勾）、详情、已用时间、实时速率、预计剩余时间、流光进度条与“取消”按钮；模型下载成功后在模型目录写入 `.zstudio-ready`，再次运行不会重复下载。界面在任务期间保持可搜索、滚动和查看设置。任务记录写入数据库 `jobs` 表，本机状态写入 `local_state` 表，Toast 显示结果。

## 用户项目接入（2.7）

面向“已经把仓库下载/克隆到本机，想在我的 Pascal 工程里直接使用它”的场景，工具栏“项目接入”提供傻瓜化向导：

1. 点击工具条上的“项目接入”打开模态向导；首次进入会预填上次接过的工程（目录仍存在时），否则根据当前选中 Demo/仓库或本机已下载仓库给出默认工程名与目录。
2. 填写**工程名**、**工程目录**（已有工程目录或尚未存在的新目录）与**开源仓库目录**（已下载/已克隆的本地仓库根目录）。右侧“本机已下载仓库”列出数据库中已下载到本机的仓库，点一下即可自动填入仓库目录；也可以点“浏览”手动选择目录。
3. 点击“一键接入 →”。后台线程调用 PascalMake（`pmmake`）：新建工程自动写入 `pmmake.pms` 并生成 `.lpi` / `.dproj`；已有工程自动备份 `pmmake.pms` 为 `pmmake.pms.zstudio.bak` 后追加相对 `unitpath` 引用并刷新工程文件；自动扫描仓库下包含 `.pas` 的单元目录，写入相对路径引用。
4. 成功后显示结果页：提示“已接入，现在可以用仓库代码了”，列出工程名、工程目录、引用仓库、相对引用路径、生成文件与可直接粘贴的 `uses` 示例；提供“打开工程目录 / 复制 uses 示例 / 再接入一个仓库 / 完成”。
5. 如果以后移动了工程或仓库目录，再次点击“项目接入”，选择新路径重跑向导即可自动清理旧引用并刷新工程文件，无需手工编辑 `pmmake.pms`。接入记录保存在本机数据库 `user_projects` 表。

命令行等价入口：`--integrate-project <repo-dir-or-id> --project-name NAME --project-dir DIR [--repo-name NAME] [--pmmake=<pmmake.exe>] --out=integrate.json`。

## 依赖库下载中心（2.8）

1. 点击标题栏“依赖库”打开下载中心，默认进入 `LingoFuse 动态库` 页。
2. 在左侧选择平台（Windows x64/x86、Linux x64/ARM64/ARM32/LoongArch64/RISC-V64、FreeBSD x64、macOS x64/arm64，或 Win64 DLL / CodeGen 工具包），右侧核对文件名与 Release 标签。
3. 选择下载源：默认“自动回退”按 `zpascal.net 站内镜像 → GitHub Releases → Gitee Releases` 依次尝试；也可以手动点选某个源作为首选，失败仍会自动切换其余通道。
4. 选择保存位置：“全局依赖目录”保存到 `%LOCALAPPDATA%\ZStudio\deps\分类\平台`；“当前项目 `.zstudio\deps`”保存到项目目录，供 `run-project.cmd` / `run-project.sh` 自动加入 `PATH`。
5. 点击“开始下载 · 自动回退多源”，底部状态条实时显示阶段、百分比与当前源，可随时取消；失败源自动跳过，全部失败才报错并保留日志。
6. `C/C++ 运行库` 页以相同方式下载 Z-Raster FFmpeg 9.0.2 各平台预编译包与全平台合集。
7. `Python / Torch` 页：在“项目目录”中粘贴本机项目路径或点“切换”轮换已发现的本地项目；可按项目填写 Python 版本（留空为默认/内嵌 3.12），点击“PyTorch 后端”胶囊切换自动 / CPU / cu118 / cu121 / cu124；点击“一键准备此项目环境（含 PyTorch）”。每个项目独立创建 `.venv`、`.zstudio/env.json`、`.zstudio/deps`、`run-project.cmd` 与 `run-project.sh`，不同项目可使用不同 Python 版本互不干扰；切换版本或后端只重建当前项目环境，旧 `.venv` 会移走备份。PyTorch 大包走国内镜像，CUDA 镜像不可用时自动回退 CPU。
8. `任意 URL` 页：粘贴任意安装包、压缩包、模型或 DLL 链接；GitHub/Gitee Release 链接自动展开站点 + GitHub + Gitee 三源，也可用 `|` 分隔多个备用直链；点击“多源下载到本机”。

命令行入口：

```powershell
bin/ZStudio.exe --deps --out=deps.json
bin/ZStudio.exe --download-dep=lingo-windows-x64 --dest="<Dir>" --out=dep.json
bin/ZStudio.exe --download-url="https://example.com/file.zip" --dest="<Dir>" --out=url.json
bin/ZStudio.exe --project-env="<ProjectDir>" --python-version=3.11 --torch-variant=auto --out=env.json
```

## 本机精选 Demo 相对路径

目录数据使用相对路径，Demo 根目录由使用者自行选择：

- `TTSPascal_Demo/Binary/_1501_TTS_LF_Studio.exe`（TTS-LF，需要本地 TTS 服务）
- `zASRPascal_Demo/Binary/_1703_ZASR_SenseVoice_LCL.exe`（zASR-SenseVoice，需要本地 ASR 服务）
- `CaptionPascal_Demo/Binary/_1504_zCaption_Studio.exe`（zCaption Studio，需要本地 Caption 服务）
- `Chart_Demo/binary/_280_Chart_Overview.exe`（Z-Chart，可直接启动）
- `Industry_Demo/Binary/_298_Industry_VisionGauge.exe`（zAnalysis，可直接启动）
- `mediakit_Demo/binary/_181_MediaKit_StreamLab.exe`（Z-MediaKit，可直接启动）

需要本地服务的 Demo 会在详情“本地服务”字段与“登记状态”中提示。Z-Studio 只负责启动 Demo 与提示，不自动拉起本地模型服务。

## 一键传播（2.5）

1. 在左侧列表选中要推荐的 Demo、仓库、模型、知识、站点项目或更新动态。
2. 点击工具栏右侧“一键传播”（无需任何设置）。
3. 程序自动完成：截取当前 Z-Studio 窗口 PNG → 上传创建官网分享页 → 读取官网实时运营动态 → 复制完整传播文案到剪贴板 → 在默认浏览器打开 `https://zpascal.net/share.html?id=…`。
4. 把已复制的文案粘贴到 QQ / 微信 / 论坛即可；目标用户打开分享页可以看到实机截图、最新运营动态，并一键打开网站、下载 Z-Studio 安装包或打开项目地址。
5. 本地留档：截图与文案保存在 `%LOCALAPPDATA%\ZStudio\share\zstudio_share_<kind>_<id>_<timestamp>.png|.txt`。网络不可用时自动复制带官网链接的备用文案并保存截图，不阻断使用。

## 命令行（纯控制台 zstudio-cli.exe，2.10）

Z-Studio 提供两个同版本入口：桌面 GUI `bin/ZStudio.exe` 与纯控制台 CLI `bin/zstudio-cli.exe`。纯控制台版以 Lazarus + FPC 的 `project ZStudioCli`（`kind=console`、`apptype=console`、`requires='LazUtils'`）构建，不依赖 LCL/Forms/`.lfm`，不创建窗口或弹窗；与桌面版共享 `ZStudio.Cli` 命令实现、SQLite 数据库和 JSON 契约。完整命令/JSON/退出码/维护门禁见 [CLI_GUIDE.md](CLI_GUIDE.md)，自动验收运行 `python tools/verify_cli.py`。

```powershell
bin/zstudio-cli.exe --check --out=check.json
bin/zstudio-cli.exe --check-env --out=env.json
bin/zstudio-cli.exe --prepare-env --target="<RepoOrDir>" --python="<PythonDir>\python.exe" --out=prepare.json
bin/zstudio-cli.exe --prepare-env --target=modelscope --out=modelscope-env.json
bin/zstudio-cli.exe --probe-pip --pip-mirror=auto --out=pip-mirrors.json
bin/zstudio-cli.exe --list --kind=repo --limit=20 --out=repos.json
bin/zstudio-cli.exe --search "语音" --out=search.json
bin/zstudio-cli.exe --launch chart-overview --demo-root="<DemoRoot>" --out=launch.json
bin/zstudio-cli.exe --download-repo Z-Opus --install-root="<ReposDir>" --out=repo.json
bin/zstudio-cli.exe --run-repo zExpression --install-root="<ReposDir>" --pmmake="<pmmake.exe>" --out=runrepo.json
bin/zstudio-cli.exe --download-model PassByYou888/tts-lf-kokoro --models-root="<ModelsDir>" --out=model.json
bin/zstudio-cli.exe --download-bundle zTTS-Kokoro --source=gitee --install-root="<ReposDir>" --models-root="<ModelsDir>" --out=bundle.json
bin/zstudio-cli.exe --deps --out=deps.json
bin/zstudio-cli.exe --download-dep lingo-windows-x64 --dest="<DepsDir>" --source=github --out=dep.json
bin/zstudio-cli.exe --download-url "https://example.com/tool.zip|https://mirror.example.com/tool.zip" --dest="<DepsDir>" --out=url.json
bin/zstudio-cli.exe --project-env "<ProjectDir>" --python-version=3.12 --torch-variant=cu121 --with-torch --out=project-env.json
bin/zstudio-cli.exe --integrate-project "<RepoDirOrId>" --project-name "MyApp" --project-dir "<ProjectDir>" --pmmake="<pmmake.exe>" --out=integrate.json
bin/zstudio-cli.exe --import-kb="<MarkdownDir>" --out=import.json
bin/zstudio-cli.exe --sync-site --site-base="https://zpascal.net" --out=sync.json
bin/zstudio-cli.exe --version
bin/zstudio-cli.exe --help

# 桌面 GUI 专属：截图冒烟仍用 GUI 入口；纯 CLI 调用 --gui / --smoke 返回 unsupported_mode、退出码 2
bin/ZStudio.exe --smoke --demo-root="<DemoRoot>" --shot-dir=shots --out=smoke.json
```

### 命令说明

- JSON 输出契约：所有业务命令在 stdout 输出单个 JSON；`--out=<file>` 同步写同一份 UTF-8 JSON。成功含 `ok:true`、`command`；失败含 `ok:false`、`command`、`error`、`message`。退出码 `0` 成功、`1` 业务/自检失败、`2` 参数错误/未知目标/纯 CLI 不支持 GUI 模式、`3` 仅 `--launch` 本机找不到可执行文件。
- `--check`：检查数据库计数、Schema 版本、站点项目与更新动态数量、Demo 预览图统计、本机工具（含 Python、CMake、C++ 编译器、MSBuild、托管 ModelScope）；`ok=true` 退出码 0，否则退出码 1。
- `--check-env`：输出环境诊断 JSON，含 Python、git、cmake、C++ 编译器、MSBuild、Make、Ninja、`pmmake`、系统与托管 ModelScope。
- `--prepare-env [--target=<repo-id|dir|modelscope>]`：为目标仓库/目录创建 `.venv` 并安装 Python 依赖并构建 C++ 工程，或准备托管 ModelScope 虚拟环境；`--target=modelscope` 与不指定目标都会引导托管 ModelScope。可用 `--pip-mirror` 覆盖本次镜像偏好。
- `--probe-pip [--pip-mirror=auto|KEY|URL]`：实测各 PyPI 镜像 `/simple/pip/` 的 HTTP 状态与下载速度，输出 `ok`、`healthy_count`、`selected_key/name/url`、`mirrors` 与回退顺序 `order`。
- `--project-env <ProjectDir>`：为单个项目创建独立 `.venv`、`.zstudio/env.json`、`run-project.cmd` / `run-project.sh`；`--python-version` 指定版本，`--torch-variant=auto|cpu|cu118|cu121|cu124` 与 `--with-torch` 控制 PyTorch 后端。
- `--list`：列出数据库条目；支持 `--kind`、`--category`、`--limit`；`--kind` 可接受 demo、repo、model、knowledge、project、update。
- `--search <query>`：统一检索；支持 `--kind`、`--category`、`--limit`；结果条目包含 `url` 字段。
- `--launch <demo-id>`：启动本机已有 Demo 并返回 PID；Demo 不在数据库退出码 2；本机找不到可执行文件退出码 3。
- `--download-repo <repo-id>`：下载或更新仓库；`--force` 强制重拉。
- `--run-repo <repo-id>`：下载仓库；有代表 Demo 时执行与 GUI 一键运行一致的闭环，没有代表 Demo 时下载并构建（存在 `pmmake.pms` 且 `--no-build` 未指定时）；`--no-build` 关闭构建。
- `--download-model <owner/name>`：调用 ModelScope CLI 下载模型；`--include=PATTERN` 可只下载匹配文件。
- `--download-bundle <repo-id>`：一次下载项目与配套模型；`--source=github|gitee` 指定优先下载源，`--include=PATTERN` 可限制模型文件范围；`--force` 强制重下。
- `--deps`：列出 23 项依赖资产（LingoFuse Windows x64/x86、Linux x64/ARM64/ARM32/LoongArch64/RISC-V64、FreeBSD x64、macOS x64/arm64、Win64 DLL/CodeGen 工具、Z-Raster FFmpeg 9.0.2 各平台包与合集）；每项含 `id`、`title`、`platform`、`asset` 与 `channels`（`zpascal`→`github`→`gitee` 三渠道）。
- `--download-dep <id>`：按 id 下载指定平台的动态库/工具/运行库，默认到 `%LOCALAPPDATA%\ZStudio\deps\<category>\<platform>\`，`--dest` 覆盖目录，`--source=auto|zpascal|github|gitee` 指定优先源，失败自动切换并记录日志；未知 id 返回 `error:"unknown_dependency"` 退出码 1。
- `--download-url <URL|URL1|URL2>`：下载任意 URL 资源，`|` 分隔多个备用直链，默认到 `%LOCALAPPDATA%\ZStudio\deps\custom\`。
- `--integrate-project <repo-dir-or-id>`：把本地仓库接入 Pascal 工程，配合 `--project-name`、`--project-dir`（可选 `--repo-name`）；生成或追加 `pmmake.pms` 引用并调用 `pmmake` 生成/刷新 `.lpi` / `.dproj`，输出 `ok`、`project_name`、`project_dir`、`project_kind`、`unit_dir_count`、`unit_paths`、`sample_uses`、`generated_files`、`message`、`log_tail`。
- `--import-kb`：把本机 Markdown 目录导入本机数据库；`--import-kb=<dir>` 或使用设置中的知识目录。
- `--sync-site`：通过 WinHTTP 在线同步站点项目与更新动态到本机数据库；`--site-base=<url>` 可覆盖默认站点地址 `https://zpascal.net`。
- `--smoke`（仅 `bin/ZStudio.exe`）：桌面 GUI 截图冒烟，验证计数、搜索、Demo 详情、预览图墙、模型/知识/站点/更新详情、设置页、主题切换、项目接入向导与结果页、一键传播等断言，保存 18 张客户区截图到 `--shot-dir`；全部通过退出码 0。纯 CLI 调用 `--smoke` / `--gui` 返回 `command:"smoke"|"gui"`、`error:"unsupported_mode"`、退出码 2。
- 公共参数：`--db=<file>`、`--seed-db=<file>`、`--reset-db`、`--demo-root=<dir>`、`--install-root=<dir>`、`--models-root=<dir>`、`--knowledge-root=<dir>`、`--pmmake=<file>`、`--modelscope=<file>`、`--python=<file>`、`--tools-dir=<dir>`、`--source=github|gitee`、`--pip-mirror=auto|tsinghua|aliyun|tencent|ustc|huawei|pypi|URL`、`--include=PATTERN`、`--target=<repo-id|dir|modelscope>`、`--dest=<dir>`、`--project-dir=<dir>`、`--project-name=<name>`、`--repo-name=<name>`、`--python-version=<ver>`、`--torch-variant=auto|cpu|cu118|cu121|cu124`、`--with-torch`、`--force`、`--no-build`、`--site-base=<url>`、`--out=<file>`、`--shot-dir=<dir>`、`--help`、`--version`。
- 自动化集成建议：纯 CLI 为控制台子系统，可直接读 stdout 或 `--out`；GUI 入口 `ZStudio.exe` 为 Windows GUI 子系统，脚本应始终使用 `--out=<file>`。

### `--smoke` 输出字段

- `ok`：是否全部断言通过。
- `command`：固定为 `smoke`。
- `repo_count`、`demo_count`、`model_count`、`knowledge_count`、`project_count`、`update_count`：数据库计数。
- `default_visible`：默认可见列表条数（最多 300）。
- `search_voice_total`、`search_voice_visible`：演示分类下搜索“语音”的总数与显示数。
- `detail_opened`、`model_opened`、`knowledge_opened`、`site_project_opened`、`site_update_opened`、`settings_opened`：各详情与设置层是否打开并含内容。
- `theme_toggled`：调用浅色切换后主题状态是否生效。
- `run_hint_ok`：选中 Demo 时主按钮是否为“一键运行”，且按钮旁提示非空、就绪类型有效。
- `bundle_model_hint`：Demo / 仓库详情是否正确展示配套模型与模型状态。
- `source_toggled`：下载源菜单项是否可在 Gitee 与 GitHub 之间切换且控件存在（冒烟不写用户设置）。`name_description_ok`、`repo_link_menu_ok`、`updated_at_with_time`：名称列用途行简洁且类型标签精简、类型/仓库链接菜单可用、更新时间含时分。
- `errors`：断言或截图错误列表。

### `--check` 输出字段

- `ok`、`command`、`version`、`schema_version`、`seed_updated_at`。
- `repo_count`、`demo_count`、`model_count`、`knowledge_count`、`project_count`、`update_count`。
- `curated_demo_count`、`curated_image_count`。
- `environment`：本机目录与工具发现情况，含 `pmmake_found`、`modelscope_found`、`python_found`、`python_exe`、`cmake_exe`、`cpp_compiler_found`、`msbuild_found`、`managed_modelscope_found`。
- `tools`：内嵌工具检测结果，含 `tools_dir`、`git_bundled`、`curl_bundled`、`sevenzip_bundled`、`python_bundled`、`pmmake_bundled`、`download_source`、`bundle_model_example`。

### `--check-env` / `--prepare-env` 输出字段

- `ok`、`command`；`--prepare-env` 另含 `target`、`tool_path`、`log_file`、`log_tail`。
- `--check-env` 的环境字段包括 `python_found`、`python_exe`、`python_launcher`、`git_exe`、`cmake_found`、`cmake_exe`、`gpp_exe`、`clangxx_exe`、`msvc_cl_exe`、`msbuild_exe`、`make_exe`、`ninja_exe`、`vs_generator`、`cpp_compiler_found`、`cpp_build_tools_found`、`pmmake_exe`、`modelscope_exe`、`managed_modelscope_exe`、`python_ok`、`cpp_ok`、`modelscope_ready`。

### `--sync-site` 输出字段

- `ok`、`command`、`site_base`、`project_count`、`update_count`；成功时另有 `total_project_count`、`total_update_count`；失败时带 `message` 并返回非零退出码，数据库原有内容不会被清空。

## 常见问题

- 首次打开列表没有选中条目：点击任意条目或直接输入搜索词；程序会自动选中首条并更新详情。
- 下载 / 构建看起来没反应：查看窗口底部任务中心抽屉，确认进度条、阶段与百分比；需要停止时点击“取消”，模型下载会保留已下载分片。
- Demo 提示“需下载后才能运行”或“需下载项目和模型”：可设置 Demo 根目录指向已有可执行文件，或直接点击“一键运行”让后台下载仓库、定位或构建 exe，并在需要时补齐配套模型；也可用 `--check --demo-root=...` 定位。已有可执行文件时列表高亮、按钮旁显示“已就绪，可直接运行”。
- 想切回深色/浅色：点击头部“深色 / 浅色”分段胶囊；选择会写入 settings.ini 并在下次启动时恢复。
- 想切换 Python 依赖镜像：设置面板右上角点击“pip 镜像 · 自动测速”胶囊，在自动测速 / 清华 TUNA / 阿里云 / 腾讯云 / 中科大 USTC / 华为云 / PyPI 官方之间循环；默认自动测速并优先国内镜像。可用 `--probe-pip` 查看各镜像实测速度与首选镜像，日志写入 `%LOCALAPPDATA%\ZStudio\logs`。
- 仓库下载慢或失败：详情右上角切换“下载源 · GitHub / Gitee”后重试；程序会优先 `git clone`，失败自动清理残留目录并切换另一源，最后走 ZIP 镜像回退。安装版已内嵌 Git 与 curl，无需本机另装；日志写入 `%LOCALAPPDATA%\ZStudio\logs`。
- 仓库构建失败：先查看 `--check-env` 或设置层的环境诊断。Pascal 仓库确认 `pmmake` 可执行；C++ 仓库确认已安装 Visual Studio（含 C++ 工具集）或 CMake+MinGW；Python 依赖失败时确认设置中的 Python 带 pip 并检查 `%LOCALAPPDATA%\ZStudio\logs` 日志尾部。
- 模型下载失败：确认网络与 ModelScope 登录态；安装版已内嵌 Python 3.12（含 venv、pip），缺少 `modelscope` 时会自动创建托管环境并安装（首次约 1–2 分钟），也可点击设置层“准备模型环境”或执行 `--prepare-env --target=modelscope`。私有模型仓需要相应访问权限。
- 设置层显示 Python 指向非预期环境：PATH 中的 Python 可能来自其他运行时，可在设置第 7 项填写系统 Python 的完整路径（`python.exe`），或传入 `--python` / 设置 `ZSTUDIO_PYTHON`。
- 站点同步失败：确认本机可访问 `https://zpascal.net` 与其 `/api/site/projects.json`、`/api/site/updates.json` 接口；同步失败不会清空已有站点项目与动态，仍可离线浏览数据库已有内容。
- 界面截图为什么是客户区：`--smoke` 通过桌面 DC 抓取窗口客户区，并在采集时临时置顶窗口，避免把标题栏、桌面其他窗口或本机路径带进截图。
- 需要重新生成工程：修改 `pmmake.pms` 后重新执行 `pmmake pmmake.pms`，不要直接编辑生成的 `src/zstudio.lpi`。
