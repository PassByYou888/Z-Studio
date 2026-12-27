# Z-Studio 2.15

> **Z-series open-source navigation**: this project is part of the Z-series open-source ecosystem. Project entry [zpascal.net/zstudio.html](https://zpascal.net/zstudio.html) · Capability and download overview [zpascal.net](https://zpascal.net/) · Desktop workbench [Z-Studio](https://zpascal.net/zstudio.html) · GitHub [@PassByYou888](https://github.com/PassByYou888) · Feedback [Issues](https://github.com/PassByYou888/Z-Studio/issues)

> Chinese version: [README.md](README.md) | English version: [README_en.md](README_en.md)

>
> **Official website (sole main entry):** [https://zpascal.net](https://zpascal.net). The ModelScope `z-studio-lab` page is a secondary showcase shell; every link there opens the official site.

**A Windows desktop local experience launcher written in Lazarus + FPC (LCL), driven by its own SQLite database. It unifies Z-series open-source repositories, demos, ModelScope models, knowledge entries, and zpascal.net site projects and updates behind search, one-click repository/model download, demo launch, Python dependency preparation, C++ toolchain builds, knowledge lookup, Markdown import, and online site-data sync. Version 2.6 turned Z-Studio into an installed desktop launcher with bundled Git, curl, 7-Zip, Python and pmmake plus Z-AgentHub; 2.8 added the Dependency Download Center; 2.9 moved to paired `.lfm` + `.pas` forms; 2.10 embedded preview images; 2.11 became website-driven; 2.12 added the native MCP server, AI assistant dialog and bundled Z-AgentHub; 2.13 upgrades the main shell to a GDI+ rendered surface with an animated top ticker, pulsing startup loader, breathing status dots, shimmering task progress, card-based list/detail panes, rounded corners and light/dark themes, and connects zpascal.net messages, announcements/feed, submissions and “contact Lao Zhang” through site APIs; 2.14 turns zpascal.net in-site social features into a full Contact Center workspace with conversations, friends and user search, online users, file transfer, push cards and feed submissions; 2.15 delivers the full **Flux Workbench** redesign — icon navigation rail, 64px command bar, list/detail cards, redesigned dialogs and 24 icon families / 72 PNG icon buttons generated with local GPU SDCPP. MIT license.**

## 2.15 Flux Workbench: full UI redesign + icon buttons (latest)

Version 2.15 redesigns the whole desktop shell and all five dialogs against the latest Z-series UI design system:

- **Flux Workbench shell:** 76px icon navigation rail (28px gradient tiles + active indicator), 64px top command bar (title / live ticker / `Ctrl+K` search capsule / contacts unread badge / theme / refresh / menu icon buttons), 62px-row list card and hero detail card (3-column gallery + structured Inspector + 66px icon action bar), 28px status bar, task dock, toast and startup mask. Light indigo/teal and dark midnight-blue tokens; body text ~12–13px and captions 10–11px.
- **All dialogs redesigned:** Settings, Project Integration Wizard, Dependency Center, AI Assistant / MCP and Image Viewer share an 84px gradient icon header, `TZCardPanel` cards and `TZFlatButton` icon footers. The Dependency Center now uses three owner-drawn tab buttons and an owner-drawn rounded grid with a hidden idle progress bar, and recursively themes nested labels in dark mode. The Contact Center workspace gets a 64px header and 176px white navigation card with account card.
- **SDCPP icon pipeline:** 24 line-icon masters were generated on a GPU environment with local SDCPP (`/v1/images/generations` → SDXL-Turbo), post-processed with Pillow (alpha extraction, centered crop, 64px) into white/dark/light variants — 72 PNGs under `assets/icons/ui/`. 23 icons come from SDCPP masters; `download` uses a vector fallback in the same style. Icons ship inside the installer.
- **Retained capabilities:** website-bootstrap data, Contact Center (messages / friends / online / files / push cards / contact Lao Zhang), native MCP server and bundled Z-AgentHub, project integration wizard, Dependency Center, isolated Python/PyTorch environments, one-click sharing and three-channel downloads.
- **Verified on 2026-12-27:** Release build 2/2 passed with 0 errors; GUI smoke `docs/smoke215.json` returns `ok=true, errors=[]`, version 2.15.0, with 81 repositories, 935 demos, 120 models, 110 knowledge entries, 1,588 preview images, 35 projects, 60 updates and 125 search results for “语音”, plus 23 fresh screenshots. Installer `dist/ZStudio-Setup-2.15.0.exe`, 57,747,412 bytes, SHA-256 `ebbbba02d56cfd1d1e28ebf2aa99de9e8da281eeadbe8afcbff3440aea281712`; silent install into an isolated directory passes CLI `--check`, ships 72 UI icons, all bundled tools and Z-AgentHub, and passes installed `--smoke`.
- **Boundaries:** native combo boxes and memo scrollbars keep the system look; the Dependency Center PageControl container retains a thin border. Signed-in Contact Center screenshots for messages/friends/online/search remain the 2.14 captures; automated acceptance does not write real account data.

Screenshots:

![Z-Studio 2.15 Flux Workbench light shell](docs/screenshots/zstudio_main.png)

![Z-Studio 2.15 dark shell](docs/screenshots/zstudio_dark.png)

![Z-Studio 2.15 settings dialog](docs/screenshots/zstudio_settings.png)

![Z-Studio 2.15 dependency center](docs/screenshots/zstudio_deps_lingo.png)

## 2.14 Contact Center: in-site messages / friends / online users / files / push cards (historical)

Version 2.14 builds on the 2.13 rendered shell and exposes the existing zpascal.net IM and social APIs as a full-page desktop workspace:

- **Full-page workspace:** the header “联系人” button or sidebar “联系人中心” entry opens a rendered workspace with five tabs: Messages, Friends, Online, Feed & Push, and Contact Lao Zhang. The header shows the signed-in identity, the footer shows status, tab badges combine unread messages and pending friend requests, a stored site token is validated on startup, and conversations poll every 15 seconds.
- **Messages and files:** conversation list with message bubbles and timestamps; friends can exchange text, upload files as binary (up to 20 MB, relayed for five days) with downloadable file cards, and send “push cards” (title, summary, link) that render the same way on the website and desktop.
- **Friends and search:** search zpascal.net users by username or nickname, send friend requests, accept or reject incoming requests, remove friends, inspect profiles and start a chat.
- **Online users:** lists currently online site users with online totals, site totals and friend-online counts plus quick actions to message or add a friend.
- **Feed and submissions:** shows official announcements and site activity; signed-in users who accept the push agreement can submit demos, tools or articles into the site's COO review flow.
- **API endpoints:** `POST /api/auth/login`, `POST/GET/DELETE /api/auth/tokens`, `GET /api/auth/me`, `GET /api/im/bootstrap`, `GET /api/im/friends`, `POST /api/im/friends/request|respond|remove`, `GET /api/im/online`, `GET /api/im/users/search`, `GET/POST /api/im/messages`, `POST /api/im/read`, `POST/GET /api/im/files`, `POST /api/auth/push-agreement`, `POST /api/zstudio/submissions`, `POST /api/contact`.
- **Verified on 2026-12-26:** Release build 2/2 passed with 0 errors; GUI smoke `docs/smoke214.json` returns `ok=true, errors=[]`, version 2.14.0, with 81 repositories, 935 demos, 120 models, 110 knowledge entries, 1,588 online preview images, 35 projects, 60 updates and 125 search results for “语音”; signed-in screenshots verify the Contact Center messages, friend request detail and user search, online users and feed agreement/submission state. Installer `dist/ZStudio-Setup-2.14.0.exe`, 52,474,519 bytes, SHA-256 `6b21b8d524f41a4a292a2254055d1127261383b525a2379c075831e91b1edd4c`.
- **Boundaries:** write actions (sending messages, file upload/download, accepting/rejecting/removing friends, push cards) reuse the server-side `im_smoke.js` API coverage. Desktop acceptance covers sign-in, token restore, conversation reads, friends/requests, user search, online list, announcements and agreement state; automated acceptance does not accept real friend requests or send messages to avoid polluting real accounts and relationships.

Screenshots:

![Z-Studio 2.14 Contact Center messages](docs/screenshots/zstudio_community_messages.png)

![Z-Studio 2.14 Contact Center friends and user search](docs/screenshots/zstudio_community_search.png)

## 2.13 Rendered UI + motion + zpascal.net community integration

Version 2.13 builds on 2.12's MCP / AI capabilities with a redesigned main shell and direct access to zpascal.net community features:

- **LCL host form + GDI+ rendered shell:** `src/zstudio.main.lfm/.pas` keeps the window, `ShellHost`, `PaintShell`, 11 input controls and timers; `src/zstudio.render.pas` adds an LRU image cache, cover cropping, arcs, strokes, text measurement and rounded gradient fills; new `src/zstudio.shellui.pas` draws the top bar, sidebar, result list card, detail card (up to six preview images in three columns), task dock, status bar, startup mask and community modal. Settings, wizards, dependency center, AI dialog and image viewer remain native LCL dialog forms.
- **Motion and visual details:** a 70 ms animation timer drives the top ticker, online breathing dot, readiness badge pulse, task shimmer, button hover and startup pulse/spinner; light and dark semantic palettes; button text fits actual button widths; wrapping respects UTF-8 character boundaries; detail key/value rows, notices and buttons no longer overlap or clip.
- **Community Center (zpascal.net APIs):** new `src/zstudio.siteclient.pas` (WinHTTP request helper) and `src/zstudio.community.pas` (account, token, messages, announcements, feed, submissions, contact). The header “社区” button and sidebar “社区中心” open a modal with three tabs: Messages, Feed & Submit, and Contact Lao Zhang. The Messages tab shows official announcements and activity; after login it lists in-site conversations, marks messages read and sends replies. The Feed tab lists announcements/updates and lets signed-in verified users submit a demo, tool or article. The Contact tab needs no login. Tokens are stored only at `%LOCALAPPDATA%\ZStudio\community-token.txt`; account passwords are never stored.
- **API endpoints:** `POST /api/auth/login`, `POST /api/auth/tokens`, `GET /api/auth/me`, `GET /api/im/bootstrap`, `GET/POST /api/im/messages`, `POST /api/im/read`, `GET /api/site/announcements.json`, `GET /api/site/live.json`, `POST /api/zstudio/submissions`, `POST /api/contact`. Public announcement and activity feeds work without login.
- **Verified on 2026-12-26:** `pmmake` Release build 2/2 passed with 0 warnings; GUI smoke `docs/smoke213.json` returns `ok=true, errors=[]` with 81 repositories, 935 demos, 120 models, 110 knowledge entries, 1,588 online preview images, 35 projects, 60 updates and 125 results for “语音”, plus 23 real screenshots (main, dark, demo gallery, search, models, knowledge, projects, updates, settings, wizards, task dock, dependency tabs, AI/MCP dialog, image viewer, startup sync and three community tabs); real GUI clicks verified the header “社区” button and sidebar “模型资源” entry; installer `dist/ZStudio-Setup-2.13.0.exe` is about 50 MB, with exact size and SHA-256 recorded in the Release assets and `docs/ACCEPTANCE.md`.
- **Boundaries:** public announcement/activity feeds were verified against the live site; signed-in IM read/write, submissions and contact form need a real zpascal.net account and automated acceptance did not send a real test contact message. The shell coexists with hidden LCL input controls, and Tab focus order still needs a dedicated accessibility pass.

See [docs/UI_DESIGN.md](docs/UI_DESIGN.md), [docs/CLI_GUIDE.md](docs/CLI_GUIDE.md) and [docs/USAGE.md](docs/USAGE.md). Historical 2.13 visuals remain available in the 2.14 captures and Git history.

## 2.11 Website-driven runtime data

Version 2.11 turns Z-Studio from a self-contained data bundle into a website-driven client:

- **No catalog or screenshots ship with the client any more.** The installer and repository artifacts no longer carry `data/zstudio.db` (the 2.10 seed database was about 48 MB with 1,588 embedded JPEG BLOBs). All 81 repositories, 935 demos, 120 models, 110 knowledge entries, 1,588 online preview images / 3,808 demo-image links, 35 site projects and 60 updates are delivered by `https://zpascal.net/api/zstudio/bootstrap.json` at startup.
- **Sync on startup.** The main window and every catalog-dependent CLI command first fetch the bootstrap JSON (schema 1, about 3 MB) through WinHTTP and, in one transaction, replace the local SQLite tables repos / demos / models / knowledge / search_index, plus two URL-only preview-image tables `remote_images` / `remote_demo_images` and the `runtime_rules` table. The last good bundle is cached at `%LOCALAPPDATA%\ZStudio\runtime-cache.json` as an offline fallback (`--offline` forces cache-only). A brand-new empty database needs one online sync.
- **Online preview images.** `TZDemoImage` gains `Url / Kind`; `GetDemoImages` reads `remote_demo_images JOIN remote_images`. The preview gallery and image viewer fetch `https://zpascal.net/assets/zstudio/demo/<id>.<ext>` on demand through `ZStudio.Config.RuntimeImageBytes` and cache the bytes under `%LOCALAPPDATA%\ZStudio\image-cache\`. Legacy embedded BLOBs from a 2.10 local database are still readable as a fallback but are never shipped.
- **Download rules come from the website.** `download_packages` (2 entries: Z-Studio v2.11.0 -> `ZStudio-Setup-2.11.0.exe`, Z-Chart v1.0.0) and `dependency_assets` (23 entries: LingoFuse / LingoFuse Tools / Z-Raster FFmpeg) override the runtime rule tables in `ZStudio.Online` at startup; the compiled-in `Z_DOWNLOAD_PACKAGES` / `Z_DEPENDENCY_ASSETS` arrays remain only as an offline fallback. Repository source URLs, CLI download flows, automation and project integration are unchanged.
- **Unchanged:** bundled Git, curl, 7-Zip, Python 3.12 (venv/pip) and pmmake inside the installer; one-click run automation, the integration wizard, isolated Python/PyTorch environments, the dependency center, three-channel downloads and one-click sharing.
- **Application icon:** the 2.11 installer now ships the Z-Studio application icon (indigo-to-blue rounded badge with a white geometric Z and a cyan node network, multi-size ICO 16-256 px). It is embedded into `ZStudio.exe` as `MAINICON` (window/taskbar icon) and used for the installer and Start Menu / desktop shortcuts; sources live in `assets/icons/`, compiled from `src/zstudio.rc` into `src/zstudio.res`.
- **Verified on 2026-12-26** with an empty database against the live site: `ok=true, data_source=network, dataset_version=2026-12-26, schema_version=6, repos=81, demos=935, models=120, knowledge=110, images=1588, demo_image_rows=3808, projects=35, updates=60, runtime_download_packages=2, runtime_dependency_assets=23`; `--offline` passes from cache; `--smoke` returns `ok=true, errors=[], demo_gallery_ok=true, image_viewer_ok=true, integrate_ok=true` with 19 fresh screenshots including the startup background-sync prompt; the installer `dist/ZStudio-Setup-2.11.0.exe` is 48,199,861 bytes (2.10: 84,102,497 bytes), SHA-256 `ad12c56d091ecacc3910d3ffd163c28a35848f5428d36532abdf0add4fd3a273`, installs without a `data/` directory and passes `--check` with all five bundled tools present.

## What this tool solves

- Z-series repositories, demos, models, knowledge entries, and site updates are numerous and scattered. Z-Studio puts them behind one searchable, filterable, executable local entry backed by its own SQLite database.
- Entries are no longer hard-coded in the UI: the seed database `data/zstudio.db` and seed JSON files under `data/seed/` are the data source, and the application is database-driven. Future expansion mainly maintains the data system.
- Every entry has a clear next action: a demo can run with one click (if its executable is missing locally, Z-Studio downloads the repo and locates or builds it), a repository can be downloaded or built, a model can be downloaded through the ModelScope CLI, knowledge can be read and copied, a site project can open its project page or repository, and an update can open its original article.
- Three-channel one-click downloads (2026-12-24): demo, repository, and site-project details show the “一键下载” pills for packages registered in `Z_DOWNLOAD_PACKAGES`, generating the zpascal.net mirror, GitHub Releases, and Gitee Releases URLs from one asset name. The table currently registers the Z-Studio installer (`ZStudio-Setup-2.11.0.exe`) and the Z-Chart quick-start bundle (`zchart-quickstart-win64-v1.0.0.zip`). Every binary/SDK must ship the same file on all three channels; if Gitee is unavailable, at least zpascal.net + GitHub remain. New packages must be uploaded and verified on all three channels before being registered.
- Repository-wide Release policy (2026-12-24): every public non-Python repository must have its own Release with a downloadable entry (demo, tool, dependency or SDK bundle). When no runnable artifact exists, `tools/publish_release_bundles.py` builds `<slug>-sdk-<tag>.zip` (source, demos, docs, build files and checked-in prebuilt dependencies; excluding `.git`, caches, temp outputs and oversized third-party trees) and uploads it to that repository's own Release. **Python repositories are exempt**: Python packages are installed automatically by Z-Studio through domestic PyPI mirrors and existing Release assets are preserved. Archived repositories may be temporarily unarchived for publishing and restored afterwards; repositories blocked by the platform (e.g. DMCA 451) must be documented with evidence and served through Gitee/site alternatives.
- The latest site projects and updates live in the same database and search index. The desktop app can sync them online through WinHTTP, and maintenance scripts can fetch them and rebuild the seed database.
- The public seed database stores only public-safe content and relative paths. Local paths, job logs, and imported knowledge live under `%LOCALAPPDATA%\ZStudio\`.

## What version 2.10 covers

- Database: SQLite schema 5, copied from the seed database to `%LOCALAPPDATA%\ZStudio\zstudio.db` on first run. Existing older-schema local databases migrate in place on open while keeping local state and imported knowledge, and automatically import the embedded demo preview catalog from the seed database. `data/zstudio.db` is a build artifact (about 46.2 MB, not tracked in Git) produced by `tools/build_db.py` (which calls `tools/build_demo_images.py`) and shipped inside the installer/release. On Windows it loads the system `winsqlite3.dll` and falls back to `sqlite3.dll` when missing.
- Public data volume: 81 repositories, 935 demos, 114 ModelScope models, 110 public knowledge entries, 21 site projects, and 43 updates. All 935 demos have embedded preview images: 1,588 unique images and 3,808 demo-image links (4.07 per demo on average); six featured demos also include real screenshots from their running interfaces.
- Tables: `repos`, `demos`, `models`, `knowledge`, `site_projects`, `site_updates`, `images`, `demo_images`, `search_index`, `local_state`, `jobs`, `user_projects`, and `meta`. Search uses a unified search index with multi-term AND substring matching that is stable for Chinese text, and every search result carries a `url` field.
- User project integration (2.7): the “项目接入” toolbar button opens a wizard for the project name, project directory (existing project or new directory), and a locally downloaded repository directory. “一键接入” starts a background PascalMake (`pmmake`) job: new projects get a generated `pmmake.pms` plus `.lpi` / `.dproj`, while existing projects back up `pmmake.pms`, append relative `unitpath` entries, and regenerate project files. The result page states “已接入，现在可以用仓库代码了” and lists the project, repository, relative unit path, generated files, and a `uses` example. Moving the project or repository only requires rerunning the wizard to clean old references and refresh. Integration records live in `user_projects`.
- Dependency Download Center (2.9: native `.lfm` window `TZDepsForm`, 1080×800): the header “依赖库” button opens a standalone window with three tabs — preset dependency assets (`LingoFuse 动态库` and `C/C++ 运行库` in one platform grid), `Python / Torch`, and `任意 URL`. Its online catalog contains 23 dependency assets: prebuilt LingoFuse packages for Windows x64/x86, Linux x64/ARM64/ARM32/LoongArch64/RISC-V64, FreeBSD x64, macOS x64/arm64, plus the Win64 DLL and CodeGen tool packages, and ten Z-Raster FFmpeg 9.0.2 platform packages plus an all-platform bundle. Each asset expands into three channels (`zpascal.net` mirror → GitHub Releases → Gitee Releases) with automatic fallback when the preferred source fails. The arbitrary-URL tab accepts any installer/archive/model/DLL link, expands GitHub/Gitee release links into three sources, or accepts multiple fallback direct links separated by `|`, saving either to the global dependency folder or the current project's `.zstudio/deps`. Downloads show live stage, percentage, active source, and log, with safe cancellation.
- Per-project isolated Python / PyTorch environments (2.8): every project keeps its own `.venv`, `.zstudio/env.json`, and `.zstudio/deps`, so different projects can pin different Python versions without polluting each other. Z-Studio resolves Python versions through the `py` launcher and common install locations and reports a clear error when a requested version is absent instead of silently substituting another version. The Torch backend can be auto, CPU, cu118, cu121, or cu124; auto mode detects an NVIDIA GPU. Large PyTorch wheels install from a verified domestic PyTorch mirror (SJTU, with Aliyun as a secondary candidate) and automatically fall back to CPU when CUDA mirrors are unavailable; pip dependencies still use six measured domestic PyPI mirrors with failover. Prepared projects get `run-project.cmd` and `run-project.sh` that activate `.venv` and prepend `.zstudio/deps` to `PATH`. CLI modes: `--deps`, `--download-dep`, `--download-url`, `--project-env`.
- Main window (2.9 LCL rewrite, streamlined in 2.11): `zstudio.main.lfm/.pas` is built from paired `.lfm` + `.pas` source using standard LCL controls — a menu bar (File / Tools / View / Help), header brand and a single top-right `菜单 ▾` button that opens a popup with Dependencies, Project Integration Wizard, One-click Share, Settings, Sync Site Data, Download Source GitHub/Gitee, and Toggle Dark/Light, a toolbar with only a Refresh button, a left `TStringGrid` result table (Name / Purpose, Kind / Repository, Updated At; no grid lines, alternating row bands, 40px rows; each name cell shows a clean title on the first line and a short muted 8pt purpose on the second, demos omit boilerplate; kind labels compacted to Demo / Repo / Model / Knowledge / Project / Update with a repository short name only when it differs, ending with `▾` to open a GitHub/Gitee repository menu; Updated At shown as date + time, clickable sortable headers, ready demos bold and pending demos normal), a structured right-hand detail pane with primary/secondary actions, a collapsible task panel with progress bar, and a status bar. Light theme is the default; one click switches to dark and persists to `settings.ini [ui] theme`. Version 2.10 lowers the base font to about 9.75pt (`Font.Height=-13`), keeps four bottom action buttons 148×34 with equal spacing, sets a 40px grid row height (32px header), and adds a demo preview gallery (up to six thumbnails in three columns, last row centered) plus a `TZImageViewerForm` for zoomed viewing, previous/next navigation, and saving JPG. See [docs/UI_DESIGN.md](docs/UI_DESIGN.md).
- Run readiness and list tiers: the demo primary action is “一键运行” with an explicit notice above it — ready to run, needs download, or needs project plus companion model download; the result table no longer has a “本机状态” column and instead shows Name / Purpose (clean title plus a short muted purpose line; demos omit boilerplate text), Kind / Repository (compact labels such as “Demo · ZAnalysis”, with the repository short name only when it differs from the title), and Updated At. Grid lines are removed, rows use alternating background bands, ready demos are dark and bold while pending demos stay normal, and clicking any header toggles ascending/descending sort.
- One-click sharing (2.5): with an entry selected, the “一键传播” toolbar button captures the current window as PNG, POSTs JSON and screenshot to `https://zpascal.net/api/share/create`, copies a share message with the share URL, live site update, Z-Studio download link, and project URL, then opens `https://zpascal.net/share.html?id=…`. The screenshot and text are also saved under `%LOCALAPPDATA%\ZStudio\share`. When offline, it falls back to the local screenshot plus a website-linked message without blocking the user.
- Startup sync: the window appears immediately with a full-content prompt “正在从网站读取数据… / 正在下载最新目录、截图索引与下载规则，完成后自动进入。”; the website bootstrap download, parsing and DB replacement run on a background thread, and the UI refreshes categories, counts and results automatically when finished.
- Background tasks and progress: downloads, builds, and launches run on a background thread without freezing the UI. The task center shows stage, detail, elapsed time, percentage, and a gradient progress bar, and supports safe cancellation (partial model files are kept for resume).
- Installer and bundled tools (2.6): the official `ZStudio-Setup-2.13.0.exe` installer (Inno Setup) installs per-user and creates Start Menu and desktop shortcuts. It bundles Git (MinGit 2.47.1), curl 8.24, 7-Zip, Python 3.12 (venv and pip included), and pmmake. At startup Z-Studio resolves `tools` beside the executable, in the parent directory, or in the current directory (override with `--tools-dir` or `ZSTUDIO_TOOLS`); git, curl, 7z, python, pmmake, and ModelScope lookups prefer the bundled copies, so users no longer install these base tools or run a bare exe. On first model download the bundled Python bootstraps the managed ModelScope virtual environment.
- Download source switching and combined project + model download (2.6): demo and repository details show a “下载源 · GitHub / Gitee” pill in the top-right corner; one click switches the preferred source and persists it to `[download] source` in `settings.ini`. Repository download tries `git clone --depth 1 --progress` from the preferred source, cleans up any failed directory, falls back to the other source, and finally to GitHub/Gitee ZIP mirrors. Repositories that need a local model service or a companion model show “配套模型” and “模型状态”: the demo primary button stays “一键运行” with a hint that project/model must be downloaded, the repository primary button becomes “项目+模型”, and the secondary button is “下载配套模型”. `--download-bundle <repo-id>` downloads a repository and its companion model in one run.
- Multi-stage task card (2.6): the task card renders workflow steps (for example 项目 → 模型 → 环境 → 启动, or 项目 → 模型 → 校验) with a pulsing active step, checked completed steps, an animated progress bar, live speed in `%/s`, estimated time remaining, and elapsed time. A successful model download writes `.zstudio-ready` inside the model directory, so ready models are not downloaded again.
- Site sync: the “同步站点” button and the `--sync-site` command use the Windows built-in `winhttp.dll` to fetch `https://zpascal.net/api/site/projects.json` and `updates.json`, replace site projects and updates in one transaction, and refresh the search index. `tools/sync_site.py` fetches the same data into `data/seed/` for maintenance.
- Python environment: detects `python.exe` / `py.exe` (override via `--python`, `ZSTUDIO_PYTHON`, or the settings field). When a repository root or one-level subdirectory contains `requirements.txt`, `pyproject.toml`, or `setup.py`, Z-Studio creates a project-local `.venv` and runs `pip install`, then writes a `.venv/.zstudio-ready` fingerprint cache so unchanged runs are skipped automatically.
- Python dependency mirrors (2026-12-24): the Python interpreter comes from the bundled runtime in the Z-Studio installer first; large Python dependencies and the managed ModelScope environment install from domestic PyPI mirrors. Auto mode measures `/simple/pip/` speed with curl for Tsinghua TUNA, Aliyun, Tencent Cloud, USTC, Huawei Cloud, and official PyPI; healthy domestic mirrors are ordered fastest first, official PyPI is only the last resort, and each install records the chosen mirror and automatically falls through to the next candidate on failure. Users can click the top-right “pip 镜像” pill in Settings to cycle Auto / Tsinghua / Aliyun / Tencent / USTC / Huawei / Official, or set `[python] pip_mirror` in `settings.ini`, `ZSTUDIO_PIP_MIRROR`, or `--pip-mirror`.
- C++ environment: detects CMake, Visual Studio `cl.exe` / MSBuild / VS generators, g++, clang++, MinGW Make, and Ninja. Repositories with `CMakeLists.txt` build via Visual Studio, MinGW Makefiles, or Ninja into `build\zstudio-vs|zstudio-mingw|zstudio-ninja`; MSBuild and Make are also supported.
- ModelScope environment: reuses an existing `modelscope` CLI when available; otherwise creates a managed virtual environment at `%LOCALAPPDATA%\ZStudio\tools\modelscope-venv` from bundled Python (or local Python) and installs `modelscope`. Model downloads and `--prepare-env` use that managed environment.
- Demo launch: launches a local executable immediately when present; otherwise a background job downloads the repository, locates the executable in the local demo root or downloaded repo, prepares the Python environment when needed, and builds via `pmmake`, CMake, MSBuild, or Make.
- Repository download: one-click download or update runs `git clone --depth 1` from the preferred GitHub/Gitee source, automatically switches to the other source on failure, and finally falls back to ZIP download and 7-Zip extraction. Python dependencies are prepared before building; C++ repos build through CMake / MSBuild / Make; repos with a primary demo can launch it.
- ModelScope models: one-click download by `owner/name` into the local model directory, with optional `--include` filtering. Private repos require a local ModelScope login; a missing CLI triggers automatic managed-environment bootstrap.
- Knowledge: 12 built-in guides, one summary page per code repository, and task-based model lists. Users can import their own Markdown directory into the local database copy without touching the public seed.
- Settings: the header “设置” button opens a native `TZSettingsForm` window (`zstudio.settingsform.lfm/.pas`, 800×680) with seven path rows and Browse buttons (demo root, repository directory, model directory, local knowledge directory, `pmmake`, `modelscope`, Python executable), a pip-mirror combo (auto / Tsinghua / Aliyun / Tencent / USTC / Huawei / official), environment probe, prepare-environment, Save and Cancel; persisted to `%LOCALAPPDATA%\ZStudio\settings.ini`.
- CLI: `--check`, `--check-env`, `--prepare-env`, `--probe-pip`, `--list`, `--search`, `--launch`, `--download-repo`, `--run-repo`, `--download-model`, `--download-bundle`, `--integrate-project`, `--import-kb`, `--sync-site`, and `--smoke`, all emitting machine-readable JSON (prefer `--out=<file>`), plus `--tools-dir`, `--source=github|gitee`, and `--pip-mirror=auto|KEY|URL`.

## Repository layout

- `src/` — Lazarus/FPC sources; 2.13 uses a hybrid LCL host form + GDI+ rendered shell (`zstudio.main.lfm/.pas` + `zstudio.shellui.pas` + `zstudio.render.pas` + `zstudio.gdiplus.pas`), while settings, wizards, dependency center, AI dialog and image viewer stay paired `.lfm` + `.pas` forms; `zstudio.lpi` is generated from `pmmake.pms`.
- `src/zstudio.db.pas` — dynamic SQLite loading and query wrapper.
- `src/zstudio.store.pas` — database search, detail lookup, site-data replacement, local state, job records, and knowledge import.
- `src/zstudio.online.pas` — WinHTTP GET fetcher and JSON POST request unit.
- `src/zstudio.share.pas` — one-click share core: payload builder, JSON escaping, base64 screenshot encoding, live-ops headline fetch, message builder, and share API call.
- `src/zstudio.env.pas` — environment detection for Python, CMake, C++ compilers, MSBuild, Make, and ModelScope.
- `src/zstudio.engine.pas` — repository download, Python venv / pip preparation, CMake / MSBuild / Make builds, ModelScope managed bootstrap, model download, demo resolution/launch, background worker thread, progress snapshots, and cancellation.
- `src/zstudio.theme.pas` — 2.9 light/dark semantic palettes, fonts and standard-control styling helpers.
- `src/zstudio.main.lfm` + `.pas` — `TZStudioMainForm`; LCL host form with `ShellHost`/`PaintShell`, hidden text inputs, timers and search/detail/task/share/settings/wizard/dependency/community logic.
- `src/zstudio.shellui.pas` — 2.13 rendered shell `TZShellUI` / `TZShellModel` (top ticker, sidebar, list/detail cards, gallery, task dock, status bar, toast, startup mask and community modal).
- `src/zstudio.siteclient.pas` / `src/zstudio.community.pas` — 2.13 WinHTTP helper and zpascal.net community API controller (account, token, IM, announcements, feed, submissions, contact).
- `src/zstudio.settingsform.lfm` + `.pas`, `src/zstudio.projectwizard.lfm` + `.pas`, `src/zstudio.depsform.lfm` + `.pas` — settings, project-integration wizard and dependency center native windows.
- `src/zstudio.gdiplus.pas` / `src/zstudio.render.pas` — 2.13 rendering layer: GDI+ bindings including `GdipDrawArc`, plus `TZSurface` with LRU image cache, cover crop, arcs, strokes, text measurement and rounded gradients.
- `data/zstudio.db` — distributable SQLite schema 5 public seed database with 1,588 embedded demo preview images; it is a build artifact (~46.2 MB) generated by `tools/build_db.py`, not tracked in Git, and shipped only in the installer/release.
- `data/seed/` — `repos.json`, `demos.json`, `models.json`, and `knowledge.json`, plus site sync seeds `site_projects.json`, `site_updates.json`, and `site_meta.json`.
- `tools/collect_assets.py` — maintenance script that collects sanitized seed JSON from the knowledge base, local repositories, demo directories, and ModelScope CLI.
- `tools/sync_site.py` — fetches site projects and updates from the zpascal.net site API into `data/seed/`.
- `tools/build_db.py` — compiles seed JSON into `data/zstudio.db`.
- `assets/` — six real screenshots from running demos.
- `docs/` — usage guide, acceptance record, 2.13 rendered-shell UI design notes, and 23 real Z-Studio 2.13 screenshots under `docs/screenshots/` (main, dark, demo gallery, search, models, knowledge, projects, updates, settings, wizards, task dock, three dependency tabs, AI/MCP dialog, image viewer, startup sync and community login/feed/contact).
- `installer/ZStudio.iss` — Inno Setup 6 installer script; `tools/build_installer.ps1` — one-command staging and installer build.
- `pmmake.pms` — PascalMake project definition used to generate/correct the Lazarus project and run a real build.
- `LICENSE` — MIT license. `.gitignore` excludes build outputs, temporary units, logs, and local configuration.

## Build

PascalMake, Lazarus, and FPC are required. The project file is generated from `pmmake.pms`; no absolute paths are maintained by hand.

```powershell
pmmake pmmake.pms --dry-run
pmmake pmmake.pms
pmmake pmmake.pms --build --mode=Release
```

The output is `bin/ZStudio.exe`. The UI is implemented as paired `.lfm` form design files and `.pas` code: open the `.lfm` in the Lazarus designer or edit it as text, then rebuild in Release mode and run `bin\zstudio.exe --smoke --pmmake=<pmmake.exe> --shot-dir=<dir> --out=<json>` for UI regression and screenshots.

Build the Windows installer (requires Inno Setup 6 `ISCC.exe` and a tools directory containing `git/curl/7zip/python/pmmake`):

```powershell
powershell -ExecutionPolicy Bypass -File tools/build_installer.ps1 -ToolsDir "<BundledToolsDir>" -InnoCompiler "<InnoSetupDir>\ISCC.exe"
```

The output is `dist/ZStudio-Setup-2.13.0.exe`; the script also prints its size and SHA256. Third-party licenses stay under `tools/<name>/` in the installed directory.

Rebuild the database (when maintaining the data system):

```powershell
python tools/sync_site.py --base https://zpascal.net --out-dir data/seed
python tools/collect_assets.py --kb-dir "<KbDir>" --demo-root "<DemoRoot>" --out-dir data/seed
python tools/build_db.py --seed-dir data/seed --out data/zstudio.db
```

- The site sync script writes `data/seed/site_projects.json`, `site_updates.json`, and `site_meta.json`; `collect_assets.py` writes the four Z-series resource seed files. The public seed includes only public fields and relative paths.
- If the full source assets are not present locally, use the committed `data/zstudio.db` and `data/seed/*.json` directly; no recollection is required.
- To update only site data, run `--sync-site` in the desktop app; it updates the local database copy without touching the public seed.

## Run

Install the official build by running `ZStudio-Setup-2.13.0.exe` and following the wizard (per-user install by default, no administrator rights required), then choose “立即启动 Z-Studio” or open it from the Start Menu / desktop shortcut. The program, bundled tools, seed database, and image assets live in the install directory; settings, repositories, models, and logs remain under `%LOCALAPPDATA%\ZStudio`.

For source-tree development run:

```powershell
bin/ZStudio.exe
```

On first launch, `data/zstudio.db` is copied to `%LOCALAPPDATA%\ZStudio\zstudio.db`. Local state, imported knowledge, and job logs are then written under the user directory. Remove that file or pass `--reset-db` to reinitialize from the seed database. Existing schema 2 local databases migrate in place to schema 3 on open while keeping local state and imported knowledge.

Main window behavior:

- The toolbar keeps only a Refresh button (`BtnRefresh`) that re-syncs website data and refreshes the list; search, kind/category filters, and sync/source entries now live in the top-right `菜单 ▾` or the repository link menu. The CLI `--search` mode still provides multi-term AND search.
- Selecting a result shows structured details and a kind-specific primary action: demos always show “一键运行” with “已就绪，可直接运行” or “需下载后才能运行” beside it; repositories show “项目+模型 / 一键下载仓库 / 更新仓库”, models “一键下载模型”, knowledge “复制正文”, site projects “打开项目页”, and updates “打开原文”.
- Left-list rows are tiered by local readiness: runnable demos are highlighted and demos needing download are dimmed; repositories and models use downloaded/needs-download/model-pending badges. The top-right “深色 / 浅色” control switches themes and persists the choice across restarts.
- Download source and companion models: demo and repository details show a “下载源 · GitHub / Gitee” pill that switches instantly; entries with a recommended companion model show its name and status. If a demo exe exists locally but its model is not ready, clicking “一键运行” downloads the model first and then launches. The repository primary button “项目+模型” downloads the repository and then the model in one background task.
- Secondary actions vary by kind: “仅下载仓库” (or “下载模型” when a companion model exists) for demos, “下载配套模型” / “运行代表 Demo” for repositories, “复制命令” for models, “复制链接” for knowledge, “复制项目链接” for site projects, and “复制摘要” for updates. “打开目录” opens an existing local demo, repository, or model folder; “打开链接” opens the repository, model page, source, or original article according to kind.
- The `菜单 ▾ → 一键传播` item captures the current Z-Studio window, copies the share message, and opens the public share page; recipients can view the screenshot, realtime site activity, open the website, download Z-Studio, and open the project URL.
- The `菜单 ▾ → 项目接入向导…` (2.7) item opens the project integration wizard: enter a project name, project directory, and repository directory (or click a locally downloaded repository on the right / browse for a folder), then click “一键接入 →”. On success the result page confirms “已接入，现在可以用仓库代码了” and offers Open Project Folder / Copy uses Example / Integrate Another Repository / Done. Rerun the wizard after moving the project or repository to refresh relative references. Requires `pmmake` (bundled in the installer or passed via `--pmmake`).
- The `菜单 ▾ → 同步站点数据` item (or the toolbar Refresh button) fetches the latest site projects and updates via WinHTTP, then refreshes counts and the list while keeping the current selection when possible.
- Downloads, builds, resolution, and launches run on a background thread; the task card shows multi-stage steps, a pulsing current step, detail, elapsed time, live speed, estimated time remaining, progress bar, and a cancel button, then refreshes local state when done.
- “设置” opens an in-window self-drawn overlay for local and tool paths. Priority: command-line option, then environment variable, then settings file, then default directory. The lower panel shows live Python, C++, and ModelScope status; the “准备模型环境” button creates the managed ModelScope virtual environment in the background.
- Defaults: repositories under `%LOCALAPPDATA%\ZStudio\repos`, models under `%LOCALAPPDATA%\ZStudio\models`, logs under `%LOCALAPPDATA%\ZStudio\logs`, managed tools under `%LOCALAPPDATA%\ZStudio\tools\modelscope-venv`.
- Python environment: when a repository contains `requirements.txt`, `pyproject.toml`, or `setup.py`, one-click demo launch or repository build creates a `.venv` and installs dependencies in the background without touching system Python; model downloads missing the CLI automatically create a managed ModelScope environment from the base Python.
- Environment variables: `ZSTUDIO_DEMO_ROOT`, `ZSTUDIO_INSTALL_ROOT`, `ZSTUDIO_MODELS_ROOT`, `ZSTUDIO_KNOWLEDGE_ROOT`, `ZSTUDIO_PMMAKE`, `ZSTUDIO_MODELSCOPE`, `ZSTUDIO_PYTHON`, `ZSTUDIO_TOOLS`.

### Featured local demo relative paths

The catalog stores relative paths; the demo root is chosen by the user:

- Text-to-speech / TTS-LF: `TTSPascal_Demo/Binary/_1501_TTS_LF_Studio.exe` — requires a running local TTS service.
- Speech-to-text / zASR-SenseVoice: `zASRPascal_Demo/Binary/_1703_ZASR_SenseVoice_LCL.exe` — requires a running local ASR service.
- Image captioning / zCaption Studio: `CaptionPascal_Demo/Binary/_1504_zCaption_Studio.exe` — requires a running local Caption service.
- Charts / Z-Chart: `Chart_Demo/binary/_280_Chart_Overview.exe` — launches directly.
- Machine vision / zAnalysis: `Industry_Demo/Binary/_298_Industry_VisionGauge.exe` — launches directly.
- Media streaming / Z-MediaKit: `mediakit_Demo/binary/_181_MediaKit_StreamLab.exe` — launches directly.

## Command line (pure console `zstudio-cli.exe`)

Z-Studio 2.10 ships two same-version entry points: the desktop GUI (`bin/ZStudio.exe`) and a **pure console CLI** (`bin/zstudio-cli.exe`). The CLI is written in Lazarus + FPC as a `kind=console / apptype=console` target; it links no LCL, Forms, or `.lfm` forms, opens no window or dialog, emits machine-readable JSON (prefer `--out=<file>`), and shares the same `ZStudio.Cli` command implementation and SQLite database as the desktop app. See [docs/CLI_GUIDE.md](docs/CLI_GUIDE.md) for the full command/JSON/exit-code reference.

```powershell
bin/zstudio-cli.exe --check --out=check.json
bin/zstudio-cli.exe --check-env --out=env.json
bin/zstudio-cli.exe --prepare-env --target="<RepoOrDir>" --python="<PythonDir>\python.exe" --out=prepare.json
bin/zstudio-cli.exe --prepare-env --target=modelscope --out=modelscope-env.json
bin/zstudio-cli.exe --probe-pip --pip-mirror=auto --out=pip-mirrors.json
bin/zstudio-cli.exe --list --kind=repo --limit=20 --out=repos.json
bin/zstudio-cli.exe --search "语音" --out=search.json
bin/zstudio-cli.exe --launch chart-overview --demo-root="<DemoRoot>" --out=launch.json
bin/zstudio-cli.exe --download-repo Z-Opus --install-root="<ReposDir>" --out=repo.json
bin/zstudio-cli.exe --run-repo zExpression --install-root="<ReposDir>" --out=runrepo.json
bin/zstudio-cli.exe --download-model PassByYou888/tts-lf-kokoro --models-root="<ModelsDir>" --out=model.json
bin/zstudio-cli.exe --download-bundle zTTS-Kokoro --source=gitee --install-root="<ReposDir>" --models-root="<ModelsDir>" --out=bundle.json
bin/zstudio-cli.exe --deps --out=deps.json
bin/zstudio-cli.exe --download-dep lingo-windows-x64 --dest="<DepsDir>" --source=github --out=dep.json
bin/zstudio-cli.exe --download-url "https://example.com/tool.zip|https://mirror.example.com/tool.zip" --dest="<DepsDir>" --out=url.json
bin/zstudio-cli.exe --project-env "<ProjectDir>" --python-version=3.12 --torch-variant=cu121 --with-torch --out=project-env.json
bin/zstudio-cli.exe --integrate-project "<RepoDirOrId>" --project-name "MyApp" --project-dir "<ProjectDir>" --pmmake="<pmmake.exe>" --out=integrate.json
bin/zstudio-cli.exe --import-kb="<MarkdownDir>" --out=import.json
bin/zstudio-cli.exe --sync-site --site-base=https://zpascal.net --out=sync.json
bin/zstudio-cli.exe --run-demo tts-studio --out=rundemo.json
bin/zstudio-cli.exe --mcp
bin/zstudio-cli.exe --mcp-http --mcp-port=18765 --mcp-host=127.0.0.1 --mcp-token=<token>
bin/zstudio-cli.exe --version
```

- 18 main commands: `--check`, `--check-env`, `--prepare-env`, `--probe-pip`, `--project-env`, `--list`, `--search`, `--import-kb`, `--sync-site`, `--launch`, `--download-repo`, `--run-repo`, `--download-model`, `--download-bundle`, `--deps`, `--download-dep`, `--download-url`, `--integrate-project`.
- Exit codes: `0` success; `1` business/self-check failure; `2` invalid arguments, unknown demo/repo, or GUI-only `--gui` / `--smoke` invoked on the pure CLI (`unsupported_mode`); `3` `--launch` only — the demo is not present locally.
- Use `--check` for headless self-checks; GUI screenshot smoke remains `bin/ZStudio.exe --smoke --pmmake=<pmmake.exe> --shot-dir=<dir> --out=<json>`.
- Automated gate: `python tools/verify_cli.py` (console subsystem, no LCL/lpi bindings, JSON contract, exit codes, and isolated-DB `--check`/`--list`/`--search`/`--deps` checks).

## Verification status and boundaries (CLI 2.10)

- Verified environment: Windows, Lazarus 4.8, FPC 3.2.2; the PascalMake-generated `.lpi` builds in Release mode with 0 warnings and 0 failures.
- Verified data: `--check` reports 81 repositories, 935 demos, 77 models, 95 knowledge entries, 21 site projects, 43 updates, 6 featured demos, and 6 featured screenshots with `version=2.6.0`, all passing.
- Verified online sync: `--sync-site` succeeded on both a fresh temporary database and an existing schema 2 database; the old database migrated in place to schema 3 while keeping local data, and both sync runs matched the public site data with 21 projects and 43 updates.
- Verified UI and sharing (2.6): `--smoke` exits 0 with 300 entries visible by default, 11 demo entries matching “语音” under the demo filter, demo/model/knowledge/site-project/update details and the settings overlay opened, `theme_toggled=true`, `run_hint_ok=true`, `bundle_model_hint=true`, `source_toggled=true`, `share_ok=true`, `share_remote=true`, and ten 1280×860 real self-drawn screenshots captured (including dark/light main windows, the light settings view, and the multi-stage task card sample); `ok=true`, `errors=[]`.
- Verified downloads and installer (2.6): with bundled Git, cloning `zCore` from Gitee took 4.2 s; with GitHub made unreachable, Z-Studio cleaned the failed clone directory and fell back to cloning `zTTS-Kokoro` from Gitee in 5.7 s; `PassByYou888/tts-lf-kokoro --include=*.json` downloaded through ModelScope and wrote `.zstudio-ready`; `--download-bundle zTTS-Kokoro --source=gitee` completed repository plus companion-model download in one run; under an isolated `LOCALAPPDATA` and minimal PATH, bundled Python 3.12 created the venv and installed ModelScope (84.7 s), and the installed build downloaded a model again successfully. `ZStudio-Setup-2.8.0.exe` is 47,687,440 bytes with SHA256 `ecef593f06a84e56c1d6eeb4c3dd314f7bceef73e500ac4f803ff2aaf071f19a`; silent install took 19.2 s and the installed `--check` automatically found git / curl / 7z / python / pmmake under `tools` beside the executable.
- Historical verification (2.5): one-click sharing passed and the 2.5 release offered a portable exe at `https://zpascal.net/download/ZStudio.exe`; from 2.6 the official download is `https://zpascal.net/download/ZStudio-Setup-2.8.0.exe`.
- Verified runtime environments (2.3): `--check-env` detected Python, git, cmake, g++, clang++, MSVC `cl.exe`, MSBuild, mingw32-make, system ModelScope, and managed ModelScope; `--prepare-env` created `.venv` in a Python probe repo and installed `six==1.16.0` (a second run reused the fingerprint cache); built a CMake probe repo with the Visual Studio 17 2022 generator into a runnable exe; after removing system `modelscope` from PATH it automatically created the managed venv, installed `modelscope 1.40.3` and `modelscope-hub 0.7.3`, and successfully ran `--download-model Qwen/Qwen2.5-0.5B-Instruct --include=config.json` through the managed environment.
- Verified execution chain: `--download-repo Z-Opus` succeeded; `--run-repo zExpression` downloaded and built 10 projects (9 lpi plus 1 dproj) successfully; `--download-model PassByYou888/tts-lf-kokoro --include README.md` succeeded; `--launch chart-overview` started and kept its process alive; `--import-kb` imported a local Markdown file and search found it (the execution chain was verified in the 2.0 acceptance run; version 2.1 did not change the engine implementation, version 2.2 adds progress snapshots, text progress scanning, and cancellation control, and version 2.3 adds environment preparation before builds and model downloads without changing existing command arguments).
- Unverified platforms: macOS and Linux have not been run; Delphi compatibility has not been built; only the tested Windows LCL path is promised.
- Not included: automatic installation of Visual Studio / CMake / MinGW C++ toolchains, or automatic startup of local TTS/ASR/Caption services; auto-update.
- Real boundaries: base download tools and Python / venv / pip ship with the installer, while C++ builds still require a local CMake / Visual Studio or MinGW toolchain; bootstrapping the managed ModelScope environment requires internet access to install `modelscope`; model downloads depend on network and ModelScope login state (private repos require access); settings can override the bundled Python with a specific `python.exe` or `--python`; site sync depends on network access and the public zpascal.net API, and offline use still sees existing database content.
- This is an open-source launcher and public data seed. It does not contain the full implementations or model weights of the repositories; see each repository's README and license.

## License

MIT license; see [LICENSE](LICENSE) at the repository root. Provided “as is”, without express or implied warranties.

## Z-Series Tool System and Repository Links

- Base of the tool system: Z-AgentHub (including the Z-AgentHub RAG information support subsystem).
- Tools that depend on Z-AgentHub: Z-AgentHub RAG, Z-AgentChat, ZSearch Studio, zWiki-LF.
- Layering: Z-AgentChat is the top-level application; below it sits ZSearch Studio in the middle; the base is Z-AgentHub (with RAG).
- Retrieval chain: when Z-AgentChat triggers a search, it forwards the request to ZSearch Studio; ZSearch Studio decides by environment whether to search zWiki-LF, and forwards the query to Z-AgentHub RAG at the same time.
- This repository: This repository is the main-entry desktop workbench of the Z-series tool system; it connects with Z-AgentChat, ZSearch Studio, and zWiki-LF on the retrieval chain through Z-AgentHub.

### Other Z-series tool repositories

- Z-AgentHub (with RAG): https://github.com/PassByYou888/Z-AgentHub
- Z-AgentChat: https://github.com/PassByYou888/Z-AgentChat
- ZSearch Studio: https://github.com/PassByYou888/ZSearch-Studio
- Z-MediaStudio: https://github.com/PassByYou888/Z-MediaStudio
- Z.ImLang Studio: https://github.com/PassByYou888/Z-ImLang
- zCaption Studio (zCaption-LF): https://github.com/PassByYou888/zCaption-LF
- zWiki-LF: https://github.com/PassByYou888/zWiki-LF
- zFileTunnel-LF: https://github.com/PassByYou888/zFileTunnel-LF
- Z-Snap: https://github.com/PassByYou888/Z-Snap
- zSDCPP-LF (zSDStudio): https://github.com/PassByYou888/zSDCPP-LF
- zShell (remote execution studio): https://github.com/PassByYou888/zShell

## Technology and Code Statistics

- Languages and frameworks: Pascal (Lazarus + FPC, LCL), dynamic SQLite library, WinHTTP library, GDI+ self-drawn renderer, and Python 3 data collection/sync/build scripts.
- UI layer: single `TForm` fully self-drawn (`zstudio.gdiplus.pas` + `zstudio.render.pas`), creates no standard LCL visual controls and ships no `.lfm` files; body text is 16 px (about 12 pt); implemented under the documented custom-drawn exception to the Z-series UI rule, see [docs/UI_DESIGN.md](docs/UI_DESIGN.md).
- Project layer: `pmmake.pms` generates `src/zstudio.lpi` and builds in Release mode; no hand-written absolute paths.
- Data layer: SQLite schema 3 seed database of 3,575,808 bytes plus seven public seed JSON files and six real demo screenshots.
- Test layer: `--check`, `--list`, `--search`, `--launch`, `--download-repo`, `--run-repo`, `--download-model`, `--download-bundle`, `--import-kb`, `--sync-site`, `--smoke`, and automated UI screenshot assertions.
- Code size: 10 Pascal units totaling about 10,273 lines, main entry `zstudio.lpr` about 1,156 lines, no `.lfm` form files, and 3 Python maintenance scripts about 1,432 lines.
- These counts reflect the current repository text and will grow as the data system and execution engine expand.

## Screenshots

Main window: database counts, search and filter bar, unified result list, demo detail, and action area.

![Z-Studio main window](docs/screenshots/zstudio_main.png)

Searching “语音” with the demo filter: 11 demo entries matched, with real screenshot and detail on the right.

![Z-Studio filtered search](docs/screenshots/zstudio_filtered.png)

Demo detail: real Z-Chart Overview screenshot, problem, scenarios, input/output, dependencies, repository path, and launch actions.

![Z-Studio demo detail](docs/screenshots/zstudio_detail.png)

Model detail: 77 ModelScope models searchable with task, visibility, license, downloads, and download command.

![Z-Studio model detail](docs/screenshots/zstudio_models.png)

Knowledge detail: 95 public knowledge entries readable and searchable, with copy and local Markdown import support.

![Z-Studio knowledge detail](docs/screenshots/zstudio_knowledge.png)

Site project detail: 21 site projects searchable; the right panel shows the project page, repository, language, stars, last push time, and open actions.

![Z-Studio site project](docs/screenshots/zstudio_site.png)

Settings and environment diagnostics: seven configurable local paths, live Python / C++ / ModelScope status, and a one-click “准备模型环境” action.

![Z-Studio settings and environment diagnostics](docs/screenshots/zstudio_settings.png)

Light theme main window: the header “深色 / 浅色” segmented control switches themes in one click while the list keeps readiness tiers.

![Z-Studio light theme](docs/screenshots/zstudio_light.png)

Light settings view and environment diagnostics: the three status rows and “准备模型环境” entry remain intact.

![Z-Studio light settings](docs/screenshots/zstudio_settings_light.png)

Multi-stage task card: model-download stage for “TTS-LF Voice Studio”, showing step nodes, live speed, time remaining, and animated progress bar.

![Z-Studio multi-stage task card](docs/screenshots/zstudio_task.png)

User Project Integration wizard (2.7): enter the project name, project directory, and repository directory, pick a locally downloaded repository on the right, and let PascalMake generate and validate the project in one click.

![Z-Studio project integration wizard](docs/screenshots/zstudio_integrate_wizard.png)

Project integration result page (2.7): confirms “已接入，现在可以用仓库代码了” and lists the project, repository, relative `unitpath`, generated files, and `uses` example.

![Z-Studio project integration result](docs/screenshots/zstudio_integrate_result.png)

Project integration wizard in the light theme (2.7).

![Z-Studio project integration wizard light](docs/screenshots/zstudio_integrate_wizard_light.png)

Project integration result page in the light theme (2.7).

![Z-Studio project integration result light](docs/screenshots/zstudio_integrate_result_light.png)

Screenshots above are captured from real running windows by `--smoke`. Five additional promo compositions built from real UI captures live in `docs/promo/` (hero, six-demo showcase, project integration, light theme, share card) and power the public gallery and site promotion.

## About the Author

Lao Zhang (QQ: 600585)

- GitHub profile: [https://github.com/PassByYou888](https://github.com/PassByYou888)
- Official website (sole main entry): [https://zpascal.net](https://zpascal.net)
- Goal: bring scattered, real technical capabilities into one database-driven, searchable, executable, extensible entry point. Issues and pull requests are welcome.
- Please compile and verify demo behavior locally before adoption. The project has been maintained since 2026.

<!-- ZMODELS:START -->
## Available Models (ModelScope PassByYou888)

The local models used by this project are hosted by [PassByYou888](https://www.modelscope.cn/organization/PassByYou888) on ModelScope (40 applicable models). See [MODELS.md](MODELS.md) for each model's role in this project, upstream origin, license and download command. Web archive: [zpascal.net/models.html](https://zpascal.net/models.html).

Applicable models: `qwen3.5-9b-gguf`, `qwen3-vl-4b-instruct-gguf`, `qwen3-vl-8b-instruct-gguf`, `nomic-embed-text-v1.5-gguf`, `bge-m3-gguf`, `bge-reranker-v2-m3-gguf`, `bge-large-zh-v1.5-gguf`, `qwen3-embedding-0.6b-gguf`, `chinese-clip-vit-base-patch16`, `qwen3-0.6b-gguf`, `qwen2.5-vl-3b-instruct-gguf`, `pp-ocrv5-mobile-onnx`, `qwen2.5-coder-7b-instruct-gguf`, `qwen3-reranker-0.6b-gguf`, `moss-tts-nano-100m`, `vibevoice-1.5b`, `moss-ttsd-v0.5`, `dolphin-cn-dialect-base`, `dolphin-small`, `tele-speech-asr1.0-base`, `seaco-paraformer-large`, `belle-whisper-large-v3-turbo-zh-ct2`, `m2m100-418m-ct2-int8`, `m2m100-1.2b-ct2-int8`, `opus-mt-ja-zh-ct2-int8`, `opus-mt-zh-ja-ct2`, `opus-mt-zh-de-ct2`, `opus-mt-de-zh-ct2`, `glm-asr-nano-2512`, `step-audio-tts-3b`, `dolphin-cn-dialect-small`, `chinese-wav2vec2-base`, `speech-eres2netv2-sv-zh-cn-16k`, `speech-campplus-speaker-diarization-common`, `tele-speech-asr1.0-large-kespeech`, `opus-mt-zh-vi-ct2-int8`, `opus-mt-zh-it-ct2-int8`, `opus-mt-zh-nl-ct2-int8`, `opus-mt-zh-uk-ct2-int8`, `opus-mt-tc-bible-big-zhx-multi5-ct2-int8`
<!-- ZMODELS:END -->
