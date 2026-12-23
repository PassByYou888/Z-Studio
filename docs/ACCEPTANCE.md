# Z-Studio 第一版验收记录

日期：2026-12-23

## 验收范围

本记录对应 Z-Studio 第一版桌面壳：Lazarus + FPC（LCL）实现，统一目录接入 6 个真实 Demo，当前只做 GitHub 仓库入口，产物为 `bin/ZStudio.exe` 与仓库文档。

## 构建验收

- 执行顺序：`pmmake pmmake.pms --dry-run`、`pmmake pmmake.pms`、`pmmake pmmake.pms --build --mode=Release`。
- 生成工程：`src/zstudio.lpi`；Release 模式由 Lazarus 4.8 调用 FPC 3.2.2 真实编译。
- 结果：`builds=1 buildfailed=0`，0 失败，生成 `bin/ZStudio.exe`。
- 检查 `.lpi`：无盘符绝对路径；`.lfm` 与 `.pas` 成对，控件与事件处理在 published 区；界面正文不小于 12pt。

## 命令行与功能验收

### 本机就绪检查

- 命令：`bin/ZStudio.exe --check --demo-root="<DemoRoot>" --out=check.json`。
- 结果：退出码 0；`ok=true`；`count=6`；`ready_count=6`；`image_count=6`；`requires_local_service_count=3`。
- 6 个条目均 `exe_exists=true`、`image_exists=true`、`ready=true`；其中 TTS-LF、zASR-SenseVoice、zCaption Studio 标记 `requires_local_service=true`，其余 3 个标记可直接启动。

### 目录列表

- 命令：`bin/ZStudio.exe --list --demo-root="<DemoRoot>" --out=list.json`。
- 结果：退出码 0；`ok=true`；`count=6`；返回 6 个条目及其 title、product、domain、repo、exe_exists、image_exists 字段。

### 未配置与错误路径

- 不带 `--demo-root` 且无设置文件时执行 `--check`：退出码 1；`ok=false`；`demo_root_configured=false`；`ready_count=0`；`image_count=6`。
- `--launch no-such-key`：退出码 2；JSON 返回 `ok=false`、`error=unknown_demo_key`。

### 真实 Demo 启动

通过 `--launch <key>` 逐个启动 3 个真实 Demo，确认 Z-Studio 返回 PID、进程随后存活，再结束测试进程：

- `chart-overview`：Z-Chart，窗口标题为 `Chart 280 Overview`，进程存活。
- `vision-gauge`：zAnalysis，窗口标题为 `298 机器视觉测量台`，进程存活。
- `mediakit-streamlab`：Z-MediaKit，窗口标题为 `MediaKit Stream Lab  (pure Pascal RTSP / RTMP push + pull)`，进程存活。

### GUI 冒烟与截图

- 命令：`bin/ZStudio.exe --smoke --demo-root="<DemoRoot>" --shot-dir=shots --out=smoke.json`。
- 结果：退出码 0；`ok=true`；`count=6`；`ready_count=6`。
- `visible_default=6`；`visible_search_voice=2`；`visible_after_clear=6`；`visible_category_chart=1`；`detail_opened=true`；`errors=[]`。
- 生成 3 张真实客户区截图：主界面 1280 × 958、搜索筛选 1280 × 958、方案详情 980 × 700。
- 目检确认：主界面 6 张卡片全部完整显示，标题、用途、点击路径、按钮与底部状态栏无中文裁切；搜索“语音”只剩 TTS-LF 与 zASR-SenseVoice；详情窗口的 Z-Chart 真实截图、问题、场景、输入输出、依赖、点击路径、仓库与按钮完整；截图未出现盘符路径或本机隐私信息。

### 设置保存与优先级

使用临时配置验证程序调用真实配置单元，独立 `%LOCALAPPDATA%` 沙箱下执行：

- `SaveSettingsDemoRoot` 返回 `true`；`SettingsFilePath` 指向 `ZStudio/settings.ini`。
- `LoadSettingsDemoRoot` 读回刚保存的值；`ResolveDemoRoot` 无覆盖时返回设置文件的值，命令行覆盖值优先于设置文件。
- 退出码 0。

## 已知边界与未自动化项

- TTS-LF、zASR-SenseVoice、zCaption Studio 依赖各自本地服务；本次验收未启动这些服务，只验收了它们在目录与界面中的“需要本地服务”标记、就绪检测与启动前确认逻辑；服务联调需在对应本地服务运行时另行验证。
- 设置窗口的系统文件夹选择对话框未做鼠标级自动化点击；配置保存、读取与优先级通过独立配置验证程序验证。
- GitHub 仓库按钮调用系统默认浏览器；本次验收确认目录中 6 个仓库链接均为 `https://github.com/PassByYou888/...` 且详情页复制按钮使用同一地址，未对浏览器自动化点击做验收。
- 默认不自动 push；本地 Git 提交完成后，远程仓库创建、推送与 Release 由发布步骤另行处理。

## 结论

第一版 LCL 桌面壳、统一目录、搜索/分类筛选、详情、本机设置、CLI 检查/列表/启动/冒烟与 3 张真实界面截图验收通过；已明确未验证边界，无未披露的伪造或模拟结果。