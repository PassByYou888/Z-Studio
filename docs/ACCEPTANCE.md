# Z-Studio 2.4 验收记录

日期：2026-12-24

## 验收范围

本记录对应 Z-Studio 2.4 界面与交互修正版本。在 2.3 运行环境集成（Python / C++ / ModelScope 诊断与准备）基础上，仅完成四项明确要求的修正：

1. 优化标题“Z-Studio”旁版本与副标题小字体排版，版本改为 `v2.4` 胶囊，副标题加宽并提高对比度。
2. 新增深色与浅色两套完整主题，头部“深色 / 浅色”分段胶囊一键换肤，并持久化到 `%LOCALAPPDATA%\ZStudio\settings.ini` 的 `[ui] theme`。
3. Demo 主按钮固定显示“一键运行”，按钮旁明确提示“已就绪，可直接运行”或“需下载后才能运行”。
4. 左侧列表按本机就绪度分级：可直接运行的项目高亮，需要下载才能运行的项目低亮。

未增加其他新功能，未改动数据库结构、下载 / 构建 / 环境准备引擎与命令行参数；同步升级版本号、公开种子库元数据、文档、9 张真实界面截图并完成构建验收。

## 构建验收

- 执行：`pmmake.pms` 生成 `src/zstudio.lpi` 后执行 `pmmake pmmake.pms --build --mode=Release`。
- 结果：`projects=1 dproj=0 lpi=1 failed=0 warnings=0`，`builds=1 buildfailed=0`。
- Release 模式由 Lazarus 4.8 调用 FPC 3.2.2 真实编译，0 warnings、0 failures，生成 `bin/ZStudio.exe`（3,049,984 字节，约 3.05 MB）。
- 工程单元：`zstudio.lpr` 与 `zstudio.util`、`zstudio.db`、`zstudio.config`、`zstudio.env`、`zstudio.store`、`zstudio.online`、`zstudio.engine`、`zstudio.render`、`zstudio.gdiplus`、`zstudio.main` 一同编译。
- 版本统一：源码版本 `2.4.0`，`Application.Title` 和窗口内版本为 `2.4` / `Z-Studio 2.4`，HTTP 同步 UA 与 `tools/build_db.py` 元数据版本同步更新。

## 2.4 界面与交互验收

### 标题区排版

- Logo 保持 50 × 50；“Z-Studio”标题 27 px；原“2.3”纯文字改为 `v2.4` 胶囊（青绿描边，位于标题右侧）；副标题字号 12.5 → 13 px、宽度 314、对比度提高；KPI 小标签 12 → 12.5。
- 标题右侧新增“深色 / 浅色”分段切换胶囊；两段共用整块点击区域，立即重绘。
- 目检深色与浅色主界面：标题、`v2.4` 胶囊、副标题、六个 KPI 卡完整显示，无裁切或重叠。

### 深色 / 浅色主题

- 将原有硬编码深色配色重构为约 70 个主题调色板变量与核心色变量，由 `ApplyThemePalette(ALight)` 统一切换；覆盖 Header、Toolbar、List、Detail、Task、Status、Popup、Settings、Toast 全部绘制路径。
- 深色主题保留原有 Aurora 渐变视觉；浅色主题采用独立的浅蓝白底 `#F4F8FE` / `#E6EFFB`、白色卡片 `#FDFEFF`、深蓝灰文字 `#0F172A` 与青 / 紫 / 绿 / 琥珀语义色，并非简单反色。
- `zstudio.config.pas` 新增 `LoadThemePreference`（默认 `dark`，仅接受 `light`）与 `SaveThemePreference`（写 `[ui] theme`）。
- 构造器在普通模式下读取偏好；`--smoke` 模式强制深色且 `SetThemeLight(True, False)` 不写设置文件，避免污染用户偏好。
- 目检深色、浅色主界面与浅色设置页：对比度、按钮、输入框、弹层和状态栏均正常，浅色下正文清晰可读。

### Demo 一键运行提示

- `UpdateButtons` 对 Demo 始终设置主按钮文案 `一键运行`，按本机是否找到可执行文件设置提示：就绪为绿色“已就绪，可直接运行”，未就绪为琥珀色“需下载后才能运行”。
- Demo 详情右上状态改为“本机就绪” / “需下载后运行”；正文提示改为“需要先下载后运行；点‘一键运行’会自动下载仓库、准备环境并启动”。
- 未就绪时主按钮仍可点击，沿用既有 `LaunchOrQueueDemo` 后台下载、准备环境与构建启动闭环；不新增禁用态。
- 最小 1080 宽布局下操作栏五个元素（主按钮 122、提示槽 124、次按钮 102、打开目录 76、打开链接 81，间距 8）总宽 537，完整容纳于详情内宽；目检“已就绪，可直接运行”与“需下载后才能运行”均完整显示，无省略截断。

### 列表就绪分级

