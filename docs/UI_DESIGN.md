# Z-Studio 2.15 界面设计说明 · Flux Workbench

日期：2026-12-27

## 2.15 设计目标

2.15 按照最新 Z 系 UI 知识体系（`91_LAZARUS_UI` 控制类实验、`standard-zstudio210.md` 工艺、双主题设计系统与命令面板 / Toast / 工具流实验）对主壳与全部弹窗做一次彻底重设计，主题为 **Flux Workbench（流式工作台）**：

- **从文字侧栏到图标导航轨**：左侧 76px 的独立导航轨使用 SDCPP 生成的统一图标瓦片，活跃项使用靛蓝→紫罗兰渐变瓦片与发光指示条，品牌区、资料库、工作台、下载源卡片纵向清晰分层。
- **顶部命令栏**：把页面标题、副标题、实时动态 ticker、搜索胶囊、联系人 / 主题 / 刷新 / 菜单图标按钮统一到一条 64px 顶栏，保持“一个主操作入口 + 一组辅助图标入口”。
- **两栏工作区**：列表卡采用 62px 行高、34px 图标瓦片、圆角选中态与右侧轻量状态胶囊；详情卡改为“Hero 头部 + 图标类型胶囊 + 3 列预览画廊 + 结构化 Inspector 信息块 + 66px 动作栏”，按钮统一带图标并随文案测量宽度。
- **动态表达**：动态 ticker 无缝滚动、在线呼吸点、任务进度流光、启动脉冲环、活跃导航项呼吸指示点、Toast 滑入；所有动画受 `SPI_GETCLIENTAREAANIMATION` 控制，不引起布局跳动。
- **全新双主题令牌**：浅色使用靛蓝 `#4338CA` + 青绿 `#0D9488` 辅助色、`#F3F5FB` 页面底、白色浮层与 `#DCE3EF` 细描边；深色使用午夜蓝 `#0B1120` / `#111A2E` / `#17233C` 分层，强调色 `#818CF8`，辅助色 `#2DD4BF`。
- **字号收敛**：正文约 12–13px（`ZFontSizeCaption = 9pt` 约 12px，自绘正文 12–13px），说明 10–11px，卡片标题约 13px，详情标题 20px，页面标题 21px；不再出现按钮短而文案长的错位，所有按钮按实测文本宽度自动计算。UI 输入文字统一由隐藏 LCL 输入控件桥接，搜索胶囊只在获得焦点或有查询内容时显示原生 Edit，其余时刻显示占位提示。

## 2.15 图标体系（SDCPP GPU 生图）

- **生成工艺**：在 GPU 图像生成环境使用 Z-AgentHub GPU 能力栈（本地 OpenAI 兼容 `/v1/images/generations` → `sd-server`，SDXL-Turbo，512×512，4 步，2 秒级/张）生成 24 个统一风格图标母版；提示词要求 flat vector line icon、white background、no text/no border。
- **后处理**：Pillow 按“最暗通道 vs 白底”提取 alpha 蒙版，裁切居中、统一 64px，生成白 / 深灰 / 浅灰三个色调变体，落盘 `assets/icons/ui/<name>_{w,d,l}.png`。`check` 由 SDCPP 绿色圆底白勾母版反相提取；`close` 由 SDCPP 叉号母版中心裁切；`back` 由 SDCPP 三角母版旋转得到；仅 `download` 因模型多次生成不稳定，改由同一套 2px 圆角线条规范矢量绘制，保证小尺寸清晰。
- **图标清单**：ai、back、check、close、contacts、copy、demos、deps、download、external、folder、grid、knowledge、link、models、projects、refresh、repos、search、send、settings、theme、updates、wizard。
- **主壳使用**：导航轨 24px 图标瓦片、类型瓦片、详情 Hero 图标、动作按钮图标；`TZSurface.DrawImage` 直接绘制 64px 透明 PNG，按 18–26px 等比缩放。
- **弹窗使用**：`TZFlatButton` 以 `Glyph` 属性加载同名图标；`TZDialogHeader` 在 44px 渐变小瓦片中绘制白图标。

