# Z-Studio 2.2

> 中文版：[README.md](README.md) | English version: [README_en.md](README_en.md)

**一个用 Lazarus + FPC（LCL）编写的 Windows 桌面本地体验启动器：内置 SQLite 数据库，统一检索并驱动 Z 系开源仓库、Demo、ModelScope 模型、知识条目，以及 zpascal.net 的站点项目与更新动态；支持一键下载仓库、一键下载模型、一键运行 Demo、知识查询、本机 Markdown 知识导入与站点数据在线同步。2.2 带来全自绘深色界面、后台任务进度条与可取消下载。MIT 许可证。**

## 这个工具解决什么问题

- Z 系项目、Demo、模型、知识条目与站点动态数量多、入口分散；Z-Studio 用自有 SQLite 数据库把它们收进一个可搜索、可筛选、可执行的本机入口。
- 条目不再写死在界面里：种子库 `data/zstudio.db` 与种子 JSON `data/seed/` 是数据源，程序本身以数据库驱动；以后扩展主要维护数据体系。
- 每个条目都有明确的下一步动作：Demo 可一键运行（本机找不到可执行文件时自动下载仓库、定位或构建），仓库可一键下载或构建，模型可调用 ModelScope CLI 下载，知识可阅读与复制正文，站点项目可打开项目页或仓库，更新动态可打开原文。
- 站点最新项目与更新动态已进入同一数据库与搜索索引；桌面端可通过 WinHTTP 在线同步，也可由维护脚本抓取后重建种子库。
- 公开种子库只保存公开安全内容与相对路径；本机路径、任务日志与导入内容写入用户目录 `%LOCALAPPDATA%\ZStudio\`。

## 2.2 能力范围

- 数据库：SQLite Schema 3，默认从种子库复制到 `%LOCALAPPDATA%\ZStudio\zstudio.db`；已有 Schema 2 本机库打开时原地迁移到 Schema 3，保留本机状态与导入知识；Windows 使用系统自带的 `winsqlite3.dll`，缺失时回退 `sqlite3.dll`。
- 公开数据规模：仓库 81 个、Demo 935 个、ModelScope 模型 77 个、公开知识 95 条、站点项目 21 个、更新动态 43 条；其中 6 个精选 Demo 附带来自真实运行界面的截图。
- 数据表：`repos`、`demos`、`models`、`knowledge`、`site_projects`、`site_updates`、`search_index`、`local_state`、`jobs`、`meta`；检索采用统一搜索索引加多词 AND 的子串匹配，对中文稳定；检索结果统一带 `url` 字段。
- 主界面：深色 Aurora 自绘界面，包含品牌区、6 个 KPI 统计卡、搜索框、7 个类型筛选 chip、分类下拉、发现列表、结构化详情卡、底部状态栏、设置弹层与 Toast；不使用标准 LCL 可视控件，详见 [docs/UI_DESIGN.md](docs/UI_DESIGN.md)。
- 后台任务与进度：下载、构建、启动均在后台线程执行，界面不卡顿；任务中心显示阶段、详情、耗时、百分比与渐变进度条，支持安全取消（模型下载保留已下载分片以便续传）。
- 站点同步：主界面“同步站点”按钮与命令行 `--sync-site` 通过 Windows 自带 `winhttp.dll` 拉取 `https://zpascal.net/api/site/projects.json` 与 `updates.json`，在一个事务内替换站点项目与更新动态并刷新搜索索引；`tools/sync_site.py` 可在维护时抓取到 `data/seed/`。
- 演示 Demo：一键运行本机已有可执行文件；缺失时后台任务下载仓库并在本机 Demo 根、已下载仓库目录中查找，必要时调用 `pmmake` 构建。
- 开源仓库：一键下载或更新，优先 `git clone --depth 1`，失败时回退 GitHub / Gitee ZIP 下载与解压；有 `pmmake.pms` 时可执行 Release 构建；有代表 Demo 时可运行代表 Demo。
- ModelScope 模型：按 `owner/name` 一键下载到本机模型目录，支持 `--include` 过滤；私有仓提示需要本机 ModelScope 登录态。
- 知识：内置 12 篇使用指南、每个有代码仓库的摘要页与模型任务清单；支持导入用户本地 Markdown 目录到本机数据库副本，不影响公开种子库。
- 设置：点击右上角设置按钮打开窗口内自绘设置层，可配置 Demo 根目录、仓库下载目录、模型目录、本地知识目录、`pmmake` 与 `modelscope` 路径，保存到 `%LOCALAPPDATA%\ZStudio\settings.ini`。
- 命令行：`--check`、`--list`、`--search`、`--launch`、`--download-repo`、`--run-repo`、`--download-model`、`--import-kb`、`--sync-site`、`--smoke`，全部输出机器可读 JSON（推荐 `--out=<file>`）。