- 新增 `ItemReadyCached`（按 `Kind|Id` 缓存本机可执行文件 / 仓库目录 / 模型目录状态）与 `RowToneFor`。
- `Tone 0`：Demo 本机已有可执行文件，可直接运行 → 高亮（更亮青色浅底、青色描边、亮色标题与图标、绿色“可运行”徽章）。
- `Tone 1`：Demo 本机无 exe → 低亮（低对比灰底、去饱和暗文字、较暗图标、降透明琥珀“需下载”徽章）。
- `Tone 2`：知识 / 站点项目 / 更新动态，以及已下载的仓库 / 模型 → 正常显示。
- 选中行保留选中渐变与描边，文字与图标亮度仍体现就绪度。
- 就绪探针目检：前两行 Demo 高亮并显示绿色“可运行”徽章，后续未就绪行低亮；选中行提示完整显示“已就绪，可直接运行”。

## 数据库与自检验收

- 通过 `tools/build_db.py` 重建公开种子库 `data/zstudio.db`：SQLite Schema 3，3,575,808 字节，`app_version=2.4.0`，`schema_version=3`。
- 计数保持不变：`repos=81`、`demos=935`、`models=77`、`knowledge=95`、`site_projects=21`、`site_updates=43`；精选 Demo 6 个、精选截图 6 张。
- `--check` 结果：`ok=true`；`version=2.4.0`；`schema_version=3`；`seed_updated_at=2026-12-23`；六类计数 81 / 935 / 77 / 95 / 21 / 43；`curated_demo_count=6`、`curated_image_count=6`。
- `--reset-db` 在全新临时库上复验成功：以 `--db <temp.db> --reset-db` 初始化后 `ok=true`。

## GUI 冒烟与截图验收

### 正常场景（当前最终构建）

- 命令：`bin/ZStudio.exe --smoke --shot-dir=<Shots> --db <temp.db> --reset-db --out <smoke.json>`。
- 结果：`ok=true`；`repo_count=81`、`demo_count=935`、`model_count=77`、`knowledge_count=95`、`project_count=21`、`update_count=43`；`default_visible=300`；`search_voice_total=11`、`search_voice_visible=11`；`detail_opened=true`、`model_opened=true`、`knowledge_opened=true`、`site_project_opened=true`、`site_update_opened=true`、`settings_opened=true`、`theme_toggled=true`、`run_hint_ok=true`；`errors=[]`。
- 生成 9 张 1280 × 860 真实客户区截图并覆盖 `docs/screenshots/`：`zstudio_main.png`、`zstudio_filtered.png`、`zstudio_detail.png`、`zstudio_models.png`、`zstudio_knowledge.png`、`zstudio_site.png`、`zstudio_settings.png`、`zstudio_light.png`、`zstudio_settings_light.png`。
- 目检：深色主界面 `v2.4` 胶囊与副标题正常，按钮旁“需下载后才能运行”完整显示；浅色主界面层级清晰，列表低亮、绿色/青色强调与白色卡片正常；浅色设置页与三行环境诊断正常；截图不含本机盘符、用户名或桌面隐私信息。

### 就绪场景探针（当前最终构建）

- 建立临时 `DemoRoot`，以空文件占位 `_280_Chart_Overview.exe`、`_1501_TTS_LF_Studio.exe`，仅用于触发就绪分支；以 `--demo-root <probe> --smoke` 运行。
- 结果：`ok=true`、`theme_toggled=true`、`run_hint_ok=true`、`errors=[]`。
- 目检：前两行 Demo 高亮并显示绿色“可运行”徽章，其余行低亮；选中行按钮旁完整显示“已就绪，可直接运行”；详情状态为“本机就绪”。
- 说明：占位 exe 仅用于界面状态验收，不代表真实 Demo 可执行；真实执行链沿用 2.3 及之前已实测的引擎路径，2.4 未改动引擎代码。

## 回归说明与边界

- 2.4 只改界面绘制、主题偏好读写与冒烟断言，不改变下载、构建、环境准备、站点同步、知识导入与命令行参数行为；2.3 的 `--check-env`、`--prepare-env`（Python / CMake / ModelScope 探针）与托管模型下载实测结果继续有效。
- 2.4 重建数据库后计数与 2.3 一致；`--check` 和 `--reset-db` 已复验。
- 本轮未同步更新 `zpascal.net` 上的 Z-Studio 文案与截图；公开站点仍为 2.2 口径，待后续站点同步步骤统一替换。
- 未做真实模型权重全量下载、全量仓库构建与所有 Demo 真机启动；TTS-LF、zASR-SenseVoice、zCaption Studio 依赖各自本地服务，本次未启动。
- 未在 macOS / Linux 实跑，未做 Delphi 兼容构建；未做自动更新与安装器。
- 文档与截图已更新为 2.4 口径；公开种子库与文档均不含机器绝对路径。

## 结论

Z-Studio 2.4 的四项界面与交互修正——标题区小字优化、深色 / 浅色一键换肤并持久化、Demo 固定“一键运行”与就绪提示、左侧列表就绪高亮 / 低亮分级——均已实现并通过 Release 构建、正常场景与就绪探针双场景冒烟及截图目检；0 warnings、0 failures，`--check` 与 `--reset-db` 通过。未扩展其他功能，站点口径与未自动化边界已如实披露。