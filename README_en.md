# Z-Studio 2.2

> English version: [README_en.md](README_en.md) | 中文版：[README.md](README.md)

**A Windows desktop local experience launcher written in Lazarus + FPC (LCL), driven by its own SQLite database. It unifies Z-series open-source repositories, demos, ModelScope models, knowledge entries, and zpascal.net site projects and updates behind search, one-click repository download, one-click model download, demo launch, knowledge lookup, local Markdown import, and online site-data sync. Version 2.2 brings a fully self-drawn dark interface, background task progress, and cancellable downloads. MIT license.**

## What this tool solves

- Z-series repositories, demos, models, knowledge entries, and site updates are numerous and scattered. Z-Studio puts them behind one searchable, filterable, executable local entry backed by its own SQLite database.
- Entries are no longer hard-coded in the UI: the seed database `data/zstudio.db` and seed JSON files under `data/seed/` are the data source, and the application is database-driven. Future expansion mainly maintains the data system.
- Every entry has a clear next action: a demo can run with one click (if its executable is missing locally, Z-Studio downloads the repo and locates or builds it), a repository can be downloaded or built, a model can be downloaded through the ModelScope CLI, knowledge can be read and copied, a site project can open its project page or repository, and an update can open its original article.
- The latest site projects and updates live in the same database and search index. The desktop app can sync them online through WinHTTP, and maintenance scripts can fetch them and rebuild the seed database.
- The public seed database stores only public-safe content and relative paths. Local paths, job logs, and imported knowledge live under `%LOCALAPPDATA%\ZStudio\`.

## What version 2.2 covers

- Database: SQLite schema 3, copied from the seed database to `%LOCALAPPDATA%\ZStudio\zstudio.db` on first run. Existing schema 2 local databases migrate in place to schema 3 on open while keeping local state and imported knowledge. On Windows it loads the system `winsqlite3.dll` and falls back to `sqlite3.dll` when missing.
- Public data volume: 81 repositories, 935 demos, 77 ModelScope models, 95 public knowledge entries, 21 site projects, and 43 updates. Six featured demos include real screenshots captured from their running interfaces.
- Tables: `repos`, `demos`, `models`, `knowledge`, `site_projects`, `site_updates`, `search_index`, `local_state`, `jobs`, and `meta`. Search uses a unified search index with multi-term AND substring matching that is stable for Chinese text, and every search result carries a `url` field.
- Main window: a dark Aurora self-drawn interface with brand header, 6 KPI cards, search box, 7 kind filter chips, category dropdown, discovery list, structured detail card, status bar, settings overlay, and toasts. It creates no standard LCL visual controls; see [docs/UI_DESIGN.md](docs/UI_DESIGN.md) for the documented custom-drawn exception.
- Background tasks and progress: downloads, builds, and launches run on a background thread without freezing the UI. The task center shows stage, detail, elapsed time, percentage, and a gradient progress bar, and supports safe cancellation (partial model files are kept for resume).
- Site sync: the “同步站点” button and the `--sync-site` command use the Windows built-in `winhttp.dll` to fetch `https://zpascal.net/api/site/projects.json` and `updates.json`, replace site projects and updates in one transaction, and refresh the search index. `tools/sync_site.py` fetches the same data into `data/seed/` for maintenance.
- Demo launch: launches a local executable immediately when present; otherwise a background job downloads the repository, locates the executable in the local demo root or downloaded repo, and calls `pmmake` to build when needed.
- Repository download: one-click download or update, preferring `git clone --depth 1` and falling back to GitHub / Gitee ZIP download and extraction. Repos with `pmmake.pms` can run a Release build; repos with a primary demo can launch it.
- ModelScope models: one-click download by `owner/name` into the local model directory, with optional `--include` filtering. Private repos require a local ModelScope login.
- Knowledge: 12 built-in guides, one summary page per code repository, and task-based model lists. Users can import their own Markdown directory into the local database copy without touching the public seed.
- Settings: the top-right settings button opens an in-window self-drawn overlay to configure the demo root, repository directory, model directory, local knowledge directory, `pmmake`, and `modelscope` paths; saved to `%LOCALAPPDATA%\ZStudio\settings.ini`.
- CLI: `--check`, `--list`, `--search`, `--launch`, `--download-repo`, `--run-repo`, `--download-model`, `--import-kb`, `--sync-site`, and `--smoke`, all emitting machine-readable JSON (prefer `--out=<file>`).

