# Z-Studio 2.15 验收记录

## 2.15 Flux Workbench：主壳 / 弹窗全量重设计 + SDCPP 图标按钮验收（2026-12-27）

- 构建：`pmmake pmmake.pms --build --mode=Release --ignore-env` → ZStudio + ZStudioCli 2/2 通过，0 errors。
- GUI 冒烟：`docs/smoke215.json` → `ok=true, errors=[], version=2.15.0`, `ui_toolkit=LCL .lfm host + GDI+ rendered shell`, `runtime_source=cache`, `dataset_version=2026-12-26`；仓库 81、Demo 935、模型 120、知识 110、在线预览图索引 1588 / 3808 条关联、项目 35、动态 60、默认可见 300、搜索“语音”125 项、下载包 2、依赖资产 23；`detail_opened / demo_gallery_ok / image_viewer_ok / settings_opened / theme_toggled / integrate_wizard_opened / integrate_ok / deps_center_opened / community_center_ok` 等全部为 true。
- 实机截图：`docs/screenshots/` 23 张 2.15 截图重生成（启动同步、浅 / 深色主壳、搜索、Demo 图墙、图片查看器、仓库、模型、知识、项目、动态、设置、AI / MCP、项目接入向导 / 结果、依赖库 LingoFuse / Python / URL 三页、联系人登录 / 动态 / 联系、任务 Dock），逐张目检确认：主壳搜索占位符“搜索资料、项目或分类 Ctrl+K”正常显示、列表右侧时间完整（如 12-23 00:00）、深浅主题对比度良好、图标清晰；设置 / AI / 向导 / 依赖库 / 图片查看器 / 联系人页 84px 或 64px 渐变图标头、圆角卡片与图标按钮生效。
- 界面实现：主壳 Flux Workbench 76px 图标导航轨、64px 顶栏、62px 行高列表（34px 图标瓦片、38px 排序分段）、Hero 详情卡（3 列最多 6 图 + Inspector + 66px 动作栏）、28px 状态栏；联系人工作区 64px 命令头 + 176px 白卡导航 + 94px 账号卡；5 个独立弹窗统一 `TZDialogHeader + TZCardPanel + TZFlatButton`，依赖库中心隐藏默认页签、改为三个自绘卡片页签按钮 + 自绘圆角列表 + 递归深色主题 + 空闲隐藏进度条；图片查看器头部改为 demos 图标。
- 图标素材：GPU 环境本机 SDCPP（本地 OpenAI 兼容 `/v1/images/generations` → SDXL-Turbo）生成 24 个图标母版，Pillow 提取 alpha、裁切居中、统一 64px，生成白 / 深 / 浅三套共 72 个 PNG 至 `assets/icons/ui/`；23 个来自 SDCPP 母版，`download` 使用同规范矢量兜底。`tools/build_installer.ps1` 已随包复制 `assets/icons/ui/*.png`。
- 关键修复：① `TimerAnim` 70ms → 180ms，解决冒烟截图内 `ProcessMessages` 被高频 WM_TIMER 占满导致卡死；② `TZSurface` 图片缓存 48 → 320，移除 `IconPath` 每帧 `FileExists`；③ `TZDialogHeader / TZFlatButton` 补齐 published 属性以支持 `.lfm` 流加载；④ 搜索胶囊仅在聚焦或有查询时显示原生 Edit，避免白底遮挡占位符；⑤ 列表右侧类型 / 时间列重新排布，修复时间裁切；⑥ 依赖库中心改用 `PageDeps.ShowTabs := False` + 自绘页签（LCL `TPageControl` 无 `tpNone/BorderStyle`）。
- 版本升级：`zstudio.cli.pas / zstudio.main.pas / zstudio.mcp.pas / zstudio.online.pas / zstudio.share.pas / zstudio.siteclient.pas / zstudio.store.pas / zstudio.lpr / zstudio.main.lfm / installer/ZStudio.iss / tools/build_installer.ps1 / data/runtime_rules.json` 全部由 2.14.0 升至 2.15.0。
- 安装包：`dist/ZStudio-Setup-2.15.0.exe`，**57,747,412 字节**，SHA-256 `ebbbba02d56cfd1d1e28ebf2aa99de9e8da281eeadbe8afcbff3440aea281712`；静默安装到隔离空目录后：`zstudio-cli.exe --version` → `Z-Studio CLI 2.15.0 (2026-12-26)`；`--check` → `ok=true, data_source=network, version=2.15.0, schema_version=6, repos=81, demos=935, models=120, knowledge=110, image_count=1588, projects=35, updates=60`；`assets/icons/ui` 72 个 PNG 齐全；`tools/git|curl|7zip|python|pmmake` 与 `agenthub/bin/ZAgentHub.Desktop.exe` 齐全；安装版 `--smoke --offline` → `ok=true, errors=[], version=2.15.0`，生成 23 张截图。
- 文档：`README.md / README_en.md / docs/USAGE.md / docs/CLI_GUIDE.md / docs/UI_DESIGN.md / llms.txt` 已同步 2.15 版本、Flux Workbench、弹窗与图标工艺、安装包信息；英文版同步。
- 边界：设置 / 依赖库中原生 Combo 与 Memo 滚动条保留系统外观，依赖库 `TPageControl` 容器仍有细边框；2.15 未新增 CLI 开关；消息 / 好友 / 在线 / 搜索四张联系人已登录态截图沿用 2.14 实机图，自动验收不写入真实账号数据。

# Z-Studio 2.14 验收记录

## 2.14 联系人中心：站内消息 / 好友 / 在线 / 文件 / 推送卡片验收（2026-12-26）

