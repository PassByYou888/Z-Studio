# Z-Studio 2.14 界面设计说明（LCL 宿主 + GDI+ 渲染主壳）

日期：2026-12-26

## 2.14 联系人工作区：渲染主壳内的全页 IM 界面

2.14 沿用“`.lfm` + `.pas` 文本设计源 + GDI+ 渲染主壳”的 UI 工艺，把 2.13 的社区三页模态升级为全页联系人工作区 `DrawCommunityWorkspace`，在 `src/zstudio.shellui.pas` 内统一绘制，不引入新的大体积控件：

- **总布局**：顶栏（页面标题与副标题、登录身份胶囊、网页版 / 刷新 / 返回应用）、左侧页签卡（消息、好友、在线、动态推送、联系老张，带未读与好友请求徽标）、主内容区、底部状态栏。未登录访问消息 / 好友 / 在线时显示统一登录卡，登录卡含账号密码与应用令牌两种模式。
- **消息双栏**：左栏会话列表（头像、未读数、最后一条摘要、时间）与“最近会话”计数；右栏标题栏（对方头像、昵称、用户名、身份徽标与好友关系）、消息流、推送卡片编辑浮层、底部输入框与发送按钮。消息区支持滚动（MaxScroll 按内容总高计算），气泡、文件卡片与推送卡片各自按内容测量高度；文件卡片含扩展名徽章、文件名、大小、过期日与下载入口；推送卡片含“Z 推送”胶囊、标题、换行摘要与链接域名。
- **好友双栏**：左栏搜索框 + 好友请求（待处理 / 已发送）+ 我的好友；右栏用户详情卡（头像、昵称、用户名、关系 / 在线胶囊、发消息 / 接受 / 拒绝 / 删除操作）或引导提示，底部列出站内文件与推送的边界说明。
- **在线双栏**：左栏在线用户列表，右栏在线概览（大号在线数、三项统计、刷新 / 搜索并入好友 / 打开网页版按钮与提示卡）。
- **动态推送与联系老张**：动态列表保持左卡右说明布局；登录后右侧先显示推送许可协议同意卡，同意后可投稿；联系老张保持居中表单。
- **输入桥接**：`zstudio.main.lfm` 增加隐藏的搜索、推送卡片标题 / 摘要 / 链接输入控件与 15 秒 `TimerCommunity`；输入控件按页签与状态显示在渲染壳的对应矩形上，保持“可编辑 `.lfm` 设计源 + 渲染层绘制”工艺一致。
- **验收截图**：`docs/screenshots/zstudio_community_login.png`、`zstudio_community_messages.png`、`zstudio_community_friends.png`、`zstudio_community_search.png`、`zstudio_community_online.png`、`zstudio_community_feed.png`、`zstudio_community_contact.png`。

## 2.13 路线：LCL 宿主窗体 + 渲染式主壳（历史）

2.13 按知识库 `92_TOOL_PRODUCT_DESIGN/08_UI路线选型_LCL控件与渲染引擎.md` 的混合架构升级界面：主窗体仍由 `src/zstudio.main.lfm` + `src/zstudio.main.pas` 成对定义（窗口、布局宿主、输入控件、计时器全部在 `.lfm` 中声明），主界面内容改由 `PaintShell: TPaintBox` 上的渲染层绘制；设置、项目接入向导、依赖库中心、AI / MCP 弹窗、预览图查看器等独立子窗体继续使用标准 LCL 控件。

### 渲染分层

- `src/zstudio.gdiplus.pas`：GDI+ 动态绑定，2.13 增加 `GdipDrawArc`，与既有位图、圆角矩形、渐变、文本绑定共同构成绘图基元。
- `src/zstudio.render.pas`：`TZSurface` 双缓冲绘图表面；2.13 新增多图 LRU 缓存（上限 48 张，`GetImage` / `ClearImageCache`）、`DrawImage` 等比裁切铺满（cover）、`Arc`、`StrokeLine`、`TextWidth`、`MeasureWrapped`、`Paragraph`、`FillRoundRectGradient` 等文本与形状能力。
- `src/zstudio.shellui.pas`：`TZShellUI` 绘制主壳全部区域，`TZShellModel` 保存界面状态；颜色、圆角、间距与字号集中定义，浅色 / 深色两套语义调色板。
- `src/zstudio.main.pas`：事件分发、输入桥接、数据填充与后台任务同步；主壳覆盖区域用于点击命中检测，搜索、登录、消息、投稿、留言等输入由 `.lfm` 中的 11 个隐藏 `TEdit` / `TMemo` 承载并通过重绘叠加到对应位置。
- `src/zstudio.siteclient.pas`：基于 WinHTTP 动态加载的通用请求单元 `ZHttpRequest`（GET / POST、请求头、超时）。
- `src/zstudio.community.pas`：`TZCommunity` 与 `TZCommunityWorker`，对接 zpascal.net 账号、站内消息、官方公告与动态、投稿和“联系老张”留言接口。

### 主壳布局

- 顶栏（高 56）：品牌徽章与 `Z-Studio` / `v2.13.0`；中间为动态 ticker 胶囊，左侧状态圆点与“动态”标签，滚动显示站点公告与最新提交；右侧为“社区”按钮、刷新图标、主题图标与来源图标。
- 左侧栏（宽 200）：资料库导航（全部资料、Demo 演示、开源仓库、模型资源、知识文档、站点项目、更新动态，带计数）；工作台导航（依赖库中心、项目接入、AI / MCP 助手、社区中心、设置）；底部下载源卡片（当前 GitHub / Gitee、zpascal.net 运行数据、站点在线状态）。
- 中部列表卡：标题、条目总数、操作提示、搜索框与可滚动结果列表；每行显示图标方块、主标题与次要说明，选中行使用强调色左边条与浅底。
- 右侧详情卡：类型与仓库胶囊、就绪状态徽章、标题、文件短名、最多 6 张预览图（3 列、末行居中，cover 裁剪、圆角）、结构化键值信息块、提示条与主动作 / 次动作按钮。
- 底部文档区：任务进度 dock（阶段、百分比、渐变进度条、取消按钮）与状态栏（当前活动、条目统计、zpascal.net 链接）。
- 启动遮罩：启动同步时在主区域居中显示脉冲加载环与“正在从网站读取数据…”提示，后台同步完成后淡出并重绘。

