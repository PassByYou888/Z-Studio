# Z-Studio 2.9 界面设计说明（LCL `.lfm` + `.pas` 原生窗体体系）

日期：2026-12-24

## 本版改动结论

Z-Studio 2.8 采用单 `TForm` 全自绘界面，在实际 Windows 环境下出现字体偏小、按钮文字越界、不同 DPI 下排版遮挡、配色与系统不协调、人类无法在 Lazarus 设计器中编辑等问题。2.9 按知识库 `91_LAZARUS_UI` 的硬要求整体重做界面：

- 放弃单窗体自绘，不再编译 `zstudio.render.pas` / `zstudio.gdiplus.pas`；旧实现只保留文件作为历史参考。
- 主窗口、设置、项目接入向导、依赖库中心四个窗口全部成对提供 `.lfm` 窗体设计文件与 `.pas` 代码；`.lfm` 是标准 Lazarus 文本窗体，可直接用 Lazarus 设计器打开，也可由人文本修改。
- 使用标准 LCL 控件（`TMenu`、`TPanel`、`TButton`、`TEdit`、`TComboBox`、`TStringGrid`、`TMemo`、`TListBox`、`TProgressBar`、`TPageControl`、`TStatusBar`），不再手绘按钮、列表和输入框。
- 默认浅色主题，保留深色切换；正文与按钮字号不小于 12pt，采用 Windows 原生界面字体（Segoe UI / Microsoft YaHei UI 回退）。

## 窗体清单与设计器文件

- 主窗口 `TZStudioMainForm`：`src/zstudio.main.lfm` + `.pas`，1280×860；程序主入口，包含菜单栏、头部 5 按钮、搜索/类型/分类/同步/下载源工具条、结果表格、右侧详情与操作、任务进度条、状态栏。
- 设置 `TZSettingsForm`：`src/zstudio.settingsform.lfm` + `.pas`，800×680；入口为主窗口“设置”按钮或菜单“工具 → 设置”，包含 7 组路径 + 浏览按钮、pip 镜像下拉、环境探测/准备、保存与取消。
- 项目接入向导 `TZProjectWizardForm`：`src/zstudio.projectwizard.lfm` + `.pas`，860×700；入口为主窗口“项目接入”按钮或菜单“工具 → 项目接入”，包含工程名、工程目录、仓库目录、已下载仓库列表、接入/打开/复制 uses/关闭，窗口下半区显示结果。
- 依赖库中心 `TZDepsForm`：`src/zstudio.depsform.lfm` + `.pas`，1080×800；入口为主窗口“依赖库”按钮或菜单“工具 → 依赖库”，`PageDeps` 三页：预置依赖资产表格（LingoFuse / C/C++）、Python & Torch、任意 URL；底部进度条与取消/关闭。

公共主题单元 `src/zstudio.theme.pas` 提供 `TZPalette`、`GZPalette`、`SetZTheme`、`ApplyZFonts`、`StyleMemo`、`StyleEdit`、`StyleGrid`、`StyleStatusBar` 等辅助函数；四个窗口共享同一套浅色/深色语义色，切换主题时同步刷新子窗体。

## 主窗口布局与操作路径