- 构建：`pmmake pmmake.pms --build --mode=Release --ignore-env` → GUI + CLI 2/2 通过，0 errors；`zstudio-cli.exe --version` 返回 `Z-Studio CLI 2.14.0 (2026-12-26)`。
- GUI 冒烟：`docs/smoke214.json` → `ok=true, errors=[]`, `version=2.14.0`, `ui_toolkit=LCL .lfm host + GDI+ rendered shell`, `community_center_ok=true`；仓库 81、Demo 935、模型 120、知识 110、在线预览图索引 1588、项目 35、动态 60、默认可见 300、搜索“语音”125 项。
- 联系人工作区：`zstudio.shellui.pas` 全页工作区（左侧五页签：消息 / 好友 / 在线 / 动态推送 / 联系老张，顶部登录状态与返回网页版按钮，底部状态栏）；`zstudio.community.pas` 完整 IM 控制器（令牌自动恢复、15 秒轮询、会话与已读、好友请求与搜索、在线列表、文件上传下载、推送卡片、推送协议与投稿、联系老张）；`zstudio.main.lfm/.pas` 新增隐藏输入桥接与 15 秒 `TimerCommunity`，顶栏“联系人”入口与侧栏徽标累计未读与好友请求。
- 已登录态实机验收：使用 zpascal.net 官方 `zstudio` 账号的临时应用令牌登录（验收后已撤销并删除本机令牌文件），截图确认：`zstudio_community_messages.png`（真实站内会话与气泡、文件与推送卡片入口）、`zstudio_community_friends.png`（待处理好友请求与详情操作）、`zstudio_community_search.png`（用户搜索结果）、`zstudio_community_online.png`（在线列表与在线概览）、`zstudio_community_feed.png`（官方公告与推送许可协议）、`zstudio_community_login.png`（自动令牌登录后的联系人页）。
- 接口与边界：站点端 `GET/POST /api/im/*`、`/api/auth/tokens`、`/api/im/files`、`/api/auth/push-agreement` 已有 `im_smoke.js` 覆盖；桌面端实测登录校验 `GET /api/auth/me`、令牌恢复、`GET /api/im/bootstrap`、`GET /api/im/users/search?q=zcoo`、`GET /api/im/online`、公告与推送协议状态。写操作（发消息、上传/下载文件、接受/拒绝/删除好友、推送卡片）未在自动验收中执行，避免污染真实账号关系。
- 安装包：`dist/ZStudio-Setup-2.14.0.exe`，**52,474,519 字节**，SHA-256 `6b21b8d524f41a4a292a2254055d1127261383b525a2379c075831e91b1edd4c`；静默安装到隔离空目录后 `zstudio-cli.exe --version` 为 2.14.0，`--check` 返回 `ok=true, data_source=network, repo_count=81, demo_count=935, image_count=1588`，五项内嵌工具（git / curl / 7zip / python / pmmake）与 `agenthub/bin/ZAgentHub.Desktop.exe` 齐全。
- 下载规则：`data/runtime_rules.json` 中 Z-Studio 下载包更新为 `v2.14.0 / ZStudio-Setup-2.14.0.exe` 并推送网站。
- 边界：桌面端写操作沿用站点单测覆盖，未做真实双账号写入回归；Shell 与隐藏 LCL 输入控件并存，Tab 焦点顺序未做专项验收；好友列表左侧资料卡名称与提示语在窄宽度下以省略号截断。

# Z-Studio 2.13 验收记录

## 2.13 渲染式界面、动态元素与社区中心验收（2026-12-26）

- 构建：`pmmake pmmake.pms --build --mode=Release --quiet` → GUI + CLI 2/2 通过，0 warnings、0 failures；`zstudio-cli.exe --version` 返回 `Z-Studio CLI 2.13.0 (2026-12-26)`。
- GUI 冒烟：`docs/smoke213.json` → `ok=true, errors=[]`, `version=2.13.0`, `ui_toolkit=LCL .lfm host + GDI+ rendered shell`, `community_center_ok=true`；仓库 81、Demo 935、模型 120、知识 110、在线预览图索引 1588、项目 35、动态 60、默认可见 300、搜索“语音”125 项；23 张实机截图归档至 `docs/screenshots/`（启动同步遮罩、主界面、Demo 图墙、模型、知识、项目、动态、搜索、仓库、深色、设置、向导、接入结果、依赖库三页、AI / MCP、图片查看器、任务 dock、社区中心登录 / 动态推送 / 联系老张）。
- 渲染主壳：`src/zstudio.render.pas` 增加多图 LRU 缓存、cover 裁剪、圆弧、描边、文本测量与渐变圆角；`src/zstudio.shellui.pas` 绘制顶栏动态 ticker、侧栏导航、列表卡、详情卡（3 列最多 6 图）、任务 dock、状态栏、toast、启动脉冲遮罩与社区中心模态；`TimerAnim` 70 ms 驱动呼吸圆点、进度流光、hover 与加载旋转。修复启动同步完成后不刷新（`FinishStartupSync` 末尾补 `ShellRepaint`）以及搜索过滤、选中切换后不重绘的问题；键值块全角冒号按 UTF-8 边界解析、换行按字符边界处理、按钮与提示文字按实际宽度预留。
- 交互验证：真实 GUI 启动后用窗口消息点击顶栏“社区”与侧栏“模型资源”，截图确认界面正确切换；冒烟覆盖主界面、分类切换、搜索、详情、深色主题、任务 dock、依赖库、设置、向导、AI / MCP、图片查看器与社区中心三页。
- 社区 API：新增 `zstudio.siteclient.pas`（WinHTTP 通用请求）与 `zstudio.community.pas`（账号 / 令牌 / IM / 公告 / 动态 / 投稿 / 联系老张）。实测公共 `GET /api/site/announcements.json` 与 `GET /api/site/live.json` 返回并渲染到社区动态推送页；登录、站内消息收发、投稿与联系老张表单已完成界面与请求实现，自动化验收未使用真实账号发送消息或真实测试留言，令牌文件位于 `%LOCALAPPDATA%\ZStudio\community-token.txt`。
- 安装包：`dist/ZStudio-Setup-2.13.0.exe`，**50,287,557 字节**，SHA-256 `5c3ddd8c7b43109258a2fc9f3d4ef1f6e07c16b8a578b2baa40bc449d9abfeb4`；静默安装到隔离空目录退出码 0，目录含 `ZStudio.exe`、`zstudio-cli.exe`、`agenthub/`、`tools/`、`assets/`、README/llms 与卸载器；安装版 `zstudio-cli.exe --version` 为 2.13.0，`--check` 返回 `ok=true, data_source=network, repo_count=81, demo_count=935, image_count=1588`，五项内嵌工具（git / curl / 7zip / python / pmmake）齐全，`agenthub/z_agenthub.json` 自动生成；安装版 `ZStudio.exe --smoke` 通过，23 张截图与 `ok=true, errors=[], community_center_ok=true`。
- 下载规则：`data/runtime_rules.json` 中 Z-Studio 下载包更新为 `v2.13.0 / ZStudio-Setup-2.13.0.exe`，并推送至网站 `/api/zstudio/bootstrap.json`，客户端详情页可显示三渠道一键下载入口。
- 边界：公共公告 / 动态 feed 已公网实测；登录后的站内消息读写、投稿与联系老张留言需要用户本人 zpascal.net 账号，自动验收未发送真实留言；Shell 与隐藏 LCL 输入控件并存，Tab 焦点顺序尚未专项验收；安装版冒烟曾出现一次 `zstudio_task.png` 截图时序抖动，重跑全部通过，后续可给截图增加重试。

# Z-Studio 2.12 验收记录

## 2.12 MCP + Z-AgentHub + AI 助手验收（2026-12-26）

