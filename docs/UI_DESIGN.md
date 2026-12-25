# Z-Studio 2.11 界面设计说明（LCL `.lfm` + `.pas` 原生窗体体系）

日期：2026-12-26

## 2.11 界面与在线截图（最新）

- 窗体结构、字号（`Font.Height=-13/-14/-17~-19/-23`）、按钮尺寸（头部 104×32、底部 148×34）、表格行高 30 与 `.lfm` + `.pas` 成对实现全部沿用 2.10 权威标准，未新增运行期堆控件代码。
- 主窗口标题更新为「Z-Studio 2.11 · Z 系本地体验启动器」，副标题为「Z 系开源项目本地体验启动器 · 2.11.0 · 网站驱动运行数据 · 在线 Demo 预览图库」。
- Demo 预览图墙（最多 6 张、3 列、末行居中）与 `TZImageViewerForm` 不再读取内嵌 BLOB：改为按 `remote_demo_images` 顺序取在线 URL，经 `RuntimeImageBytes` 下载并写入本机 `image-cache` 后绑定到 `TImage`；查看器空状态文案改为「当前项目暂无可用的在线预览图。」，保存按钮在未加载时先在线取图。
- 实机截图见 `docs/screenshots/`（19 张 2.11 截图，含 `zstudio_startup_sync.png` 启动后台读取提示层）：主界面与深色界面展示从 zpascal.net 在线加载的预览图，`zstudio_image_viewer.png` 展示在线加载的 Z-Chart Overview 放大图（`1 / 4`）。
- 应用图标（2.11 安装包修订）：紫蓝渐变圆角方形徽章 + 白色粗体几何 Z + 青色节点网络。`assets/icons/zstudio.ico` 含 16/20/24/32/40/48/64/128/256 px 九种尺寸，均为 32bpp 未压缩 DIB（兼容 LCL `TIcon` 解析，避免 PNG 条目在非 256 尺寸触发 “unknown compression” 弹窗）；`src/zstudio.rc` 以 `MAINICON ICON "../assets/icons/zstudio.ico"` 编译成 `src/zstudio.res`，`src/zstudio.lpr` 通过 `{$R *.res}` 链接，LCL `Application.Initialize` 自动读取 `RT_GROUP_ICON` 作为 `Application.Icon`；安装器 `SetupIconFile` 与开始菜单/桌面快捷方式 `IconFilename` 均指向 `{app}\assets\icons\zstudio.ico`。
- 结果列表与启动体验（2.11 修订）：`GridResults` 去除全部表格线，改用奇偶行阶梯底色（`Surface` / `SurfaceAlt`）；三列改为“名称 / 项目”“类型 / 仓库”“更新时间”，仓库短名并入类型列（如 `演示 Demo · ZAnalysis`），移除“本机状态”列；已就绪可运行 Demo 深色加粗，待下载 Demo 普通字色；表头支持点击排序并显示 ▲/▼。启动时主窗口立即显示，内容区先由 `PanelStartupSync` 覆盖并提示“正在从网站读取数据…”，`TZStartupSyncThread` 在后台完成 bootstrap 下载、解析与入库，完成后自动隐藏并刷新分类、统计与列表。

## 本版改动结论

2.9 已按知识库 `91_LAZARUS_UI` 的硬要求，放弃 2.8 的单 `TForm` 全自绘界面，主窗口、设置、项目接入向导、依赖库中心全部成对提供 `.lfm` + `.pas` 原生窗体。2.10 在这个设计体系上继续做两项工作：

- **Demo 预览图墙**：全部 935 个 Demo 的 1588 张预览图（640×400 JPEG，72 质量）编码进 SQLite 的 `images` / `demo_images` 表，随安装包的 `data/zstudio.db` 独立分发；点击左侧任意 Demo，右侧详情直接显示最多 6 张缩略图卡片（3 列网格、末行不足 3 张居中），点击缩略图打开独立原生窗体 `TZImageViewerForm` 放大查看，支持左右切换与保存 JPG。
- **界面舒适度修正**：2.9 的 12pt 正文在 Windows 上显得偏大，按钮宽度与文字不协调。2.10 把基础字号降到 `Font.Height=-13`（约 9.75pt），统一按钮宽度与高度、压紧工具条与状态栏，修正文字截断、遮挡与深色主题下预览图白色留边。

