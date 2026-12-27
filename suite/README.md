# ZToolBox · Z 系工具大集合

ZToolBox 是 Z 系全部成品工具的**统一入口**，属于 **Z-Studio 工程**发布体系的一部分。
Z-Studio 本体只负责 Demo；ZToolBox 负责把工具一次性装齐、探测起来、串起来。

界面标准：**Z-Studio 2.15 Flux Workbench**（深色 / 亮色双主题、统一 Tokens / 字体 / 卡片 / 按钮）。

![ZToolBox 全工具链协同](docs/ztoolbox-main.png)

> 上图为 2.0.0 全量安装后的实际运行：17 个工具全部识别为“已安装 / 0 未安装”，点击“启动工具”或“一键协同”后按清单链路联动拉起并显示“已激活”；右侧可查看程序位置与依赖。

## 三种底座版本（2.0.0 全量离线安装）

| 版本 | 安装包 | 适用场景 |
| --- | --- | --- |
| CPU | `ZToolBox-Suite-2.0.0-cpu.exe` | 无独立显卡或通用办公机；zSD Studio / Z-AgentHub 携带 CPU 运行库 |
| Vulkan | `ZToolBox-Suite-2.0.0-vulkan.exe` | AMD / Intel / 通用 Vulkan GPU；zSD Studio 切换 Vulkan 运行库 |
| CUDA | `ZToolBox-Suite-2.0.0-cuda.exe` | 有 NVIDIA GPU；zSD Studio / Z-AgentHub 自动选择 CUDA 运行库 |

> **2.0.0 起是一次性全量安装**：安装程序直接携带并部署 17 个成品工具、各自的便携 Python 运行时、C++ 运行库和 MCP/CLI 入口，安装完成即可使用，不再需要逐工具按需下载。
> 大体积模型权重（zCaption 的 Florence/BLIP/OFA/mPLUG、zASR 的 Belle-Whisper）不打进安装包，工具首次运行/首次调用时自动从 ModelScope 下载并校验；下载目录随安装目录走，后续离线可用。

## 纳入的 17 个成品工具

| 分类 | 工具 |
| --- | --- |
| 编排与智能体 | `Z-AgentHub`、`Z-AgentChat`、`ZSearch Studio`、`zWiki-LF` |
| 图像与设计 | `zSD Studio`、`Z.ImLang Workbench`、`Z-FontStudio`、`Z-FontBuilder`、`Z-IconStudio`、`Z-MediaStudio` |
| 语音与传输 | `zTTS-Studio`、`zASR-Studio`、`zCaption Studio`、`zFileTunnel-LF` |
| 系统与发布 | `Z-Snap`、`Z-UpdateCenter`、`ZInstaller 2.0` |

## 自动协作与降级

- 状态探测：每 1.5s 扫描进程名 + 本地端口（AgentHub 19200、zSD 8795、ImLang 19892、zWiki 8790、TTS 8780、ASR 8781）。
  未安装＝灰色卡片；已安装＝彩色卡片；运行中＝绿色描边“已激活”。全量安装后应显示“17 个工具 · 0 未安装”。
  Z-UpdateCenter 随安装包内置，ZToolBox 会把已装工具同步登记到 `<安装目录>\data\installed.json`，供更新中心识别。
- 启动单个工具时，递归拉起其上游依赖（例如 ImLang 依赖 zSD Studio、Z-FontStudio；Z-AgentChat 依赖 Z-AgentHub / ZSearch / zWiki）。
- 有资源就协作，缺资源就降级：上游缺失时提示“降级模式”，跳过缺失的绑定，仍允许当前工具独立启动。
- 清单驱动四条工具链（可在 `manifest/tools_catalog.json` 的 `chains` 中扩展）：
  - **图像生成链**：zSD Studio → Z-FontBuilder → Z-FontStudio → Z.ImLang Workbench → Z-IconStudio → zCaption Studio → Z-MediaStudio
  - **智能体链**：zWiki-LF → ZSearch Studio → Z-AgentHub → Z-AgentChat
  - **语音媒体链**：zTTS-Studio → zASR-Studio → zCaption Studio → Z-MediaStudio → zFileTunnel-LF
  - **工程发布链**：Z-IconStudio → Z-FontBuilder → Z-Snap → Z-UpdateCenter → ZInstaller 2.0