- 构建：`pmmake pmmake.pms --build --mode=Release --rebuild` → GUI + CLI 2/2 通过，0 warnings、0 failures；版本 `2.12.0 (2026-12-26)`。
- GUI 冒烟：`docs/smoke212.json` → `ok=true, errors=[]`；仓库 81、Demo 935、模型 120、知识 110、在线截图索引 1588、项目 35、动态 60；生成 20 张实机截图（`docs/screenshots/`），新增 `zstudio_ai_mcp.png`（AI 助手 / MCP 弹窗），原有主界面/设置/主题/向导/依赖库/传播断言全部通过。
- MCP 协议：stdio 与 Streamable HTTP 测试通过（initialize / tools/list 18 个 `zstudio_*` / resources/list 3 个 / tools/call）；HTTP `GET /healthz` 正常。
- Z-AgentHub 运行期：安装版目录用随包 Python 跑 `agenthub/src/hub_server.py --config agenthub/z_agenthub.json --check` → `ok=true, issues=[], warnings=[], enabled_mcp_servers=1, deployment_auth_enabled=true, deployment_port=19200`；`HubRuntime` 加载后 `MCP_INFOS` 显示 `zstudio` 已连接，注册 18 个 `mcp__zstudio__*` 工具（总 27），成功调用 `zstudio_status`（版本 2.12.0、schema 6）与 `zstudio_search`（query TTS, kind demo, total 7）。
- 安装包：`dist/ZStudio-Setup-2.12.0.exe` 52,648,222 字节，SHA-256 `2203d35feace0cae5a3aec4a65d7fa8e851ffd0c1d1093c432c440ba51654f4d`；静默安装到隔离空目录成功，安装目录含 `ZStudio.exe`、`zstudio-cli.exe`、`agenthub/`、`tools/`、`assets/`、文档和卸载器；`z_agenthub.json` 2408 字节自动生成且 `command` 指向安装目录 `zstudio-cli.exe --mcp`；桌面 `Z-Studio.lnk`、`Z-Studio AI 助手.lnk` 与开始菜单三项快捷方式齐全；安装版 `ZStudio.exe --smoke` → `ok=true, errors=[]`；卸载后快捷方式与卸载注册项清理干净（用户配置目录按设计保留）。
- 自然语言闭环（mock OpenAI 兼容端点）：`z_agenthub.py --prompt "帮我搜索 TTS 相关 Demo" --json` → 模型请求携带 27 个工具（含 18 个 `mcp__zstudio__*`）→ 自动调用 `mcp__zstudio__zstudio_search`（query=TTS, kind=demo, limit=2）→ 返回 `ok=true, steps=2, error=""`，结果含 `tts-studio` 等 2 条 Demo；证明「自然语言 → Z-AgentHub Agent Loop → Z-Studio MCP → JSON 结果 → 模型总结」链路贯通。
- 已知边界：未在本机验证真实大模型自然语言端到端闭环（当前环境无本地模型后端，Z-AgentHub 预置配置不绑定云模型密钥）；已用 mock OpenAI 兼容端点验证完整 Agent Loop 与 MCP 调用，用户配置本地 LM Studio 或云模型后即可用自然语言驱动。未在 macOS / Linux 实跑。

# Z-Studio 2.11 验收记录

日期：2026-12-25

## 2.11 网站数据驱动改造验收（2026-12-26）

- **网站侧**：`zpascal.net/api/zstudio/bootstrap.json` 动态组装 schema=1 运行数据（每次请求现读 dataset/rules 并实时拼入站点 projects/updates），`/api/zstudio/status` 公网回读 repos=81, demos=935, models=120, knowledge=110, images=1588, demo_images=3808, download_packages=2, dependency_assets=23, projects=35, updates=60；全部 1588 张预览图已由网站 `/assets/zstudio/demo/<id>.<ext>` 提供（抽样 HEAD 全 200）；运维侧 `POST /forum/api/ops/zstudio` 支持 dataset / rules / image_batch 推送，仓库内 `tools/push_runtime_data.py` 可一键重推，`data/runtime_rules.json` 维护当前下载规则版本。
- **构建**：`pmmake pmmake.pms --build --mode=Release --rebuild` 退出码 0；`bin/zstudio.exe` 4,244,992 字节、`bin/zstudio-cli.exe` 899,584 字节，版本 2.11.0（2026-12-26）。
- **全新空库同步**：`zstudio-cli --check --db=<tmp> --reset-db` 首次运行即联网同步并返回 `ok=true, data_source=network, dataset_version=2026-12-26, schema_version=6, repo_count=81, demo_count=935, model_count=120, knowledge_count=110, image_count=1588, demo_image_rows=3808, curated_demo_count=6, project_count=35, update_count=60, runtime_download_packages=2, runtime_dependency_assets=23`；`--offline` 复用 `runtime-cache.json` 返回 `ok=true, data_source=cache`；`--sync-site` 全量重同步成功。
- **CLI 验收**：`python tools/verify_cli.py` → `ALL PASS: zstudio-cli pure console acceptance`（含空库网站同步、离线缓存、`--deps` 23 项多渠道路由来自网站规则）。
- **GUI 冒烟**：`zstudio.exe --smoke --db=<tmp> --reset-db --shot-dir=<tmp> --out=<tmp>`（PATH 含 pmmake）→ `ok=true, errors=[], data_source=website-bootstrap, runtime_sync_ok=true, runtime_source=network, dataset_version=2026-12-26, download_packages=2, dependency_assets=23, remote_image_count=1588, demo_gallery_ok=true, demo_gallery_count=3, image_viewer_ok=true, integrate_ok=true`；`docs/smoke211.json` 存档，`docs/screenshots/` 更新为 19 张 2.11 实机截图（主界面/深色界面预览图墙由在线 URL 加载，放大查看器实测 `Z-Chart Overview 1 / 4`）。
- **安装包**：`tools/build_installer.ps1`（Inno Setup 6）产出 `dist/ZStudio-Setup-2.11.0.exe`，**48,199,861 字节**，SHA-256 `ad12c56d091ecacc3910d3ffd163c28a35848f5428d36532abdf0add4fd3a273`（2.10 为 84,102,497 字节；移除 48 MB 种子库后显著缩小）；stage 与安装目录均无 `data/`；静默安装 `/VERYSILENT /DIR=<tmp> /TASKS=""` 退出码 0，五项内嵌工具 git/curl/7zip/python/pmmake 均为 true；安装版 `ZStudio.exe --check` 返回 `ok=true, version=2.11.0, data_source=network` 并同步得 81/935/120/110、1588 张在线截图。
- **结果列表与启动异步同步（2026-12-26）**：左侧结果列表去掉表格线，改为奇偶行阶梯底色；列改为三列（第二轮进一步精简为“名称 / 用途”“类型 / 仓库”“更新时间”并采用紧凑标签），移除“本机状态”列；已就绪 Demo 深色加粗、待下载 Demo 普通字色；点击表头可切换升序/降序并显示 ▲/▼。启动时主窗口立即显示并覆盖内容区提示“正在从网站读取数据…”，bootstrap 下载/解析/入库由 `TZStartupSyncThread` 后台线程执行，完成后自动刷新分类、统计、列表与状态栏；`--smoke` 新增第 19 张截图 `zstudio_startup_sync.png`，全部断言通过（`ok=true, errors=[]`）。
- **主界面交互精简与仓库跳转（2026-12-26 第二轮）**：头部 5 个按钮合并为单个 `菜单 ▾`（`BtnMainMenu` + `PopupMainMenu` 9 项：依赖库、项目接入、一键传播、设置、同步站点数据、下载源、切换深浅色）；工具条搜索/类型/分类/同步/下载源精简为单个 `刷新`（`BtnRefresh`）；列表改为 40 行高两行布局：名称列第一行主标题、第二行 8pt 灰字简短用途（Demo 不显示模板说明，类型标签精简为 Demo/仓库/模型/知识/项目/动态，仓库名与标题相同时不重复），类型列尾部增加 `▾` 并在点击时弹 `PopupRepoMenu` 访问 GitHub/Gitee 仓库，更新时间显示 `yyyy-mm-dd hh:nn`；三列固定宽 338/164/138、`AutoFillColumns=False`、无横向滚动条；`--smoke` 新增 `name_description_ok=true`、`repo_link_menu_ok=true`、`updated_at_with_time=true`、`source_toggled=true`，19 张截图更新。
- **应用图标**：新增 `assets/icons/zstudio.ico`（9 个 32bpp DIB 尺寸 16–256 px）、`assets/icons/zstudio_512.png`、`assets/icons/zstudio_1024.png`；`src/zstudio.rc` + `src/zstudio.res` 以 `MAINICON` 嵌入 `bin/ZStudio.exe`，`ExtractAssociatedIcon` 提取 32×32 图标正常；`--smoke --offline` 返回 `ok=true, errors=[]` 并产出 19 张截图（修复初版全 PNG ICO 在 LCL 非 256 尺寸触发 “Bitmap with unknown compression (268435456)” 异常弹窗的问题）；静默安装 `/DIR=<tmp>` 退出码 0，安装目录含 `assets/icons/zstudio.ico`，ZStudio.exe 图标可用，开始菜单快捷方式 `IconLocation` 指向 `{app}\assets\icons\zstudio.ico,0`；安装器自身 `SetupIconFile` 图标提取正常。
- **数据表变化**：Schema 6，新增 `remote_images(id, repo_id, caption, mime, width, height, bytes, kind, url)`、`remote_demo_images(demo_id, image_id, sort_order, caption)`、`runtime_rules(key, value)`；`TZDemoImage` 新增 `Url / Kind`；`TZStudioStore.ReplaceRuntimeBundle` 单事务替换目录与在线截图索引并重建 search_index，随后复用 `ReplaceSiteContent` 写入 bootstrap 实时下发的 projects/updates；`ZStudio.Online` 新增 `FetchBinaryUrl`、运行期规则表与 `ApplyRuntimeRulesJson`。
- **说明**：`data/seed/*.json`、`tools/build_db.py`、`tools/build_demo_images.py` 保留为维护侧数据生成/上传输入（`tools/push_runtime_data.py` 读取），不再进入安装包；`assets/*.png` 仍随包作为界面图标与兜底素材。

