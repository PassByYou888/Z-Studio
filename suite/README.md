# ZToolBox · Z 系工具大集合

ZToolBox 是 Z 系全部成品工具的**统一入口**，属于 **Z-Studio 工程**发布体系的一部分。
Z-Studio 本体只负责 Demo；ZToolBox 负责把工具装起来、探测起来、串起来。

界面标准：**Z-Studio 2.15 Flux Workbench**（深色 / 亮色双主题、统一 Tokens / 字体 / 卡片 / 按钮）。

![ZToolBox 全工具链协同](docs/ztoolbox-main.png)

> 上图为实际运行：17 个工具全部识别为“已安装”，点击“一键协同”后可按清单链路联动拉起并显示“已激活”；右侧可查看程序位置与依赖。

## 三种底座版本

| 版本 | 安装包 | 适用场景 |
| --- | --- | --- |
| CPU | `ZToolBox-Suite-1.2.0-cpu.exe` | 无独立显卡或通用办公机；CPU 版工具默认值 |
| CUDA | `ZToolBox-Suite-1.2.0-cuda.exe` | 有 NVIDIA GPU；zSD Studio / Z-AgentHub 自动选择 CUDA 资产 |
| Worker | `ZToolBox-Suite-1.2.0-worker.exe` | 后台任务 / 采集 / 并发工作机；不绑定桌面 GPU |

> 工具本体体积很大（CUDA 底座 zSD 达 700MB+，Z-AgentHub 运行时 1GB+）。因此安装包采用
> **统一控制台 + 工具清单 + 按需引导安装**：安装 `ZToolBox` 后，在卡片上点“安装 / 下载”
> 即按当前底座版本下载官方发行包并静默安装，避免单包 3GB+ 以及 Gitee 100MiB 附件限制。

## 纳入的 17 个成品工具

编排与智能体：`Z-AgentHub`、`Z-AgentChat`、`ZSearch Studio`、`zWiki-LF`。
图像与设计：`zSD Studio`、`Z.ImLang Workbench`、`Z-FontStudio`、`Z-FontBuilder`、`Z-IconStudio`、`Z-MediaStudio`。
语音与传输：`zTTS-Studio`、`zASR-Studio`、`zCaption Studio`、`zFileTunnel-LF`。
系统与发布：`Z-Snap`、`Z-UpdateCenter`、`ZInstaller 2.0`。

## 自动协作与降级

- 状态探测：每 1.5s 扫描进程名 + 本地端口（AgentHub 19200、zSD 8795、ImLang 19892、zWiki 8790、TTS 8780、ASR 8781）。
  未安装＝灰色卡片；已安装＝彩色卡片；运行中＝绿色描边“已激活”。
  Z-UpdateCenter 随 1.2.0 安装包内置，无需单独下载即可打开；ZToolBox 会把已装工具同步登记到 `<安装目录>\data\installed.json`，供更新中心识别。
- 启动单个工具时，递归拉起其上游依赖（例如 ImLang 依赖 zSD Studio、Z-FontStudio）。
- 有资源就协作，缺资源就降级：上游缺失时提示“降级模式”，跳过缺失的绑定，仍允许当前工具独立启动。
- 清单驱动四条工具链（可在 `manifest/tools_catalog.json` 的 `chains` 中扩展）：
  - **图像生成链**：zSD Studio → Z-FontBuilder → Z-FontStudio → Z.ImLang Workbench → Z-IconStudio → zCaption Studio → Z-MediaStudio
  - **智能体链**：zWiki-LF → ZSearch Studio → Z-AgentHub → Z-AgentChat
  - **语音媒体链**：zTTS-Studio → zASR-Studio → zCaption Studio → Z-MediaStudio → zFileTunnel-LF
  - **工程发布链**：Z-IconStudio → Z-FontBuilder → Z-Snap → Z-UpdateCenter → ZInstaller 2.0
- “一键协同”按工具链顺序去重拉起全部已安装工具；卡片底部与详情面板同步显示所属工具链。
- 环境变量由清单 `env` 声明并自动解析已安装工具根目录：
  - 智能体：`ZSEARCH_DIR`、`ZWIKI_DIR`、`IMLANG_DIR`、`ZSDCPP_DIR`、`ZWIKI_URL`、`ZSEARCH_EXE`
  - 图像：`Z_SD_API_URL`、`Z_FONTSTUDIO_CLI`
  - 语音：`ZTTS_STUDIO_HOME`、`ZTTS_PYTHON`、`ZASR_STUDIO_HOME`、`ZASR_PYTHON`
- `zTTS-Studio` / `zASR-Studio` 以 `python.exe --serve` 启动本地 HTTP 服务；Z-FontBuilder 无独立 GUI 时启动其 MCP 服务进程以保持激活状态。

## 使用

1. 安装对应版本（CPU / CUDA / Worker）。
2. 打开 ZToolBox，左侧确认底座版本；右侧选择工具查看用途、依赖和安装状态。
3. 点“安装 / 下载”经 `tools\fetch_tool.ps1` 下载并安装；或点“启动工具”自动拉起上游。
4. 点“打开统一更新中心”直接启动随包安装的 Z-UpdateCenter（`apps\z-updatecenter\zupdatecenter.exe`）；ZToolBox 每次启动、刷新和打开更新中心前，会扫描已装工具并写入 `<安装目录>\data\installed.json`，更新中心通过环境变量 `ZUPDATE_DATA_DIR` 复用同一套已装工具登记，可直接检查并下载更新。

## 构建

```powershell
# 编译 ZToolBox
lazbuild suite\ztoolbox.lpi --bm=Release

# 从仓库根目录构建三版安装包到 release\package
powershell -ExecutionPolicy Bypass -File .\suite\build_suite.ps1
```

## 目录

- `ztoolbox.lpr/.lpi`、`ztoolbox.main.pas/.lfm`、`ztoolbox.grid.pas`：2.15 风格统一控制台
- `manifest/tools_catalog.json`：17 个工具唯一清单（路径、端口、依赖、下载）
- `tools/fetch_tool.ps1`：按底座版本下载并安装单个工具
- `installer/ZToolBox.iss`：Inno Setup 安装器脚本
- `build_suite.ps1`：三版 staging + 安装包构建（随包复制 `apps\z-updatecenter` 便携版）