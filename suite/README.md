# ZToolBox · Z 系工具大集合

ZToolBox 是 Z 系全部成品工具的**统一入口**，属于 **Z-Studio 工程**发布体系的一部分。
Z-Studio 本体只负责 Demo；ZToolBox 负责把工具装起来、探测起来、串起来。

界面标准：**Z-Studio 2.15 Flux Workbench**（深色 / 亮色双主题、统一 Tokens / 字体 / 卡片 / 按钮）。

![ZToolBox 自动协作验证](docs/ztoolbox-main.png)

> 上图为实际运行：启动 Z-AgentHub 时，已启动的上游 ZSearch Studio 显示“已激活（可直接协作）”，未启动的 zWiki-LF 被自动拉起并变为“已激活”。

## 三种底座版本

| 版本 | 安装包 | 适用场景 |
| --- | --- | --- |
| CPU | `ZToolBox-Suite-1.0.0-cpu.exe` | 无独立显卡或通用办公机；CPU 版工具默认值 |
| CUDA | `ZToolBox-Suite-1.0.0-cuda.exe` | 有 NVIDIA GPU；zSD Studio / Z-AgentHub 自动选择 CUDA 资产 |
| Worker | `ZToolBox-Suite-1.0.0-worker.exe` | 后台任务 / 采集 / 并发工作机；不绑定桌面 GPU |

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
- 启动工具时，递归拉起其上游依赖（例如 ImLang 依赖 zSD Studio、Z-FontStudio）。
- 有资源就协作，缺资源就降级：上游缺失时提示“降级模式”，仍允许当前工具独立启动。
- 环境变量接线：ImLang 注入 `Z_FONTSTUDIO_CLI`、`Z_SD_API_URL`；Search 注入 `ZWIKI_URL`。
- 两条一键链路：图像生成链路（zSD → FontStudio → ImLang）、智能体链路（zWiki → Search → AgentHub → AgentChat）。

## 使用

1. 安装对应版本（CPU / CUDA / Worker）。
2. 打开 ZToolBox，左侧确认底座版本；右侧选择工具查看用途、依赖和安装状态。
3. 点“安装 / 下载”经 `tools\fetch_tool.ps1` 下载并安装；或点“启动工具”自动拉起上游。
4. 点“打开统一更新中心”跳转到 Z-UpdateCenter。

## 构建

```powershell
# 编译 ZToolBox
C:\lazarus\lazbuild.exe G:\Z-Studio\suite\ztoolbox.lpi --bm=Release

# 构建三版安装包到 G:\Z-Studio\release\package
powershell -ExecutionPolicy Bypass -File G:\Z-Studio\suite\build_suite.ps1
```

## 目录

- `ztoolbox.lpr/.lpi`、`ztoolbox.main.pas/.lfm`、`ztoolbox.grid.pas`：2.15 风格统一控制台
- `manifest/tools_catalog.json`：17 个工具唯一清单（路径、端口、依赖、下载）
- `tools/fetch_tool.ps1`：按底座版本下载并安装单个工具
- `installer/ZToolBox.iss`：Inno Setup 安装器脚本
- `build_suite.ps1`：三版 staging + 安装包构建