## 2.10 Demo 内置预览图库与界面美化验收

- **构建**：`pmmake pmmake.pms --build --mode=Release --rebuild` 退出码 0；产物 `bin/zstudio.exe`（3,826,176 字节，2.10.0，LCL `.lfm` + `.pas`）。
- **数据库**：`data/zstudio.db` 48,451,584 字节（Schema 5，`demo_images_version=20261225-v1`）：`images=1588`、`demo_images=3808`、`demos=935`、`demos_without_images=0`、`card_images=41`、`image_bytes=42,402,552`；新增 `images`/`demo_images` 表与 `TZStudioStore.GetDemoImages` 按 `sort_order` 联表读取 BLOB。`tools/build_db.py` 已集成自动调用 `tools/build_demo_images.py`，临时库实测自动生成 1588 张图片/3808 条关联，避免后续目录同步覆盖后丢失图库。
- **旧库升级**：用 2.9 旧库样本（无 `images`/`demo_images`）以 2.10 exe 打开，自动创建图片表并从种子库同步 BLOB，`--check` 返回 `ok=true`，新库 `images=1588`、`schema_version=5`、`app_version=2.10.0`。
- **界面**：新增 `src/zstudio.imageviewer.lfm/.pas`（1000×720 放大查看器，上一张/下一张/保存图片/关闭，支持 ←/→ 与 Esc）；重写 `src/zstudio.main.lfm/.pas`：主窗 1340×880，基础字号 `Font.Height=-13`（约 9.75pt），头部 5 按钮统一 104×32，底部 4 按钮统一 148×34 等间距，表格行高 30；右侧新增 `PanelGallery`（6 个 `TImage`，`Transparent=True`），≤3 张单行、4–6 张三列两行、末行不足三张居中；点击缩略图打开放大查看器。次级窗体字号同步下调（基础 `-13`、标题 `-19`）。
- **GUI 全量冒烟（源码版，最终 3:09 构建 + 3:01 恢复后的 48 MB 图库库）**：`smoke.json` 输出 `ok=true, errors=[]`，`demo_gallery_ok=true`、`demo_gallery_count=3`、`image_viewer_ok=true`、`integrate_ok=true`、`share_ok=true`、`share_remote=true`；计数 81 仓库 / 935 Demo / 114 模型 / 110 知识 / 21 站点项目 / 43 更新动态。结果保存在 `docs/smoke210.json`。
- **截图目检**：`docs/screenshots/` 更新为 18 张 2.10 PNG；主界面/深色界面检查字号清晰、按钮等宽对齐、无文字截断，`Z-Chart Overview` 4 张图按 3+1 居中且无白色留边；`zstudio_image_viewer.png` 检查放大图、`1 / 4` 计数与四个操作按钮正常。浅色/深色预览图墙均与面板同色。
- **安装包**：`tools/build_installer.ps1` 使用 Inno Setup 6.7.4 构建 `dist/ZStudio-Setup-2.10.0.exe`，**84,102,497 字节**，SHA-256 `b8116e4e435e387665bf2386ca3c5db5b5c827cb7509e19a309cdd2da327f6a3`；静默安装退出码 0，安装目录 `data/zstudio.db` 为 48,451,584 字节；以独立 `--db` 使用安装包种子库执行 `--check` 返回 `ok=true, version=2.10.0, schema_version=5`，计数 81/935/114/110/21/43，git/curl/7zip/python/pmmake 五项内嵌工具均为 true。
- **仓库清理**：`.gitignore` 增加 `/data/zstudio.db`，从 Git 跟踪中移除该 48 MB 构建产物（仍保留在工作区并打入安装包）；仓库无任何跟踪的 exe/dll/zip/ppu。源码、文档与安装包发布至 GitHub/Gitee（v2.10.0 tag 与 Release）及 zpascal.net 下载目录。