### 动态元素与性能约束

- `TimerAnim` 每 70 ms 触发重绘：驱动顶栏 ticker 横向滚动、在线状态呼吸圆点、就绪徽章呼吸点、任务进度条流光、按钮 hover 过渡与启动加载脉冲 / 弧形旋转。
- 动态仅用于状态表达与轻量氛围，不改变主操作唯一性；文字滚动与进度变化保持在固定区域，不引起布局跳动。
- 图片缓存上限 48 张，列表滚动与重绘不重复解码；同步完成后调用 `ShellRepaint`，搜索过滤与选中切换后立即重绘，避免界面停留在旧内容。
- 字体统一使用 `Microsoft YaHei UI` / `Segoe UI` 回退；基础文字约 9–10pt，详情标题 18pt，按钮文字与按钮宽度按实测文本宽度适配，按钮不再出现短按钮配长文字。
- 键值块解析按 UTF-8 字符边界处理全角冒号与换行，提示文字和按钮文字按实际宽度预留并省略，避免文字重叠。

### 社区中心（模态层）

- 由顶栏“社区”或侧栏“社区中心”打开，同一模态内提供三个页签：消息、动态推送、联系老张。
- 消息：未登录时显示登录卡片，支持“账号密码”与“应用令牌”两种方式切换；登录后调用 zpascal.net 创建并保存本机专用访问令牌（`%LOCALAPPDATA%\ZStudio\community-token.txt`），展示站内会话与消息，可刷新、标记已读与发送消息。
- 动态推送：展示官方公告与站点动态列表，显示来源、时间与摘要，可点击“查看 ↗”打开原文；登录后可提交 Demo、工具或文章推送到网站投稿接口（需要网站 verified 身份）。
- 联系老张：无需登录，填写称呼、邮箱（选填）、主题与内容，提交到公开留言接口；页面明确提示公开留言按 IP 限流、请勿重复提交。
- 状态反馈统一通过底部 toast 显示成功、失败与网络错误，不阻塞渲染循环。

### 独立 LCL 子窗体

- 设置 `TZSettingsForm`（`zstudio.settingsform.lfm/.pas`）：7 组路径、pip 镜像、环境探测与准备、保存 / 取消。
- 项目接入向导 `TZProjectWizardForm`（`zstudio.projectwizard.lfm/.pas`）：工程名、工程目录、已下载仓库列表、接入 / 打开 / 复制 uses。
- 依赖库中心 `TZDepsForm`（`zstudio.depsform.lfm/.pas`）：预置依赖资产、Python & Torch、任意 URL 三页。
- AI 助手 / MCP 弹窗 `TZStudioAiForm`（`zstudio.aiform.lfm/.pas`）：Z-AgentHub 状态、stdio 命令、`mcpServers` JSON、HTTP 端点与启动按钮。
- 预览图查看器 `TZImageViewerForm`（`zstudio.imageviewer.lfm/.pas`）：放大、上一张 / 下一张、保存 JPG、Esc 关闭。

### 主题与 Windows 适配

- 默认浅色：`#F4F6FB` 页面底、卡片白、深蓝灰文字、强调蓝；深色：深蓝黑页面底、深蓝卡片、浅色文字，强调色与状态色保持可读对比。
- 渲染表面按窗体 DPI 与客户区尺寸实时布局，不使用系统控件默认灰底，避免字体越界与背景色割裂。
- `Application.Scaled := False` 按 96 DPI 像素直出，保持与 2.12 LCL 窗体一致的窗口尺寸与比例。

## 2.13 验收截图

`docs/screenshots/` 保存 23 张真实客户区截图（`--smoke` 自动生成）：

`zstudio_startup_sync.png`（启动同步脉冲遮罩）、`zstudio_main.png`（默认浅色主壳）、`zstudio_demos.png`（Z-Chart Overview 4 图预览与键值详情）、`zstudio_models.png`、`zstudio_knowledge.png`、`zstudio_projects.png`、`zstudio_updates.png`、`zstudio_search.png`（搜索“语音”125 项）、`zstudio_repos.png`、`zstudio_dark.png`（深色主题）、`zstudio_settings.png`、`zstudio_wizard.png`、`zstudio_integrate_wizard.png`、`zstudio_integrate_result.png`、`zstudio_deps_lingo.png`、`zstudio_deps_python.png`、`zstudio_deps_url.png`、`zstudio_ai_mcp.png`、`zstudio_image_viewer.png`、`zstudio_task.png`、`zstudio_community_login.png`、`zstudio_community_feed.png`、`zstudio_community_contact.png`。

## 历史：2.12 LCL `.lfm` + `.pas` 原生窗体体系

2.9 至 2.12 的主界面由纯 LCL 控件实现，2.12 新增“AI 助手 / MCP 接入”弹窗 `TZStudioAiForm`，由 `菜单 ▾` 顶部入口打开，随浅色 / 深色主题刷新。2.13 保留这些子窗体和输入控件的 `.lfm` 设计源，只将主壳升级为渲染层，满足“渲染能力 + 可编辑窗体设计源”的混合工艺要求。