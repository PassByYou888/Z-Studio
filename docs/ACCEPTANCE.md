# Z-Studio 2.3 验收记录

日期：2026-12-24

## 验收范围

本记录对应 Z-Studio 2.3 运行环境集成版本：在 2.2 全自绘深色界面、后台任务进度与取消的基础上，加入 Python 环境探测与项目内 `.venv` 依赖安装、C++ 工具链探测与 CMake / MSBuild / Make 构建、ModelScope CLI 缺失时的托管虚拟环境自动引导；设置层扩展为 7 项路径并加入 Python / C++ / ModelScope 三行实时诊断与“准备模型环境”按钮；`--smoke` 新增设置页截图断言。同步更新版本号、数据库元数据、文档与 7 张界面截图，并修复 `--reset-db` 在单次运行内被重复触发、覆写已打开数据库的问题。公开种子库仍覆盖仓库 81、Demo 935、ModelScope 模型 77、知识 95、站点项目 21、更新动态 43。

## 构建验收

- 执行：`pmmake.pms` 生成 `src/zstudio.lpi` 后执行 `pmmake pmmake.pms --build --mode=Release`。
- `pmmake.pms --dry-run` 结果：`projects=1 dproj=0 lpi=1 failed=0 warnings=0`。
- Release 模式由 Lazarus 4.8 调用 FPC 3.2.2 真实编译，结果 0 warnings、0 failures，生成 `bin/ZStudio.exe`（3,038,720 字节，约 3.04 MB）。
- 工程单元：`zstudio.lpr` 与 `zstudio.util`、`zstudio.db`、`zstudio.config`、`zstudio.env`（2.3 新增）、`zstudio.store`、`zstudio.online`、`zstudio.engine`、`zstudio.render`、`zstudio.gdiplus`、`zstudio.main` 一同编译。
- 界面结构：单 `TForm` 全自绘主窗体，不含标准 LCL 可视控件，无 `.lfm` 文件；自绘例外理由、渲染分层与设计规范记录在 `docs/UI_DESIGN.md`。
- 渲染实现：`zstudio.gdiplus.pas` 声明系统 `gdiplus.dll` 扁平 API，`zstudio.render.pas` 提供双缓冲矢量绘制；不直接引用外部 Z.DrawEngine 源码，保持仓库克隆即可构建。

## 2.3 运行环境集成验收

### 环境探测（`--check-env`）

- 命令：`bin/ZStudio.exe --check-env --python="<PythonDir>\python.exe" --out=<env.json>`。
- 结果：`ok=true`、`command=check-env`、`version=2.3.0`。
- 探测到的工具：Python（显式指定时）、git、CMake、`g++.exe`、`clang++.exe`、MSVC `cl.exe`、MSBuild、`mingw32-make.exe`、系统 ModelScope；`vs_generator=Visual Studio 17 2022`，`python_ok=true`、`cpp_ok=true`、`modelscope_ready=true`。
- 当 PATH 中 Python 指向其他运行时（如沙箱运行时）时，`--check-env` 如实显示实际选中的 Python 路径；可通过设置第 7 项、`--python` 或 `ZSTUDIO_PYTHON` 指定系统 Python。
- 本机 `ninja.exe` 与 `pmmake.exe` 不在 PATH，字段返回空字符串，属于未安装而非误报；仓库构建时可通过 `--pmmake` 指定 PascalMake。

### Python 依赖环境（`--prepare-env` 探针仓库）

- 临时探针：`py_probe` 含 `requirements.txt`（`six==1.16.0`）与 `hello.py`。
- 命令：`bin/ZStudio.exe --prepare-env --target="<py_probe>" --python="<PythonDir>\python.exe" --out=<prepare.json>`。
- 结果：成功创建项目内 `.venv`，调用 `pip install` 安装 `six==1.16.0`，并写入 `.venv/.zstudio-ready` 指纹缓存；`hello.py` 输出 `py-env-ok 1.16.0`。
- 第二次运行同一命令：日志显示依赖未变化，直接复用 `.venv`，未重复安装。
- 缓存路径位于项目 `.venv` 内，不改动系统 Python，也不向公开仓库写入本机路径。