---

# Z-Studio 2.9 验收记录

日期：2026-12-24

## 2.9 UI 大改（LCL `.lfm` + `.pas` 原生窗体）验收

本版针对 2.8 单 `TForm` 全自绘界面在 Windows 下的字体越界、字号偏小、按钮遮挡与配色不适应问题，整体重写界面层；业务能力（搜索、下载、运行、一键传播、项目接入、依赖库中心、项目独立 Python/PyTorch 环境）保持不变。

- **构建**：`lazbuild src\zstudio.lpi --build-mode=Release` 退出码 0；产物 `bin\zstudio.exe`（2.9.0）。`src\zstudio.lpi` 与 `pmmake.pms` 的编译单元已切换为 `zstudio.theme.pas`、`zstudio.settingsform.pas`、`zstudio.projectwizard.pas`、`zstudio.depsform.pas`、`zstudio.main.pas`；旧 `zstudio.render.pas` / `zstudio.gdiplus.pas` 移出构建。
- **窗体文件**：新增/重写四个 `.lfm` + `.pas` 成对窗体：`zstudio.main`（1280×860 主窗）、`zstudio.settingsform`（800×680 设置）、`zstudio.projectwizard`（860×700 项目接入向导与结果区）、`zstudio.depsform`（1080×800 依赖库三页）；共享 `zstudio.theme.pas`。`.lfm` 为标准 Lazarus 文本窗体，可由人类用 Lazarus 设计器直接打开编辑。
- **默认主题与版本**：默认 `light`，顶部按钮“切换到深色/浅色”一键切换并持久化；`zstudio.lpr` 版本 `2.9.0`，`Application.Title='Z-Studio 2.9'`，界面副标题“2.9.0”；`zstudio.online.pas` 产品下载资产更新为 `v2.9.0 / ZStudio-Setup-2.9.0.exe`，`zstudio.share.pas` 下载常量为 `https://zpascal.net/download/ZStudio-Setup-2.9.0.exe`，`zstudio.store.pas` 的 `meta.app_version=2.9.0`。
- **数据计数**：仓库 81、Demo 935、模型 87、知识 99、站点项目 21、更新动态 43（`--check`、`--smoke` 与安装版 `--check` 一致）。
- **GUI 全量冒烟（源码版）**：`zstudio.exe --reset-db --smoke --pmmake=<pmmake.exe路径> --shot-dir=<shots> --out=smoke29.json` 退出码 0，耗时约 17 秒；`ok=true, errors=[]`；`detail_opened/model_opened/knowledge_opened/site_project_opened/site_update_opened/settings_opened/theme_toggled/run_hint_ok/bundle_model_hint/source_toggled/share_ok/share_remote/integrate_wizard_opened/integrate_ok/deps_center_opened` 全部为 `true`，`search_voice_total=105`、`search_voice_visible=105`。结果保存在 `docs/smoke29.json`。
- **真实 pmmake 项目接入闭环**：冒烟在临时目录创建 `SmokeRepo`（`src/SmokeMath.pas`、`src/SmokeText.pas`）与 `SmokeApp29`，打开独立向导窗体并截图；点击接入后由真实 `pmmake.exe` 生成 `pmmake.pms`、`.lpi` 与 `src` 引用，写入数据库 `user_projects`；结果窗口显示“已接入，现在可以用仓库代码了。”、工程/仓库/相对路径与 `unitpath: ..\SmokeRepo\src;`。
- **一键传播**：`DoShare(False, True)` 实测截图 + 上传远端分享成功，`share_ok=true, share_remote=true`；离线降级逻辑保留。
- **2.9 修复的运行时缺陷**：① `OpenWizard` 在 `Dirs` 列表释放后仍访问 `Dirs.Count/Dirs[0]`，导致空项目库首次打开向导时 Access violation，改为释放前缓存 `HasDirChoices` / `FirstDir`；② `GetLatestUserProject` / `GetUserProjectByDir` 对含托管字符串的记录使用 `FillChar(...,0)`，改为 `P := Default(TZUserProject)`；③ 清理 2.8 遗留的 `FReadyCache.Values` 访问。
- **界面目检**：在 `docs/screenshots/` 的 17 张截图中检查主界面（1280×860 浅色）、仓库列表、设置、项目接入向导/结果、任务进度与依赖库三页：中文 12pt 清晰、无文字遮挡或裁切、按钮对齐、默认浅色配色接近 Windows 原生；深色主界面可切换且内容完整。
- **安装包**：`tools/build_installer.ps1` 使用内嵌 tools（MinGit、curl、7-Zip、Python 3.12、pmmake）与 Inno Setup 6.7.4 构建 `dist/ZStudio-Setup-2.9.0.exe`，**47,828,248 字节**，SHA256 `e946da66bdb5f080ca74512a8ba950cebbe527e5d13010b249b5ffb8f30e3618`。
- **安装版验收**：静默安装 `/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /DIR=<tmp> /TASKS=` 退出码 0（10.5 秒），安装目录包含 `ZStudio.exe`、`data/zstudio.db`、`assets/` 与 `tools/{git,curl,7zip,python,pmmake}`；安装版 `ZStudio.exe --check --out=...` 退出码 0、`ok=true, version=2.9.0`，五项内嵌工具均存在，计数与源码版一致。
- **文档与截图**：README / README_en / llms.txt / docs/USAGE / docs/UI_DESIGN / docs/ACCEPTANCE 同步 2.9；`docs/screenshots/` 替换为 2.9 的 17 张 PNG，`docs/smoke29.json` 为验收 JSON。
- **发布**：安装包与源码提交已同步到 GitHub、Gitee、zpascal.net 三渠道（详见发布回读与知识库 2.9 WorkLog）。

---

# Z-Studio 2.8 验收记录

日期：2026-12-24

## 2.8 依赖库下载中心与项目独立环境验收

本版在 2.7 项目接入基础上新增「依赖库下载中心」：LingoFuse 多平台/多环境动态库、C/C++ 运行库与任意 URL 多源下载，以及按项目隔离的 Python / PyTorch 环境。

