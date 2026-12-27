# Z-Studio CLI 命令体系（zstudio-cli）

> 版本：2.15.0（构建日期 2026-12-27）
>
> 2.15 未新增命令行开关：GUI 升级为 Flux Workbench 并重设计全部弹窗、引入 SDCPP 图标按钮（`assets/icons/ui/`），CLI 继续共享同一套核心与 MCP 服务，版本号与安装包同步 2.15.0。
>
> 2.14 新增渲染式全页联系人中心（站内消息、好友、在线、文件、推送卡片）并升级到 2.14.0，未新增命令行开关。
>
> 2.13 未新增命令行开关：GUI 主界面升级为渲染主壳并接入 zpascal.net 社区中心，CLI 继续共享同一套核心与 MCP 服务，版本号与安装包同步 2.13.0。
>
> 2.12 新增原生 MCP 服务（`--mcp` stdio、`--mcp-http` Streamable HTTP，18 个 `zstudio_*` 工具与 3 个资源）和 `--run-demo`；安装包随装 Z-AgentHub 并预配置指向本 CLI 的 MCP 连接，详见第 5.5 节。
> 2.11 起 CLI 不再依赖种子数据库：每个需要目录的命令先同步网站 bootstrap（`--offline` 用缓存），`--check` 的 `data_source` 说明本次来源，`curated_image_count` 表示在线截图索引条数。
> 适用可执行文件：`bin/zstudio-cli.exe`
> 对应源码：`src/zstudio-cli.lpr`（纯控制台入口）+ `src/zstudio.cli.pas`（与桌面版共享的命令实现）
> 验收脚本：`python tools/verify_cli.py`

本文是 Z-Studio 纯命令行工具的知识体系入口，和 `bin/zstudio-cli.exe`、源码同仓库维护。桌面 GUI 的界面规范见 `docs/UI_DESIGN.md` 与知识库 `91_LAZARUS_UI/LCL/standard-zstudio210.md`；命令行不加载 LCL、不创建窗体、不弹对话框。

## 1. 定位与边界

Z-Studio 现在有两个同版本、同数据、同 JSON 契约的可执行入口：

- `bin/ZStudio.exe`：`pmmake.pms` → `project ZStudio`（LCL GUI）：Windows GUI：桌面界面；仍兼容全部 CLI 开关；支持 `--gui`、`--smoke`
- `bin/zstudio-cli.exe`：`pmmake.pms` → `project ZStudioCli`（console）：Windows Console：**纯命令行**；不链接 LCL/Forms，不加载 `.lfm`，无窗口无弹窗；输出机器可读 JSON


设计要点：

- **命令语义只实现一份**：`src/zstudio.cli.pas` 负责参数解析、公共选项初始化和 18 个命令分支，`zstudio-cli.lpr` 与 `zstudio.lpr` 都调用它，避免两个入口的命令或 JSON 字段漂移。
- **纯命令行不含界面代码**：`ZStudioCli` 的 `kind=console`、`apptype=console`，只依赖 `LazUtils`（提供 `FileUtil`）与核心单元；不依赖 `LCL` / `Interfaces` / `Forms`，工程里没有任何 `.lfm`。
- **GUI 专属开关不冒充 CLI**：`zstudio-cli.exe --gui`、`--smoke` 返回 `ok:false`、`error:"unsupported_mode"`、退出码 2，并提示改用 `ZStudio.exe`；命令行自检请用 `--check`。
- **核心单元复用**：CLI 链接 `ZStudio.Config`、`ZStudio.Util`、`ZStudio.Db`、`ZStudio.Store`、`ZStudio.Engine`、`ZStudio.Env`、`ZStudio.Online`、`ZStudio.Projects`，不链接 `ZStudio.Main`、`ZStudio.Theme`、`ZStudio.Share`、窗体单元和旧的 `render/gdiplus` 单元。

## 2. 构建与工程绑定

`pmmake.pms` 里有两个项目：`ZStudio`（LCL GUI）与 `ZStudioCli`（console）。从仓库根目录执行：

```powershell
pmmake pmmake.pms
pmmake pmmake.pms --build --mode=Release --rebuild
```

构建产物：

- `bin/ZStudio.exe` — 桌面版（LCL，Windows GUI 子系统）
- `bin/zstudio-cli.exe` — 纯命令行版（Windows 控制台子系统）
- `src/zstudio.lpi` / `src/zstudio-cli.lpi` — 由 `pmmake.pms` 生成，不手写，不硬编码盘符绝对路径。