## Repository layout

- `src/` — Lazarus/FPC sources; the entire UI is drawn by the embedded renderer and there are no `.lfm` form files; `zstudio.lpi` is generated by `pmmake.pms`.
- `src/zstudio.db.pas` — dynamic SQLite loading and query wrapper.
- `src/zstudio.store.pas` — database search, detail lookup, site-data replacement, local state, job records, and knowledge import.
- `src/zstudio.online.pas` — WinHTTP fetcher for site projects and updates.
- `src/zstudio.engine.pas` — repository download, model download, build, demo resolution/launch, background worker thread, progress snapshots, and cancellation.
- `src/zstudio.gdiplus.pas` — flat GDI+ API declarations (Graphics / Brush / Pen / Path / Font / StringFormat / Image).
- `src/zstudio.render.pas` — `TZSurface` double-buffered anti-aliased vector renderer (gradients, rounded cards, text layout, images, scroll clipping).
- `src/zstudio.main.pas` — single `TForm` fully self-drawn UI: header, search, list, detail, task center, settings overlay, and toasts.
- `data/zstudio.db` — distributable SQLite schema 3 public seed database.
- `data/seed/` — `repos.json`, `demos.json`, `models.json`, and `knowledge.json`, plus site sync seeds `site_projects.json`, `site_updates.json`, and `site_meta.json`.
- `tools/collect_assets.py` — maintenance script that collects sanitized seed JSON from the knowledge base, local repositories, demo directories, and ModelScope CLI.
- `tools/sync_site.py` — fetches site projects and updates from the zpascal.net site API into `data/seed/`.
- `tools/build_db.py` — compiles seed JSON into `data/zstudio.db`.
- `assets/` — six real screenshots from running demos.
- `docs/` — usage guide, acceptance record, UI design notes (custom-drawn exception), and six Z-Studio UI screenshots.
- `pmmake.pms` — PascalMake project definition used to generate/correct the Lazarus project and run a real build.
- `LICENSE` — MIT license. `.gitignore` excludes build outputs, temporary units, logs, and local configuration.

## Build

PascalMake, Lazarus, and FPC are required. The project file is generated from `pmmake.pms`; no absolute paths are maintained by hand.

```powershell
pmmake pmmake.pms --dry-run
pmmake pmmake.pms
pmmake pmmake.pms --build --mode=Release
```

The output is `bin/ZStudio.exe`. The UI is fully drawn by `zstudio.render`; there are no `.lfm` form files, so after editing UI code just run another Release build.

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

```powershell
bin/ZStudio.exe
```

On first launch, `data/zstudio.db` is copied to `%LOCALAPPDATA%\ZStudio\zstudio.db`. Local state, imported knowledge, and job logs are then written under the user directory. Remove that file or pass `--reset-db` to reinitialize from the seed database. Existing schema 2 local databases migrate in place to schema 3 on open while keeping local state and imported knowledge.

Main window behavior:

- The search box filters in real time with multi-term AND matching; kind and category filters stack. Searching for “语音” can match demos, repos, models, knowledge, site projects, and updates. Ctrl+F focuses, Esc clears, and Enter applies.
- Selecting a result shows structured details and a kind-specific primary action: “一键运行” for demos, “一键下载仓库 / 更新仓库” for repositories, “一键下载模型” for models, “复制正文” for knowledge, “打开项目页” for site projects, and “打开原文” for updates.
- Secondary actions vary by kind: “仅下载仓库” for demos, “运行代表 Demo” for repositories, “复制命令” for models, “复制链接” for knowledge, “复制项目链接” for site projects, and “复制摘要” for updates. “打开目录” opens an existing local demo, repository, or model folder; “打开链接” opens the repository, model page, source, or original article according to kind.
- The top “同步站点” button fetches the latest site projects and updates via WinHTTP, then refreshes counts, categories, and the list while keeping the current selection when possible.
- Downloads, builds, resolution, and launches run on a background thread; the task center shows stage, detail, elapsed time, percentage, progress bar, and a cancel button, then refreshes local state when done.
- “设置” opens an in-window self-drawn overlay for local paths. Priority: command-line option, then environment variable, then settings file, then default directory.
- Defaults: repositories under `%LOCALAPPDATA%\ZStudio\repos`, models under `%LOCALAPPDATA%\ZStudio\models`, logs under `%LOCALAPPDATA%\ZStudio\logs`.
- Environment variables: `ZSTUDIO_DEMO_ROOT`, `ZSTUDIO_INSTALL_ROOT`, `ZSTUDIO_MODELS_ROOT`, `ZSTUDIO_KNOWLEDGE_ROOT`, `ZSTUDIO_PMMAKE`, `ZSTUDIO_MODELSCOPE`.