- **构建**：`pmmake pmmake.pms --build --mode=Release` 退出码 0，`warnings=0 failed=0`；产物 `bin/ZStudio.exe`（2.8.0）。
- **依赖目录**：`ZStudio.exe --deps --out=deps.json` 返回 `ok=true, count=23`：10 个 LingoFuse 预编译平台包、2 个 Win64 DLL/CodeGen 工具包、10 个 Z-Raster FFmpeg 9.0.2 单平台包与 1 个全平台合集；每项包含 `zpascal.net/download/<Asset>`、GitHub Releases、Gitee Releases 三通道 URL。
- **多源回退实测**：`--download-url=<GitHub Release zip>` 返回 `ok=true, used_source=direct, bytes=1106275`；`--download-dep=lingo-windows-x64` 在站内镜像未上传返回 404 时自动回退 GitHub Releases 成功，`bytes=1106275, used_source=github`，日志位于 `%LOCALAPPDATA%\ZStudio\logs`。
- **项目独立环境实测**：`--project-env=<dir>` 成功创建 `.venv`、`.zstudio/env.json`、`run-project.cmd`、`run-project.sh`，使用内嵌 Python 3.12 与华为云 pip 镜像；显式 `--python-version=3.9` 在本机无该版本时返回 `ok=false` 并明确报错，不会偷换为其他版本；UI 以 `.venv/.zstudio-ready` 判定就绪，失败任务不会被误报为已配置。
- **PyTorch 镜像**：`https://mirror.sjtu.edu.cn/pytorch-wheels/{cu118,cu121,cu124}/torch/` 与 `torch/` 实测 HTTP 200（约 0.33 s）；阿里云 pytorch-wheels 不提供 PEP503 `/torch/` 路径（404），已调整 SJTU 优先、阿里云次级、最后 PyPI 官方；cpu/cu118/cu121/cu124 变体与 GPU 自动识别已接入 `--project-env --torch-variant --with-torch`，CUDA 安装失败自动回退 CPU。大体量 CUDA wheel 的完整下载安装未在本轮实机跑完，作为后续验收项保留。
- **GUI 冒烟（源码版 + 安装版）**：`--smoke` 均返回 `ok=true, errors=[]`，保留全部 2.7 断言并新增依赖库中心断言；生成 16 张 1280×860 截图（新增 `zstudio_deps_lingo.png`、`zstudio_deps_python_light.png`，分别覆盖深色 LingoFuse 页与浅色 Python/Torch 页）。
- **安装包**：`tools/build_installer.ps1` 使用内嵌 tools（Git、curl、7-Zip、Python 3.12、pmmake）与 Inno Setup 6 构建 `ZStudio-Setup-2.8.0.exe`，47,735,808 字节，SHA256 `5a4110ec22cc7604f2a6c66dce702fb61e92e649a5f18cd35e9cc4ade7428e7f`；静默安装退出码 0，安装版 `--smoke` 返回 `ok=true errors=[] integrate=True share=True repos=81 demos=935`。
- **文档与截图**：README / README_en / docs/USAGE / docs/UI_DESIGN / docs/ACCEPTANCE / llms.txt 已同步 2.8 能力与 CLI；`docs/screenshots` 更新为安装版 16 张截图。

## 下载体系整改验收（2026-12-24 第二轮：三渠道与 Python 镜像）

- **构建**：`pmmake pmmake.pms --build --mode=Release` 退出码 0，`warnings=0`、`failed=0`；产物 `bin/zstudio.exe`。
- **Python 镜像测速**：`zstudio.exe --probe-pip --pip-mirror=auto --out=probe_pip_fix.json` 返回 `ok=true`、`healthy_count=6`、`selected_key=huawei`（约 1.10 MB/s）；清华 0.22、阿里 0.56、腾讯 0.25、中科大 0.31、PyPI 官方 0.16 MB/s。中科大镜像此前因 curl `--write-out` 报 exit 43，已增加无 `--write-out` 的回退测速（读取响应头 + 下载文件大小/耗时），现 6 个候选全部实测健康。
- **镜像自动安装实测**：在隔离目录使用内嵌 Python 3.12.7 执行 `--prepare-env --python=... --pip-mirror=auto`，从华为云下载并安装 `six` 成功（`ok=true`、`python_env_success=true`，日志 `Looking in indexes: https://repo.huaweicloud.com/repository/pypi/simple/`）；显式 `--pip-mirror=ustc` 实测从 `https://mirrors.ustc.edu.cn/pypi/simple/` 成功安装 `six-1.16.0`。
- **下载通道路由**：`TZDownloadPackageSpec` / `Z_DOWNLOAD_PACKAGES` 表驱动生成三渠道直链，当前登记 Z-Studio 安装器与 Z-Chart 快速包。HEAD 复核：zpascal.net 与 Gitee 两条 Z-Studio 安装器直链均 HTTP 200 且 `Content-Length: 47687440`；zpascal.net 与 Gitee 两条 Z-Chart 快速包直链均 HTTP 200 且 `Content-Length: 11672201`；GitHub 资产存在性及大小（47,687,440 / 11,672,201）由 Release API 审计确认（本机直连 GitHub 偶尔超时）。
- **全量 Release 台账（历史基线）**：首轮新增 `tools/audit_downloads.py`，初次审计 81 个仓库：有二进制 16、仅源码 27、无 Release 37、GitHub API 451 待重查 1；2026-12-24 第三轮全量补齐后的最终结果见下节。
- **GUI 冒烟**：`zstudio.exe --smoke --pmmake=... --shot-dir=... --out=smoke.json` 退出码 0，`ok=true`、`errors=[]`、`settings_opened=true`、`theme_toggled=true`、`share_remote=true`、`integrate_ok=true`；14 张 1280×860 实机截图重新生成，设置页右上角“pip 镜像 · 自动测速”胶囊显示正常。
- **知识库同步**：生产工艺升级 v1.7（新增 WS-67/WS-68：全仓库自有 Release、Python 豁免、归档仓库临时取消归档发布后恢复、平台封锁走替代渠道）；运营 SOP 第十节 v1.3、运营主心骨 §13 与全量 Release 台账已同步；`publish_release_bundles.py` 支持 `--build-only`/`--reuse-built`/`--publish`，自动打包上传 `<slug>-sdk-<tag>.zip` 并处理草稿 Release 发布。
- **最终审计（2026-12-24 第三轮）**：`python tools/audit_downloads.py --db data/zstudio.db --out-json data/download_audit.json --out-md <知识库>/10_MAP/Z系软件Release与下载渠道台账.md` 输出 `total=81, with_binary=77, source_only=0, no_release=0, python_exempt=3, blocked=1, api_errors=0`；除 1 个被 GitHub DMCA 451 封锁的 `zRasterization`（替代项目 `Z-Raster` 已有公开 Release v1.0.0，含 FFmpeg 预编译包）外，所有非 Python 仓库均有自有 Release 可下载资产。63 个新 SDK 分发包合计约 2,910.8 MB；抽检 CTranslate2-LF、Z-AI1.4、zCloud、ZAI_1.41 的匿名 HEAD 均 HTTP 200 且字节数一致；5 个归档仓库发布后均已恢复 archived 状态。
- **边界**：Z-Studio 2.7 安装包尚未重新打包，公开安装包仍为 `ZStudio-Setup-2.6.0.exe`；新上传的 63 个 SDK 分发包目前完成 GitHub Release 入口与匿名回读，Gitee 镜像与 `zpascal.net/download/` 同文件镜像仍需按三渠道门禁逐项补齐。