`ZStudioCli` 关键配置：

- `kind = console`、`apptype = console`：确保生成控制台子系统（PE subsystem = 3）。
- `requires = 'LazUtils'`：核心单元用到的 `FileUtil` 来自 LazUtils；不引入 LCL。
- 中间目录 `Temp/dcu/ZStudioCli` 与 GUI 隔离，避免不同编译模式 DCU 混用。
- 可执行文件与 `bin/` 属于构建产物，不提交 Git；只在 Release/安装包分发区提供下载。源码、`.lpi` 与文档提交仓库。

验收命令：

```powershell
python tools/verify_cli.py
```

该脚本只用 Python 标准库，不触碰用户 `%LOCALAPPDATA%\ZStudio` 数据库，检查以下门禁：

1. `pmmake.pms` 的 console 目标声明、无 LCL/Forms 引用；
2. `zstudio-cli.exe` PE subsystem = 3（console）；
3. `zstudio-cli.lpi` 无 `.lfm` / LCL / Forms，包含 `LazUtils`，`GraphicApplication=False`；
4. `--version`、`--help` 列出全部 18 个命令开关；
5. 参数错误 / `--gui` / `--smoke` 返回结构化 JSON 与退出码 2；
6. 临时数据库上的 `--check`、`--check-env`、`--list`、`--search`、`--deps`、`--download-dep` 未知 ID 错误。

## 3. 运行约定与输出契约

### 3.1 一次调用一个动作

每次调用 `zstudio-cli.exe` 只指定一个主命令开关（例如 `--check`、`--list`、`--search`），其他都是公共或命令修饰选项。无参数运行会打印帮助并退出 0；`--help` / `-h` 打印同一份帮助；`--version` 打印 `Z-Studio CLI 2.11.0 (2026-12-26)`。

### 3.2 输出为 JSON

所有业务命令都把**单个 JSON 对象**输出到 stdout；使用 `--out=<file>` 时还会把同一份 JSON 写入文件（UTF-8）。成功统一含 `ok: true` 和 `command`；失败统一含 `ok: false`、`command`、`error`、`message`（或 `log_tail` / `summary`）。

示例：

```json
{
  "ok": true,
  "command": "list",
  "query": "",
  "kind": "demo",
  "category": "",
  "total": 935,
  "returned": 1,
  "items": [
    {
      "kind": "demo",
      "id": "tts-studio",
      "title": "TTS-LF Voice Studio",
      "subtitle": "TTS-LF · _1501_TTS_LF_Studio.exe",
      "category": "文字转语音",
      "repo_id": "TTS-LF",
      "url": "https://github.com/PassByYou888/TTS-LF",
      "featured": 3
    }
  ]
}
```

### 3.3 退出码

- `0`：成功（`ok:true`），或 `--help` / `--version` / 无参数帮助
- `1`：业务失败或自检失败（例如 `--check` 缺项、下载失败、未知依赖资产 `unknown_dependency`）
- `2`：参数解析错误（`command:"cli"`、`error:"invalid_arguments"`）、未知 Demo/仓库/工程目标、或在不支持 GUI 的 `zstudio-cli.exe` 里调用 `--gui` / `--smoke`
- `3`：仅 `--launch <demo-id>`：Demo 在数据库中存在但本机没有可用可执行文件（`error:"demo_not_local"`）


参数解析错误发生在数据库打开之前，`--out` 不生效，错误 JSON 只写到 stdout。

## 4. 公共选项

选项值既支持 `--key value`，也支持 `--key=value`（表格里用 `=` 展示）。未指定的路径/工具优先读 `%LOCALAPPDATA%\ZStudio\settings.ini`，再回退到自动探测。