## 仓库结构

- `src/` — Lazarus/FPC 源码；界面全部由自绘渲染层绘制，不包含 `.lfm` 窗体设计文件；`zstudio.lpi` 由 `pmmake.pms` 生成。
- `src/zstudio.db.pas` — SQLite 动态加载与查询封装。
- `src/zstudio.store.pas` — 数据库检索、详情读取、站点数据替换、本机状态、任务记录与知识导入。
- `src/zstudio.online.pas` — 基于 WinHTTP 的站点项目与更新动态抓取单元。
- `src/zstudio.engine.pas` — 仓库下载、模型下载、构建、Demo 定位/启动与后台任务线程，含进度快照与取消控制。
- `src/zstudio.gdiplus.pas` — GDI+ 扁平 API 声明（Graphics / Brush / Pen / Path / Font / StringFormat / Image）。
- `src/zstudio.render.pas` — `TZSurface` 双缓冲抗锯齿矢量渲染层（渐变、圆角、文本排版、图片、滚动裁剪）。
- `src/zstudio.main.pas` — 单 `TForm` 全自绘主界面：Header、检索、列表、详情、任务中心、设置层与 Toast。
- `data/zstudio.db` — 可直接分发的 SQLite Schema 3 公开种子数据库。
- `data/seed/` — `repos.json`、`demos.json`、`models.json`、`knowledge.json`，以及站点同步种子 `site_projects.json`、`site_updates.json`、`site_meta.json`。
- `tools/collect_assets.py` — 从知识库、本机仓库、Demo 目录与 ModelScope CLI 采集脱敏种子 JSON 的维护脚本。
- `tools/sync_site.py` — 从 zpascal.net 站点 API 抓取站点项目与更新动态，写入 `data/seed/`。
- `tools/build_db.py` — 把种子 JSON 编译为 `data/zstudio.db` 的构建脚本。
- `assets/` — 6 张来自真实运行界面的 Demo 截图。
- `docs/` — 使用说明、验收记录、界面设计说明（自绘例外理由）与 Z-Studio 自身 6 张界面截图。
- `pmmake.pms` — PascalMake 工程定义，用于生成与矫正 Lazarus 工程并执行真实编译。
- `LICENSE` — MIT 许可证；`.gitignore` 排除构建输出、临时单元、日志与本地配置。

## 构建

需要 PascalMake、Lazarus 与 FPC 工具链。工程文件由 `pmmake.pms` 生成，不手工维护绝对路径。

```powershell
pmmake pmmake.pms --dry-run
pmmake pmmake.pms
pmmake pmmake.pms --build --mode=Release
```

生成物为 `bin/ZStudio.exe`。界面全部由 `zstudio.render` 自绘，没有 `.lfm` 窗体设计文件；修改界面代码后直接重新执行 Release 构建即可。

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

```powershell
bin/ZStudio.exe
```

首次启动会把 `data/zstudio.db` 复制到 `%LOCALAPPDATA%\ZStudio\zstudio.db`；之后所有本机状态、导入知识与任务日志写入用户目录。清除该文件或传入 `--reset-db` 可重新从种子库初始化。已有 Schema 2 本机库打开时会原地迁移到 Schema 3，保留本机状态与导入知识。

主界面操作：

- 搜索框实时检索，支持多个关键词 AND 匹配；类型和分类可叠加。搜索“语音”可同时命中 Demo、仓库、模型、知识、站点项目与动态；支持 Ctrl+F 聚焦、Esc 清空、Enter 应用。
- 选中结果后，右侧展示结构化详情与针对类型的主按钮：Demo 为“一键运行”，仓库为“一键下载仓库 / 更新仓库”，模型为“一键下载模型”，知识为“复制正文”，站点项目为“打开项目页”，更新动态为“打开原文”。
- 次级按钮随类型变化：Demo 为“仅下载仓库”，仓库为“运行代表 Demo”，模型为“复制命令”，知识为“复制链接”，站点项目为“复制项目链接”，更新动态为“复制摘要”；“打开目录”用于打开本机已存在的 Demo、仓库或模型目录；“打开链接”按类型打开仓库、模型页、来源或原文。
- 顶部“同步站点”按钮会通过 WinHTTP 拉取最新站点项目与更新动态，完成后刷新统计、分类与列表并尽量保留当前选中项。
- 下载、构建、定位与启动都在后台线程执行；任务中心显示阶段、详情、耗时、百分比、进度条和取消按钮，完成后自动刷新本机状态。
- “设置”打开窗口内自绘设置层，可修改本机路径；解析优先级为命令行参数高于环境变量，高于设置文件，高于默认目录。
- 默认目录：仓库 `%LOCALAPPDATA%\ZStudio\repos`，模型 `%LOCALAPPDATA%\ZStudio\models`，日志 `%LOCALAPPDATA%\ZStudio\logs`。
- 环境变量：`ZSTUDIO_DEMO_ROOT`、`ZSTUDIO_INSTALL_ROOT`、`ZSTUDIO_MODELS_ROOT`、`ZSTUDIO_KNOWLEDGE_ROOT`、`ZSTUDIO_PMMAKE`、`ZSTUDIO_MODELSCOPE`。