### C++ 构建环境（CMake / Visual Studio 探针仓库）

- 临时探针：`cmake_probe` 含 `CMakeLists.txt` 与 C++ 源文件。
- 命令：`bin/ZStudio.exe --prepare-env --target="<cmake_probe>" --out=<prepare.json>`。
- 结果：`HasBuildConfig` 识别到 CMake 工程，自动选择 `Visual Studio 17 2022` 生成器；在 `build\zstudio-vs\Release\` 产出可执行文件 `zstudio_env_probe.exe`，运行输出 `cpp-env-ok`。
- 构建日志写入 `%LOCALAPPDATA%\ZStudio\logs\prepare-env_<target>.log`；若 Visual Studio 不可用，引擎会继续尝试 MinGW Makefiles 与 Ninja 生成器，另支持 MSBuild 与 Make 构建路径。

### ModelScope 托管环境与模型下载

- 场景：从 PATH 中移除系统 `modelscope` 所在目录，仅保留基础 Python 目录与 Windows 系统目录。
- 命令：`bin/ZStudio.exe --prepare-env --out=<prepare_modelscope.json>`。
- 结果：`ok=true`；自动创建 `%LOCALAPPDATA%\ZStudio\tools\modelscope-venv`，用基础 Python 建 venv 并安装 `modelscope 1.40.3`、`modelscope-hub 0.7.3` 及依赖；返回 `tool_path` 指向托管 `modelscope.exe`，日志尾部确认“托管 ModelScope 环境已就绪”。
- 托管 CLI 执行 `--help` 正常输出。
- 在同一精简 PATH 下执行 `bin/ZStudio.exe --download-model Qwen/Qwen2.5-0.5B-Instruct --include=config.json --models-root="<probe>" --out=<download_model_probe.json>`：`ok=true`，通过托管环境下载成功，日志尾部为 `Snapshot ready at <models-root>\Qwen\Qwen2.5-0.5B-Instruct`，落盘 `config.json`（659 字节）。

## 设置层与界面验收

- 设置层从 6 项扩展为 7 项路径：Demo 根目录、仓库下载目录、模型目录、本地知识目录、`pmmake`、`modelscope`、Python 可执行文件；支持 UTF-8 输入、光标编辑、浏览与 Tab 循环。
- 下方新增环境诊断面板：Python（路径或未找到）、C++（MSVC / Visual Studio / CMake 或 MinGW 等）、ModelScope（系统 CLI 或 Z-Studio 托管环境）三行状态，带绿色 / 琥珀色状态点。
- “准备模型环境”按钮保存设置并启动后台 `env` 任务（`TZStudioWorker.CreatePrepareEnv`），复用任务中心进度条、取消与完成后刷新诊断。
- `--smoke` 增加打开设置层、校验 `settings_opened=true` 并采集 `zstudio_settings.png` 的断言。

## 数据库与自检验收

- 种子库：`data/zstudio.db`，SQLite Schema 3，3,575,808 字节，`app_version=2.3.0`，`schema_version=3`。
- 计数：`repos=81`、`demos=935`、`models=77`、`knowledge=95`、`site_projects=21`、`site_updates=43`；其中精选 Demo 6 个、精选截图 6 张。
- 最终自检命令：`bin/ZStudio.exe --check --python="<PythonDir>\python.exe" --out=<check.json>`。
- 结果：`ok=true`；`version=2.3.0`；`schema_version=3`；`seed_updated_at=2026-12-23`；六类计数为 81 / 935 / 77 / 95 / 21 / 43；`curated_demo_count=6`、`curated_image_count=6`；环境检测 `python_found=true`、`cmake_exe` 存在、`cpp_compiler_found=true`、`msbuild_found=true`、`managed_modelscope_found=true`、`pmmake_found=false`、`modelscope_found=true`。
- `--reset-db` 修复复验：`bin/ZStudio.exe --check --db=<temp.db> --reset-db --out=<json>` 成功返回 `ok=true`；此前同场景因自检流程内重复调用 `EnsureDatabase` 且 `ResetDb` 标志未清除，覆写正在使用的数据库导致退出码 217，现已修复（复制种子库后立即清除 `ResetDb`）。

## GUI 冒烟与截图验收

- 命令：`bin/ZStudio.exe --smoke --shot-dir=<Shots> --out=<smoke.json> --python="<PythonDir>\python.exe"`。
- 结果：`ok=true`；`repo_count=81`、`demo_count=935`、`model_count=77`、`knowledge_count=95`、`project_count=21`、`update_count=43`；`default_visible=300`；`search_voice_total=11`、`search_voice_visible=11`；`detail_opened=true`、`model_opened=true`、`knowledge_opened=true`、`site_project_opened=true`、`site_update_opened=true`、`settings_opened=true`；`errors=[]`。
- 生成 7 张真实客户区截图：`zstudio_main.png`、`zstudio_filtered.png`、`zstudio_detail.png`、`zstudio_models.png`、`zstudio_knowledge.png`、`zstudio_site.png`、`zstudio_settings.png`，均为 1280 × 860 客户区，并已覆盖仓库 `docs/screenshots/`。
- 目检确认：
  - 主界面为 2.3 深色 Aurora 自绘界面，标题、版本 `2.3` 与六类统计卡完整显示，副标题不裁切。
  - 设置页 7 个字段完整显示；默认目录以 `%LOCALAPPDATA%` 占位显示、自动探测的工具以“自动探测”提示显示，公开截图不暴露盘符或用户名；环境诊断面板三行均显示绿色状态点：`Python · 已就绪（python.exe）`、`C++ · MSVC / Visual Studio · CMake`、`ModelScope · 已就绪（Z-Studio 托管环境）`；右侧“准备模型环境”按钮完整可读。
  - 搜索“语音”并筛选演示后显示 11 条结果，列表与详情联动正常；Demo、模型、知识、站点项目、更新动态详情均正常。
  - 7 张公开截图未出现盘符绝对路径、用户名或本机隐私信息；源码与种子 JSON 同样未写入机器绝对路径。

## 公开站点说明

- 本轮未同步更新 `zpascal.net` 上的 Z-Studio 2.3 文案与截图；公开站点当前仍为 2.2 口径，待站点同步步骤统一替换为 2.3（含设置与环境诊断截图）并回读复核。

## 回归说明与未自动化边界

- 2.2 的全自绘界面、后台任务进度条与取消、结构化详情、操作去重、站点同步、知识导入路径保持不变；2.3 在其上接入环境探测、环境准备与构建分支。
- 2.0 时期的执行链实测继续有效：`--download-repo Z-Opus`、`--run-repo zExpression`（10 个项目）、`--download-model PassByYou888/tts-lf-kokoro --include README.md`、`--launch chart-overview`、`--import-kb` 均已通过。
- 2.3 新增项均已实测：`--check-env`、`--prepare-env`（Python 探针、CMake 探针、ModelScope 托管环境）、托管环境模型下载、`--smoke` 设置页截图、`--reset-db` 复验。
- 设置层“准备模型环境”按钮的鼠标级自动化点击未单独执行；其后台任务入口与 CLI `--prepare-env` 共用同一 `EnsureManagedModelscope` / `TZStudioWorker` 实现，设置页渲染与 `settings_opened` 断言已由 `--smoke` 覆盖。
- 未做真实大模型权重全量下载与全量 C++ 仓库构建；探针模型仅下载 `config.json` 验证托管 CLI 通路，C++ 探针用于验证 CMake/VS 生成器、产物与运行链。
- TTS-LF、zASR-SenseVoice、zCaption Studio 依赖各自本地服务；本次未启动这些服务，只验收数据库、界面依赖标记与启动入口。
- 未在 macOS / Linux 实跑，未做 Delphi 兼容构建；未做自动更新与安装器。
- 默认不自动 push；本地 Git 提交完成后，远程仓库推送与 Release 由发布步骤另行处理。

## 结论

Z-Studio 2.3 的 Python 依赖环境准备、C++ 工具链构建、ModelScope 托管环境自动引导、设置层环境诊断与一键准备按钮、`--check-env` / `--prepare-env` 命令行、7 张真实自绘截图与 `--reset-db` 修复均通过实测；Release 构建 0 warnings、0 failures；未自动化的交互与未同步的站点口径已如实披露，无伪造或模拟结果。