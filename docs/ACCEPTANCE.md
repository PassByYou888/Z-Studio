# Z-Studio 2.2 验收记录

日期：2026-12-23

## 验收范围

本记录对应 Z-Studio 2.2 体验改造版本：在 2.1 数据库驱动版本基础上，将界面重写为单 TForm 全自绘深色界面（内嵌 GDI+ 双缓冲渲染层，无 `.lfm` 文件），为后台仓库 / Demo / 模型任务加入阶段提示、百分比进度条与取消能力，补充结构化详情、任务中心、设置模态层与 Toast，并同步更新文档、截图与 zpascal.net 公开站点。公开种子库仍覆盖仓库 81、Demo 935、ModelScope 模型 77、知识 95、站点项目 21、更新动态 43。

## 构建验收

- 执行：`pmmake.pms` 生成 `src/zstudio.lpi` 后执行 `pmmake pmmake.pms --build --mode=Release`。
- `pmmake.pms --dry-run` 结果：`projects=1 dproj=0 lpi=1 failed=0 warnings=0`。
- Release 模式由 Lazarus 4.8 调用 FPC 3.2.2 真实编译，结果 0 warnings、0 failures，生成 `bin/ZStudio.exe`（2,992,128 字节，约 2.99 MB）。
- 工程单元：`zstudio.lpr` 与 `zstudio.util`、`zstudio.db`、`zstudio.config`、`zstudio.store`、`zstudio.online`、`zstudio.engine`、`zstudio.render`、`zstudio.gdiplus`、`zstudio.main` 一同编译。
- 界面结构：单 `TForm` 全自绘主窗体，不含标准 LCL 可视控件，无 `.lfm` 文件；自绘例外理由、渲染分层与设计规范记录在 `docs/UI_DESIGN.md`。`src/zstudio.main.lfm`、`src/zstudio.settings.pas`、`src/zstudio.settings.lfm` 已移除。
- 渲染实现：`zstudio.gdiplus.pas` 声明系统 `gdiplus.dll` 扁平 API，`zstudio.render.pas` 提供双缓冲矢量绘制、圆角卡片、渐变、裁剪、文本测量换行与省略号、图片 Cover 裁切等能力；不直接引用外部 Z.DrawEngine 源码，保持仓库克隆即可构建。

## 界面与后台任务验收

- 主界面：Aurora 深色背景、顶部品牌与六类 KPI 统计卡、搜索框、七个类型筛选 chip、分类下拉、同步站点 / 设置按钮、发现列表、右侧结构化详情卡、底部任务中心、自绘设置模态层、Toast 与状态栏。
- 输入与交互：支持 UTF-8 搜索与设置文本编辑、`Ctrl+F` 聚焦搜索、`Enter` 打开、`Esc` 关闭弹层或清空、鼠标滚轮与滚动条。
- 详情展示：按全角冒号与标签长度解析结构化段落，长标签独立分段并带青色竖条；无截图条目自动收紧详情头部空白；知识、站点项目、更新动态等操作按钮去重，避免“复制链接 / 打开来源”重复。
- 后台任务进度：`zstudio.engine.pas` 通过临界区保存任务进度快照，`ReportProgress` / `RequestCancel` / `CancelRequested` / `Snapshot` 供界面线程安全读取；UI 每 120 ms 轮询快照刷新，不阻塞界面线程。
- 阶段与进度：Demo 任务阶段为 `3% → 下载 6–66% → 定位 68–72% → 构建 72–94% → 定位/启动 95–99% → 100%`；仓库任务为 `3% → 6–88% → 100%`；模型任务为 `4% → 4–98% → 100%`。子进程百分比输出被扫描并过滤控制字符；CLI 仍保持静默或 JSON 输出，不混入进度字符。
- 取消：任务中心提供取消按钮；取消时终止当前子进程（任务退出码 125），模型下载取消后保留已下载分片以便续传。

## 数据库与自检验收

- 种子库：`data/zstudio.db`，SQLite Schema 3，3,575,808 字节，`app_version=2.2.0`，`schema_version=3`。
- 计数：`repos=81`、`demos=935`、`models=77`、`knowledge=95`、`site_projects=21`、`site_updates=43`；其中精选 Demo 6 个、精选截图 6 张。
- 最终自检命令：`bin/ZStudio.exe --check --out=<check.json>`。
- 结果：`ok=true`；`version=2.2.0`；`schema_version=3`；`seed_updated_at=2026-12-23`；六类计数为 81 / 935 / 77 / 95 / 21 / 43；`curated_demo_count=6`、`curated_image_count=6`；环境检测 `pmmake_found=false`、`modelscope_found=true`。

## GUI 冒烟与截图验收