### 本机精选 Demo 相对路径

目录数据使用相对路径，Demo 根目录由使用者自行选择：

- 文字转语音 / TTS-LF：`TTSPascal_Demo/Binary/_1501_TTS_LF_Studio.exe`，需要先启动本地 TTS 服务。
- 语音转文字 / zASR-SenseVoice：`zASRPascal_Demo/Binary/_1703_ZASR_SenseVoice_LCL.exe`，需要先启动本地 ASR 服务。
- 图片描述 / zCaption Studio：`CaptionPascal_Demo/Binary/_1504_zCaption_Studio.exe`，需要先启动本地 Caption 服务。
- 图表报表 / Z-Chart：`Chart_Demo/binary/_280_Chart_Overview.exe`，可直接启动。
- 视觉测量 / zAnalysis：`Industry_Demo/Binary/_298_Industry_VisionGauge.exe`，可直接启动。
- 媒体推流 / Z-MediaKit：`mediakit_Demo/binary/_181_MediaKit_StreamLab.exe`，可直接启动。

## 命令行

```powershell
bin/ZStudio.exe --check --out=check.json
bin/ZStudio.exe --list --kind=repo --limit=20 --out=repos.json
bin/ZStudio.exe --search "语音" --out=search.json
bin/ZStudio.exe --launch chart-overview --demo-root="<DemoRoot>" --out=launch.json
bin/ZStudio.exe --download-repo Z-Opus --install-root="<ReposDir>" --out=repo.json
bin/ZStudio.exe --run-repo zExpression --install-root="<ReposDir>" --out=runrepo.json
bin/ZStudio.exe --download-model PassByYou888/tts-lf-kokoro --models-root="<ModelsDir>" --out=model.json
bin/ZStudio.exe --import-kb="<MarkdownDir>" --out=import.json
bin/ZStudio.exe --sync-site --site-base=https://zpascal.net --out=sync.json
bin/ZStudio.exe --smoke --demo-root="<DemoRoot>" --shot-dir=shots --out=smoke.json
bin/ZStudio.exe --version
```

- `--check`：检查数据库计数、Schema 版本、站点项目与更新动态数量、截图资产与本机工具；`ok=true` 退出码 0。
- `--list`：按 `--kind`、`--category` 列出数据库条目，支持 `--limit`。
- `--search <query>`：统一检索并返回命中条目，支持 `--kind`、`--category`；条目带 `url` 字段。
- `--launch <demo-id>`：启动本机已有 Demo 并返回 PID；Demo 不在数据库返回退出码 2，本机找不到可执行文件返回退出码 3。
- `--download-repo <repo-id>`：下载或更新开源仓库；`--force` 强制重新拉取。
- `--run-repo <repo-id>`：下载仓库；有代表 Demo 时调用运行闭环，没有代表 Demo 时下载并构建；`--no-build` 可关闭构建。
- `--download-model <owner/name>`：调用 ModelScope CLI 下载模型，支持 `--include=PATTERN` 过滤。
- `--import-kb`：把本机 Markdown 目录导入本机数据库；既可 `--import-kb=<dir>`，也可先用设置配置知识目录。
- `--sync-site`：通过 WinHTTP 在线同步站点项目与更新动态到本机数据库；`--site-base=<url>` 可覆盖默认站点地址 `https://zpascal.net`。
- `--smoke`：以 GUI 模式启动，验证计数、搜索“语音”筛出演示、精选 Demo 详情、模型详情、知识详情、站点项目详情、更新动态详情，并保存 6 张真实客户区截图；全部通过退出码 0。
- 通用参数：`--db=<file>`、`--seed-db=<file>`、`--reset-db`、`--demo-root=<dir>`、`--install-root=<dir>`、`--models-root=<dir>`、`--knowledge-root=<dir>`、`--pmmake=<file>`、`--modelscope=<file>`、`--site-base=<url>`、`--out=<file>`、`--shot-dir=<dir>`、`--version`、`--help`。
- Windows GUI 子系统下直接管道捕获 stdout 可能为空；脚本集成请始终使用 `--out=<file>`。