### Featured local demo relative paths

The catalog stores relative paths; the demo root is chosen by the user:

- Text-to-speech / TTS-LF: `TTSPascal_Demo/Binary/_1501_TTS_LF_Studio.exe` — requires a running local TTS service.
- Speech-to-text / zASR-SenseVoice: `zASRPascal_Demo/Binary/_1703_ZASR_SenseVoice_LCL.exe` — requires a running local ASR service.
- Image captioning / zCaption Studio: `CaptionPascal_Demo/Binary/_1504_zCaption_Studio.exe` — requires a running local Caption service.
- Charts / Z-Chart: `Chart_Demo/binary/_280_Chart_Overview.exe` — launches directly.
- Machine vision / zAnalysis: `Industry_Demo/Binary/_298_Industry_VisionGauge.exe` — launches directly.
- Media streaming / Z-MediaKit: `mediakit_Demo/binary/_181_MediaKit_StreamLab.exe` — launches directly.

## Command line

```powershell
bin/ZStudio.exe --check --out=check.json
bin/ZStudio.exe --list --kind=repo --limit=20 --out=repos.json
bin/ZStudio.exe --search "语音" --out=search.json
bin/ZStudio.exe --launch chart-overview --demo-root="<DemoRoot>" --out=launch.json
bin/ZStudio.exe --download-repo Z-Opus --install-root="<ReposDir>" --out=repo.json
bin/ZStudio.exe --run-repo zExpression --install-root="<ReposDir>" --out=runrepo.json
bin/ZStudio.exe --download-model PassByYou888/tts-lf-kokoro --models-root="<ModelsDir>" --out=model.json
bin/ZStudio.exe --import-kb="<MarkdownDir>" --out=import.json
bin/ZStudio.exe --sync-site --site-base=https://zpascal.net --out=sync.json
bin/ZStudio.exe --smoke --demo-root="<DemoRoot>" --shot-dir=shots --out=smoke.json
bin/ZStudio.exe --version
```

- `--check`: verifies database counts, schema version, site project and update counts, screenshot assets, and local tools; exits 0 with `ok=true`.
- `--list`: lists database entries filtered by `--kind` and `--category`, with `--limit`.
- `--search <query>`: unified search returning matching entries; supports `--kind` and `--category`; items include a `url` field.
- `--launch <demo-id>`: launches an existing local demo and returns its PID; exit code 2 for an unknown demo, exit code 3 when the executable is not local.
- `--download-repo <repo-id>`: downloads or updates a repository; `--force` forces a fresh pull.
- `--run-repo <repo-id>`: downloads the repository; launches the primary demo when registered, otherwise downloads and builds; `--no-build` disables building.
- `--download-model <owner/name>`: downloads a model through the ModelScope CLI; `--include=PATTERN` filters files.
- `--import-kb`: imports a local Markdown directory into the local database; use `--import-kb=<dir>` or configure the knowledge directory in settings first.
- `--sync-site`: syncs site projects and updates online through WinHTTP into the local database; `--site-base=<url>` overrides the default site base `https://zpascal.net`.
- `--smoke`: runs the GUI, verifies counts, demo search for “语音”, featured demo detail, model detail, knowledge detail, site project detail, and update detail, and saves six real client-area screenshots; exits 0 when all checks pass.
- Common options: `--db=<file>`, `--seed-db=<file>`, `--reset-db`, `--demo-root=<dir>`, `--install-root=<dir>`, `--models-root=<dir>`, `--knowledge-root=<dir>`, `--pmmake=<file>`, `--modelscope=<file>`, `--site-base=<url>`, `--out=<file>`, `--shot-dir=<dir>`, `--version`, `--help`.
- Under the Windows GUI subsystem, direct stdout capture through a pipe may be empty; scripts should always use `--out=<file>`.