- `--db=<file>`：指定本机数据库路径；省略时用默认 `%LOCALAPPDATA%\ZStudio\zstudio.db`
- `--seed-db=<file>`：已废弃（2.11 起不再分发种子库，保留参数仅为兼容旧脚本）
- `--offline`：离线模式，只用 `%LOCALAPPDATA%\ZStudio\runtime-cache.json` 缓存，不访问网络
- `--reset-db`：用种子库重置本机数据库（配合 `--db` 可安全做隔离验收）
- `--demo-root=<dir>`：覆盖本机 Demo 根目录
- `--install-root=<dir>`：覆盖本机仓库下载/构建根目录
- `--models-root=<dir>`：覆盖本机模型目录
- `--knowledge-root=<dir>`：覆盖本机知识目录（`--import-kb` 默认来源）
- `--pmmake=<file>`：指定 `pmmake` 可执行文件
- `--modelscope=<file>`：指定 `modelscope` CLI
- `--python=<file>`：指定 Python 解释器
- `--tools-dir=<dir>`：覆盖内嵌工具根目录（git/curl/7z/python/pmmake）
- `--source=github|gitee`：仓库下载优先源；缺省读设置中的 `[download] source`
- `--pip-mirror=auto|tsinghua|aliyun|tencent|ustc|huawei|pypi|URL`：Python 依赖镜像偏好；`auto` 实测国内镜像速度后选择，失败自动切换候选
- `--site-base=<url>`：覆盖站点地址，默认 `https://zpascal.net`，用于 `--sync-site` 与依赖多源解析
- `--out=<file>`：把响应 JSON 额外写入文件（UTF-8）
- `--force`：仓库/模型/依赖下载时强制重新下载
- `--no-build`：`--run-repo` 禁止自动构建
- `--kind=<demo|repo|model|knowledge|project|update>`：`--list` / `--search` 的类型筛选
- `--category=<text>`：`--list` / `--search` 的分类筛选
- `--limit=<n>`：列表/搜索返回条数上限，默认 100
- `--include=<pattern>`：模型下载（含 `--download-bundle`）只下载匹配文件
- `--target=<repo-id|dir|modelscope>`：`--prepare-env` 的目标；也可用于 `--project-env` 指定工程目录
- `--project-dir=<dir>`：工程接入目标目录；也可作为 `--project-env` 的目录来源
- `--dest=<dir>`：`--download-dep` / `--download-url` / `--project-env` 的目标目录（按命令语义使用）
- `--python-version=<版本>`：工程独立环境要求的 Python 版本（如 `3.12`）
- `--torch-variant=auto|cpu|cu118|cu121|cu124`：工程独立环境的 PyTorch 后端；`auto` 识别 NVIDIA GPU
- `--with-torch`：工程独立环境同时安装 PyTorch
- `--project-name=<name>`：`--integrate-project` 的工程名
- `--repo-name=<name>`：`--integrate-project` 引用的仓库名
- `--mcp`：以 MCP stdio 服务运行（阻塞式 JSON-RPC 会话，供 Z-AgentHub / AI 客户端连接）
- `--mcp-http`：以 MCP Streamable HTTP 服务运行（`POST /mcp`、`GET /healthz`）；配合 `--mcp-host=<ip>`（默认 127.0.0.1）、`--mcp-port=<port>`（默认 18765）、`--mcp-token=<token>`（可选 Bearer 校验）
- `--run-demo <demo-id>`：一键准备并运行 Demo（下载依赖/环境/构建的自动化闭环，替代原 `--launch` 的手动步骤）
- `--help`、`-h`、`--version`：帮助与版本（2.12 起 `--version` 与 `--help` 为独立可执行入口）


> 说明：核心配置解析支持 `--opt=value`；开关型选项只需写 `--force`、`--reset-db`、`--no-build`、`--with-torch`。

## 5. 命令总览

18 个主命令分成四组：

- 自检与环境：`--check`、`--check-env`、`--prepare-env`、`--probe-pip`、`--project-env`：数据库/工具自检、环境诊断、Python/C++/ModelScope 准备、PyPI 镜像测速、按项目的独立 Python/PyTorch 环境
- 数据与知识：`--list`、`--search`、`--import-kb`、`--sync-site`：列出/检索 SQLite 条目、导入本地 Markdown、同步站点项目与更新动态
- 下载与运行：`--launch`、`--download-repo`、`--run-repo`、`--download-model`、`--download-bundle`、`--deps`、`--download-dep`、`--download-url`：启动本机 Demo、下载/构建仓库、下载模型或组合包、列出并下载 LingoFuse/C/C++ 依赖、任意 URL 多源下载
- 工程接入：`--integrate-project`：把本地/已下载的 Pascal 仓库接入已有或新建 Pascal 工程
- MCP 服务（2.12）：`--mcp`、`--mcp-http`：把同一套 Z-Studio 能力以 MCP 工具/资源暴露给 AI 客户端与 Z-AgentHub


