# Z-Studio 2.1 验收记录

日期：2026-12-23

## 验收范围

本记录对应 Z-Studio 2.1 数据库驱动版本：在 2.0 基础上新增站点项目与更新动态数据接入、SQLite Schema 3 原地迁移、WinHTTP 在线同步、界面站点条目展示与操作、搜索结果 URL 回填；Lazarus + FPC（LCL）实现，公开种子库覆盖仓库 81、Demo 935、ModelScope 模型 77、知识 95、站点项目 21、更新动态 43。验收在临时数据库副本与临时测试目录中执行，未污染公开种子库。

## 构建验收

- 执行：`pmmake.pms` 生成 `src/zstudio.lpi` 后执行 `pmmake pmmake.pms --build --mode=Release`。
- Release 模式由 Lazarus 4.8 调用 FPC 3.2.2 真实编译，结果 0 warnings、0 failures，生成 `bin/ZStudio.exe`（2,968,064 字节，约 2.97 MB）。
- 工程单元列表新增 `zstudio.online`（WinHTTP 在线同步），与 `zstudio.util`、`zstudio.db`、`zstudio.config`、`zstudio.store`、`zstudio.engine`、`zstudio.main`、`zstudio.settings` 一同编译。
- 检查 `.lpi`：无盘符绝对路径；`.lfm` 与 `.pas` 成对，控件与事件处理在 published 区；界面正文不小于 12pt。

## 数据库验收

- 种子库：`data/zstudio.db`，SQLite Schema 3，3,575,808 字节，`app_version=2.1.0`，`schema_version=3`。
- 计数：`repos=81`、`demos=935`、`models=77`、`knowledge=95`、`site_projects=21`、`site_updates=43`；其中精选 Demo 6 个、精选截图 6 张；`search_index` 与六类主表一致。
- 新增表：`site_projects`、`site_updates`；`search_index` 增加 `url` 列并回填仓库、Demo、模型、知识与站点条目的公开链接。
- 种子 JSON：`data/seed/repos.json`、`demos.json`、`models.json`、`knowledge.json`、`site_projects.json`、`site_updates.json`、`site_meta.json` 均已生成并随仓库提交；`tools/collect_assets.py`、`tools/sync_site.py` 与 `tools/build_db.py` 可重复构建。
- 站点元信息：`site_meta.json` 记录 `synced_at=2026-12-23T19:06:02+08:00`、`projects_generated_at=2026-12-23T18:52:02+08:00`、`updates_generated_at=2026-12-23T18:52:02+08:00`，项目 21 条、更新 43 条。

## 站点数据同步验收

### 维护脚本抓取与种子库重建

- 命令：`python tools/sync_site.py --base https://zpascal.net --out-dir data/seed`。
- 结果：成功抓取站点 `projects` 21 条、`updates` 43 条，写入 `site_projects.json`、`site_updates.json`、`site_meta.json`。
- 命令：`python tools/build_db.py --seed-dir data/seed --out data/zstudio.db`。
- 结果：重建 `data/zstudio.db` 成功，SQLite Schema 3，3,575,808 字节，六类计数为 81 / 935 / 77 / 95 / 21 / 43。

### Schema 2 旧库原地迁移与 CLI 在线同步

- 准备：使用 2.0 时期的 Schema 2 临时数据库副本（不含站点表，`search_index` 无 `url` 列）。
- 命令：`bin/ZStudio.exe --sync-site --site-base=https://zpascal.net --db=<OldSchema2Db> --out=<sync.json>`。
- 结果：退出码 0；`ok=true`；`command=sync-site`；`site_base=https://zpascal.net`；`project_count=21`；`update_count=43`；`total_project_count=21`；`total_update_count=43`。
- 迁移结果：原库自动升级到 Schema 3，新增 `site_projects`、`site_updates` 表与 `search_index.url` 列；同步后的临时库大小为 3,543,040 字节；`local_state` 与导入知识保留。

### 统一检索 URL 回填

- 命令：`bin/ZStudio.exe --search "语音" --db=<FreshTempDb> --limit 3 --out=<search.json>`。
- 结果：退出码 0；`ok=true`；`total=105`；`returned=3`；命中 TTS-LF Voice Studio、zASR-SenseVoice LCL 与 TTS-LF 仓库；各条目 `url` 字段均非空并指向对应 GitHub 仓库（修复了 2.0 搜索结果 `url` 为空的问题）。
- 站点数据接入后，按类型 `project` 与 `update` 的列表查询可返回站点项目 21 条、更新动态 43 条，按日期倒序展示更新动态。

## GUI 冒烟与截图验收

