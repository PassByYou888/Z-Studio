# Z-Studio 2.5 验收记录

日期：2026-12-24

## 验收范围

本记录对应 Z-Studio 2.5「一键传播」版本。在 2.4 的双主题、标题排版、Demo 就绪提示与列表高亮分级基础上，新增一项完整功能：

- 选中任意条目后点击工具栏“一键传播”，一次点击完成：截取当前实机窗口 PNG → 上传分享接口 → 读取官网实时运营动态 → 复制传播文案 → 自动打开分享落地页。目标用户打开分享页即可看截图、官网实时信息，并一键打开网站、下载 Z-Studio 或打开项目地址。
- 零设置、一键式；离线或接口不可用时自动退化为本地保存截图 + 带官网链接的备用文案，不阻断使用。

同步升级版本号至 `2.5.0`、公开种子库元数据、文档、9 张真实界面截图，并在官网部署 `share.html`、`/api/share/*` 与 `/download/ZStudio.exe` 直链。

## 构建验收

- 执行：`pmmake.pms` 生成 `src/zstudio.lpi` 后执行 `pmmake pmmake.pms --build --mode=Release`。
- 结果：`projects=1 dproj=0 lpi=1 failed=0 warnings=0`，`builds=1 buildfailed=0`。
- Release 模式由 Lazarus 4.8 调用 FPC 3.2.2 真实编译，0 warnings、0 failures，生成 `bin/ZStudio.exe`（3,067,904 字节）。
- 工程单元：新增 `src/zstudio.share.pas`，与 `zstudio.online.pas`（新增 WinHTTP POST JSON 能力）及其余既有单元一同编译。
- 版本统一：源码版本 `2.5.0`，`Application.Title` 与窗口内版本为 `2.5` / `Z-Studio 2.5`，HTTP UA、`tools/build_db.py` 元数据版本与公开种子库 `app_version=2.5.0` 同步更新。
- 种子库：`python tools/build_db.py --seed-dir data/seed --out data/zstudio.db` 重建成功，3,575,808 字节，计数 81 / 935 / 77 / 95 / 21 / 43。

## 一键传播验收

### 桌面端

- 工具栏右侧新增渐变“一键传播”按钮（位于“同步站点”左），在 1080 px 最小宽度下自动压缩搜索框与筛选 chip，实测与分类下拉、同步按钮、设置按钮无重叠。
- 点击后清空 Toast 与编辑态，`CaptureWindowToFile` 截取当前客户区 PNG（1280×860，约 133 KB），保存到 `%LOCALAPPDATA%\ZStudio\share\zstudio_share_<kind>_<id>_<timestamp>.png`，并同目录写入 `.txt` 传播文案。
- 文案包含：标题与摘要、官网分享页 URL、官网实时运营动态标题与动态链接、`https://zpascal.net/download/ZStudio.exe` 一键下载地址、`https://zpascal.net/zstudio.html` 产品页、项目地址；成功后自动复制到剪贴板并打开默认浏览器。
- 异常路径：无选中条目或后台任务中禁用；上传失败时复制备用文案并保存截图，不崩溃；分享请求使用 6 秒超时与 2.5 秒实时动态读取超时。

### 官网端

- 新增 ZForum 服务端 `lib/share.js`（`ShareStore`）：分享数据与 PNG 存储在数据目录 `shares/<16位hex>.json|.png`，不保存 IP / 账号等个人信息；校验 PNG 魔数、4 MB 上限、URL 协议与文本长度，最多保留 2000 条。
- `web.js` 新增路由：`POST /api/share/create`（JSON，8 MB 读取上限，单 IP 10 分钟 40 次限流）、`GET /api/share/item/<id>`、`GET /api/share/image/<id>.png`。
- 新增站点根目录 `share.html`：深浅主题自适应、响应式布局，展示实机截图、类型胶囊、标题摘要、三个行动入口（一键下载 Z-Studio / 打开网站看详情 / 打开项目地址）、复制链接，以及实时读取 `/api/site/live.json` 的“网站实时运营”列表（4 条）。
- 下载直链：站点 `download/ZStudio.exe`，3,067,904 字节，SHA256 `FF9A40CCE471B517D0A104CD4E6B3B9C50888813897FBA02FCC0AA0EA48426BB`，与本地 Release 构建一致；`HEAD https://zpascal.net/download/ZStudio.exe` 返回 200。
- 备份：部署前已备份分享模块与旧版产品截图；ZForum 服务已重启并验证 `/forum/health` 200、`/share.html` 200。

## 自动化验收

- `--smoke --db <tmp> --reset-db --shot-dir <dir> --out <file>`：退出码 0，`ok=true, errors=[]`。
- 输出包含 `share_ok=true`、`share_remote=true`；第 10 步调用与 UI 按钮相同的 `DoShare` 流程（不打开浏览器），实际创建分享页并校验截图文件、下载链接与页面 URL 均存在。
- 生成 9 张 1280×860 真实界面截图：主界面、语音筛选、Demo 详情、模型、知识、站点项目、设置、浅色主界面、浅色设置页；全部带 `v2.5` 胶囊与“一键传播”按钮，已同步至 `docs/screenshots/`。
- 真实分享样例：`https://zpascal.net/share.html?id=d2efe4ef2b16ce0a`，API 返回 `title=Z-Chart Overview`、`hasImage=true`，图片接口 200 且 133,346 字节；无头浏览器 1360×1900 截图目检通过（深色主题、截图、按钮、实时运营列表均正常渲染）。

## 边界与未自动化项

- 未做移动端真机实拍，仅使用响应式 CSS；分享页微信 / QQ 内置浏览器未逐一实机测试。
- 桌面端按钮点击打开系统默认浏览器属 GUI 交互，由 `DoShare(False, …)` 在冒烟中验证核心链路、浏览器打开使用既有 `OpenExternalUrl` 同源能力，未额外自动点击系统浏览器。
- 分享记录目前无删除 / 举报后台界面；限流与上限保护已内置，后续可纳入运营后台。
- 未在 macOS / Linux 实跑；只承诺 Windows x64 LCL 路径。