### 5.1 自检与环境

#### `--check`

```powershell
bin/zstudio-cli.exe --check --out=check.json
```

检查数据库计数、Schema 版本（当前 Schema 5）、种子更新时间、站点项目/更新动态、Demo 内置预览图统计、本机工具发现情况（Python、CMake、C++ 编译器、MSBuild、Make、Ninja、pmmake、ModelScope、内嵌工具）。`ok:true` 退出 0，否则退出 1。

主要输出字段：`ok`、`command`、`version`、`data_source`（network/cache）、`dataset_version`、`data_synced_at`、`schema_version`（6）、`seed_updated_at`、`image_count`、`demo_image_rows`、`runtime_download_packages`、`runtime_dependency_assets`、`runtime_data`、`repo_count`、`demo_count`、`model_count`、`knowledge_count`、`project_count`、`update_count`、`curated_demo_count`、`curated_image_count`、`environment`（`python_found`/`python_exe`/`pmmake_found`/`cmake_found`/`cpp_compiler_found`/`msbuild_found`/`managed_modelscope_found` 等）、`tools`（`tools_dir`/`git_bundled`/`curl_bundled`/`sevenzip_bundled`/`python_bundled`/`pmmake_bundled`/`download_source`/`bundle_model_example`）。

#### `--check-env`

```powershell
bin/zstudio-cli.exe --check-env --out=env.json
```

输出环境诊断：Python 解释器/启动器、git、CMake、g++/clang++/MSVC `cl.exe`、MSBuild、Make、Ninja、VS 生成器、pmmake、系统与托管的 ModelScope，以及 `python_ok`、`cpp_ok`、`modelscope_ready`。环境不完整时返回 `ok:false` 与退出码 1（仍为合法 JSON）。

#### `--prepare-env`

```powershell
bin/zstudio-cli.exe --prepare-env --target="<RepoOrDir>" --python="<PythonDir>\python.exe" --out=prepare.json
bin/zstudio-cli.exe --prepare-env --target=modelscope --out=modelscope-env.json
bin/zstudio-cli.exe --prepare-env --target="<RepoOrDir>" --pip-mirror=huawei --out=prepare.json
```

- `--target=<repo-id|dir>`：为目标仓库/目录准备 Python `.venv` 并安装依赖，或按工程配置构建 C++ 工程。
- `--target=modelscope`：引导托管 ModelScope 虚拟环境。
- 不指定目标：做环境自检与 ModelScope 引导。
- `--pip-mirror` 覆盖本次 PyPI 镜像偏好。

输出字段：`ok`、`command`、`target`、`repo_id`、`repo_path`、`tool_path`、`download_success`、`python_env_success`、`build_success`、`has_build_config`、`log_file`、`log_tail`；未知仓库返回 `error:"unknown_repo"` 与退出码 2。

#### `--probe-pip`

```powershell
bin/zstudio-cli.exe --probe-pip --pip-mirror=auto --out=pip-mirrors.json
```

实测各 PyPI 镜像 `simple/pip/` 的可用性与速度，输出 `ok`、`command`、`healthy_count`、`preference`、`selected_key`、`selected_name`、`selected_url`、`mirrors`、`order`（回退顺序）、`log_file`、`summary`。偏好来自 `--pip-mirror`、环境变量 `ZSTUDIO_PIP_MIRROR` 或设置文件。

#### `--project-env`

```powershell
bin/zstudio-cli.exe --project-env "<ProjectDir>" --python-version=3.12 --torch-variant=cu121 --with-torch --out=project-env.json
```

在指定项目目录创建独立的 `.venv`、`.zstudio/env.json` 与 `run-project.cmd` / `run-project.sh`；每个项目可分别指定 Python 版本与 PyTorch 后端（`auto`、`cpu`、`cu118`、`cu121`、`cu124`）。可用 `--dest` 覆盖目标目录，用 `--python` 指定基础解释器。

输出字段：`ok`、`command`、`project_dir`、`python_version`、`torch_variant`、`env_config`、`run_script_windows`、`run_script_posix`、`venv`、`log_file`、`summary`；没有项目目录时 `error:"missing_project"` 退出码 1。

### 5.2 数据、检索与站点同步

#### `--list`

```powershell
bin/zstudio-cli.exe --list --kind=repo --limit=20 --out=repos.json
```