- 命令：`bin/ZStudio.exe --smoke --shot-dir=<Shots> --out=<smoke.json>`。
- 结果：`ok=true`；`repo_count=81`、`demo_count=935`、`model_count=77`、`knowledge_count=95`、`project_count=21`、`update_count=43`；`default_visible=300`；`search_voice_total=11`、`search_voice_visible=11`；`detail_opened=true`、`model_opened=true`、`knowledge_opened=true`、`site_project_opened=true`、`site_update_opened=true`；`errors=[]`。
- 生成 6 张真实客户区截图：`zstudio_main.png`、`zstudio_filtered.png`、`zstudio_detail.png`、`zstudio_models.png`、`zstudio_knowledge.png`、`zstudio_site.png`，均为 1280 × 860 客户区，并已覆盖仓库 `docs/screenshots/`。
- 目检确认：
  - 主界面为 2.2 深色 Aurora 自绘界面，标题与六类统计卡完整显示，副标题“Z 系本地体验启动器 · 真实 Demo · 仓库 · 模型”不裁切。
  - 搜索“语音”并筛选演示后显示 11 条结果，列表与详情联动正常。
  - 精选 Demo 详情为 Z-Chart Overview，结构化标签独立成段，正文不再出现 `??` 前缀；状态胶囊“可一键下载”等文案完整显示。
  - 模型详情头部空白已收紧，长目标目录在状态栏中不过早省略。
  - 知识详情主按钮为“复制正文”，次按钮为“复制链接”，操作不重复；站点项目详情主按钮“打开项目页”、次按钮“复制项目链接”、第四按钮“打开仓库”；更新动态主按钮“打开原文”、次按钮“复制摘要”、第四按钮“复制链接”。
  - 6 张公开截图未出现盘符绝对路径、用户名或本机隐私信息；源码与种子 JSON 同样未写入机器绝对路径。

## 公开站点事实同步与上线复核

- `https://zpascal.net/zstudio.html` 已更新为 Z-Studio 2.2 口径：单 TForm 全自绘深色界面、内嵌 GDI+ 双缓冲、后台任务进度条与取消、无 `.lfm` 文件、6 张真实自绘截图。
- `https://zpascal.net/capability/zstudio-desktop.html`、`index.html`、`capabilities.html`、`community.html`、`catalog.json`、`llms.txt`、`assets/i18n-en.js` 与各相关能力页的 Z-Studio 推荐摘要已同步为 2.2；`assets/shots/` 下 3 张 Z-Studio JPG 已替换为 2.2 截图。
- 本次站点上线采用最小补丁部署，覆盖 22 个文件并同步站点引擎 `catalog.json`，重启 `ZSiteEngine` 后 `/health` 返回 `ok=true`、`catalog_items=22`、`gallery_items=2187`。
- 公网回读确认：上述页面、`catalog.json`、`llms.txt`、`i18n-en.js` 均返回 200 并包含 2.2 文案；3 张 Z-Studio 图片返回 200 且字节数与源文件一致；`api/site/projects.json`、`api/site/updates.json`、`api/site/data` 返回 200；`gallery.html` 与 `assets/gallery.json` 保持 200。
- 部署前已把线上对应原文件与站点引擎原 `catalog.json` 备份到服务器备份目录；上线后扫描 `wwwroot` 与论坛 `site-data` 未发现机器名、盘符路径或凭据泄露。
- 网站源目录中的 `build_site_v2.py` 模板与 `i18n_cache.json` 已同步更新，避免后续重建回退 2.2 文案或丢失英文翻译。

## 回归说明与未自动化边界

- 本次 2.2 修改集中在界面渲染层、主界面、任务进度与取消、版本号与文档；仓库下载、仓库构建、模型下载、Demo 启动与知识导入的命令执行路径未改变。
- 2.0 时期的执行链实测继续适用于当前引擎：`--download-repo`、`--run-repo`、`--download-model --include README.md`、`--launch`、`--import-kb` 均已通过；2.2 未重新执行完整模型大文件下载与全量构建。
- 后台进度与取消已完成代码实现、编译与冒烟覆盖，但任务中心进度条动画与取消按钮的鼠标级自动化点击未单独执行；首次真实大文件下载时建议人工观察进度显示与取消后的分片保留行为。
- 设置模态层与 Toast 未做鼠标级自动化截图；其自绘渲染与主界面共用同一渲染层。
- TTS-LF、zASR-SenseVoice、zCaption Studio 依赖各自本地服务；本次未启动这些服务，只验收数据库与界面中的依赖标记、本机就绪检测与入口。
- 未在 macOS / Linux 实跑，未做 Delphi 兼容构建；未做自动更新与安装器。
- 默认不自动 push；本地 Git 提交完成后，远程仓库创建、推送与 Release 由发布步骤另行处理。

## 结论

Z-Studio 2.2 的单 TForm 全自绘深色界面、内嵌 GDI+ 双缓冲渲染层、后台任务阶段进度与取消、结构化详情与操作去重、SQLite 数据体系、CLI 自检 / 冒烟、6 张真实自绘截图均通过验收；zpascal.net 公开站点已上线并通过公网回读复核；未自动化的交互与未重跑的重下载项已如实披露，无伪造或模拟结果。