1. **菜单栏**：文件（打开设置、退出）、工具（依赖库、项目接入、一键传播、同步站点）、视图（切换深色/浅色）、帮助（打开产品页、关于）。
2. **头部 `PanelHeader`**：左侧品牌“Z-Studio”与副标题“Z 系开源项目本地体验启动器 · 2.9.0”；右侧五个等宽按钮：`依赖库`、`项目接入`、`一键传播`、`设置`、`切换到深色`（切到深色后显示“切换到浅色”）。
3. **工具条**：`EditSearch` 搜索框（实时过滤，多关键词 AND）、`ComboKind`（全部类型 / 演示 Demo / 开源仓库 / 模型 / 知识 / 站点项目 / 更新动态）、`ComboCategory` 分类、`BtnSync` 同步站点、`BtnSource` 下载源（GitHub / Gitee 一键切换）。
4. **左侧结果列表 `GridResults` (`TStringGrid`)**：三列“名称 / 项目”“类型”“本机状态”。就绪条目蓝色高亮，需下载条目灰色；自绘仅限单元格高亮与选中态，表格控件本身是标准 `TStringGrid`，支持鼠标选择、键盘上下移动与滚动条。
5. **右侧详情 `PanelDetail`**：顶部 `LblDetailKind` 类型、`LblDetailTitle` 标题、`LblDetailSubtitle` 子标题；`MemoDetail` 展示结构化详情（可滚动、可复制）；`LblRunNotice` 显示运行/下载提示；底部 `BtnPrimary`（一键运行 / 一键下载仓库 / 项目+模型 / 下载配套模型 / 下载模型 / 打开项目页等）、`BtnSecondary`、`BtnOpenFolder`、`BtnOpenUrl`。
6. **任务进度 `PanelTask`**：后台任务运行时出现在底部，显示阶段文字、`ProgressTask` 进度条、百分比、详情与“取消任务”；完成后自动折叠。
7. **状态栏 `StatusBar`**：显示最近活动与计数（仓库 / Demo / 模型 / 知识 / 项目 / 动态）。

## 字体、尺寸与 Windows 适配

- 全局字体优先 `Microsoft YaHei UI` / `Segoe UI`，正文 12pt，按钮 12pt，详情 Memo 12pt，列表 12pt，状态栏 11–12pt；标题 20–24pt。
- 设计尺寸为 1280×860；控件使用 LCL 锚定（`Anchors`）与固定最小尺寸，窗口缩放时左右面板与底部任务区自适应；设置/向导/依赖库窗口固定合理最小尺寸并居中于主窗。
- 颜色使用 `Color` / `Font.Color` 语义属性：浅色背景 `#F4F8FE`、卡片白、文字深蓝灰、主强调蓝；深色背景对应深蓝与浅色文字；错误红色、成功绿色、提示琥珀色。
- `Application.Scaled := False`，按 96 DPI 设计像素直出，避免 Windows 缩放把 LCL 设计坐标二次放大造成文字与控件错位；所有控件高度预留字体行高与内边距。

## 2.9 验收截图

`docs/screenshots/` 保存 17 张真实客户区截图（`--smoke` 自动生成）：

`zstudio_main.png`（默认浅色主界面）、`zstudio_search.png`（搜索“语音”）、`zstudio_demos.png`、`zstudio_repos.png`、`zstudio_models.png`、`zstudio_knowledge.png`、`zstudio_projects.png`、`zstudio_updates.png`、`zstudio_dark.png`（深色主界面）、`zstudio_settings.png`、`zstudio_wizard.png`（旧版向导打开态）、`zstudio_integrate_wizard.png`（接入 SmokeApp29 前）、`zstudio_task.png`（真实 pmmake 接入任务 58%）、`zstudio_integrate_result.png`（接入成功结果）、`zstudio_deps_lingo.png`、`zstudio_deps_python.png`、`zstudio_deps_url.png`。

截图均来自本机真实窗口，子窗口使用 `ShotWindow` 单独抓取；不包含桌面其他窗口或凭据。

## 冒烟覆盖

`--smoke` 逐项验证：默认列表、搜索“语音”计数、Demo/仓库/模型/知识/站点项目/更新动态详情、设置窗口、主题切换、运行提示、仓库+配套模型提示、下载源切换、一键传播（远端上传）、项目接入向导与真实 `pmmake` 接入（验证 `pmmake.pms`、`.lpi` 与 `user_projects` 记录）、依赖库中心三页，并输出 `docs/smoke29.json`。2.9 最终结果：`ok=true, errors=[]`，全部断言为 `true`。

## 与运营口径的关系

官网 `zpascal.net/zstudio.html`、产品下载页与 Z-Studio 数据库使用同一份公开事实：仓库 81、Demo 935、模型 87、知识 99、站点项目 21、更新动态 43；本版下载渠道为 `zpascal.net/download/ZStudio-Setup-2.9.0.exe`、GitHub Release `v2.9.0`、Gitee Release `v2.9.0` 三处同文件。