列出数据库条目，支持 `--kind`（`demo`/`repo`/`model`/`knowledge`/`project`/`update`）、`--category`、`--limit`。输出 `ok`、`command`、`query`、`kind`、`category`、`total`、`returned`、`items`；每个条目至少含 `kind`、`id`、`title`、`subtitle`、`category`、`url`（Demo 另含 `repo_id`、`featured` 等）。

#### `--search`

```powershell
bin/zstudio-cli.exe --search "语音" --out=search.json
```

统一检索 SQLite 搜索索引，支持与 `--list` 相同的 `kind`、`category`、`limit` 筛选；结果条目带 `url` 字段，可用于脚本跳转。输出 `ok`、`command`、`query`、`kind`、`category`、`total`、`returned`、`items`。

#### `--import-kb`

```powershell
bin/zstudio-cli.exe --import-kb="<MarkdownDir>" --out=import.json
```

把本机 Markdown 目录导入本机数据库的 `knowledge` 表（不修改公开种子库）。省略 `=<dir>` 时使用设置中的知识目录。输出 `ok`、`command`、`dir`、`imported`、`skipped`、`knowledge_count`、`message`。

#### `--sync-site`

```powershell
bin/zstudio-cli.exe --sync-site --site-base="https://zpascal.net" --out=sync.json
```

通过 WinHTTP 拉取站点项目与更新动态，在一个事务内替换本机数据库中的 `site_projects` / `site_updates` 并刷新搜索索引；失败不会清空原有内容。输出 `ok`、`command`、`site_base`、`project_count`、`update_count`、`total_project_count`、`total_update_count`；失败时带 `message` 和非零退出码。

### 5.3 下载、依赖库与运行

#### `--launch <demo-id>`

```powershell
bin/zstudio-cli.exe --launch chart-overview --demo-root="<DemoRoot>" --out=launch.json
```

启动本机已有的 Demo 可执行文件并返回 `pid`。输出 `ok`、`command`、`demo_id`、`repo_id`、`exe_path`、`pid`、`requires_local_service`。数据库没有该 Demo 返回 `error:"unknown_demo"` 退出码 2；本机找不到可执行文件返回 `error:"demo_not_local"` 退出码 3。

#### `--download-repo <repo-id>`

```powershell
bin/zstudio-cli.exe --download-repo Z-Opus --install-root="<ReposDir>" --out=repo.json
```

下载或更新仓库（`git clone --depth 1`，优先当前下载源，失败自动切换另一源并回退 ZIP 镜像）。`--force` 强制重拉。输出仓库路径、所用源、文件检查与日志摘要（`ok`、`command`、`repo_id`、`repo_path`、`log_tail` 等）。

#### `--run-repo <repo-id>`

```powershell
bin/zstudio-cli.exe --run-repo zExpression --install-root="<ReposDir>" --pmmake="<pmmake.exe>" --out=runrepo.json
```

下载仓库并执行与 GUI 一键运行一致的闭环：有代表 Demo 时定位/构建并运行；没有代表 Demo 时下载并构建（存在 `pmmake.pms` 且未指定 `--no-build` 时）。`--no-build` 关闭构建。

#### `--download-model <owner/name>`

```powershell
bin/zstudio-cli.exe --download-model PassByYou888/tts-lf-kokoro --models-root="<ModelsDir>" --out=model.json
```

调用 ModelScope CLI 下载模型到本机模型目录；`--include=<PATTERN>` 只下载匹配文件；`--force` 强制重下。输出 `ok`、`command`、`model_id`、`model_path`、`include_pattern`、`log_file`、`log_tail`。

#### `--download-bundle <repo-id>`

```powershell
bin/zstudio-cli.exe --download-bundle zTTS-Kokoro --source=gitee --install-root="<ReposDir>" --models-root="<ModelsDir>" --out=bundle.json
```

一次下载仓库与配套模型；支持 `--source=github|gitee`、`--include=<PATTERN>`、`--force`。输出 `ok`、`command`、`repo_id`、`repo_path`、`model_id`、`model_path`、`download_source`、`log_file`、`log_tail`；未知仓库 `error:"unknown_repo"` 退出码 2。

#### `--deps`

```powershell
bin/zstudio-cli.exe --deps --out=deps.json
```

列出在线依赖资产目录，当前共 **23 项**，覆盖 LingoFuse 多平台动态库、Win64 DLL/CodeGen 工具、Z-Raster FFmpeg 多平台运行库。每项包含：

