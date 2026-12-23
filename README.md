# Z-Studio

> 中文版：[README.md](README.md) | English version: [README_en.md](README_en.md)

**一个用 Lazarus + FPC（LCL）编写的 Windows 桌面壳，把 Z 系真实 Demo 聚合成可搜索、可筛选、可启动、可看方案的主入口；第一版只接入 6 个已实跑 Demo 与 GitHub 仓库入口，MIT 许可证。**

## 这个工具解决什么问题

- Z 系项目、Demo 和方案很多，逐一记仓库名和启动路径成本高；Z-Studio 用一个统一目录把入口收在一起。
- 每张卡片先说明“用途、真实截图、点击路径、运行状态与依赖”，再提供“启动 Demo / 看方案 / 去仓库”三个动作。
- 第一版聚焦本机可验证的真实 Demo，不把概念图、未实跑项目或自动下载模型包装成已完成能力。

## 第一版范围

- 统一目录：读取 `data/catalog.json`，展示 6 个真实 Demo，覆盖文字转语音、语音转文字、图片描述、图表报表、视觉测量、媒体推流 6 个方向。
- 主界面：搜索框、7 个分类按钮（全部与 6 个方向）、3 个“不知道从哪开始”的快速入口、2 列 × 3 行 Demo 卡片、底部本机就绪状态与操作按钮。
- 搜索与筛选：按标题、产品名、用途、场景、关键词进行大小写不敏感匹配；分类与搜索可叠加；清空搜索或按 Esc 恢复。
- 方案详情：展示真实截图、解决什么问题、典型场景、输入输出、运行依赖与边界、点击路径、本机状态、GitHub 仓库，以及启动 Demo、打开仓库、复制仓库链接、返回。
- 本机状态与设置：自动检查 6 个 Demo 可执行文件与 6 张真实截图；支持在界面里设置本机 Demo 根目录，也支持 `--demo-root` 临时覆盖。
- 命令行：保留 `--check`、`--list`、`--launch <key>`、`--smoke`，输出机器可读 JSON；`--smoke` 会自动验证搜索、分类、详情并采集真实界面截图。
- 当前入口范围：只做 GitHub 仓库链接，通过系统默认浏览器打开；“去仓库”与“复制仓库链接”均使用目录中的 GitHub 地址。

## 仓库结构与使用

- `src/` — Lazarus/FPC 源码、3 个 `.lfm` 窗体设计文件、生成的 `.lpi` 工程文件与 `.lpr` 入口。
- `data/` — `catalog.json` 统一目录数据，6 个 Demo 的用途、截图、依赖、点击路径与相对可执行文件路径。
- `assets/` — 6 张来自真实运行界面的 Demo 截图，非概念图。
- `docs/` — 使用说明、验收记录与 Z-Studio 自身界面截图。
- `pmmake.pms` — PascalMake 工程定义，用于生成与矫正 Lazarus 工程并执行真实编译。
- `LICENSE` — MIT 许可证。
- `.gitignore` — 排除构建输出、临时单元、日志与本地配置。

### 构建

需要 PascalMake、Lazarus 与 FPC 工具链。工程文件由 `pmmake.pms` 生成，不手工维护绝对路径。

```powershell
pmmake pmmake.pms --dry-run
pmmake pmmake.pms
pmmake pmmake.pms --build --mode=Release
```

生成物为 `bin/ZStudio.exe`。如果修改了 `.lfm` 窗体设计，请先清理 `src/Temp` 或执行干净重编译，确保窗体资源重新嵌入。

### 运行

```powershell
bin/ZStudio.exe
```

首次启动后，在主界面右下角点击“设置 Demo 目录”，选择包含 6 个 Demo 的本机根目录；保存后写入当前用户配置目录 `%LOCALAPPDATA%\ZStudio\settings.ini`。解析优先级为：命令行 `--demo-root` 高于环境变量 `ZSTUDIO_DEMO_ROOT`，高于设置文件。

### 本机 Demo 根目录

目录数据使用相对路径，根目录由使用者自行选择：

- 文字转语音 / TTS-LF：`TTSPascal_Demo/Binary/_1501_TTS_LF_Studio.exe`，需要先启动本地 TTS 服务。
- 语音转文字 / zASR-SenseVoice：`zASRPascal_Demo/Binary/_1703_ZASR_SenseVoice_LCL.exe`，需要先启动本地 ASR 服务。
- 图片描述 / zCaption Studio：`CaptionPascal_Demo/Binary/_1504_zCaption_Studio.exe`，需要先启动本地 Caption 服务。
- 图表报表 / Z-Chart：`Chart_Demo/binary/_280_Chart_Overview.exe`，可直接启动。
- 视觉测量 / zAnalysis：`Industry_Demo/Binary/_298_Industry_VisionGauge.exe`，可直接启动。
- 媒体推流 / Z-MediaKit：`mediakit_Demo/binary/_181_MediaKit_StreamLab.exe`，可直接启动。

### 命令行

```powershell
bin/ZStudio.exe --check --demo-root="<DemoRoot>" --out=check.json
bin/ZStudio.exe --list --demo-root="<DemoRoot>" --out=list.json
bin/ZStudio.exe --launch chart-overview --demo-root="<DemoRoot>" --out=launch.json
bin/ZStudio.exe --smoke --demo-root="<DemoRoot>" --shot-dir=shots --out=smoke.json
bin/ZStudio.exe --version
```