---

## 2.7 用户项目接入验收

本版在 2.6 安装版、内嵌工具与组合下载基础上，新增「用户项目接入（PascalMake）」并把种子库升级为 Schema 4。

- **构建**：`lazbuild src/zstudio.lpi` 退出码 0，`7734 lines compiled`，无 Fatal/Error；产物 `bin/zstudio.exe`（Z-Studio 2.7，Application.Title 与界面胶囊同步为 2.7）。
- **种子库**：`python tools/build_db.py --seed-dir data/seed --out data/zstudio.db` 重建成功，3,579,904 字节；计数 81 / 935 / 77 / 95 / 21 / 43；`schema_version=4`、`app_version=2.7.0`；新增 `user_projects` 表。
- **CLI 实测**：`--integrate-project <repo> --project-name CliApp --project-dir <dir> --pmmake=<pmmake.exe> --out=out.json` 返回 `ok=true`、`project_kind=created`、`unit_dir_count=1`、`unit_paths=..\repo\src;`、`sample_uses=uses foo;`、`generated_files=src\CliApp.lpi,` 与 `projects=1 dproj=0 lpi=1 failed=0 warnings=0`。
- **GUI 冒烟**：`zstudio.exe --smoke --shot-dir=<shots> --out=<smoke.json> --pmmake=<pmmake.exe>` 退出码 0；`ok=true`、`errors=[]`；`repo_count=81`、`demo_count=935`、`model_count=77`、`knowledge_count=95`、`project_count=21`、`update_count=43`；保留 `share_ok=true`、`share_remote=true`、`bundle_model_hint=true`、`source_toggled=true` 等既有断言，并新增 `integrate_wizard_opened=true`、`integrate_ok=true`、`integrate_project=SmokeApp`、`integrate_repo=SmokeRepo`。
- **真实接入闭环**：冒烟在临时目录创建含 `SmokeMath.pas` / `SmokeText.pas` 的 `SmokeRepo` 与 `SmokeApp` 工程，打开向导并截图，触发后台 `integrate-project` 任务，由真实 `pmmake` 生成 `pmmake.pms`、`src\SmokeApp.lpi`、`src\SmokeApp.lpr` 与 `.zstudio\project_links.ini`，校验数据库 `user_projects` 记录并截图结果页；浅色主题下再验证结果页与向导。
- **界面截图**：生成 14 张 1280×860 真实客户区截图，新增 `zstudio_integrate_wizard.png`、`zstudio_integrate_result.png`、`zstudio_integrate_wizard_light.png`、`zstudio_integrate_result_light.png`；目检深/浅向导和结果页无文字重叠、无截断，字段标签与副标题已分离，结果页明确显示“已接入，现在可以用仓库代码了”与 `uses SmokeMath, SmokeText;`。
- **推广素材**：用真实实机截图通过脚本合成 5 张推广图（`docs/promo/zstudio-promo-hero.jpg`、`zstudio-promo-showcase.jpg`、`zstudio-promo-integrate.jpg`、`zstudio-promo-light.jpg`、`zstudio-promo-social.jpg`），连同 4 张 2.7 实机截图上传官网图库并写入更新日志；公网回读确认 9 张图均 200 可打开、更新动态 `update-my1bjurq-93f4c8` 进入 live 流。
- **边界**：2.7 安装包尚未重新打包（当前公开安装包仍为 `ZStudio-Setup-2.6.0.exe`）；2.7 变更已源码级验收并提交仓库，安装包重打包列入下一发布动作。

---

# Z-Studio 2.6 验收记录

日期：2026-12-24

## 验收范围

本记录对应 Z-Studio 2.6「安装版 + 内嵌工具 + 项目/模型组合下载」版本。在 2.5 一键传播、2.4 双主题与就绪分级的基础上，完成用户要求的四项改造：

- **安装版分发**：把基础工具与常用下载工具打进分发包，做成安装程序发布到 GitHub Release，主站提供安装包镜像，不再让用户裸跑 exe。
- **内嵌工具**：Git（MinGit 2.47.1）、curl 8.24.0_4、7-Zip、Python 3.12.7（含 venv、pip 24.2）与 pmmake 随安装目录 `tools/` 分发；程序自动优先使用内嵌工具，用户安装后即可找到 Demo 体验。
- **GitHub / Gitee 项目下载**：详情右上角“下载源 · GitHub / Gitee”一键切换并持久化；克隆失败自动清理残留目录、自动切换另一源，并保留 ZIP 镜像回退。
- **ModelScope 模型下载 + 组合下载**：“项目+模型”“下载配套模型”与 Demo 运行前自动补齐模型；模型目录 `.zstudio-ready` 记录就绪状态；任务卡升级为多阶段步骤、实时速率与预计剩余时间。

同步升级版本号至 `2.6.0`、Application.Title / 窗口胶囊 / UA、种子库元数据、10 张真实界面截图、README / README_en / docs / llms.txt。

## 构建与种子库

- 执行：`pmmake pmmake.pms --build --mode=Release`。
- 结果：`projects=1 dproj=0 lpi=1 failed=0 warnings=0`，`builds=1 buildfailed=0`，0 warnings、0 failures；生成 `bin/ZStudio.exe`（3099136 字节）。
- 版本统一：`zstudio.lpr` 常量 `2.6.0`、窗口标题 `Z-Studio 2.6`、界面胶囊 `v2.6`、状态栏“主入口 zpascal.net · Z-Studio 2.6”、`zstudio.online.pas` UA `Z-Studio/2.6`、`zstudio.share.pas` 下载常量 `https://zpascal.net/download/ZStudio-Setup-2.6.0.exe`、`tools/build_db.py` / `tools/sync_site.py` 同步升级。
- 种子库：`python tools/build_db.py --seed-dir data/seed --out data/zstudio.db` 重建成功，3,575,808 字节，计数 81 / 935 / 77 / 95 / 21 / 43，`app_version=2.6.0`、`schema_version=3`。

## 安装包验收

- 安装器脚本：`installer/ZStudio.iss`（Inno Setup 6.7.4），按用户安装（`PrivilegesRequired=lowest`，默认目录 `{autopf}\Z-Studio`），创建开始菜单与可选桌面快捷方式，完成后可勾选“立即启动 Z-Studio”。
- 构建脚本：`tools/build_installer.ps1`，一条命令组装 staging（程序、种子库、截图资产、README/LICENSE、tools 工具树）并调用 `ISCC.exe`。
- 最终安装包：`ZStudio-Setup-2.6.0.exe`
  - 大小：**47,687,440 字节**
  - SHA256：**`ecef593f06a84e56c1d6eeb4c3dd314f7bceef73e500ac4f803ff2aaf071f19a`**