- `id`（例如 `lingo-windows-x64`、`lingo-linux-arm64`、`lingo-macos-arm64`、`lingo-freebsd-x64`、`ffmpeg-win64`、`ffmpeg-android-arm64`）
- `title`、`category`、`platform`、`detail`、`repo`、`tag`、`asset`
- `channels`：按 `zpascal` → `github` → `gitee` 顺序列出的三段直链（`key=url` 字符串）

输出：`ok`、`command`、`count`、`items`。这是“下载什么平台、哪个动态库”的发现入口。

#### `--download-dep <id>`

```powershell
bin/zstudio-cli.exe --deps --out=deps.json
bin/zstudio-cli.exe --download-dep lingo-linux-arm64 --dest="<DepsDir>" --source=github --out=dep.json
```

按 `--deps` 中的 ID 下载指定平台的依赖资产，默认保存到 `%LOCALAPPDATA%\ZStudio\deps\<category>\<platform>\`（`--dest` 可覆盖）。按 `--source` 优先尝试，失败自动切换到其他渠道并记录日志。输出 `ok`、`command`、`id`、`title`、`platform`、`asset`、`dest_dir`、`saved_path`、`bytes`、`used_source`、`log_file`、`summary`、`channels`；未知 ID 返回 `error:"unknown_dependency"` 退出码 1。

#### `--download-url <URL|URL1|URL2>`

```powershell
bin/zstudio-cli.exe --download-url "https://example.com/tool.zip|https://mirror.example.com/tool.zip" --dest="<DepsDir>" --out=url.json
```

下载任意 URL 指向的安装包/压缩包/模型/DLL；可用 `|` 分隔多个直链，工具会自动展开 GitHub/Gitee Release 三源并去重。默认保存到 `%LOCALAPPDATA%\ZStudio\deps\custom\`。输出 `ok`、`command`、`url`、`dest_dir`、`saved_path`、`bytes`、`used_source`、`log_file`、`summary`、`channels`；空 URL 返回 `error:"empty_url"` 退出码 1。

### 5.4 工程接入

#### `--integrate-project <repo-dir-or-id>`

```powershell
bin/zstudio-cli.exe --integrate-project "<RepoDirOrId>" --project-name "MyApp" --project-dir "<ProjectDir>" --pmmake="<pmmake.exe>" --out=integrate.json
```

把本地或已下载的 Pascal 仓库通过 PascalMake 接入已有/新建的 Pascal 工程：生成或追加 `pmmake.pms` 的相对 `unitpath` 引用，并调用 `pmmake` 生成/刷新 `.lpi` / `.dproj`。可用 `--repo-name` 指定引用名。

输出：`ok`、`command`、`repo_id`、`repo_name`、`repo_dir`、`project_name`、`project_dir`、`project_kind`、`pmmake_file`、`unit_dir_count`、`unit_paths`、`sample_uses`、`generated_files`、`message`、`log_tail`；仓库未下载或不存在返回 `repo_not_downloaded` / `repo_not_found_or_not_local`，退出码 2。

### 5.5 MCP 服务（2.12）

Z-Studio 自带原生 MCP 服务（源码 `src/zstudio.mcp.pas`），与 CLI/GUI 共享同一套核心，协议版本 `2025-06-18`，serverInfo `z-studio` / `Z-Studio` / `2.13.0`。

- stdio：`zstudio-cli.exe --mcp`（或 `ZStudio.exe --mcp`），适合 Z-AgentHub 等本机 AI 客户端。
- Streamable HTTP：`zstudio-cli.exe --mcp-http --mcp-host=127.0.0.1 --mcp-port=18765 [--mcp-token=<token>]`，`POST /mcp` 处理 JSON-RPC，`GET /healthz` 返回健康信息；配置 `--mcp-token` 后请求需带 `Authorization: Bearer <token>`。
- 18 个工具：`zstudio_status`、`zstudio_search`、`zstudio_check_environment`、`zstudio_list_dependencies`、`zstudio_prepare_environment`、`zstudio_download_repo`、`zstudio_run_repo`、`zstudio_run_demo`、`zstudio_download_model`、`zstudio_download_bundle`、`zstudio_download_dependency`、`zstudio_download_url`、`zstudio_prepare_project_env`、`zstudio_integrate_project`、`zstudio_sync_data`、`zstudio_import_knowledge`、`zstudio_probe_pip`、`zstudio_open_gui`。
- 3 个资源：`zstudio://guide`、`zstudio://status`、`zstudio://dependencies`。
- 通用 `mcpServers` 配置片段（路径按实际安装目录替换）：