- `--check`：检查目录、6 张截图、6 个相对可执行文件路径；全部就绪时 `ok=true` 且退出码 0，否则退出码 1。
- `--list`：列出目录条目与每个条目的仓库、就绪状态和是否需要本地服务。
- `--launch <key>`：启动指定 Demo 并返回 PID；key 不存在或文件缺失时返回 JSON 错误与退出码 2。
- `--smoke`：以 GUI 方式启动，依次验证默认 6 张卡片、搜索“语音”后剩余 2 张、清空搜索恢复 6 张、分类“图表报表”剩余 1 张、打开 Z-Chart 方案详情，并保存主界面、搜索筛选、详情三张真实截图；断言通过退出码 0。
- `--catalog=<file>`：临时指定目录 JSON；`--out=<file>`：把机器可读 JSON 写入指定文件。
- Windows GUI 子系统下，直接管道捕获标准输出可能为空；脚本集成请始终使用 `--out=<file>`。

## 项目状态与边界

- 已验证环境：Windows，Lazarus 4.8，FPC 3.2.2，PascalMake 生成的 `.lpi` 真实编译通过，Release 构建 0 失败。
- 已验证功能：`--check` 在配置好的本机 Demo 根目录下 6/6 就绪、6/6 截图存在；实际通过 `--launch` 启动 Z-Chart、zAnalysis、Z-MediaKit 三个 Demo 并确认进程存活；`--smoke` 退出码 0 并生成 3 张真实界面截图。
- 未验证平台：未在 macOS / Linux 实跑，未做 Delphi 兼容构建；当前只承诺已实测的 Windows LCL 路径。
- 未包含能力：不自动启动本地 TTS / ASR / Caption 服务；不自动下载模型与依赖；不做 GitHub 之外的仓库入口；不导出分享图片卡；不做自动更新与安装器。
- 真实边界：TTS-LF、zASR-SenseVoice、zCaption Studio 需要各自本地服务；Z-Studio 只负责唤起 Demo 并明确提示，不假装已经拉起服务。
- 本项目是开源桌面壳，不包含 6 个 Demo 的完整实现与模型权重；Demo 细节以各自 GitHub 仓库的 README 与许可证为准。

## 许可证

MIT 许可证，详见根目录 [LICENSE](LICENSE)。按“现状”提供，无明示或暗示担保。

## 项目依赖关系

- 构建工具链：Lazarus（LCL）、FPC、PascalMake。
- 运行时：Windows 桌面环境；Z-Studio 本身不依赖 Python、Node.js 或额外 DLL。
- 组件：LCL 标准控件、`Process`、`IniFiles`、`fpjson`（随 FPC 提供）；界面截图由程序通过 Windows 桌面 DC 采集。
- 外部 Demo：6 个 Demo 不在本仓库内，分别由 `data/catalog.json` 中的 GitHub 仓库维护；本地运行需要自行提供 Demo 根目录。
- 可选关联：Z 系仓库通过各自 README 说明与 Z-Studio 的关系；Z-Studio 只是入口壳，不修改各 Demo 的代码与许可证。

## token / 统计

### 技术体系构成

- 语言与框架：Pascal（Lazarus + FPC，LCL）。
- 界面层：3 个 `.lfm` 窗体设计文件与对应 `.pas` 单元成对维护，正文不小于 12pt，不在 `FormCreate` 中批量创建整页控件。
- 工程层：`pmmake.pms` 生成 `src/zstudio.lpi`，Release 模式真实编译；不手写绝对路径。
- 数据层：1 份 JSON 目录（6 个 Demo、6 个方向），6 张真实运行截图资产。
- 测试层：`--check`、`--list`、`--launch`、`--smoke` 与自动界面截图断言。

### 代码量统计

- Pascal 单元（`.pas`）：6 个，合计 1,666 行。
- 主程序入口（`.lpr`）：1 个，448 行。
- 窗体设计文件（`.lfm`）：3 个，合计 1,578 行。
- 目录数据（`data/catalog.json`）：1 份，218 行。
- 合计：Pascal 源码与窗体设计 3,692 行，目录数据 218 行；真实 Demo 截图资产 6 张，Z-Studio 自身验收截图 3 张。

### AI 重生成成本假设估算

- 口径说明：以下为假设性估算，不代表实际发生费用，代码不一定全部由 AI 生成。
- 假设按当前 3,692 行 Pascal 源码与窗体设计、218 行 JSON，加 3 次编译/冒烟/截图迭代，需要约 150k–300k tokens 的输入与生成量。
- 若按假设 3 美元/百万 tokens 的综合价格折算，约 0.45–0.90 美元；实际成本取决于所用模型、上下文长度、重试次数与是否复用已有工具链，本项目不提供费用承诺。

## Demo 截图

主界面：6 张真实 Demo 卡片全部可见，含搜索、分类筛选、快速入门与底部本机状态。

![Z-Studio 主界面](docs/screenshots/zstudio_main.jpg)

搜索“语音”后的筛选结果：只保留 TTS-LF 与 zASR-SenseVoice 两张卡片，底部状态显示当前显示 2/6。

![Z-Studio 搜索筛选](docs/screenshots/zstudio_filtered.jpg)

方案详情：Z-Chart 的真实截图、解决什么问题、典型场景、输入输出、运行依赖、点击路径、GitHub 仓库与操作按钮。

![Z-Studio 方案详情](docs/screenshots/zstudio_detail.jpg)

以上 3 张截图均由 Z-Studio 的 `--smoke` 流程从真实运行窗口采集，不是设计稿或概念图；Demo 卡片里的 6 张缩略图来自各 Demo 真实运行截图。

## 关于作者

老张（QQ: 600585）

- GitHub 主页：[https://github.com/PassByYou888](https://github.com/PassByYou888)
- 初衷：把多而散的真实技术能力收进一个可搜索、可验证、可继续扩展的统一入口；欢迎 Issue 与 Pull Request。
- 采用前请自行在本机完成编译与 Demo 运行验证；项目从 2026 年开始维护。