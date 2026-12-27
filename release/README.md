# Z-Studio Release · Z 系工具大集合

本目录保存 Z-Studio 工程发布的工具大集合安装包（与 Z-Studio Demo 本体分离）。

## 版本 2.0.0（全量离线安装器）

- `package/ZToolBox-Suite-2.0.0-cpu.exe` — 857.7 MiB，CPU 底座（17 个工具 + Python/CLI/MCP/C++ CPU 运行环境）
- `package/ZToolBox-Suite-2.0.0-vulkan.exe` — 844.8 MiB，Vulkan 底座（17 个工具 + Vulkan 运行环境）
- `package/ZToolBox-Suite-2.0.0-cuda.exe` — 1.797 GiB，CUDA 底座（17 个工具 + CUDA 运行环境）

三版安装包均为一次安装装齐全部 17 个工具，运行环境随包内置；缺失模型由对应工具首次使用时自动下载。2.0.0 安装包约 0.8–1.9 GiB，已上传 GitHub / Gitee Release 资产，不纳入 Git 源码历史（`release/.gitignore` 已排除）。

校验文件：`package/SHA256SUMS.txt`。安装包对应源码：`../suite/`（`suite/build_suite_full.ps1` 可重建三版）。GitHub/Gitee Release Tag：`z-tools-2.0.0`。

界面与说明见 `../suite/README.md` 与 `../suite/docs/ztoolbox-main.png`。

### 早期版本

1.0.0（CPU / CUDA / Worker）、1.1.0（CPU / CUDA / Worker）、1.2.0（CPU / CUDA / Worker，内置 Z-UpdateCenter 的 8 MB 控制台包）仍保留在 `package/` 中可供回退。