```json
{
  "mcpServers": {
    "zstudio": {
      "command": "<Z-Studio 安装目录>/zstudio-cli.exe",
      "args": ["--mcp"]
    }
  }
}
```

- 安装包集成：`ZStudio-Setup-2.13.0.exe` 在 `{app}\agenthub\` 内嵌 Z-AgentHub，并自动生成 `z_agenthub.json`，其中 `sources.mcp_servers[0]` 指向本目录 `zstudio-cli.exe --mcp`；GUI `菜单 ▾ → AI 助手 / MCP 接入…` 可查看就绪状态与一键复制配置。

## 6. 典型脚本用法

### 6.1 PowerShell：检查 + 过滤失败

```powershell
$cli = "bin\zstudio-cli.exe"
$out = Join-Path $env:TEMP "zstudio-check.json"
& $cli --check --db="$env:LOCALAPPDATA\ZStudio\zstudio.db" --out=$out
if ($LASTEXITCODE -ne 0) {
  $r = Get-Content $out -Raw -Encoding UTF8 | ConvertFrom-Json
  throw "Z-Studio 自检失败: $($r.message)"
}
```

### 6.2 Python：用隔离数据库跑验收

```python
import json, subprocess, tempfile
from pathlib import Path

exe = Path("bin/zstudio-cli.exe")
tmp = Path(tempfile.mkdtemp())
p = subprocess.run(
    [str(exe), "--check", f"--db={tmp/'zstudio.db'}",
     "--reset-db", f"--out={tmp/'check.json'}"],
    capture_output=True, text=True, check=False,
)
data = json.loads(p.stdout)
assert p.returncode == 0 and data["ok"] is True
```

### 6.3 按平台下载 Lingo 动态库 + 准备独立 Python/PyTorch 工程

```powershell
bin/zstudio-cli.exe --deps --out=deps.json
bin/zstudio-cli.exe --download-dep lingo-windows-x64 --dest="<DepsDir>\lingo-win64" --out=dep-win.json
bin/zstudio-cli.exe --download-dep lingo-linux-arm64 --dest="<DepsDir>\lingo-linux-arm64" --out=dep-arm.json
bin/zstudio-cli.exe --project-env "<WorkDir>\my-tts" --python-version=3.12 --torch-variant=cu121 --with-torch --out=env.json
```

### 6.4 下载并接入 Pascal 仓库

```powershell
bin/zstudio-cli.exe --download-repo Z-Opus --install-root="<ReposDir>" --out=repo.json
bin/zstudio-cli.exe --integrate-project "<ReposDir>\Z-Opus" --project-name "MyApp" --project-dir "<WorkDir>\MyApp" --pmmake="<pmmake.exe>" --out=integrate.json
```

### 6.5 MCP / AI 操作

```powershell
# Z-AgentHub 或任意 MCP 客户端通过 stdio 连接（安装包已预置 z_agenthub.json）
bin/zstudio-cli.exe --mcp
# 本机 HTTP 端点（可选 token）
bin/zstudio-cli.exe --mcp-http --mcp-host=127.0.0.1 --mcp-port=18765 --mcp-token=local-dev
# 一键运行 Demo（AI 可调用 zstudio_run_demo 达到同等效果）
bin/zstudio-cli.exe --run-demo tts-studio --out=rundemo.json
```

在 Z-AgentHub 中直接对 AI 说「帮我搜索语音相关 Demo 并运行」即可，Agent 会按需调用 `zstudio_search`、`zstudio_run_demo` 等工具完成下载、环境准备与运行；未配置模型时可在 Z-AgentHub 设置中填写 provider/model 或连接本机 LM Studio（`http://127.0.0.1:1234/v1`）。

## 7. 数据、配置与路径优先级