## 窗体清单与设计器文件

- 主窗口 `TZStudioMainForm`：`src/zstudio.main.lfm` + `.pas`，1340×880；包含菜单栏、头部品牌、5 个统一 104×32 操作按钮（依赖库 / 项目接入 / 一键传播 / 设置 / 切换到深色）、工具条（搜索、类型、分类、同步站点、下载源，控件高 28）、左侧 `TStringGrid` 结果表（行高 30）、右侧详情（分类/标题/子标题、预览图墙、结构化 Memo、运行提示与底部 4 个统一 148×34 按钮）、任务进度区与状态栏。
- 预览图放大查看器 `TZImageViewerForm`：`src/zstudio.imageviewer.lfm` + `.pas`，1000×720；顶部标题与 `1 / N` 计数，中央 `ImagePreview`（Stretch + Proportional + Center + Transparent），底部说明、`上一张` / `下一张` / `保存图片` / `关闭`；支持 ← / → 切换、Esc 关闭。
- 设置 `TZSettingsForm`：`src/zstudio.settingsform.lfm` + `.pas`，800×680；7 组路径 + 浏览按钮、pip 镜像下拉、环境探测/准备、保存与取消。
- 项目接入向导 `TZProjectWizardForm`：`src/zstudio.projectwizard.lfm` + `.pas`，860×700；工程名、工程目录、仓库目录、已下载仓库列表、接入/打开/复制 uses/关闭，下半区显示结果。
- 依赖库中心 `TZDepsForm`：`src/zstudio.depsform.lfm` + `.pas`，1080×800；`PageDeps` 三页：预置依赖资产表格（LingoFuse / C/C++）、Python & Torch、任意 URL。

公共主题单元 `src/zstudio.theme.pas` 提供 `TZPalette`、`GZPalette`、`SetZTheme`、`ApplyZFonts`、`StyleMemo`、`StyleEdit`、`StyleGrid`、`StyleStatusBar`。2.10 将字体钳制下限从 12 改为 9（Edit/Memo/Grid 最小 10，状态栏 9），`SetLabelTone` 不再强制放大字号。

## 主窗口布局与操作路径

1. **菜单栏**：文件（打开设置、退出）、工具（依赖库、项目接入、一键传播、同步站点）、视图（切换深色/浅色）、帮助（打开产品页、关于）。
2. **头部 `PanelHeader`（高 64）**：左侧品牌“Z-Studio”（-23px）与副标题（2.11 起）“Z 系开源项目本地体验启动器 · 2.11.0 · 网站驱动运行数据 · 在线 Demo 预览图库”；右侧 5 个等宽按钮（104×32）。
3. **工具条（高 46）**：`EditSearch`、`ComboKind`、`ComboCategory`、`BtnSync`、`BtnSource`，统一高 28。
4. **左侧结果列表（`GridResults`）**：三列（名称 / 项目、类型 / 仓库、更新时间），行高 32，最小 10pt；去除全部表格线，使用奇偶行阶梯底色区分层次；类型列显示“类型 · 仓库短名”（如 `演示 Demo · ZAnalysis`），更新时间显示条目 `updated_at` 或动态日期；已就绪可运行 Demo 深色加粗，待下载 Demo 普通字色；选中行以强调底色高亮；点击任意表头可切换升序/降序并显示 ▲/▼。
5. **右侧详情（`PanelDetail`，宽 650）**：
   - 顶部 `LblDetailKind`、`LblDetailTitle`、`LblDetailSubtitle`。
   - **`PanelGallery`（高 256）**：标题“项目预览图”，右侧“共 N 张 · 点击任意图片放大查看”；内部 `GalleryImage0..5`，`Transparent=True` 消除深色主题白边。≤3 张单行大卡片；4–6 张三列两行，末行不足三张时按行居中；无图 Demo 隐藏图库，详情 Memo 上移到标题下方。
   - `MemoDetail`：结构化详情，支持滚动/复制；图库显示时位于图库下方（约 352px 起）。
   - `LblRunNotice` 与底部 4 个等宽等距按钮（148×34）。