## 验证状态与边界

- 已验证环境：Windows，Lazarus 4.8，FPC 3.2.2；`pmmake.pms` 生成 `.lpi` 后 Release 构建通过，0 失败。
- 已验证数据：`--check` 返回仓库 81、Demo 935、模型 77、知识 95、站点项目 21、更新动态 43、精选 Demo 6、精选截图 6，全部通过。
- 已验证在线同步：`--sync-site` 在全新临时库与 Schema 2 旧库上均同步成功，旧库原地迁移到 Schema 3 并保留本机数据；同步结果与站点公开数据一致，均为 21 个项目、43 条更新。
- 已验证界面：2.2 的 `--smoke` 退出码 0，默认列表显示 300 条，演示分类搜索“语音”命中 11 条，Demo 详情、模型详情、知识详情、站点项目详情、更新动态详情均打开，生成 6 张 1280×860 真实自绘界面截图；`ok=true`、`errors=[]`。
- 已验证执行链：`--download-repo Z-Opus` 下载成功；`--run-repo zExpression` 真实下载并构建 10 个项目（9 个 lpi 加 1 个 dproj）全部成功；`--download-model PassByYou888/tts-lf-kokoro --include README.md` 下载成功；`--launch chart-overview` 启动成功且进程存活；`--import-kb` 导入本地 Markdown 后检索命中（以上执行链在 2.0 验收中实测；2.1 未改动引擎实现，2.2 仅增加进度快照、进度扫描与取消控制，不改变原有命令参数与执行路径）。
- 未验证平台：未在 macOS / Linux 实跑，未做 Delphi 兼容构建；当前只承诺已实测的 Windows LCL 路径。
- 未包含能力：不自动安装 git、pmmake、ModelScope CLI 或 Python 依赖；不自动启动 TTS / ASR / Caption 本地模型服务；不做自动更新与安装器。
- 真实边界：需要本地服务的 Demo 会在详情和登记状态中标记，Z-Studio 只负责唤起与提示；模型下载依赖本机 `modelscope` 登录态与网络；私有模型仓需要相应权限；站点同步依赖网络与 zpascal.net 公开 API，离线时仍可使用数据库已有内容。
- 本项目是开源桌面启动器与公开数据种子，不包含各仓库完整实现与模型权重；Demo 细节以各自 GitHub 仓库的 README 与许可证为准。

## 许可证

MIT 许可证，详见根目录 [LICENSE](LICENSE)。按“现状”提供，无明示或暗示担保。

## 技术体系与代码量

- 语言与框架：Pascal（Lazarus + FPC，LCL），SQLite 动态库，WinHTTP 动态库，GDI+ 自绘渲染，Python 3 数据采集与同步编译脚本。
- 界面层：单 `TForm` 全自绘（`zstudio.gdiplus.pas` + `zstudio.render.pas`），不创建标准 LCL 可视控件，无 `.lfm` 文件；正文 16 px（约 12 pt）；按 Z 系 UI 红线以自绘例外方式实现，理由见 [docs/UI_DESIGN.md](docs/UI_DESIGN.md)。
- 工程层：`pmmake.pms` 生成 `src/zstudio.lpi`，Release 模式真实编译；不手写绝对路径。
- 数据层：SQLite Schema 3 种子库 3,575,808 字节，外加 7 份公开种子 JSON；6 张真实 Demo 截图资产。
- 测试层：`--check`、`--list`、`--search`、`--launch`、`--download-repo`、`--run-repo`、`--download-model`、`--import-kb`、`--sync-site`、`--smoke` 与自动界面截图断言。
- 代码规模：Pascal 单元 9 个合计约 8,522 行，主程序入口 `zstudio.lpr` 约 929 行；无 `.lfm` 窗体文件；Python 维护脚本 3 个合计约 1,432 行。
- 以上规模为当前仓库文本统计，随数据体系与执行引擎扩展会继续增长。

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

以上 6 张截图均由 Z-Studio 的 `--smoke` 流程从真实运行窗口采集，不是设计稿或概念图；公开截图不包含本机盘符路径。

## 关于作者

老张（QQ: 600585）

- GitHub 主页：[https://github.com/PassByYou888](https://github.com/PassByYou888)
- 初衷：把多而散的真实技术能力收进一个数据库驱动、可搜索、可执行、可扩展的统一入口；欢迎 Issue 与 Pull Request。
- 采用前请自行在本机完成编译与 Demo 运行验证；项目从 2026 年开始维护。