- 本机默认目录：`%LOCALAPPDATA%\ZStudio\`，包含 `zstudio.db`、`settings.ini`、`tools\`、`deps\`、`models\`、`logs\`、`share\` 等。
- 命令行显式覆盖（`--db`、`--demo-root`、`--install-root`、`--models-root`、`--knowledge-root`、`--tools-dir` 等）优先级最高；未指定时读取 `settings.ini`，再按程序目录/父目录探测。
- 环境变量：`ZSTUDIO_PIP_MIRROR` 覆盖 PyPI 镜像偏好；`ZSTUDIO_PYTHON` 可指定 Python 解释器；`ZSTUDIO_TOOLS` 可覆盖内嵌工具目录（细节见 `src/zstudio.config.pas` 的路径解析）。
- 2.11 起不再分发种子库：所有命令首次打开数据库时都会从 `https://zpascal.net/api/zstudio/bootstrap.json` 同步运行数据（目录、在线截图 URL 索引、下载规则），并把整份 bundle 缓存为 `%LOCALAPPDATA%\ZStudio\runtime-cache.json`；`--reset-db` 删除本机库后重新联网同步；`--offline` 只用缓存。
- 失败回退：仓库下载按 `--source` → 另一源 → ZIP 镜像；依赖下载按 `zpascal` → `github` → `gitee`；PyPI 镜像按测速顺序和失败自动切换。

## 8. 与桌面 GUI 的对应关系

- 启动主界面、设置、预览图查看、主题切换、一键传播：无对应（桌面专属；CLI 不启动窗口）
- 数据库/资产自检：`--check`
- 设置页环境诊断 / 准备模型环境：`--check-env` / `--prepare-env`
- 设置页 pip 镜像测速：`--probe-pip`
- 主列表与搜索：`--list` / `--search`
- 一键运行 Demo：`--launch <demo-id>`（本机已有可执行文件）
- 下载/运行仓库、项目+模型组合下载：`--download-repo` / `--run-repo` / `--download-bundle`
- 模型下载：`--download-model`
- 依赖库中心（LingoFuse / C/C++ 运行库多平台）：`--deps` / `--download-dep` / `--download-url`
- 项目独立 Python/PyTorch 环境：`--project-env`
- 项目接入向导：`--integrate-project`
- 知识导入 / 站点同步：`--import-kb` / `--sync-site`
- GUI 截图冒烟：仅 `ZStudio.exe --smoke`；CLI 用 `--check` 做无界面自检
- AI 助手 / MCP 接入弹窗（2.12）：无 GUI 弹窗；CLI 提供 `--mcp` / `--mcp-http` 服务与 `--run-demo`，桌面端弹窗展示配置并启动 Z-AgentHub


`ZStudio.exe` 仍保留同样的 CLI 开关（共享 `ZStudio.Cli`），但它是 GUI 子系统，脚本自动化应优先调用 `bin/zstudio-cli.exe` 并用 `--out` 或 stdout 读取 JSON。

## 9. 维护门禁

- 修改 `src/zstudio.cli.pas` 的命令、选项、JSON 字段或退出码时，必须同步更新本文、`README.md`、`README_en.md`、`llms.txt`、`docs/USAGE.md` 与知识库 `10_MAP/Z-Studio命令行CLI工具知识体系.md`。
- 每次改动后执行 `pmmake pmmake.pms --build --mode=Release --rebuild` 与 `python tools/verify_cli.py`；若改到共享核心单元，再跑 `ZStudio.exe --smoke` 回归桌面端。
- `zstudio-cli.exe` 属构建产物，不提交 Git；Release 分发时与桌面版同版本号、同构建日期。
- 纯命令行目标不得引入 `Interfaces`、`Forms`、`LCL`、`.lfm` 或桌面窗体单元；需要新增核心能力时放入无 LCL 依赖的核心单元。

## 10. 已知边界

- 当前核心单元使用 Windows API（WinHTTP、ShellApi 等），纯命令行版与桌面版一样是 Windows 目标；跨平台控制台移植需先解耦这些平台单元。
- `--download-*`、`--sync-site`、`--probe-pip` 需要网络；私有模型可能要求 ModelScope 登录态。
- `--launch` 只负责启动本机已有 Demo 可执行文件，不替代 `--run-repo` 的下载/构建闭环。
- `--smoke` 的截图断言与 `--show-share` 等桌面交互只存在于 `ZStudio.exe`；CLI 只做 JSON 命令与退出码。
- 2.12 MCP 服务为 Windows 实现（复用 WinHTTP 等平台单元），默认只监听本机 `127.0.0.1`；跨平台客户端连接需自行做好网络与 token 隔离。Z-AgentHub 预置配置不绑定云模型密钥，需本机 OpenAI 兼容端点或用户自行填写 provider/model。