- 静默安装测试（`/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP- /DIR=<tmp> /NOICONS`）：退出码 0，耗时 19.2 秒；安装目录包含 `ZStudio.exe`、`data/zstudio.db`、`assets/*.png`、`tools/{git,curl,7zip,python,pmmake}`、README 与 LICENSE。
- 安装后自检：不传 `--tools-dir` 直接运行安装版 `ZStudio.exe --check`，返回 `ok=true`、`version=2.6.0`，`tools.tools_dir` 自动指向安装目录 `tools`，`git_bundled / curl_bundled / sevenzip_bundled / python_bundled / pmmake_bundled` 均为 `true`，`bundle_model_example=PassByYou888/tts-lf-qwen3-tts-12hz-0.6b-customvoice`。
- 安装版冒烟：从最终安装目录运行 `--smoke`，退出码 0，`ok=true`、`errors=[]`，10 张 1280×860 截图生成。

## 下载与运行环境实测

- 工具树检查：`git\cmd\git.exe`、`curl\bin\curl.exe`、`7zip\7z.exe` + `7z.dll`、`python\python.exe`（pip 24.2、venv 可用）、`pmmake\pmmake.exe` 均存在；第三方许可证保留在各自目录。
- Gitee 克隆：`--download-repo zCore --source=gitee --force` 使用内嵌 Git 成功，耗时 4.2 秒。
- 自动切源 + 失败清理：在测试库把 `zTTS-Kokoro` 的 GitHub 地址改为不可达地址后执行 `--download-repo zTTS-Kokoro --source=github --force`，GitHub 连接失败后自动清除残留 `.git` 目录并切换 Gitee 克隆成功，耗时 5.7 秒；同时修复了 `DeleteTree` 不清理只读 Git 对象、以及失败克隆残留目录阻止下一源克隆的问题（失败目录无法删除时自动改名为 `.stale_*` 隔离）。
- 模型下载：`--download-model PassByYou888/tts-lf-kokoro --include=*.json --force` 成功，模型路径 `<ModelsDir>\PassByYou888\tts-lf-kokoro`，写入 `.zstudio-ready` 标记。
- 组合下载：`--download-bundle zTTS-Kokoro --source=gitee --include=*.json --force` 一次完成仓库与配套模型 `PassByYou888/tts-lf-kokoro` 下载，耗时 5.8 秒，输出 `ok=true`、`download_source=gitee`、模型快照就绪。
- 全新用户模型环境：在隔离 `LOCALAPPDATA` 且 PATH 仅保留系统目录（移除系统 modelscope）下执行 `--prepare-env`，使用安装版内嵌 Python 3.12 创建托管 venv 并安装 ModelScope 成功，耗时 84.7 秒；随后用安装版执行 `--download-model PassByYou888/tts-lf-kokoro --include=*.json` 成功并写入 `.zstudio-ready`（8.1 秒）。
- 下载源与模型映射：`--check` 示例返回 TTS-LF 的推荐模型 `PassByYou888/tts-lf-qwen3-tts-12hz-0.6b-customvoice`；内置映射的模型 ID 已逐条与 `data/zstudio.db` 核对存在且为公开模型；其余仓库按 `project_id` 公开模型、轻量名称优先与下载量回退。
- 未完成真实全量验证的项：`CTranslate2-LF` 全量仓库对象约 14,349 个，测试时网络速率低（约 40–100 KiB/s），260 秒内未下完，已终止测试进程后用轻量仓库 `zTTS-Kokoro` 完成等价组合下载验证；完整大仓库下载时间取决于网络，不阻断功能验收。

## 界面与交互验收

- 详情：Demo / 仓库展示“配套模型”与“模型状态”；右上角“下载源 · GitHub / Gitee”胶囊按主题着色（GitHub 青色、Gitee 粉色），标题宽度避让不重叠。
- 按钮：有配套模型的仓库主按钮“项目+模型”/“更新+模型”，次按钮“下载配套模型”；Demo 主按钮仍为“一键运行”，模型未就绪时提示“需下载配套模型 / 需下载项目和模型”，点击后先补齐模型再启动。
- 任务卡：底部卡片改为 116 px 多阶段卡；Demo 运行显示 项目 → 模型 → 环境 → 启动，组合下载显示 项目 → 模型 → 校验，仓库 / 模型 / 环境任务各自三步；当前步骤脉冲、完成步骤打勾，右侧大号百分比、取消按钮，底部流式进度条与“已用 / 速率 / 预计剩余”。
- `--smoke`：退出码 0，`ok=true, errors=[]`；`default_visible=300`、`search_voice_total=11`、`theme_toggled=true`、`run_hint_ok=true`、**`bundle_model_hint=true`、`source_toggled=true`**、`share_ok=true`、`share_remote=true`；生成 10 张 1280×860 真实客户区截图（新增 `zstudio_task.png`），全部同步至 `docs/screenshots/`。
- 截图目检：深色主界面显示 `v2.6` 胶囊、“下载源 · GitHub”胶囊、Demo 详情“配套模型/模型状态”与“需下载项目和模型 / 下载模型”按钮；浅色任务卡截图显示步骤节点（项目已完成勾选、模型当前步骤）、63%、4%/s、已用 48s、约剩 9s；无本机盘符或桌面元素。

## 发布与运营

- GitHub：代码、安装器脚本、文档与截图提交并推送 `PassByYou888/Z-Studio`；Release 资产包含 `ZStudio-Setup-2.6.0.exe`（并可在 Gitee 同步发布）。
- 官网：安装包同步部署到 `https://zpascal.net/download/ZStudio-Setup-2.6.0.exe`，`zstudio.html`、`share.html`、分享文案与 `/api/share/item` 的下载口径统一改为安装包；2.5 便携 exe 保留为历史版本直链。
- 知识库：WorkLog、00_INDEX、相关 MAP 页面记录 2.6 改造事实与最终校验值。

## 边界与未自动化项

- 安装包没有自定义图标与简体中文安装向导语言包（Inno Setup 6 官方安装未附带简体中文 isl，使用默认英文向导 + 中文任务描述），核心安装/卸载流程已静默验证。
- 未真机测试 Windows 7/8；目标为 Windows 10/11 x64。
- 未在 macOS / Linux 实跑；只承诺 Windows x64 LCL 路径。
- C++ 编译链（Visual Studio / CMake / MinGW）仍依赖用户本机安装；安装包不包含 MSVC 或 CMake。
- 首次创建 ModelScope 托管环境需要联网安装 `modelscope` 包（内嵌 Python 已提供 venv 与 pip）。
- 大仓库下载耗时取决于网络；程序支持取消并保留模型分片续传，仓库克隆中断后重新执行会自动清理残留并重试。