- 命令：`bin/ZStudio.exe --smoke --db=<SmokeDb> --demo-root=<DemoRoot> --shot-dir=<Shots> --out=<smoke.json>`。
- 结果：退出码 0；`ok=true`；`repo_count=81`、`demo_count=935`、`model_count=77`、`knowledge_count=95`、`project_count=21`、`update_count=43`；`default_visible=300`；`search_voice_total=11`、`search_voice_visible=11`；`detail_opened=true`、`model_opened=true`、`knowledge_opened=true`、`site_project_opened=true`、`site_update_opened=true`；`errors=[]`。
- 生成 6 张真实客户区截图：`zstudio_main.png`、`zstudio_filtered.png`、`zstudio_detail.png`、`zstudio_models.png`、`zstudio_knowledge.png`、`zstudio_site.png`，均为 1280 × 860 客户区。
- 目检确认：
  - 主界面标题与统计栏为 2.1，显示仓库、Demo、模型、知识、站点项目、更新动态六类计数；搜索与筛选栏、结果列表、详情与操作按钮布局正常。
  - 搜索“语音”并筛选演示后显示 11 条演示，右侧详情与截图更新。
  - 精选 Demo 详情为 Z-Chart Overview，含问题、场景、输入输出、依赖、仓库、可执行文件相对路径与操作按钮。
  - 模型详情显示 ModelScope 模型名称、任务、可见性、许可、下载量、页面与 Download 命令；标题完整换行不裁切。
  - 知识详情正常显示正文与操作按钮。
  - 站点项目列表为 21 条，选中 Z-Studio Desktop 后右侧显示项目页、仓库、分类、状态、语言、星标等字段与“打开项目页 / 打开仓库”操作；顶部“同步站点数据”按钮可见。
  - 6 张公开截图未出现盘符绝对路径、用户名或本机隐私信息；源码与种子 JSON 同样未写入机器绝对路径。

## 公开站点事实同步复核

- `https://zpascal.net/zstudio.html` 已更新为 Z-Studio 2.1 口径，包含 SQLite Schema 3、81 仓库、935 Demo、77 模型、95 知识、21 站点项目、43 更新动态、`--sync-site`、2 个 `.lfm` 窗体与 6 张真实截图，不再出现 2.0 的“6 个高频入口 / 三张真实界面 / 3 个 .lfm / --catalog”旧口径。
- `https://zpascal.net/index.html`、`https://zpascal.net/capabilities.html`、`https://zpascal.net/capability/zstudio-desktop.html`、`https://zpascal.net/catalog.json`、`https://zpascal.net/llms.txt` 的 Z-Studio 文案与截图已同步到 2.1，并已通过公网回读确认。
- 本次站点更新采用仅含 Z-Studio 相关文件的最小补丁部署，没有覆盖线上其他页面、论坛数据或图库目录；`gallery.html` 等图库入口不在本次 Z-Studio 更新范围内。

## 2.0 执行链回归说明

- 本次 2.1 修改集中在数据层、在线同步、界面站点条目与相关文档；仓库下载、仓库构建、模型下载、Demo 启动与知识导入的引擎实现未改动。
- 以下 2.0 验收实测结果继续适用于当前引擎：`--download-repo Z-Opus` 下载成功；`--run-repo zExpression` 下载并构建 10 个项目（9 个 lpi 加 1 个 dproj）全部成功；`--download-model PassByYou888/tts-lf-kokoro --include README.md` 下载成功（目标目录存在 README.md）；`--launch chart-overview` 返回 PID 且进程存活；`--import-kb` 导入 1 篇本地 Markdown 后知识计数变为 96 并检索命中。
- 2.1 未重新执行全量模型权重下载、未重新执行 `zExpression` 全量构建与本地服务联调；上述项目作为未在本轮重跑的回归项如实披露。

## 已知边界与未自动化项

- TTS-LF、zASR-SenseVoice、zCaption Studio 依赖各自本地服务；本次验收未启动这些服务，只验收了它们在数据库与界面中的依赖标记、本机就绪检测与启动入口；服务联调需在对应本地服务运行时另行验证。
- GUI 中“同步站点数据 / 一键运行 / 一键下载模型”等按钮的鼠标级自动化点击未逐一执行；按钮调用的 `ReplaceSiteContent`、仓库下载、构建、模型下载、Demo 启动与知识导入逻辑已通过同一套引擎函数的 CLI 模式实测。
- 站点同步依赖网络与 `zpascal.net` 公开 API；页面抓取失败时返回非零退出码并带 `message`，不会清空原有站点数据，离线时仍可浏览数据库已有内容。
- 模型下载仅以 `--include README.md` 验证链路；完整模型权重体量大，未在本次验收中全量下载。
- 设置窗口的系统文件夹选择对话框未做鼠标级自动化点击；路径解析优先级与保存逻辑已随构建与 CLI 覆盖测试。
- `pmmake` 默认未加入系统 PATH；界面首次使用前需在设置中指定路径或设置 `ZSTUDIO_PMMAKE`。
- 未在 macOS / Linux 实跑，未做 Delphi 兼容构建；未做自动更新与安装器。
- 默认不自动 push；本地 Git 提交完成后，远程仓库创建、推送与 Release 由发布步骤另行处理。

## 结论

Z-Studio 2.1 的 SQLite Schema 3 数据库体系、站点项目与更新动态接入、Schema 2 旧库原地迁移、WinHTTP 在线同步、搜索结果 URL 回填、数据库驱动 LCL 界面扩展、CLI 检查/检索/同步/冒烟与 6 张真实界面截图验收通过；公开站点 Z-Studio 入口已更新并回读复核；已明确未验证边界，无未披露的伪造或模拟结果。