## 2.15 主壳结构

- **导航轨（76px）**：品牌方块 Z / 2.15；资料库 7 项图标导航（总览、Demo、仓库、模型、知识、项目、动态）；工作台 5 项（依赖、接入、AI、联系人、设置）；底部下载源呼吸卡与账号 / 版本小字。
- **顶部命令栏（64px）**：当前页标题 / 副标题、动态 ticker（Live 脉冲 + 无缝滚动）、搜索胶囊（放大镜图标 + `Ctrl+K` 提示）、联系人（未读徽标）、主题、刷新、菜单图标按钮。
- **列表卡（自适应 40%）**：标题 + 计数胶囊 + 38px 排序分段按钮；行高 62px；34px 图标瓦片 + 标题 / 副标题 + 类型与时间；就绪点；空状态带图标按钮。
- **详情卡（剩余宽度）**：Hero 渐变带（类型胶囊 + 状态胶囊 + 标题 + 副标题 + 大图标）；1–6 张 3 列预览图库；Inspector 键值块 / 要点 / 正文；66px 底部通知与带图标动作组。
- **状态栏（28px）**：活动脉冲点、统计胶囊、zpascal.net 入口。
- **弹层**：任务进度 Dock（流光进度条 + 取消图标按钮）、Toast（语义色 + 阴影）、启动同步遮罩（图标瓦片 + 旋转弧）、联系人全页工作区（64px 顶部命令头 + 176px 白卡导航 + 内容工作区）。

### 2.15 联系人工作区

- **64px 联系人头部**：38px 靛蓝→紫罗兰渐变 contact 图标瓦片、标题 / 副标题、在线状态胶囊，右侧为刷新 / 打开网页版图标按钮与带 back 图标的“返回应用”按钮。
- **176px 导航卡**：消息、好友、在线、动态推送、联系老张五项，每项 46px 高、28px 图标瓦片，活跃项使用渐变瓦片与左侧指示条；底部为 94px 登录 / 账号卡。窄屏导航收窄到 156px。
- **内容区**：Body 顶点位于头部下方 66px；消息、好友、在线、动态、联系页沿用双栏 / 双列信息结构，统一套用 2.15 令牌、圆角气泡、头像与语义色。

## 2.15 弹窗重设计

全部 5 个独立弹窗统一为“84px 渐变图标头 + 圆角卡片内容 + 图标按钮底栏”，全部结构继续声明在 `.lfm` 中，共用 `src/zstudio.uikit.pas`：

- **设置 `TZSettingsForm`**：84px `TZDialogHeader`（settings 图标）；7 个路径输入改为圆角卡片输入框 + “浏览”图标按钮；pip 镜像与“重新检测环境”并排；环境信息放入圆角只读卡片；底栏为“准备模型环境 / 保存 / 关闭”。
- **项目接入向导 `TZProjectWizardForm`**：wizard 图标头；三段圆角表单卡；仓库列表为圆角 ListBox；状态提示带语义色；底部“一键接入并生成配置 / 打开工程目录 / 复制 uses / 关闭”图标按钮组。
- **依赖库与项目环境中心 `TZDepsForm`**：deps 图标头；隐藏 PageControl 默认页签，改用三个 32px 自绘卡片页签按钮（`BtnTabAssets / BtnTabPy / BtnTabUrl`，活跃页签 Primary、其余 Secondary），`GridDepsDrawCell` 自绘圆角列表（无网格线、表头浅底、选中行强调色左条）；`ThemeTree` 递归统一嵌套标签 / 复选框 / 页控件主题色；进度条默认隐藏，直到任务进行时才显示；按钮使用 `TZFlatButton`（下载 / 浏览 / 创建环境 / 取消 / 关闭）。PageControl 容器自身仍保留细边框，原生 Combo 在设置/依赖页仍保持系统外观。
- **AI 助手 · MCP 弹窗 `TZStudioAiForm`**：ai 图标头；状态胶囊、配置代码卡片（圆角卡片 + 等宽字体）、底部“打开 Z-AgentHub / 复制 MCP 配置 / 复制 stdio / 复制 HTTP / 关闭”五个图标按钮组。
- **预览图查看器 `TZImageViewerForm`**：demos 图标头；深色舞台背景、圆角图片区、底部“上一张 / 下一张 / 保存图片 / 关闭”图标按钮组。

