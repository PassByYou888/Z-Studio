# Z-Studio 2.15

> **Z 系开源项目导航**：本项目属于 Z 系开源生态。项目入口 [zpascal.net/zstudio.html](https://zpascal.net/zstudio.html) · 能力与下载总览 [zpascal.net](https://zpascal.net/) · 桌面工作台 [Z-Studio](https://zpascal.net/zstudio.html) · 开源主页 [GitHub @PassByYou888](https://github.com/PassByYou888) · 问题反馈 [Issues](https://github.com/PassByYou888/Z-Studio/issues)

> 中文版：[README.md](README.md) | English version: [README_en.md](README_en.md)

>
> **官方入口**：正式网站与唯一主入口是 [https://zpascal.net](https://zpascal.net)；魔搭 `z-studio-lab` 为第二展示渠道的展示外壳，页面点击全部跳转官网。

**一个用 Lazarus + FPC（LCL）编写的 Windows 桌面本地体验启动器：内置 SQLite 数据库，统一检索并驱动 Z 系开源仓库、Demo、ModelScope 模型、知识条目，以及 zpascal.net 的站点项目与更新动态；支持一键下载仓库、一键下载模型、一键运行 Demo、Python 依赖环境准备、C++ 工具链构建、知识查询、本机 Markdown 知识导入与站点数据在线同步。2.5 新增“一键传播”；2.6 升级为安装版桌面体验启动器，安装包内嵌 Git、curl、7-Zip、Python、pmmake 与 Z-AgentHub；2.8 新增“依赖库下载中心”；2.9 改为 `.lfm` + `.pas` 成对窗体；2.10 把 Demo 预览图编码进种子库；2.11 改为网站数据驱动；2.12 新增原生 MCP 服务、AI 助手弹窗与随装 Z-AgentHub；2.13 完成渲染式主界面升级：主壳改由 GDI+ 自绘（顶栏滚动动态、脉冲加载、呼吸状态点、流光进度条、卡片式列表与详情、平滑圆角与深浅主题）；2.14 把 zpascal.net 站内社交工具化为“联系人中心”：全页工作区提供消息会话、好友与用户搜索、在线用户、动态推送与投稿、文件互传、好友推送卡片与联系老张；2.15 按最新 Z 系 UI 体系完成 **Flux Workbench** 全量重设计：图标导航轨、64px 命令栏、列表/详情双栏、全 5 个弹窗重做，并引入 SDCPP GPU 生成的 24 套图标 / 72 个 PNG 图标按钮。LCL 宿主窗体与独立子窗体继续用 `.lfm` + `.pas` 文本设计源维护。MIT 许可证。**

## 2.15 Flux Workbench：全量 UI 重设计 + 图标按钮（最新）

2.15 依据最新 UI 设计知识体系，对主壳和全部 5 个弹窗做了一次从结构到令牌的完整重设计：

- **主壳 Flux Workbench**：左侧 76px 图标导航轨（每项 28px 渐变瓦片 + 活跃指示条），顶部 64px 命令栏（页面标题 / 动态 ticker / 搜索胶囊 `Ctrl+K` / 联系人未读徽标 / 主题 / 刷新 / 菜单图标按钮），中间 62px 行高列表卡 + Hero 详情卡（3 列预览图库 + 结构化 Inspector + 66px 带图标动作栏），28px 状态栏、任务 Dock、Toast 与启动遮罩；浅色靛蓝 / 青绿，深色午夜蓝。正文约 12–13px、说明 10–11px。
- **全部弹窗重设计**：设置、项目接入向导、依赖库与项目环境中心、AI 助手 / MCP、预览图查看器统一为 84px 渐变图标头 + `TZCardPanel` 圆角卡片 + `TZFlatButton` 图标按钮底栏；依赖库中心改为三个自绘卡片页签按钮 + 自绘圆角列表（隐藏空闲进度条），并递归修正深色主题嵌套标签色。联系人工作区同步升级为 64px 命令头 + 176px 白卡导航 + 账号卡。
- **SDCPP 图标工艺**：在 GPU 环境通过本地 SDCPP（`/v1/images/generations` → SDXL-Turbo）生成 24 个统一线条图标母版，Pillow 提取 alpha、裁切居中、统一为 64px，输出白 / 深 / 浅三套共 72 个 PNG 至 `assets/icons/ui/`；其中 23 个来自 SDCPP 母版，`download` 使用同规范矢量绘制兜底。图标随安装包发布。
- **保留能力**：网站 bootstrap 数据驱动、联系人中心（站内消息 / 好友 / 在线 / 文件 / 推送卡片 / 联系老张）、原生 MCP 服务与 Z-AgentHub、项目接入向导、依赖库中心、独立 Python / PyTorch 环境、一键传播、三渠道下载全部保留。
- **本版实测**（2026-12-27）：`pmmake` Release 2/2 通过（0 errors）；GUI 冒烟 `docs/smoke215.json` → `ok=true, errors=[]`，版本 2.15.0，仓库 81、Demo 935、模型 120、知识 110、在线预览图 1588、项目 35、动态 60、搜索“语音”125 项，23 张 2.15 实机截图；安装包 `dist/ZStudio-Setup-2.15.0.exe`，57,747,412 字节，SHA-256 `ebbbba02d56cfd1d1e28ebf2aa99de9e8da281eeadbe8afcbff3440aea281712`；隔离目录静默安装后 CLI `--check` 通过、72 个 UI 图标与内置工具 / Z-AgentHub 齐全、安装版 `--smoke` 通过。
- **边界**：设置 / 依赖库中的原生 Combo 与 Memo 滚动条保留系统外观，依赖库 PageControl 容器保留细边框；原生 `messages / friends / online / search` 联系人截图沿用 2.14 已登录态实机图，未在自动验收中写入真实账号数据。

界面截图：

![Z-Studio 2.15 Flux Workbench 浅色主壳](docs/screenshots/zstudio_main.png)

![Z-Studio 2.15 深色主壳](docs/screenshots/zstudio_dark.png)

![Z-Studio 2.15 设置弹窗](docs/screenshots/zstudio_settings.png)

![Z-Studio 2.15 依赖库中心](docs/screenshots/zstudio_deps_lingo.png)

## 2.14 联系人中心：站内消息 / 好友 / 在线用户 / 文件 / 推送卡片（历史）

2.14 在 2.13 渲染主壳基础上，把 zpascal.net 已有站内 IM 与社交接口完整工具化到 Z-Studio：

- **全页联系人工作区**：顶栏“联系人”或侧栏“联系人中心”打开渲染主壳内的全页工作区，左侧五个页签：消息、好友、在线、动态推送、联系老张；顶栏显示登录身份与连接状态，底部状态栏、页签徽标累计未读数与待处理好友请求数；打开应用时自动校验本机保存的网站令牌，15 秒轮询刷新会话。
- **消息与文件**：消息页显示最近会话列表与消息气泡（含时间、发送方、已读）；支持向好友发送文本、上传文件（二进制上传，单文件 ≤20 MB，中转保存 5 天）与文件卡片下载；支持好友间“推送卡片”（标题、摘要、链接，网页端与桌面端一致显示）。
- **好友与用户**：好友页支持按用户名或昵称搜索站内用户、发送好友请求、接受或拒绝待处理请求、删除好友、查看好友资料并一键发起会话。
- **在线用户**：在线页列出站点当前在线用户（含在线人数、站点总在线、好友在线），支持快速发消息或加好友。
- **动态推送与投稿**：动态推送页显示官方公告与站点动态，登录用户同意推送许可协议后可提交 Demo、工具或文章投稿；投稿进入网站 COO 审核流。
- **接口清单**：`POST /api/auth/login`、`POST/GET/DELETE /api/auth/tokens`、`GET /api/auth/me`、`GET /api/im/bootstrap`、`GET /api/im/friends`、`POST /api/im/friends/request|respond|remove`、`GET /api/im/online`、`GET /api/im/users/search`、`GET/POST /api/im/messages`、`POST /api/im/read`、`POST/GET /api/im/files`、`POST /api/auth/push-agreement`、`POST /api/zstudio/submissions`、`POST /api/contact`。
- **本版实测**（2026-12-26）：`pmmake` Release 2/2 构建通过（0 errors）；GUI 冒烟 `docs/smoke214.json` → `ok=true, errors=[]`，版本 2.14.0，仓库 81、Demo 935、模型 120、知识 110、在线预览图索引 1588、项目 35、动态 60、搜索“语音”125 项；已登录态实机截图验证联系人工作区：消息气泡与文件/推送入口、好友请求详情与用户搜索、在线用户、动态推送协议与投稿。安装包 `dist/ZStudio-Setup-2.14.0.exe`，大小 52,474,519 字节，SHA-256 `6b21b8d524f41a4a292a2254055d1127261383b525a2379c075831e91b1edd4c`。
- **边界**：消息发送、文件上传下载、好友接受/拒绝/删除与推送卡片等写操作沿用网站端已有 `im_smoke.js` 接口测试，桌面端自动验收覆盖登录、令牌恢复、会话读取、好友与请求读取、用户搜索、在线列表、公告与协议状态；为避免污染真实账号与关系，自动验收未点击接受好友请求或发送真实消息。

界面截图：

![Z-Studio 2.14 联系人中心 · 消息与推送消息](docs/screenshots/zstudio_community_messages.png)

![Z-Studio 2.14 联系人中心 · 好友请求与用户搜索](docs/screenshots/zstudio_community_search.png)

## 2.13 渲染式界面 + 动态元素 + zpascal.net 社区接入

2.13 在 2.12 的 MCP / AI 能力之上，重做主界面观感并把网站社区能力带进桌面端：

- **LCL 宿主 + GDI+ 渲染主壳**：`src/zstudio.main.lfm/.pas` 保留窗口、`ShellHost`、`PaintShell`、11 个输入控件与计时器；`src/zstudio.render.pas` 扩展多图 LRU 缓存、cover 裁剪、圆弧、描边、文本测量与渐变圆角；新增 `src/zstudio.shellui.pas` 绘制顶栏、侧栏、列表卡、详情卡（3 列最多 6 图预览）、任务 dock、状态栏、启动遮罩与社区中心模态。设置、向导、依赖库中心、AI 弹窗与图片查看器仍为原生 LCL 子窗体。
- **动态与视觉细节**：70 ms 渲染节拍驱动顶栏动态 ticker、在线状态呼吸圆点、就绪徽章脉冲、任务进度条流光、按钮 hover 与启动加载脉冲 / 旋转弧；浅色 / 深色两套语义色板；按钮文字按实际宽度适配，文字换行按 UTF-8 字符边界处理，详情键值块与提示条不再重叠或截断。
- **社区中心（zpascal.net API）**：新增 `src/zstudio.siteclient.pas`（WinHTTP 通用请求）与 `src/zstudio.community.pas`（账号、令牌、消息、公告、动态、投稿、留言）。顶栏“社区”或侧栏“社区中心”打开模态，含“消息 / 动态推送 / 联系老张”三页：消息页展示官方公告与站点动态，登录后可查看站内会话、标记已读与发送消息；动态推送页可查看公告 / 动态并提交 Demo、工具或文章投稿（需要网站 verified 身份）；联系老张页无需登录即可留言。登录令牌仅保存在本机 `%LOCALAPPDATA%\ZStudio\community-token.txt`，不保存账号密码。
- **接口清单**：`POST /api/auth/login`、`POST /api/auth/tokens`、`GET /api/auth/me`、`GET /api/im/bootstrap`、`GET/POST /api/im/messages`、`POST /api/im/read`、`GET /api/site/announcements.json`、`GET /api/site/live.json`、`POST /api/zstudio/submissions`、`POST /api/contact`；公共公告与动态接口无需登录即可读取。
- **本版实测**（2026-12-26）：`pmmake` Release 2/2 构建通过（0 warnings）；GUI 冒烟 `docs/smoke213.json` → `ok=true, errors=[]`，仓库 81、Demo 935、模型 120、知识 110、在线预览图索引 1588、项目 35、动态 60、搜索“语音”125 项，23 张实机截图（含 3 张社区中心页面、启动同步、主界面、深色、Demo 图墙、搜索、模型、知识、项目、动态、设置、向导、任务、依赖库、AI / MCP、图片查看器）；真实 GUI 点击验证顶栏“社区”与侧栏“模型资源”切换生效；安装包 `dist/ZStudio-Setup-2.13.0.exe` 约 50 MB，大小与 SHA-256 以 Release 资产与 `docs/ACCEPTANCE.md` 为准。
- **边界**：公共公告 / 动态 feed 已公网实测；登录后的站内消息读写、投稿与联系老张留言表单需要用户本人 zpascal.net 账号，未在自动验收中发送真实测试留言。Shell 与隐藏 LCL 输入控件并存，Tab 焦点顺序仍需后续专项打磨。

详细说明见 [docs/UI_DESIGN.md](docs/UI_DESIGN.md)、[docs/CLI_GUIDE.md](docs/CLI_GUIDE.md)、[docs/USAGE.md](docs/USAGE.md)。2.13 历史界面见 2.14 截图与 Git 历史。

## 2.11 网站数据驱动

2.11 把 Z-Studio 从「自带全部数据」改为「网站数据驱动」：

- **不再随客户端分发目录与截图**：安装包与仓库产物不再携带 `data/zstudio.db`（2.10 为 48 MB 种子库 + 1588 张内嵌 JPEG BLOB）。仓库目录 81、Demo 935、模型 120、知识 110、在线预览图 1588 张 / 3808 条关联、站点项目 35、更新动态 60 全部由网站 `https://zpascal.net/api/zstudio/bootstrap.json` 在启动时下发。
- **启动即同步**：主窗口 `FormCreate` 与 CLI 每个需要目录的命令，都会先通过 WinHTTP 拉取 bootstrap（`schema=1`，约 3 MB），在一个事务里替换本机 SQLite 的 repos / demos / models / knowledge / search_index，并写入 `remote_images` / `remote_demo_images` 两张**只有 URL、没有 BLOB** 的在线截图索引表与 `runtime_rules` 表；同步成功后把整份 bootstrap 缓存到 `%LOCALAPPDATA%\ZStudio\runtime-cache.json` 作为断网兜底，`--offline` 可强制只用缓存。全新空库必须联网完成首同步。
- **截图在线化**：`TZDemoImage` 新增 `Url / Kind`，`GetDemoImages` 优先读 `remote_demo_images JOIN remote_images`；预览图墙与放大查看器通过 `ZStudio.Config.RuntimeImageBytes` 按需下载 `https://zpascal.net/assets/zstudio/demo/<id>.<ext>` 并写入磁盘缓存 `%LOCALAPPDATA%\ZStudio\image-cache\`。旧版 2.10 本地库中的 `images` / `demo_images` BLOB 仍可被读取兜底，但不再随包分发。
- **运行期下载由网站决定**：`download_packages`（2 条：Z-Studio v2.11.0 → `ZStudio-Setup-2.11.0.exe`、Z-Chart v1.0.0）与 `dependency_assets`（23 条 LingoFuse / LingoFuse Tools / Z-Raster FFmpeg）不再写死，启动时由 bootstrap 的 `download_packages` / `dependency_assets` 覆盖 `ZStudio.Online` 的运行期规则表；源码里的 `Z_DOWNLOAD_PACKAGES` / `Z_DEPENDENCY_ASSETS` 仅在尚未载入任何规则时作离线兜底。仓库源码地址（`repos.url` / `demos.exe_rel` / `models.url`）、依赖下载与工程部署仍照旧使用。
- **保持不变**：安装包内嵌的 Git、curl、7-Zip、Python 3.12（venv/pip）、pmmake 等自带包，一键运行自动化、项目接入向导、Python/PyTorch 隔离环境、依赖库下载中心、三渠道下载、一键传播全部保留。
- **应用图标**：2.11 安装包补充了 Z-Studio 应用图标（紫蓝渐变圆角徽章 + 白色几何 Z + 青色节点网络，多尺寸 ICO 16–256 px）。图标以 `MAINICON` 嵌入 `ZStudio.exe`（窗口/任务栏图标），同时作为安装器图标与开始菜单、桌面快捷方式图标；图标源文件位于 `assets/icons/`，由 `src/zstudio.rc` 编译为 `src/zstudio.res`。
- **本版实测**（2026-12-26，全新空库 + 公网同步）：`zstudio-cli --check` → `ok=true, data_source=network, dataset_version=2026-12-26, schema_version=6, repos=81, demos=935, models=120, knowledge=110, images=1588, demo_image_rows=3808, projects=35, updates=60, runtime_download_packages=2, runtime_dependency_assets=23`；`--offline` 复用缓存通过；`zstudio.exe --smoke` → `ok=true, errors=[], demo_gallery_ok=true, image_viewer_ok=true, integrate_ok=true`, 19 张实机截图（含启动时后台读取数据提示层）；安装包 `dist/ZStudio-Setup-2.11.0.exe` 为 48,199,861 字节（2.10 为 84,102,497 字节），SHA-256 `ad12c56d091ecacc3910d3ffd163c28a35848f5428d36532abdf0add4fd3a273`，静默安装后安装目录不含 `data/`，安装版 `--check` 通过且五项内嵌工具齐全。

## 这个工具解决什么问题

- Z 系项目、Demo、模型、知识条目与站点动态数量多、入口分散；Z-Studio 用自有 SQLite 数据库把它们收进一个可搜索、可筛选、可执行的本机入口。
- 条目不再写死在界面里：种子库 `data/zstudio.db` 与种子 JSON `data/seed/` 是数据源，程序本身以数据库驱动；以后扩展主要维护数据体系。
- 每个条目都有明确的下一步动作：Demo 可一键运行（本机找不到可执行文件时自动下载仓库、定位或构建），仓库可一键下载或构建，模型可调用 ModelScope CLI 下载，知识可阅读与复制正文，站点项目可打开项目页或仓库，更新动态可打开原文。
- 三套一键下载通道（2026-12-24）：Demo、仓库与站点项目详情对已在 `Z_DOWNLOAD_PACKAGES` 登记的包显示“一键下载”胶囊，由同一资产名生成 zpascal.net 站内镜像、GitHub Releases、Gitee Releases 三条直链，点击后由浏览器直接开始下载；当前已登记 Z-Studio 安装器（`ZStudio-Setup-2.11.0.exe`）与 Z-Chart 快速包（`zchart-quickstart-win64-v1.0.0.zip`）。规范要求所有二进制/SDK 都必须三渠道同文件，Gitee 不可用时至少保留 zpascal.net + GitHub 两套，不展示单渠道直链；新增包须先三处上传并复核后再登记。
- 全仓库 Release 硬规范（2026-12-24）：除 Python 仓库外，每个公开仓库都必须有自己的 Release 并提供可下载入口（demo、工具、依赖/SDK 分发包）；仓库内没有现成可执行物时，由 `tools/publish_release_bundles.py` 打包 `<slug>-sdk-<tag>.zip`（源码、示例、文档、构建文件与仓库内的预编译依赖，自动排除 `.git`/缓存/临时目录与超大第三方目录）并上传到该仓库自己的 Release。**Python 仓库豁免**：Python 包由 Z-Studio 通过国内 PyPI 镜像自动安装，已有 Release 资产保留。归档仓库若阻止创建 Release，可临时取消归档发布后再恢复；被平台封锁（如 DMCA 451）的仓库须记录证据并走 Gitee/主站替代入口。
- 站点最新项目与更新动态已进入同一数据库与搜索索引；桌面端可通过 WinHTTP 在线同步，也可由维护脚本抓取后重建种子库。
- 公开种子库只保存公开安全内容与相对路径；本机路径、任务日志与导入内容写入用户目录 `%LOCALAPPDATA%\ZStudio\`。

## 2.10 能力范围

- 数据库：SQLite Schema 5，默认从种子库复制到 `%LOCALAPPDATA%\ZStudio\zstudio.db`；已有旧 Schema 本机库打开时原地迁移，保留本机状态与导入知识，并从种子库自动补齐内嵌 Demo 预览图库；Windows 使用系统自带的 `winsqlite3.dll`，缺失时回退 `sqlite3.dll`。`data/zstudio.db` 是构建产物（约 46.2 MB，不提交进 Git），由 `tools/build_db.py` 自动调用 `tools/build_demo_images.py` 生成并打入安装包/Release。
- 公开数据规模：仓库 81 个、Demo 935 个、ModelScope 模型 114 个、公开知识 110 条、站点项目 21 个、更新动态 43 条；全部 935 个 Demo 均有内置预览图，共 1588 张唯一图片、3808 条 Demo-图片关联（平均 4.07 张/个），另有 6 个精选 Demo 附带真实运行界面截图。
- 数据表：`repos`、`demos`、`models`、`knowledge`、`site_projects`、`site_updates`、`images`、`demo_images`、`search_index`、`local_state`、`jobs`、`user_projects`、`meta`；检索采用统一搜索索引加多词 AND 的子串匹配，对中文稳定；检索结果统一带 `url` 字段。
- 用户项目接入（2.7，2.9 改为独立 `.lfm` 向导窗口）：工具栏“项目接入”打开 860×700 的原生窗口 `TZProjectWizardForm`（`zstudio.projectwizard.lfm/.pas`），填写工程名、工程目录（已有工程或新建目录）与本机已下载仓库目录，也可从已下载仓库列表点选自动填入；点击“一键接入并生成配置”后由后台任务调用 PascalMake（`pmmake`）：新建工程自动写入 `pmmake.pms` 并生成 `.lpi` / `.dproj`，已有工程备份 `pmmake.pms` 后追加相对 `unitpath` 引用并刷新工程文件；结果页明确提示“已接入，现在可以用仓库代码了”，列出工程、引用仓库、相对引用路径、生成文件与 `uses` 示例；移动工程或仓库后可重跑向导自动清理旧引用并刷新。接入记录保存在 `user_projects` 表。2.9 修复了空项目库首次打开向导时的目录列表释放后访问崩溃，以及 `GetLatestUserProject` 清零托管记录的潜在访问冲突。
- 依赖库下载中心（2.9 改为独立 `.lfm` 窗口 `TZDepsForm`，1080×800）：标题栏“依赖库”按钮打开原生窗口，分为预置依赖资产（`LingoFuse 动态库` 与 `C/C++ 运行库` 统一表格，按平台筛选展示）、`Python / Torch` 与 `任意 URL` 三页。在线资产目录收录 23 项依赖：LingoFuse Windows x64/x86、Linux x64/ARM64/ARM32/LoongArch64/RISC-V64、FreeBSD x64、macOS x64/arm64 预编译包与 Win64 DLL/CodeGen 工具包，以及 Z-Raster FFmpeg 9.0.2 的 10 个平台包与全平台合集；每项按 `zpascal.net 站内镜像 → GitHub Releases → Gitee Releases` 生成三通道并支持首选源失败自动回退。任意 URL 页支持粘贴任意安装包/压缩包/模型/DLL 链接，自动展开 GitHub/Gitee Release 三源或用 `|` 分隔多个备用直链，保存位置可选全局依赖目录或当前项目 `.zstudio/deps`。下载过程实时显示阶段、百分比、当前源与日志，支持取消。
- 项目独立 Python / PyTorch 环境（2.8）：每个项目使用自己的 `.venv`、`.zstudio/env.json` 与 `.zstudio/deps`，互不污染；可为不同项目分别指定 Python 版本（优先 `py` 启动器与常见安装路径，找不到指定版本时明确报错而不偷换版本）、Torch 后端（自动 / CPU / cu118 / cu121 / cu124，自动模式识别 NVIDIA GPU）。PyTorch 大包通过实测可用的国内 PyTorch 镜像（SJTU，阿里云镜像作为次级候选）安装，CUDA 镜像不可用时自动回退 CPU；pip 依赖仍走 6 个国内 PyPI 镜像测速与失败切换。环境准备完成后生成 `run-project.cmd` 与 `run-project.sh`，自动激活 `.venv` 并把 `.zstudio/deps` 加入 `PATH`。命令行提供 `--deps`、`--download-dep`、`--download-url`、`--project-env`。
- 主界面（2.9 LCL 重构，2.11 交互精简）：`zstudio.main.lfm/.pas` 使用标准 LCL 控件成对实现——菜单栏（文件/工具/视图/帮助）、头部品牌与右上单个 `菜单 ▾` 按钮（弹出依赖库、项目接入向导、一键传播、设置、同步站点数据、下载源 GitHub/Gitee、切换深色/浅色）、工具条单个“刷新”按钮、左侧 `TStringGrid` 结果列表（名称/用途、类型/仓库、更新时间三列，行高 40；无表格线，奇偶行阶梯底色；名称列第一行主标题、第二行 8pt 灰字简短用途，Demo 不重复模板说明；类型列精简为 `Demo / 仓库 / 模型 / 知识 / 项目 / 动态` 并在不同名时附仓库短名，带 `▾` 点击可打开 GitHub/Gitee 仓库菜单；更新时间显示日期+时间，点击表头可切换升序/降序，已就绪 Demo 深色加粗、待下载项普通字色）、右侧结构化详情与主次按钮（一键运行/一键下载仓库/项目+模型/下载配套模型/打开目录/打开链接）、项目预览图墙（最多 6 张缩略图卡片，3 列排布、末行不足 3 张时居中，点击打开 `TZImageViewerForm` 放大查看/左右切换/保存 JPG）、可折叠任务进度条与状态栏；默认浅色主题，可一键切到深色并持久化到 `settings.ini [ui] theme`。2.10 将基础字号降为约 9.75pt（`Font.Height=-13`），底部操作按钮统一 148×34 且等间距，表格行高 40（表头 32，名称列两行：主标题 + 灰字用途）；不再自绘整套 UI，详见 [docs/UI_DESIGN.md](docs/UI_DESIGN.md)。
- 运行提示与列表分级：Demo 主按钮显示“一键运行”，上方提示“已就绪，可直接运行 / 需下载后才能运行 / 需下载后才能运行：将自动下载项目和配套模型”；左侧结果表格不再显示“本机状态”列，改为“名称 / 用途”“类型 / 仓库”“更新时间”三列（名称列主标题下方显示简短用途，类型列用 `Demo · ZAnalysis` 这类紧凑写法，仓库名与标题相同时不重复）；列表去除表格线并采用奇偶行阶梯底色，已就绪可运行 Demo 深色加粗，待下载 Demo 使用普通字色；点击任意表头可切换排序。
- 一键传播（2.5）：工具栏右侧“一键传播”按钮在选中条目后一键完成：截取当前实机界面 PNG → 调用 `POST https://zpascal.net/api/share/create` 上传截图与条目元数据 → 复制含分享页、实时运营动态、Z-Studio 下载与项目地址的传播文案 → 自动打开官网分享页 `https://zpascal.net/share.html?id=…`；截图与文案同时保存在 `%LOCALAPPDATA%\ZStudio\share`。网络不可用时自动退化为本地截图 + 官网链接备用文案，不阻断使用。
- 启动同步：主窗口先弹出并显示“正在从网站读取数据… / 正在下载最新目录、截图索引与下载规则，完成后自动进入。”的全内容提示层；网站 bootstrap 下载、解析与入库在后台线程执行，完成后自动刷新分类、统计与列表，不阻塞窗口显示。
- 后台任务与进度：下载、构建、启动均在后台线程执行，界面不卡顿；任务中心显示阶段、详情、耗时、百分比与渐变进度条，支持安全取消（模型下载保留已下载分片以便续传）。
- 安装版与内嵌工具（2.6）：官方发布 `ZStudio-Setup-2.10.0.exe` 安装程序，采用 Inno Setup 安装到当前用户目录并创建开始菜单与桌面快捷方式；安装包内嵌 Git（MinGit 2.47.1）、curl 8.24、7-Zip、Python 3.12（含 venv、pip）与 pmmake。程序启动时自动解析 exe 同目录 `tools`、上级目录 `tools` 或当前目录 `tools`（可用 `--tools-dir` 或 `ZSTUDIO_TOOLS` 覆盖），git / curl / 7z / python / pmmake 探测均优先使用内嵌版本，用户无需预装这些基础工具；首次下载模型时用内嵌 Python 自动创建托管 ModelScope 虚拟环境。
- 下载源切换与“项目+模型”组合下载（2.6）：Demo / 仓库详情右上角新增“下载源 · GitHub / Gitee”胶囊，一键切换并持久化到 `settings.ini` 的 `[download] source`；仓库下载按当前源优先执行 `git clone --depth 1 --progress`，失败自动清理残留目录并切换到另一源，最后回退 GitHub / Gitee ZIP 镜像。语音等需要本地服务或模型依赖的项目会在详情显示“配套模型”与“模型状态”：Demo 主按钮仍为“一键运行”并提示需下载项目/模型，仓库主按钮变为“项目+模型”，次按钮为“下载配套模型”；`--download-bundle <repo-id>` 可一次完成项目与模型下载。
- 多阶段任务卡（2.6）：后台任务卡按流程展示步骤节点（如 项目 → 模型 → 环境 → 启动，或 项目 → 模型 → 校验），当前步骤脉冲高亮、完成步骤打勾，并显示流光进度条、实时速率 `%/s`、预计剩余时间与已用时间；模型下载成功后写入模型目录 `.zstudio-ready` 标记，已就绪模型不会重复下载。
- 站点同步：主界面“同步站点”按钮与命令行 `--sync-site` 通过 Windows 自带 `winhttp.dll` 拉取 `https://zpascal.net/api/site/projects.json` 与 `updates.json`，在一个事务内替换站点项目与更新动态并刷新搜索索引；`tools/sync_site.py` 可在维护时抓取到 `data/seed/`。
- Python 运行环境：自动探测 `python.exe` / `py.exe`（可显式指定 `--python`、`ZSTUDIO_PYTHON` 或设置页路径）；仓库根目录或一层子目录存在 `requirements.txt`、`pyproject.toml`、`setup.py` 时，在项目内创建 `.venv` 并执行 `pip install`，成功后写入 `.venv/.zstudio-ready` 指纹缓存，下次未变化自动跳过。
- Python 依赖镜像（2026-12-24）：Python 解释器优先使用 Z-Studio 安装包内嵌运行时；大型 Python 依赖与 `modelscope` 托管环境安装全部走国内 PyPI 镜像。自动模式用 curl 实测清华 TUNA、阿里云、腾讯云、中科大 USTC、华为云与 PyPI 官方 `/simple/pip/` 速度，国内健康镜像按速度降序优先，PyPI 仅作最后兜底；每次安装记录最终镜像，失败自动切换到下一候选。用户可在设置面板右上角“pip 镜像”胶囊循环切换（自动测速 / 清华 / 阿里 / 腾讯 / 中科大 / 华为 / 官方），也可通过 `settings.ini [python] pip_mirror`、`ZSTUDIO_PIP_MIRROR` 或 `--pip-mirror` 指定。
- C++ 运行环境：自动探测 CMake、Visual Studio 的 `cl.exe` / MSBuild / VS 生成器、g++、clang++、MinGW Make 与 Ninja；有 `CMakeLists.txt` 的仓库自动选择 Visual Studio 生成器、MinGW Makefiles 或 Ninja 构建，生成目录位于 `build\zstudio-vs|zstudio-mingw|zstudio-ninja`，同时支持 MSBuild 与 Make。
- ModelScope 环境：检测已有 `modelscope` CLI；优先使用内嵌 Python 或本机 Python 创建托管虚拟环境 `%LOCALAPPDATA%\ZStudio\tools\modelscope-venv` 并安装 `modelscope`，模型下载与 `--prepare-env` 均走该托管环境；已有 `modelscope` CLI 时直接复用。
- 演示 Demo：一键运行本机已有可执行文件；缺失时后台任务下载仓库并在本机 Demo 根、已下载仓库目录中查找，必要时准备 Python 环境并调用 `pmmake`、CMake、MSBuild 或 Make 构建。
- 开源仓库：一键下载或更新，按 GitHub / Gitee 下载源优先执行 `git clone --depth 1`，失败自动切换另一源，最后回退 ZIP 下载与 7-Zip 解压；构建前自动准备 Python 依赖；C++ 仓库按 CMake / MSBuild / Make 路径构建；有代表 Demo 时可运行代表 Demo。
- ModelScope 模型：按 `owner/name` 一键下载到本机模型目录，支持 `--include` 过滤；私有仓提示需要本机 ModelScope 登录态；缺少 CLI 时自动引导托管环境。
- 知识：内置 12 篇使用指南、每个有代码仓库的摘要页与模型任务清单；支持导入用户本地 Markdown 目录到本机数据库副本，不影响公开种子库。
- 设置：点击右上角“设置”打开独立原生窗口 `TZSettingsForm`（`zstudio.settingsform.lfm/.pas`，800×680），7 组路径输入框各带“浏览...”按钮，可直接配置 Demo 根目录、仓库下载目录、模型目录、本地知识目录、`pmmake`、`modelscope` 与 Python 可执行文件；内置 `pip 镜像` 下拉（自动测速/清华/阿里/腾讯/中科大/华为/官方）、环境探测、准备模型环境、保存与取消；保存到 `%LOCALAPPDATA%\ZStudio\settings.ini`。
- 命令行：`--check`、`--check-env`、`--prepare-env`、`--probe-pip`、`--list`、`--search`、`--launch`、`--run-demo`、`--download-repo`、`--run-repo`、`--download-model`、`--download-bundle`、`--integrate-project`、`--deps`、`--download-dep`、`--download-url`、`--project-env`、`--import-kb`、`--sync-site`、`--smoke`、`--mcp`、`--mcp-http`，全部输出机器可读 JSON（推荐 `--out=<file>`）；支持 `--tools-dir`、`--source=github|gitee`、`--pip-mirror=auto|KEY|URL`、`--torch-variant=auto|cpu|cu118|cu121|cu124`、`--python-version`、`--with-torch`、`--offline`。

## 仓库结构

- `src/` — Lazarus/FPC 源码；2.13 主壳为“LCL 宿主窗体 + GDI+ 渲染层”混合实现（`zstudio.main.lfm/.pas` + `zstudio.shellui.pas` + `zstudio.render.pas` + `zstudio.gdiplus.pas`），设置、项目接入向导、依赖库中心、AI / MCP 弹窗与图片查看器继续用 `.lfm` + `.pas` 成对实现；`zstudio.lpi` 由 `pmmake.pms` 生成。
- `src/zstudio.db.pas` — SQLite 动态加载与查询封装。
- `src/zstudio.store.pas` — 数据库检索、详情读取、站点数据替换、本机状态、任务记录与知识导入。
- `src/zstudio.online.pas` — 基于 WinHTTP 的 GET 抓取与 JSON POST 请求单元（站点同步、实时动态与分享创建）。
- `src/zstudio.share.pas` — 一键传播核心单元：分享信息组装、JSON 转义、Base64 截图编码、实时运营标题读取、文案生成与分享接口调用。
- `src/zstudio.env.pas` — Python、CMake、C++ 编译器、MSBuild、Make 与 ModelScope 环境探测单元。
- `src/zstudio.engine.pas` — 仓库下载、Python venv / pip 准备、CMake / MSBuild / Make 构建、ModelScope 托管环境引导、模型下载、Demo 定位/启动与后台任务线程，含进度快照与取消控制。
- `src/zstudio.theme.pas` — 2.9 浅色/深色语义调色板、字体与标准控件样式辅助（`SetZTheme` / `ApplyZFonts` / `StyleMemo` / `StyleEdit` / `StyleGrid` / `StyleStatusBar`）。
- `src/zstudio.main.lfm` + `.pas` — 主窗口 `TZStudioMainForm`，LCL 标准控件 + 后台任务/搜索/详情/传播/设置/向导/依赖库逻辑。
- `src/zstudio.mcp.pas` — 原生 MCP 服务：18 个 `zstudio_*` 工具、3 个资源、stdio 与 Streamable HTTP 两种传输。
- `src/zstudio.aiform.lfm` + `.pas` — 2.12 新增「AI 助手 / MCP 接入」原生弹窗：Z-AgentHub 状态检测、可复制 MCP 配置、启动 Z-AgentHub。
- `installer/agenthub/` — 2.12 安装包随附 Z-AgentHub 的预置配置模板 `z_agenthub.template.json` 与工作区说明 `workspace/Z-AGENTHUB.md`。
- `src/zstudio.settingsform.lfm` + `.pas`、`src/zstudio.projectwizard.lfm` + `.pas`、`src/zstudio.depsform.lfm` + `.pas`、`src/zstudio.imageviewer.lfm` + `.pas` — 设置、项目接入向导、依赖库中心与 Demo 预览图放大查看四个独立原生窗口。`tools/build_db.py` 生成的 `data/zstudio.db` 是安装包内数据源，不纳入 Git 跟踪。
- `src/zstudio.gdiplus.pas` / `src/zstudio.render.pas` — 2.13 渲染层：GDI+ 绑定（含 `GdipDrawArc`）与 `TZSurface` 绘图表面（多图 LRU 缓存、cover 裁剪、圆弧、描边、文本测量、渐变圆角）。
- `src/zstudio.shellui.pas` — 2.13 新增渲染主壳 `TZShellUI` / `TZShellModel`：顶栏 ticker、侧栏导航、列表卡、详情卡与图片图库、任务 dock、状态栏、toast、启动遮罩及社区中心模态。
- `src/zstudio.siteclient.pas` / `src/zstudio.community.pas` — 2.13 新增 zpascal.net 通用 HTTP 客户端与社区 API 控制器（账号 / 令牌 / 站内消息 / 公告与动态 / 投稿 / 联系老张）。
- `data/zstudio.db` — 可直接分发的 SQLite Schema 5 公开种子数据库（含 1588 张内嵌 Demo 预览图）；它是 `tools/build_db.py` 生成的构建产物（约 46.2 MB），不提交进 Git，仅随安装包/Release 分发。
- `data/seed/` — `repos.json`、`demos.json`、`models.json`、`knowledge.json`，以及站点同步种子 `site_projects.json`、`site_updates.json`、`site_meta.json`。
- `tools/collect_assets.py` — 从知识库、本机仓库、Demo 目录与 ModelScope CLI 采集脱敏种子 JSON 的维护脚本。
- `tools/sync_site.py` — 从 zpascal.net 站点 API 抓取站点项目与更新动态，写入 `data/seed/`。
- `tools/build_db.py` — 把种子 JSON 编译为 `data/zstudio.db` 的构建脚本。
- `assets/` — 6 张来自真实运行界面的 Demo 截图。
- `docs/` — 使用说明、验收记录、2.13 渲染主壳界面设计说明与 23 张实机截图（`docs/screenshots/`：主界面、深色、Demo 图墙、模型 / 知识 / 项目 / 动态、搜索、设置、向导、任务、依赖库三页、AI / MCP 弹窗、图片查看器、社区中心登录 / 动态推送 / 联系老张）。
- `installer/ZStudio.iss` — Inno Setup 6 安装器脚本；`tools/build_installer.ps1` — 一键组装 staging 并编译安装包。
- `pmmake.pms` — PascalMake 工程定义，用于生成与矫正 Lazarus 工程并执行真实编译。
- `LICENSE` — MIT 许可证；`.gitignore` 排除构建输出、临时单元、日志与本地配置。

## 构建

需要 PascalMake、Lazarus 与 FPC 工具链。工程文件由 `pmmake.pms` 生成，不手工维护绝对路径。

```powershell
pmmake pmmake.pms --dry-run
pmmake pmmake.pms
pmmake pmmake.pms --build --mode=Release
```

生成物为 `bin/ZStudio.exe`（Release 构建命令：`lazbuild src\zstudio.lpi --build-mode=Release`）。界面由 `.lfm` 窗体设计文件与 `.pas` 代码成对实现：可直接在 Lazarus 设计器打开 `.lfm` 可视化编辑，也可文本修改后重新 Release 构建；修改界面后运行 `bin\zstudio.exe --smoke --pmmake=<pmmake.exe> --shot-dir=<dir> --out=<json>` 做界面回归与截图。

构建 Windows 安装包（需要 Inno Setup 6 的 `ISCC.exe` 和一个含 `git/curl/7zip/python/pmmake` 的工具目录）：

```powershell
powershell -ExecutionPolicy Bypass -File tools/build_installer.ps1 -ToolsDir "<BundledToolsDir>" -InnoCompiler "<InnoSetupDir>\ISCC.exe"
```

输出 `dist/ZStudio-Setup-2.10.0.exe`，脚本同时打印文件大小与 SHA256。第三方工具的许可证保留在安装目录 `tools/<name>/` 内。

重建数据库（维护数据体系时使用）：

```powershell
python tools/sync_site.py --base https://zpascal.net --out-dir data/seed
python tools/collect_assets.py --kb-dir "<KbDir>" --demo-root "<DemoRoot>" --out-dir data/seed
python tools/build_db.py --seed-dir data/seed --out data/zstudio.db
```

- 站点同步脚本输出 `data/seed/site_projects.json`、`site_updates.json`、`site_meta.json`；`collect_assets.py` 输出四份 Z 系资源种子 JSON；公开种子只写入公开字段和相对路径。
- 本机没有完整素材时可直接使用仓库已提交的 `data/zstudio.db` 与 `data/seed/*.json`，无需重新采集。
- 只想更新站点数据时，可直接执行桌面端 `--sync-site`，它会更新本机数据库副本，不修改公开种子库。

## 运行

推荐使用安装版：运行 `ZStudio-Setup-2.10.0.exe`，按向导完成安装（默认安装到当前用户目录，不需要管理员权限），勾选“立即启动 Z-Studio”或从开始菜单 / 桌面快捷方式打开。安装完成后，程序与内嵌工具、种子数据库、截图资产位于同一安装目录，配置、仓库、模型与日志仍写入 `%LOCALAPPDATA%\ZStudio`。

源码目录直接开发时可运行：

```powershell
bin/ZStudio.exe
```

首次启动会把 `data/zstudio.db` 复制到 `%LOCALAPPDATA%\ZStudio\zstudio.db`；之后所有本机状态、导入知识与任务日志写入用户目录。清除该文件或传入 `--reset-db` 可重新从种子库初始化。已有旧 Schema 本机库打开时会原地迁移到 Schema 5，保留本机状态与导入知识，并从种子库补齐缺少的内嵌预览图。

主界面操作：

- 顶部工具条仅保留“刷新”按钮（`BtnRefresh`），点击重新同步网站数据并刷新列表；搜索、类型/分类筛选与同步/下载源入口已收进右上角 `菜单 ▾` 或列表仓库菜单，命令行 `--search` 仍保留多关键词 AND 检索能力。
- 选中结果后，右侧展示结构化详情与针对类型的主按钮：Demo 固定为“一键运行”，按钮旁显示“已就绪，可直接运行”或“需下载后才能运行”；仓库为“项目+模型 / 一键下载仓库 / 更新仓库”，模型为“一键下载模型”，知识为“复制正文”，站点项目为“打开项目页”，更新动态为“打开原文”。
- 左侧列表按本机就绪度分级：可直接运行的 Demo 高亮，需下载的 Demo 低亮；仓库与模型以“已下载 / 需下载 / 模型待下载”区分。右上角“深色 / 浅色”切换主题并持久化，重启后保持上次选择。
- 下载源与配套模型：Demo / 仓库详情右上角显示“下载源 · GitHub / Gitee”胶囊，点击即时切换；存在推荐配套模型的条目会显示模型名称与状态。Demo 在本机已有 exe 但模型未就绪时，点击“一键运行”会先补齐模型再启动；仓库主按钮“项目+模型”会在一个后台任务中先下载项目再下载模型。
- 次级按钮随类型变化：Demo 为“仅下载仓库”，仓库为“运行代表 Demo”，模型为“复制命令”，知识为“复制链接”，站点项目为“复制项目链接”，更新动态为“复制摘要”；“打开目录”用于打开本机已存在的 Demo、仓库或模型目录；“打开链接”按类型打开仓库、模型页、来源或原文。
- 菜单 `菜单 ▾ → 一键传播`：选中目标方案后点击一次，自动截取当前窗口、复制传播文案并打开官网分享页；目标用户打开分享页即可看实机截图、官网实时运营信息，并一键打开网站、下载 Z-Studio 或打开项目地址。
- 菜单 `菜单 ▾ → 项目接入向导…`（2.7）：点击打开向导，工程名、工程目录、开源仓库目录三步填写；可从右侧“本机已下载仓库”点选，也可手动点“浏览”选择目录。点击“一键接入 →”后进入后台任务，成功即弹出结果页，告知“已接入，现在可以用仓库代码了”，提供“打开工程目录 / 复制 uses 示例 / 再接入一个仓库 / 完成”；移动工程或仓库后重跑向导即可刷新相对引用。需要本机具备 `pmmake`（安装版已内嵌，也可用 `--pmmake` 指定）。
- 菜单 `菜单 ▾ → 同步站点数据`（或工具条“刷新”）会通过 WinHTTP 拉取最新站点项目与更新动态，完成后刷新统计与列表并尽量保留当前选中项。
- 下载、构建、定位与启动都在后台线程执行；任务卡显示多阶段步骤、当前阶段脉冲、详情、耗时、实时速率、预计剩余时间、进度条和取消按钮，完成后自动刷新本机状态。
- “设置”打开窗口内自绘设置层，可修改本机路径与工具路径；解析优先级为命令行参数高于环境变量，高于设置文件，高于默认目录。设置层下方实时显示 Python、C++、ModelScope 状态，“准备模型环境”按钮在后台创建托管 ModelScope 虚拟环境。
- 默认目录：仓库 `%LOCALAPPDATA%\ZStudio\repos`，模型 `%LOCALAPPDATA%\ZStudio\models`，日志 `%LOCALAPPDATA%\ZStudio\logs`，托管工具 `%LOCALAPPDATA%\ZStudio\tools\modelscope-venv`。
- Python 环境：仓库内出现 `requirements.txt`、`pyproject.toml` 或 `setup.py` 时，一键运行 Demo / 构建仓库会在后台创建 `.venv` 并安装依赖，不改动系统 Python；模型下载缺失 CLI 时自动用基础 Python 创建托管 ModelScope 环境。
- 环境变量：`ZSTUDIO_DEMO_ROOT`、`ZSTUDIO_INSTALL_ROOT`、`ZSTUDIO_MODELS_ROOT`、`ZSTUDIO_KNOWLEDGE_ROOT`、`ZSTUDIO_PMMAKE`、`ZSTUDIO_MODELSCOPE`、`ZSTUDIO_PYTHON`、`ZSTUDIO_TOOLS`。

### 本机精选 Demo 相对路径

目录数据使用相对路径，Demo 根目录由使用者自行选择：

- 文字转语音 / TTS-LF：`TTSPascal_Demo/Binary/_1501_TTS_LF_Studio.exe`，需要先启动本地 TTS 服务。
- 语音转文字 / zASR-SenseVoice：`zASRPascal_Demo/Binary/_1703_ZASR_SenseVoice_LCL.exe`，需要先启动本地 ASR 服务。
- 图片描述 / zCaption Studio：`CaptionPascal_Demo/Binary/_1504_zCaption_Studio.exe`，需要先启动本地 Caption 服务。
- 图表报表 / Z-Chart：`Chart_Demo/binary/_280_Chart_Overview.exe`，可直接启动。
- 视觉测量 / zAnalysis：`Industry_Demo/Binary/_298_Industry_VisionGauge.exe`，可直接启动。
- 媒体推流 / Z-MediaKit：`mediakit_Demo/binary/_181_MediaKit_StreamLab.exe`，可直接启动。

## 命令行（纯控制台版 zstudio-cli.exe）

Z-Studio 2.10 同时提供桌面 GUI（`bin/ZStudio.exe`）与**纯命令行**（`bin/zstudio-cli.exe`）两个同版本入口。命令行入口用 Lazarus + FPC 编写，工程目标是 `kind=console / apptype=console`，不依赖 LCL、Forms 或任何 `.lfm` 窗体，无窗口、无弹窗，全部命令输出机器可读 JSON（推荐 `--out=<file>`）；与桌面版共享同一套 `ZStudio.Cli` 命令实现和 SQLite 数据库。完整命令、JSON 字段、退出码与排障见 [docs/CLI_GUIDE.md](docs/CLI_GUIDE.md)。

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
bin/zstudio-cli.exe --run-repo zExpression --install-root="<ReposDir>" --out=runrepo.json
bin/zstudio-cli.exe --download-model PassByYou888/tts-lf-kokoro --models-root="<ModelsDir>" --out=model.json
bin/zstudio-cli.exe --download-bundle zTTS-Kokoro --source=gitee --install-root="<ReposDir>" --models-root="<ModelsDir>" --out=bundle.json
bin/zstudio-cli.exe --deps --out=deps.json
bin/zstudio-cli.exe --download-dep lingo-windows-x64 --dest="<DepsDir>" --source=github --out=dep.json
bin/zstudio-cli.exe --download-url "https://example.com/tool.zip|https://mirror.example.com/tool.zip" --dest="<DepsDir>" --out=url.json
bin/zstudio-cli.exe --project-env "<ProjectDir>" --python-version=3.12 --torch-variant=cu121 --with-torch --out=project-env.json
bin/zstudio-cli.exe --integrate-project "<RepoDirOrId>" --project-name "MyApp" --project-dir "<ProjectDir>" --pmmake="<pmmake.exe>" --out=integrate.json
bin/zstudio-cli.exe --import-kb="<MarkdownDir>" --out=import.json
bin/zstudio-cli.exe --sync-site --site-base=https://zpascal.net --out=sync.json
bin/zstudio-cli.exe --run-demo tts-studio --out=rundemo.json
bin/zstudio-cli.exe --mcp                                  # MCP stdio，供 Z-AgentHub / AI 客户端调用
bin/zstudio-cli.exe --mcp-http --mcp-port=18765 --mcp-host=127.0.0.1 --mcp-token=<token>
bin/zstudio-cli.exe --version
```

- 18 个主命令：`--check`、`--check-env`、`--prepare-env`、`--probe-pip`、`--project-env`、`--list`、`--search`、`--import-kb`、`--sync-site`、`--launch`、`--download-repo`、`--run-repo`、`--download-model`、`--download-bundle`、`--deps`、`--download-dep`、`--download-url`、`--integrate-project`。
- 退出码：`0` 成功；`1` 业务/自检失败；`2` 参数错误或未知 Demo/仓库、以及纯 CLI 不支持 `--gui` / `--smoke`（返回 `unsupported_mode`）；`3` 仅 `--launch` 本机找不到 Demo 可执行文件。
- 不启动界面的自检请用 `--check`；桌面 GUI 截图冒烟仍用 `bin/ZStudio.exe --smoke --pmmake=<pmmake.exe> --shot-dir=<dir> --out=<json>`。
- 自动验收：`python tools/verify_cli.py`（检查 console 子系统、无 LCL/lpi 绑定、JSON 契约、退出码与隔离数据库 `--check`/`--list`/`--search`/`--deps` 等）。

## 验证状态与边界（2.12 实机）

- 已验证环境：Windows，Lazarus 4.8，FPC 3.2.2；`pmmake pmmake.pms --build --mode=Release --rebuild` 构建 GUI + CLI 两个目标通过，0 warnings、0 failures。
- 已验证数据（2.12）：`ZStudio.exe --smoke` 实机同步公开 bootstrap 后返回 `docs/smoke212.json` 的 `ok=true, errors=[]`，仓库 81、Demo 935、模型 120、知识 110、在线截图索引 1588、项目 35、动态 60；截图落在 `docs/screenshots/`（含 AI 助手 / MCP 弹窗）。
- 已验证 MCP 与 Z-AgentHub（2.12）：stdio 与 HTTP 协议测试通过；安装版用随包 Python 运行 `hub_server.py --check` 返回 `ok=true` 且运行期注册 18 个 `mcp__zstudio__*` 工具；`zstudio_status`、`zstudio_search` 调用成功。
- 已验证安装包（2.12）：`dist/ZStudio-Setup-2.12.0.exe` 52,648,222 字节，SHA-256 `2203d35feace0cae5a3aec4a65d7fa8e851ffd0c1d1093c432c440ba51654f4d`；静默安装到干净目录后 CLI 版本为 2.12.0，`agenthub/z_agenthub.json` 自动生成，`hub_server.py --check` 通过，安装版 `ZStudio.exe --smoke` 通过，快捷方式齐全。
- 历史验证（2.11）：网站数据驱动、启动同步、截图在线化、安装包 48,199,861 字节（SHA-256 `ad12c56d091ecacc3910d3ffd163c28a35848f5428d36532abdf0add4fd3a273`）通过。
- 未验证/边界：未在 macOS / Linux 实跑，未做 Delphi 兼容构建；Z-AgentHub 预置配置不绑定云模型密钥，需要本机 OpenAI 兼容模型端点（如 LM Studio）或用户在 Z-AgentHub 设置中填写 provider/model；不自动安装 Visual Studio / CMake / MinGW 等 C++ 编译工具链；不做自动更新。

## 验证状态与边界（命令行 2.10 历史）

- 已验证环境：Windows，Lazarus 4.8，FPC 3.2.2；`pmmake.pms` 生成 `.lpi` 后 Release 构建通过，0 warnings、0 failures。
- 已验证数据：`--check` 返回仓库 81、Demo 935、模型 77、知识 95、站点项目 21、更新动态 43、精选 Demo 6、精选截图 6，`version=2.6.0`，全部通过。
- 已验证在线同步：`--sync-site` 在全新临时库与 Schema 2 旧库上均同步成功，旧库原地迁移到 Schema 3 并保留本机数据；同步结果与站点公开数据一致，均为 21 个项目、43 条更新。
- 已验证界面与传播（2.6）：`--smoke` 退出码 0，默认列表显示 300 条，演示分类搜索“语音”命中 11 条，Demo / 模型 / 知识 / 站点项目 / 更新动态 / 设置页全部打开，`theme_toggled=true`、`run_hint_ok=true`、`bundle_model_hint=true`、`source_toggled=true`、`share_ok=true`、`share_remote=true`，生成 10 张 1280×860 真实自绘界面截图（含深色 / 浅色主界面、浅色设置页与多阶段任务卡样例）；`ok=true`、`errors=[]`。
- 已验证下载与安装（2.6）：使用内嵌 Git 实测从 Gitee 克隆 `zCore`（4.2 秒）；模拟 GitHub 地址不可达时自动清理失败目录并回退 Gitee 克隆 `zTTS-Kokoro` 成功（5.7 秒）；使用内嵌 7-Zip / curl 与 ModelScope 下载 `PassByYou888/tts-lf-kokoro --include=*.json` 成功并写入 `.zstudio-ready`；`--download-bundle zTTS-Kokoro --source=gitee` 一次完成仓库与配套模型下载；在隔离 `LOCALAPPDATA` 与最小 PATH 下，自动用内嵌 Python 3.12 创建 venv、安装 ModelScope 成功（84.7 秒），并用安装版再次下载模型成功。安装包 `ZStudio-Setup-2.8.0.exe` 47,687,440 字节，SHA256 `ecef593f06a84e56c1d6eeb4c3dd314f7bceef73e500ac4f803ff2aaf071f19a`，静默安装 19.2 秒，安装后 `--check` 自动识别 exe 同目录 `tools` 下的 git / curl / 7z / python / pmmake。
- 历史验证（2.5）：一键传播实测通过，发布版曾通过 `https://zpascal.net/download/ZStudio.exe` 提供 2.5 便携 exe；2.6 起官方下载改为安装包 `https://zpascal.net/download/ZStudio-Setup-2.8.0.exe`。
- 已验证运行环境（2.3）：`--check-env` 检测到 Python、git、cmake、g++、clang++、MSVC `cl.exe`、MSBuild、mingw32-make、系统 ModelScope 与托管 ModelScope；`--prepare-env` 在 Python 探针仓库创建 `.venv` 并成功安装 `six==1.16.0`（二次运行命中指纹缓存）；在 CMake 探针仓库用 Visual Studio 17 2022 生成器构建并产出可运行 exe；清空系统 `modelscope` 后可自动创建托管 venv、安装 `modelscope 1.40.3` 与 `modelscope-hub 0.7.3`，并通过托管环境成功执行 `--download-model Qwen/Qwen2.5-0.5B-Instruct --include=config.json`。
- 已验证执行链：`--download-repo Z-Opus` 下载成功；`--run-repo zExpression` 真实下载并构建 10 个项目（9 个 lpi 加 1 个 dproj）全部成功；`--download-model PassByYou888/tts-lf-kokoro --include README.md` 下载成功；`--launch chart-overview` 启动成功且进程存活；`--import-kb` 导入本地 Markdown 后检索命中（以上执行链在 2.0 验收中实测；2.1 未改动引擎实现，2.2 增加进度快照、进度扫描与取消控制，2.3 在构建与模型下载前增加环境准备，不改变既有命令参数）。
- 未验证平台：未在 macOS / Linux 实跑，未做 Delphi 兼容构建；当前只承诺已实测的 Windows LCL 路径。
- 未包含能力：不自动安装 Visual Studio / CMake / MinGW 等 C++ 编译工具链，也不自动启动 TTS / ASR / Caption 本地模型服务；不做自动更新。
- 真实边界：基础下载工具与 Python / venv / pip 已随安装包提供，C++ 构建仍依赖本机已有可用的 CMake / Visual Studio 或 MinGW 工具链；首次创建 ModelScope 托管环境需要联网安装 `modelscope` 包；模型下载依赖网络与 ModelScope 登录态（私有仓需要相应权限）；设置页可手动指定 `python.exe` 或使用 `--python` 覆盖内嵌 Python；站点同步依赖网络与 zpascal.net 公开 API，离线时仍可使用数据库已有内容。
- 本项目是开源桌面启动器与公开数据种子，不包含各仓库完整实现与模型权重；Demo 细节以各自 GitHub 仓库的 README 与许可证为准。

## 许可证

MIT 许可证，详见根目录 [LICENSE](LICENSE)。按“现状”提供，无明示或暗示担保。

## Z 系工具体系与仓库互链

- 工具体系底座：Z-AgentHub（含 Z-AgentHub RAG 信息支持子系统）。
- 依赖 Z-AgentHub 的工具：Z-AgentHub RAG、Z-AgentChat、ZSearch Studio、zWiki-LF。
- 层级关系：Z-AgentChat 是最高层应用；其下为中间层 ZSearch Studio；底座为 Z-AgentHub（含 RAG）。
- 检索链路：Z-AgentChat 触发搜索时，把搜索请求转给 ZSearch Studio；ZSearch Studio 按当前环境决定是否检索 zWiki-LF，并同时把查询转给 Z-AgentHub RAG。
- 本仓库定位：本仓库是 Z 系工具体系中的总入口桌面工作台，与检索链上的 Z-AgentChat、ZSearch Studio、zWiki-LF 通过 Z-AgentHub 关联。

### 其他 Z 系工具仓库

- Z-AgentHub（含 RAG）：https://github.com/PassByYou888/Z-AgentHub
- Z-AgentChat：https://github.com/PassByYou888/Z-AgentChat
- ZSearch Studio：https://github.com/PassByYou888/ZSearch-Studio
- Z-MediaStudio：https://github.com/PassByYou888/Z-MediaStudio
- Z.ImLang Studio：https://github.com/PassByYou888/Z-ImLang
- zCaption Studio（zCaption-LF）：https://github.com/PassByYou888/zCaption-LF
- zWiki-LF：https://github.com/PassByYou888/zWiki-LF
- zFileTunnel-LF：https://github.com/PassByYou888/zFileTunnel-LF
- Z-Snap：https://github.com/PassByYou888/Z-Snap
- zSDCPP-LF（zSDStudio）：https://github.com/PassByYou888/zSDCPP-LF
- zShell（远程执行工作室）：https://github.com/PassByYou888/zShell

## 技术体系与代码量

- 语言与框架：Pascal（Lazarus + FPC，LCL），SQLite 动态库，WinHTTP 动态库，GDI+ 自绘渲染，Python 3 数据采集与同步编译脚本。
- 界面层：单 `TForm` 全自绘（`zstudio.gdiplus.pas` + `zstudio.render.pas`），不创建标准 LCL 可视控件，无 `.lfm` 文件；正文 16 px（约 12 pt）；按 Z 系 UI 红线以自绘例外方式实现，理由见 [docs/UI_DESIGN.md](docs/UI_DESIGN.md)。
- 工程层：`pmmake.pms` 生成 `src/zstudio.lpi`，Release 模式真实编译；不手写绝对路径。
- 数据层：SQLite Schema 3 种子库 3,575,808 字节，外加 7 份公开种子 JSON；6 张真实 Demo 截图资产。
- 测试层：`--check`、`--list`、`--search`、`--launch`、`--download-repo`、`--run-repo`、`--download-model`、`--import-kb`、`--sync-site`、`--smoke` 与自动界面截图断言。
- 代码规模：Pascal 单元 10 个合计约 10,273 行，主程序入口 `zstudio.lpr` 约 1,156 行；无 `.lfm` 窗体文件；Python 维护脚本 3 个合计约 1,432 行。以上为当前仓库文本统计，随数据体系与执行引擎扩展会继续增长。

## 界面截图

主界面：数据库统计、搜索与筛选栏、统一结果列表、Demo 详情与操作区。

![Z-Studio 主界面](docs/screenshots/zstudio_main.png)

搜索“语音”并筛选演示分类：命中 11 个演示条目，右侧显示真实截图与详情。

![Z-Studio 搜索筛选](docs/screenshots/zstudio_filtered.png)

Demo 详情：Z-Chart Overview 的真实截图、问题、场景、输入输出、依赖、仓库路径与运行按钮。

![Z-Studio Demo 详情](docs/screenshots/zstudio_detail.png)

模型详情：77 个 ModelScope 模型统一检索，含任务、可见性、许可、下载量与下载命令。

![Z-Studio 模型详情](docs/screenshots/zstudio_models.png)

知识详情：95 条公开知识可检索阅读，支持复制正文与本机 Markdown 导入。

![Z-Studio 知识详情](docs/screenshots/zstudio_knowledge.png)

站点项目详情：21 个站点项目统一检索，右侧展示项目页、仓库、语言、星标、最近推送时间与打开入口。

![Z-Studio 站点项目](docs/screenshots/zstudio_site.png)

设置与环境诊断：可配置 7 项本机路径，实时显示 Python、C++、ModelScope 状态，并提供一键“准备模型环境”。

![Z-Studio 设置与环境诊断](docs/screenshots/zstudio_settings.png)

浅色主题主界面：头部“深色 / 浅色”分段胶囊一键换肤，列表仍按就绪度分级。

![Z-Studio 浅色主题](docs/screenshots/zstudio_light.png)

浅色设置页与环境诊断：保持三行环境状态与“准备模型环境”入口。

![Z-Studio 浅色设置页](docs/screenshots/zstudio_settings_light.png)

多阶段任务卡：以“TTS-LF Voice Studio”下载模型阶段为例，展示步骤节点、实时速率、剩余时间与流光进度条。

![Z-Studio 多阶段任务卡](docs/screenshots/zstudio_task.png)

用户项目接入向导（2.7）：填写工程名、工程目录与本机已下载仓库，右侧点选本机仓库，一键接入由 PascalMake 完成生成与校验。

![Z-Studio 项目接入向导](docs/screenshots/zstudio_integrate_wizard.png)

项目接入结果页（2.7）：明确提示“已接入，现在可以用仓库代码了”，列出工程、引用仓库、相对 `unitpath`、生成文件与 `uses` 示例。

![Z-Studio 项目接入结果](docs/screenshots/zstudio_integrate_result.png)

项目接入向导（浅色主题 2.7）。

![Z-Studio 项目接入向导浅色](docs/screenshots/zstudio_integrate_wizard_light.png)

项目接入结果页（浅色主题 2.7）。

![Z-Studio 项目接入结果浅色](docs/screenshots/zstudio_integrate_result_light.png)

以上截图由 `--smoke` 流程从真实运行窗口采集；`docs/promo/` 下另存 5 张由真实实机截图合成的推广素材（主视觉、六大 Demo 合集、项目接入、浅色换肤、分享卡片），用于官网图库与传播。

## 授权与法律风险自评清单

> 本清单为工程自评，不构成法律意见，也不构成权利无瑕疵担保；使用或分发前请阅读根 `LICENSE`、`THIRD_PARTY_NOTICES.md` 与 `LICENSES/`。

- **根许可**：MIT（见根目录 `LICENSE`）；第三方组件（如有）保留其原许可。
- **源码再分发**：保留根 `LICENSE`、版权声明、源文件头归属与第三方许可提示；修改第三方文件须保留原声明并注明修改。
- **二进制与模型分发**：随包附带本仓库的许可与第三方声明；若 Release 附件包含第三方库/模型，按上游要求附带其许可全文与归属。
- **商业/闭源分发**：可保留版权与许可声明后使用原创部分；如包含 GPL/LGPL/专有第三方文件，须先逐项核对其义务并替换或取得授权。
- **专利与标准**：如涉及编解码、算法、模型或行业标准，仓库许可不授予专利许可，商业分发前自行做 FTO/专利评估。
- **无担保**：软件按“现状”提供，不附带适销性、特定用途适用性或不侵权担保，使用风险自担。
- **结论**：如不能接受上述任一残余风险，请先替换相关组件、取得授权或停止使用/分发。

## 关于作者

老张（QQ: 600585）

- GitHub 主页：[https://github.com/PassByYou888](https://github.com/PassByYou888)
- 正式网站（唯一主入口）：[https://zpascal.net](https://zpascal.net)
- 初衷：把多而散的真实技术能力收进一个数据库驱动、可搜索、可执行、可扩展的统一入口；欢迎 Issue 与 Pull Request。
- 采用前请自行在本机完成编译与 Demo 运行验证；项目从 2026 年开始维护。

<!-- ZMODELS:START -->
## 可用大模型（ModelScope PassByYou888）

本项目的本地大模型由 [PassByYou888](https://www.modelscope.cn/organization/PassByYou888) 托管在 ModelScope，共 40 个适用模型；每个模型在本项目中的作用、原始发源地（上游）、许可与下载命令见 [MODELS.md](MODELS.md)，网站存档见 [zpascal.net/models.html](https://zpascal.net/models.html)。

适用模型：`qwen3.5-9b-gguf`、`qwen3-vl-4b-instruct-gguf`、`qwen3-vl-8b-instruct-gguf`、`nomic-embed-text-v1.5-gguf`、`bge-m3-gguf`、`bge-reranker-v2-m3-gguf`、`bge-large-zh-v1.5-gguf`、`qwen3-embedding-0.6b-gguf`、`chinese-clip-vit-base-patch16`、`qwen3-0.6b-gguf`、`qwen2.5-vl-3b-instruct-gguf`、`pp-ocrv5-mobile-onnx`、`qwen2.5-coder-7b-instruct-gguf`、`qwen3-reranker-0.6b-gguf`、`moss-tts-nano-100m`、`vibevoice-1.5b`、`moss-ttsd-v0.5`、`dolphin-cn-dialect-base`、`dolphin-small`、`tele-speech-asr1.0-base`、`seaco-paraformer-large`、`belle-whisper-large-v3-turbo-zh-ct2`、`m2m100-418m-ct2-int8`、`m2m100-1.2b-ct2-int8`、`opus-mt-ja-zh-ct2-int8`、`opus-mt-zh-ja-ct2`、`opus-mt-zh-de-ct2`、`opus-mt-de-zh-ct2`、`glm-asr-nano-2512`、`step-audio-tts-3b`、`dolphin-cn-dialect-small`、`chinese-wav2vec2-base`、`speech-eres2netv2-sv-zh-cn-16k`、`speech-campplus-speaker-diarization-common`、`tele-speech-asr1.0-large-kespeech`、`opus-mt-zh-vi-ct2-int8`、`opus-mt-zh-it-ct2-int8`、`opus-mt-zh-nl-ct2-int8`、`opus-mt-zh-uk-ct2-int8`、`opus-mt-tc-bible-big-zhx-multi5-ct2-int8`
<!-- ZMODELS:END -->