## Verification status and boundaries

- Verified environment: Windows, Lazarus 4.8, FPC 3.2.2; the PascalMake-generated `.lpi` builds in Release mode with 0 failures.
- Verified data: `--check` reports 81 repositories, 935 demos, 77 models, 95 knowledge entries, 21 site projects, 43 updates, 6 featured demos, and 6 featured screenshots, all passing.
- Verified online sync: `--sync-site` succeeded on both a fresh temporary database and an existing schema 2 database; the old database migrated in place to schema 3 while keeping local data, and both sync runs matched the public site data with 21 projects and 43 updates.
- Verified UI: the 2.2 `--smoke` run exits 0 with 300 entries visible by default, 11 demo entries matching “语音” under the demo filter, demo/model/knowledge/site-project/update details opened, and six 1280×860 real self-drawn screenshots captured; `ok=true`, `errors=[]`.
- Verified execution chain: `--download-repo Z-Opus` succeeded; `--run-repo zExpression` downloaded and built 10 projects (9 lpi plus 1 dproj) successfully; `--download-model PassByYou888/tts-lf-kokoro --include README.md` succeeded; `--launch chart-overview` started and kept its process alive; `--import-kb` imported a local Markdown file and search found it (the execution chain was verified in the 2.0 acceptance run; version 2.1 did not change the engine implementation, and version 2.2 only adds progress snapshots, text progress scanning, and cancellation control without changing command arguments or execution paths).
- Unverified platforms: macOS and Linux have not been run; Delphi compatibility has not been built; only the tested Windows LCL path is promised.
- Not included: automatic installation of git, pmmake, ModelScope CLI, or Python dependencies; automatic startup of local TTS/ASR/Caption services; auto-update or installer.
- Real boundaries: demos that need local services are marked in details and status; Z-Studio launches and informs, but does not start those services. Model downloads depend on local `modelscope` login state and network; private model repos require access. Site sync depends on network access and the public zpascal.net API; offline use still sees existing database content.
- This is an open-source launcher and public data seed. It does not contain the full implementations or model weights of the repositories; see each repository's README and license.

## License

MIT license; see [LICENSE](LICENSE) at the repository root. Provided “as is”, without express or implied warranties.

## Technology and Code Statistics

- Languages and frameworks: Pascal (Lazarus + FPC, LCL), dynamic SQLite library, WinHTTP library, GDI+ self-drawn renderer, and Python 3 data collection/sync/build scripts.
- UI layer: single `TForm` fully self-drawn (`zstudio.gdiplus.pas` + `zstudio.render.pas`), creates no standard LCL visual controls and ships no `.lfm` files; body text is 16 px (about 12 pt); implemented under the documented custom-drawn exception to the Z-series UI rule, see [docs/UI_DESIGN.md](docs/UI_DESIGN.md).
- Project layer: `pmmake.pms` generates `src/zstudio.lpi` and builds in Release mode; no hand-written absolute paths.
- Data layer: SQLite schema 3 seed database of 3,575,808 bytes plus seven public seed JSON files and six real demo screenshots.
- Test layer: `--check`, `--list`, `--search`, `--launch`, `--download-repo`, `--run-repo`, `--download-model`, `--import-kb`, `--sync-site`, `--smoke`, and automated UI screenshot assertions.
- Code size: 9 Pascal units totaling about 8,522 lines, main entry `zstudio.lpr` about 929 lines, no `.lfm` form files, and 3 Python maintenance scripts about 1,432 lines.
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

All six screenshots were captured from real running windows by the `--smoke` flow, not from mockups. Public screenshots contain no local drive paths.

## About the Author

Lao Zhang (QQ: 600585)

- GitHub profile: [https://github.com/PassByYou888](https://github.com/PassByYou888)
- Goal: bring scattered, real technical capabilities into one database-driven, searchable, executable, extensible entry point. Issues and pull requests are welcome.
- Please compile and verify demo behavior locally before adoption. The project has been maintained since 2026.