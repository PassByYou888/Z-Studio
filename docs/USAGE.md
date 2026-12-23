# Z-Studio 使用说明

## 定位

Z-Studio 是 Z 系能力的本机主入口壳。第一版聚焦 Windows 桌面，使用 Lazarus + FPC（LCL）实现，读取统一目录 `data/catalog.json`，展示 6 个真实 Demo 的真实截图、用途、点击路径、依赖提示与 GitHub 仓库入口。

## 构建

在仓库根目录执行：

```powershell
pmmake pmmake.pms --dry-run
pmmake pmmake.pms
pmmake pmmake.pms --build --mode=Release
```

- 需要 PascalMake、Lazarus 与 FPC。
- `src/zstudio.lpi` 由 `pmmake.pms` 生成，不手工写盘符绝对路径。
- 生成物在 `bin/ZStudio.exe`。
- 修改 `.lfm` 后，请清理 `src/Temp` 再重新编译，避免使用旧窗体资源。

## 启动与设置本机目录

直接运行：

```powershell
bin/ZStudio.exe
```

主界面右下角有“设置 Demo 目录”和“检查本机”两个按钮。

- “设置 Demo 目录”：打开设置窗口，可输入本机 Demo 根目录或点击“浏览”选择目录；“保存”后写入当前用户配置目录 `%LOCALAPPDATA%\ZStudio\settings.ini`。
- “检查本机”：重新检查 6 个 Demo 的可执行文件与截图，并更新卡片状态和底部统计。
- 本机 Demo 根目录的解析优先级：命令行 `--demo-root` > 环境变量 `ZSTUDIO_DEMO_ROOT` > 设置文件。
- 程序不记录、也不展示绝对路径到卡片；目录数据只保存相对路径。

本机 Demo 根目录下应包含以下 6 个相对路径：

- `TTSPascal_Demo/Binary/_1501_TTS_LF_Studio.exe`（TTS-LF，需要本地 TTS 服务）
- `zASRPascal_Demo/Binary/_1703_ZASR_SenseVoice_LCL.exe`（zASR-SenseVoice，需要本地 ASR 服务）
- `CaptionPascal_Demo/Binary/_1504_zCaption_Studio.exe`（zCaption Studio，需要本地 Caption 服务）
- `Chart_Demo/binary/_280_Chart_Overview.exe`（Z-Chart，可直接启动）
- `Industry_Demo/Binary/_298_Industry_VisionGauge.exe`（zAnalysis，可直接启动）
- `mediakit_Demo/binary/_181_MediaKit_StreamLab.exe`（Z-MediaKit，可直接启动）

## 主界面操作

- 搜索：在搜索框输入关键词，按标题、产品名、用途、场景、关键词匹配；按 Esc 清空搜索。
- 分类：点“全部 / 文字转语音 / 语音转文字 / 图片描述 / 图表报表 / 视觉测量 / 媒体推流”，与搜索条件叠加。
- 快速入门：“① 看图表总览 / ② 试文字转语音 / ③ 试图片描述”直接打开对应详情。
- 卡片动作：“启动 Demo”唤起对应本机 Demo 可执行文件；“看方案”打开详情窗口；“去仓库”用系统浏览器打开 GitHub 仓库。
- 需要本地服务的 Demo 会在卡片和详情里标记“需要本地服务”；点击“启动 Demo”时会先确认，提醒用户自行启动服务。Z-Studio 不自动拉起模型服务，也不自动下载模型。
- 状态栏：显示“本机就绪 N/6 · 当前显示 M/6 · 入口范围：GitHub · TTS/ASR/Caption 需本地服务”。未设置 Demo 目录时显示“尚未设置 Demo 目录”提示。

## 方案详情

详情窗口展示：

- 真实运行截图与方案标题；
- 产品名、状态、方向、本机就绪与是否需要本地服务；
- 解决什么问题、典型场景、输入输出、运行依赖与边界、点击路径；
- GitHub 仓库地址、本机状态说明；
- “启动 Demo / 打开 GitHub 仓库 / 复制仓库链接 / 返回”。

## 命令行

```powershell
bin/ZStudio.exe --check --demo-root="<DemoRoot>" --out=check.json
bin/ZStudio.exe --list --demo-root="<DemoRoot>" --out=list.json
bin/ZStudio.exe --launch chart-overview --demo-root="<DemoRoot>" --out=launch.json
bin/ZStudio.exe --smoke --demo-root="<DemoRoot>" --shot-dir=shots --out=smoke.json
bin/ZStudio.exe --catalog=<file> --check --out=check.json
bin/ZStudio.exe --version
bin/ZStudio.exe --help
```

- `--check`：检查目录条目、截图和可执行文件；全部就绪时 `ok=true` 且退出码 0；有任何缺失时 `ok=false` 且退出码 1。
- `--list`：输出目录条目列表与每个条目的 `exe_exists`、`image_exists`、`requires_local_service` 等字段。
- `--launch <key>`：启动对应 Demo，成功时返回 `ok=true` 与 `pid`；key 不存在返回 `unknown_demo_key` 和退出码 2；可执行文件缺失返回 `exe_missing` 和退出码 2。
- `--smoke`：自动验证默认 6 张卡片、搜索“语音”后为 2 张、清空搜索为 6 张、分类“图表报表”为 1 张、能打开方案详情；同时把主界面、搜索筛选、详情三张客户区截图保存到 `--shot-dir` 指定目录。全部断言通过退出码 0。
- `--demo-root=<dir>`：临时覆盖本机 Demo 根目录。
- `--catalog=<file>`：临时覆盖目录 JSON 文件路径。
- `--out=<file>`：把 JSON 写入文件；Windows GUI 子系统下直接管道捕获 stdout 可能为空，脚本集成应使用 `--out`。
- `--shot-dir=<dir>`：`--smoke` 截图输出目录；未指定时不保存截图。
- `--help`：打印命令行用法；`--version`：打印版本号。

### `--smoke` 输出字段

- `ok`：是否有断言失败。
- `command`：固定为 `smoke`。
- `count`：目录条目总数。
- `ready_count`：本机可执行文件就绪数量。
- `visible_default`：默认可见卡片数（应为 6）。
- `visible_search_voice`：搜索“语音”后可见卡片数（应为 2）。
- `visible_after_clear`：清空搜索后可见卡片数（应为 6）。
- `visible_category_chart`：分类“图表报表”下可见卡片数（应为 1）。
- `detail_opened`：是否打开了详情窗口。
- `screenshots`：保存的截图文件名列表。
- `errors`：断言或截图错误列表。

## 常见问题

- 卡片显示“本机未就绪”：本机 Demo 根目录未设置或路径不匹配；点击“设置 Demo 目录”重新选择，或用 `--check --demo-root=... --out=check.json` 查看哪一项缺失。
- 卡片显示“需要本地服务”：TTS-LF、zASR-SenseVoice、zCaption Studio 需要先启动对应本地服务；启动 Demo 时程序会提醒，但不会代替用户启动服务。
- 搜索不到结果：搜索只匹配当前目录条目的字段；点“全部”并清空搜索框可恢复全部卡片。
- 界面截图为什么是客户区：`--smoke` 通过桌面 DC 抓取窗口客户区，避免把标题栏、桌面其他窗口或本机路径带进截图；卡片内 6 张缩略图来自真实 Demo 截图。
- 需要重新生成工程：修改 `pmmake.pms` 后重新执行 `pmmake pmmake.pms`，不要直接编辑生成的 `src/zstudio.lpi`。