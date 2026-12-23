# Z-Studio 2.0 验收记录

日期：2026-12-23

## 验收范围

本记录对应 Z-Studio 2.0 数据库驱动版本：Lazarus + FPC（LCL）实现，内置 SQLite Schema 2 种子库，覆盖仓库 81、Demo 935、ModelScope 模型 77、知识 95；支持统一检索、一键下载仓库、下载并构建仓库、下载模型、启动 Demo、知识导入与界面冒烟。验收在临时数据库副本与临时测试目录中执行，未污染公开种子库。

## 构建验收

- 执行：`pmmake pmmake.pms --build --mode=Release`。
- 生成工程：`src/zstudio.lpi`；Release 模式由 Lazarus 4.8 调用 FPC 3.2.2 真实编译。
- 结果：`builds=1 buildfailed=0`，`build ok`，生成 `bin/ZStudio.exe`（约 2.92 MB）。
- 工程单元列表已更新为 `zstudio.util`、`zstudio.db`、`zstudio.config`、`zstudio.store`、`zstudio.engine`、`zstudio.main`、`zstudio.settings`；v1 的 `zstudio.catalog` 与 `zstudio.detail` 已移除，不参与编译。
- 检查 `.lpi`：无盘符绝对路径；`.lfm` 与 `.pas` 成对，控件与事件处理在 published 区；界面正文不小于 12pt。

## 数据库验收

- 种子库：`data/zstudio.db`，SQLite Schema 2，3,399,680 字节，`updated_at=2026-12-23`，`app_version=2.0.0`。
- 计数：`repos=81`、`demos=935`、`models=77`、`knowledge=95`；`search_index` 与四类主表一致。
- 首次启动复制：`--check` 在全新的临时 `--db` 路径下自动从仓库 `data/zstudio.db` 复制成功并打开。
- SQLite 运行时：Windows 系统自带 `winsqlite3.dll` 动态加载成功；已实测多词检索、详情读取、本机状态写入、任务记录与知识导入。
- 种子 JSON：`data/seed/repos.json`、`demos.json`、`models.json`、`knowledge.json` 均已生成并随仓库提交；`tools/collect_assets.py` 与 `tools/build_db.py` 可重复构建。

## 命令行与功能验收

### 数据库检查

- 命令：`bin/ZStudio.exe --check --db=<TempDb> --out=<check.json>`。
- 结果：退出码 0；`ok=true`；`schema_version=2`；`repo_count=81`、`demo_count=935`、`model_count=77`、`knowledge_count=95`；`curated_demo_count=6`、`curated_image_count=6`。
- 环境字段：默认 PATH 下 `modelscope_found=true`；`pmmake` 未加入 PATH 时 `pmmake_found=false`，运行时可通过 `--pmmake=<pmmake.exe>`、环境变量 `ZSTUDIO_PMMAKE` 或设置窗口指定。
- 复检：以 `--pmmake` 显式指定工具路径，并使用全新临时 `--db` 再次执行 `--check`，`ok=true`、`pmmake_found=true`、`modelscope_found=true`、退出码 0。

### 统一检索与列表

- 命令：`bin/ZStudio.exe --search "语音" --db=<TempDb> --limit 5 --out=<search.json>`。
- 结果：退出码 0；`ok=true`；`total=98`、`returned=98`；结果覆盖 Demo、开源仓库、ModelScope 模型与知识四种类型。
- 命令：`bin/ZStudio.exe --list --kind model --limit 3 --db=<TempDb> --out=<list_models.json>`。
- 结果：退出码 0；`ok=true`；`kind=model`；`total=77`、`returned=3`；条目包含 id、title、subtitle、category、repo_id 字段。

### 仓库下载

- 命令：`bin/ZStudio.exe --download-repo Z-Opus --install-root=<TempRepos> --db=<TempDb> --out=<repo.json>`。
- 结果：退出码 0；`ok=true`；`repo_path=<TempRepos>/Z-Opus`；日志尾部 `Receiving objects: 100% (42/42), 140.70 KiB, done.`；本地目录存在 `src`、`demo`、README、LICENSE 等文件。

### 仓库下载与构建闭环

- 命令：`bin/ZStudio.exe --run-repo zExpression --install-root=<TempRepos> --pmmake=<pmmake.exe> --db=<TempDb> --out=<runrepo.json>`。
- 结果：退出码 0；`ok=true`；仓库下载成功；该仓库未登记代表 Demo，自动进入下载并构建路径；`build_success=true`；`pmmake` 编译 10 个项目（9 个 lpi 加 1 个 dproj）全部成功，`projects=10 dproj=1 lpi=9 failed=0 warnings=0`，`builds=10 buildfailed=0`。
- 该测试真实耗时约数分钟，日志文件尾部记录了全部子项目构建结果。

### 模型下载