6. **任务进度 `PanelTask`**：后台任务时出现，显示阶段、进度条、百分比、详情与取消。
7. **状态栏（高 28）**：显示最近活动与数据计数（仓库 / Demo / 模型 / 知识 / 项目 / 动态）。
8. **启动提示层（`PanelStartupSync`）**：主窗口显示后覆盖内容区显示“正在从网站读取数据…”与“正在下载最新目录、截图索引与下载规则，完成后自动进入。”；后台线程结束时自动隐藏并进入结果列表。

## 字体、尺寸与 Windows 适配

- 全局字体优先 `Microsoft YaHei UI` / `Segoe UI` 回退；主窗基础 `Font.Height=-13`（约 9.75pt），详情标题 -18、副标题/区块标题 -13~-14、品牌 -23；列表/按钮 10–11pt；状态栏 9–10pt。
- 设计尺寸 1340×880，控件用 LCL 锚定与固定最小尺寸；窗口缩放时左侧结果表、右侧详情与底部任务区自适应。
- 颜色使用 `Color` / `Font.Color` 语义属性：浅色背景浅蓝灰、卡片白、文字深蓝灰、强调蓝；深色背景深蓝、浅色文字；错误红、成功绿、提示琥珀。预览图墙使用与详情面板一致的背景色，`Transparent=True` 的 `TImage` 不再产生白色条带。
- `Application.Scaled := False`，按 96 DPI 像素直出，避免 Windows 缩放二次放大造成文字与控件错位。

## 2.10 验收截图

`docs/screenshots/` 保存 19 张真实客户区截图（`--smoke` 自动生成）：

`zstudio_startup_sync.png`（启动后台读取数据提示层）、`zstudio_main.png`（默认浅色主界面）、`zstudio_search.png`、`zstudio_demos.png`（Z-Chart Overview 4 图 3+1 居中预览）、`zstudio_image_viewer.png`（放大查看器 1/4）、`zstudio_repos.png`、`zstudio_models.png`、`zstudio_knowledge.png`、`zstudio_projects.png`、`zstudio_updates.png`、`zstudio_dark.png`（深色主题）、`zstudio_settings.png`、`zstudio_wizard.png`、`zstudio_integrate_wizard.png`、`zstudio_task.png`、`zstudio_integrate_result.png`、`zstudio_deps_lingo.png`、`zstudio_deps_python.png`、`zstudio_deps_url.png`。

## 冒烟覆盖

`--smoke` 除 2.9 的列表、搜索、各类型详情、设置、主题、运行提示、组合模型提示、下载源、一键传播、项目接入向导/真实 pmmake 接入、依赖库中心外，新增：选中 4–6 张图的 Demo 检查 `PanelGallery.Visible` 与 `FImages.Count>=2`；非模态打开 `TZImageViewerForm` 截图；输出 `demo_gallery_ok`、`demo_gallery_count`、`image_viewer_ok`。最终结果见 `docs/smoke211.json`：`ok=true, errors=[]`，`demo_gallery_ok=true`、`demo_gallery_count=3`、`image_viewer_ok=true`。

## 与运营口径的关系

官方渠道使用同一份公开事实：仓库 81、Demo 935、模型 120、知识 110、站点项目 35、更新动态 60、Demo 预览图 1588 张/3808 条关联。2.11 下载渠道为 `zpascal.net/download/ZStudio-Setup-2.11.0.exe`、GitHub Release `v2.11.0`、Gitee Release `v2.11.0` 三处同文件（48,195,839 字节，SHA-256 `6166f9b7fb8980d155e36bb8a89d80e658f044bcb7ff85aeb732f8c5d3c8fbd2`）。官网 HTML 大更新由网站侧智能体后续统一处理；主站下载目录镜像本版安装包。