## 2.15 组件与主题令牌

- `src/zstudio.uikit.pas`：`TZFlatButton`（Secondary / Primary / Ghost / Danger / Subtle，圆角 10px，hover 过渡，键盘 Space/Enter 触发；published `Align / Anchors / TabOrder / Caption / Enabled / Visible / OnClick` 以支持 `.lfm` 流加载）、`TZCardPanel`（圆角填充 + 描边）、`TZDialogHeader`（渐变头 + 图标 + 标题/副标题 + 版本胶囊；published `Align / Anchors / TabOrder`）。
- `src/zstudio.theme.pas`：`GZPalette` 扩展 `BorderSoft / AccentHover`，全部 5 个弹窗共享。
- `zstudio.shellui.pas`：`TZPalette` 扩展 `Accent2 / Violet / RailBg / HeroBg / HeroBorder / Glow`，`BuildPalette` 集中定义浅 / 深双主题；字体统一 Microsoft YaHei UI。社区头 / 导航已按 Flux 体系重做。
- 打包：`tools/build_installer.ps1` 递归复制 `assets\icons\ui\*.png`，安装包 `assets\icons\ui` 随包发布（共 72 个 PNG）。

### 2.15 性能与交互注意点

- 主壳动画节拍由 70ms 调至 180ms：`TimerSmoke` 截图内部调用 `Application.ProcessMessages`，70ms 下新主壳单帧绘制约 90–100ms，WM_TIMER 持续排队会让冒烟卡死；180ms 既保留 ticker / 呼吸点动态，又保证消息循环可退出。
- `TZSurface.GetImage` 图片缓存上限由 48 提升到 320；`TZShellUI.IconPath` 去掉每帧 `FileExists`，避免共享盘环境下每帧读盘。
- `PageDeps.ShowTabs := False`；不要设置 `TPageControl.BorderStyle` 或 `tpNone`（LCL 无该成员）。
- 搜索胶囊：`ShellLayoutInputs` 仅在 `ActiveControl = EditSearch` 或查询非空时显示原生输入框；`ShellFocusInput('search')` 先定位并显示输入框再 `SetFocus`，避免白底 Edit 盖住 placeholder。

## 2.15 验收

- 2026-12-27 实机 `--smoke --offline`：`docs/smoke215.json` → `ok=true, errors=[], version=2.15.0`，生成 23 张客户区截图，覆盖浅 / 深色主壳、Demo 图墙与图片查看器、搜索、任务 Dock、项目接入、依赖库三页、设置、AI / MCP、项目接入向导、联系人登录 / 动态 / 联系页。
- 目检项：字号不过大、按钮与文案协调、列表时间完整显示、搜索占位符正常、无控件重叠、图标清晰、深浅主题对比度达标、动态不遮挡内容。
- 安装包：`dist/ZStudio-Setup-2.15.0.exe`，57,747,412 字节，SHA-256 `ebbbba02d56cfd1d1e28ebf2aa99de9e8da281eeadbe8afcbff3440aea281712`；静默安装到隔离目录后 CLI 2.15.0 `--check` 通过、72 个 UI 图标齐全、五项内嵌工具与 Z-AgentHub 存在，安装版 `--smoke` 通过。

---

## 历史版本

- 2.14：联系人工作区全页 IM（消息 / 好友 / 在线 / 动态推送 / 联系老张）、渲染主壳与 LCL 输入桥接，详见 `docs/` 历史与知识库 `40_实战_ZStudio214联系人工作区与站内IM工具化.md`。
- 2.13：确立“LCL `.lfm` 宿主 + GDI+ 渲染主壳 + 隐藏输入控件桥接”混合架构。
- 2.12 及更早：纯 LCL 窗体体系。