- 命令：`bin/ZStudio.exe --download-model PassByYou888/tts-lf-kokoro --include README.md --models-root=<TempModels> --db=<TempDb> --out=<model.json>`。
- 结果：退出码 0；`ok=true`；`model_path=<TempModels>/PassByYou888/tts-lf-kokoro`；日志尾部 `Snapshot ready at ...`；目标目录存在 `README.md`（2,497 字节）。
- 本项验证了 ModelScope CLI 调用、参数组装、过滤下载与落盘闭环；未下载完整模型权重，全量大文件下载作为未自动化项披露。

### Demo 启动

- 命令：`bin/ZStudio.exe --launch chart-overview --demo-root=<DemoRoot> --db=<TempDb> --out=<launch.json>`。
- 结果：退出码 0；`ok=true`；`demo_id=chart-overview`；`repo_id=Z-Chart`；`exe_path=<DemoRoot>/Chart_Demo/binary/_280_Chart_Overview.exe`；返回 `pid`；随后进程存活，窗口标题为 `Chart 280 Overview`，测试后已结束该进程。

### 知识导入

- 准备：临时 Markdown 目录中放入 1 篇测试文档。
- 命令：`bin/ZStudio.exe --import-kb <TempKbDir> --db=<TempDb> --out=<import.json>`。
- 结果：退出码 0；`ok=true`；`imported=1`、`skipped=0`、`knowledge_count=96`。
- 随后搜索“离线知识导入”：`total=1`、`returned=1`，命中本地知识条目 `title=本地知识导入测试`、`category=本地知识`。

### GUI 冒烟与截图

- 命令：`bin/ZStudio.exe --smoke --db=<SmokeDb> --demo-root=<DemoRoot> --shot-dir=<Shots> --out=<smoke.json>`。
- 结果：退出码 0；`ok=true`；`repo_count=81`、`demo_count=935`、`model_count=77`、`knowledge_count=95`；`default_visible=300`；`search_voice_total=11`、`search_voice_visible=11`；`detail_opened=true`、`model_opened=true`、`knowledge_opened=true`；`errors=[]`。
- 生成 5 张真实客户区截图：`zstudio_main.png`、`zstudio_filtered.png`、`zstudio_detail.png`、`zstudio_models.png`、`zstudio_knowledge.png`，均为 1280 × 860 客户区。
- 目检确认：
  - 主界面显示数据库统计、搜索与筛选栏、结果列表、TTS-LF 精选 Demo 的真实截图、详情与操作按钮；首行已选中。
  - 搜索“语音”并筛选演示后显示 11 条演示，右侧详情与截图更新。
  - 精选 Demo 详情为 Z-Chart Overview，含问题、场景、输入输出、依赖、仓库、可执行文件相对路径与操作按钮。
  - 模型详情显示 ModelScope 模型名称、任务、可见性、许可、下载量、页面与 Download 命令；标题完整换行不裁切。
  - 知识详情显示“数据库与运行时：ZDB2.0、zCore、Z-Script、zExpression”完整三行标题与正文。
  - 5 张公开截图未出现盘符绝对路径、用户名或本机隐私信息；源码与种子 JSON 同样未写入机器绝对路径。

## 已知边界与未自动化项

- TTS-LF、zASR-SenseVoice、zCaption Studio 依赖各自本地服务；本次验收未启动这些服务，只验收了它们在数据库与界面中的依赖标记、本机就绪检测与启动入口；服务联调需在对应本地服务运行时另行验证。
- GUI 中“一键下载 / 一键运行 / 一键下载模型”的后台线程按钮未做鼠标级自动化点击；它们调用的数据库状态写入、仓库下载、构建、模型下载、Demo 启动与知识导入逻辑已通过同一套引擎函数的 CLI 模式实测。
- 本机没有登记代表 Demo 的仓库运行路径已通过 `zExpression` 下载并构建验证；有代表 Demo 的“下载仓库后自动定位或构建再启动”完整路径未在本次验收中对大仓进行端到端实跑，代码路径与下载、构建子步骤已分别验证。
- 模型下载仅以 `--include README.md` 验证链路；完整模型权重体量大，未在本次验收中全量下载。
- 设置窗口的系统文件夹选择对话框未做鼠标级自动化点击；路径解析优先级与保存逻辑已随构建与 CLI 覆盖测试。
- `pmmake` 默认未加入系统 PATH；界面首次使用前需在设置中指定路径或设置 `ZSTUDIO_PMMAKE`。
- 未在 macOS / Linux 实跑，未做 Delphi 兼容构建；未做自动更新与安装器。
- 默认不自动 push；本地 Git 提交完成后，远程仓库创建、推送与 Release 由发布步骤另行处理。

## 结论

Z-Studio 2.0 的数据库体系、全量公开数据种子、SQLite 数据层、数据库驱动 LCL 界面、仓库下载、仓库构建、ModelScope 模型下载、Demo 启动、知识导入、CLI 检查/检索/列表/冒烟与 5 张真实界面截图验收通过；已明确未验证边界，无未披露的伪造或模拟结果。