- “一键协同”按工具链顺序去重拉起全部已安装工具；卡片底部与详情面板同步显示所属工具链。
- 环境变量由清单 `env` 声明并自动解析已安装工具根目录：
  - 智能体：`ZSEARCH_DIR`、`ZWIKI_DIR`、`IMLANG_DIR`、`ZSDCPP_DIR`、`ZWIKI_URL`、`ZSEARCH_EXE`
  - 语音：`ZTTS_STUDIO_HOME`、`ZTTS_PYTHON`、`ZASR_STUDIO_HOME`、`ZASR_PYTHON`、`CAPTION_LF_ROOT`、`CAPTION_LF_PYTHON`、`CAPTION_LAB_ROOT`
  - 图像：`Z_SD_API_URL`、`Z_FONTSTUDIO_CLI`、`ZSNAP_PAINTFE_EXE`、`Z_MEDIASTUDIO_EXE`
  - 更新：`ZUPDATE_DATA_DIR`
- `zTTS-Studio` / `zASR-Studio` 以 `python.exe --serve` 启动本地 HTTP 服务；Z-FontBuilder 无独立 GUI 时启动其 MCP 服务进程以保持激活状态。
- zCaption Studio 首次缺模型时由服务端 `caption.auto` 自动调用 `scripts\download_models.py --model <id>` 下载到 `<安装目录>\apps\zcaption\data\models`；zASR-Studio 首次 `--serve` 检测到 Whisper 模型缺失时自动下载 Belle-Whisper CT2（约 780 MiB）并做 SHA-256 校验。

## 使用

1. 下载并运行对应版本的安装程序（CPU / Vulkan / CUDA），选择安装目录后完成安装。
2. 打开 ZToolBox，左侧确认底座版本，确认显示 17 个工具全部为已安装。
3. 选择工具点“启动工具”即自动拉起上游依赖并注入协作环境变量；首次使用需要模型的工具（zCaption / zASR）会自动下载模型。
4. 点“打开统一更新中心”直接启动随包安装的 Z-UpdateCenter；它通过 `ZUPDATE_DATA_DIR` 复用同一套已装工具登记。新安装包的内置更新工具为 `Z-UpdateCenter`，用于后续版本更新。

## 构建

```powershell
# 编译 ZToolBox
lazbuild suite\ztoolbox.lpi --bm=Release

# 构建 CPU / Vulkan / CUDA 三版全量安装包到 release\package
pwsh -NoProfile -ExecutionPolicy Bypass -File suite\build_suite_full.ps1 -Editions cpu,vulkan,cuda

# 仅重建 staging（不编译安装包）
pwsh -NoProfile -ExecutionPolicy Bypass -File suite\build_suite_full.ps1 -SkipCompile
```

构建脚本要点：

- 公共载荷组装一次并复用；每个版本只切换 `zsd-studio` 与 `z-agenthub\runtime\llama` 的版本专有运行库。
- zCaption 使用便携 Python 3.11 统一环境（`data\envs\unified`），同时服务 Florence-2 / BLIP / OFA / mPLUG 四个模型适配器。
- `tools\patch_caption_engine.py`、`tools\patch_zasr_autofetch.py` 在构建时对工具源码做可重复的首用模型自动下载补丁。
- 旧版按需下载安装器脚本保留在 `build_suite.ps1`（1.2.0 历史流程）。

## 目录

- `ztoolbox.lpr/.lpi`、`ztoolbox.main.pas/.lfm`、`ztoolbox.grid.pas`：2.15 风格统一控制台
- `manifest/tools_catalog.json`：17 个工具唯一清单（路径、版本、端口、依赖、环境变量、下载地址）
- `installer/ZToolBox.iss`：Inno Setup 安装器脚本（2.0.0 全量）
- `build_suite_full.ps1`：2.0.0 三版全量 staging + 安装包构建
- `tools/patch_caption_engine.py`、`tools/patch_zasr_autofetch.py`：首用模型自动下载补丁
- `tools/fetch_tool.ps1`：1.x 按需安装工具保留脚本