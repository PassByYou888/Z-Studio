# Z-Studio

> English version: [README_en.md](README_en.md) | 中文版：[README.md](README.md)

**A Windows desktop shell written in Lazarus + FPC (LCL) that turns real Z-series demos into a searchable, filterable, launchable main entry; v1 ships 6 real demos and GitHub repository links only, under the MIT license.**

## What this tool solves

- Z-series projects, demos, and solutions are scattered; memorizing every repository and launch path is expensive. Z-Studio puts the entry points behind one catalog.
- Every card states its purpose, real screenshot, click path, local status, and dependencies before offering Launch Demo, View Details, and Repository actions.
- v1 focuses on locally verifiable real demos. It does not pass concept art, unrun projects, or automatic model downloads off as finished capabilities.

## What v1 does

- Unified catalog: reads `data/catalog.json` and shows 6 real demos across text-to-speech, speech-to-text, image captioning, charts, machine vision, and media streaming.
- Main window: search box, 7 category buttons (All plus 6 domains), 3 quick-start entries, a 2 × 3 grid of demo cards, and a bottom local-readiness status bar.
- Search and filters: case-insensitive matching over title, product, purpose, scenarios, and keywords; category and search filters combine; clearing the search or pressing Esc restores all cards.
- Detail window: real screenshot, problem, typical scenarios, input/output, runtime dependencies and boundaries, click path, local status, GitHub repository, plus Launch Demo, Open GitHub Repository, Copy Repository Link, and Back.
- Local status and settings: checks 6 demo executables and 6 real screenshots; lets the user choose a local demo root in the UI or override it with `--demo-root`.
- CLI: `--check`, `--list`, `--launch <key>`, and `--smoke`, producing machine-readable JSON; `--smoke` verifies search, category filtering, and details, and captures real UI screenshots.
- Current repository entry scope: GitHub links only, opened in the system default browser.

## Repository layout and usage

- `src/` — Lazarus/FPC sources, 3 `.lfm` form design files, generated `.lpi` project file, and `.lpr` entry point.
- `data/` — `catalog.json` with the 6 demo entries, screenshots, dependencies, click paths, and relative executable paths.
- `assets/` — 6 screenshots captured from real running demo interfaces, not concept art.
- `docs/` — usage notes, acceptance record, and screenshots of Z-Studio itself.
- `pmmake.pms` — PascalMake project definition used to generate/correct the Lazarus project and run a real build.
- `LICENSE` — MIT license.
- `.gitignore` — excludes build outputs, temporary units, logs, and local configuration.

### Build

PascalMake, Lazarus, and FPC are required. The project file is generated from `pmmake.pms`; no absolute paths are maintained by hand.

```powershell
pmmake pmmake.pms --dry-run
pmmake pmmake.pms
pmmake pmmake.pms --build --mode=Release
```

The output is `bin/ZStudio.exe`. After changing any `.lfm` form design, remove `src/Temp` or run a clean rebuild so form resources are embedded again.

### Run

```powershell
bin/ZStudio.exe
```

On first launch, click “设置 Demo 目录” at the bottom right of the main window and choose the local root directory that contains the 6 demos. The setting is saved to `%LOCALAPPDATA%\ZStudio\settings.ini` for the current user. Resolution order: `--demo-root` on the command line, then `ZSTUDIO_DEMO_ROOT`, then the settings file.

### Local demo root

The catalog stores relative paths; the root directory is chosen by the user:

- Text-to-speech / TTS-LF: `TTSPascal_Demo/Binary/_1501_TTS_LF_Studio.exe` — requires a running local TTS service.
- Speech-to-text / zASR-SenseVoice: `zASRPascal_Demo/Binary/_1703_ZASR_SenseVoice_LCL.exe` — requires a running local ASR service.
- Image captioning / zCaption Studio: `CaptionPascal_Demo/Binary/_1504_zCaption_Studio.exe` — requires a running local Caption service.
- Charts / Z-Chart: `Chart_Demo/binary/_280_Chart_Overview.exe` — launches directly.
- Machine vision / zAnalysis: `Industry_Demo/Binary/_298_Industry_VisionGauge.exe` — launches directly.
- Media streaming / Z-MediaKit: `mediakit_Demo/binary/_181_MediaKit_StreamLab.exe` — launches directly.

### Command line

```powershell
bin/ZStudio.exe --check --demo-root="<DemoRoot>" --out=check.json
bin/ZStudio.exe --list --demo-root="<DemoRoot>" --out=list.json
bin/ZStudio.exe --launch chart-overview --demo-root="<DemoRoot>" --out=launch.json
bin/ZStudio.exe --smoke --demo-root="<DemoRoot>" --shot-dir=shots --out=smoke.json
bin/ZStudio.exe --version
```

- `--check`: verifies the catalog, 6 screenshots, and 6 relative executable paths; exits 0 with `ok=true` when everything is ready, otherwise 1.
- `--list`: lists catalog entries with repository, local readiness, and whether a local service is required.
- `--launch <key>`: launches the chosen demo and returns its PID; an unknown key or missing executable returns a JSON error and exit code 2.
- `--smoke`: starts the GUI, verifies 6 default cards, 2 cards after searching “语音”, 6 cards after clearing, 1 card under the chart category, and an opened Z-Chart detail window; saves main, filtered, and detail screenshots; exits 0 when all assertions pass.
- `--catalog=<file>` overrides the catalog JSON; `--out=<file>` writes machine-readable JSON to a file.
- Under the Windows GUI subsystem, direct stdout capture through a pipe may be empty; scripts should use `--out=<file>`.

## Project status and boundaries

- Verified environment: Windows, Lazarus 4.8, FPC 3.2.2; the PascalMake-generated `.lpi` builds in Release mode with 0 failures.
- Verified behavior: `--check` reports 6/6 demos ready and 6/6 screenshots present with a configured local demo root; `--launch` actually started Z-Chart, zAnalysis, and Z-MediaKit and verified the processes stayed alive; `--smoke` exited 0 and captured 3 real UI screenshots.
- Unverified platforms: macOS and Linux have not been run; Delphi compatibility has not been built; only the tested Windows LCL path is promised.
- Not included: automatic startup of local TTS/ASR/Caption services; automatic model or dependency download; repository entries other than GitHub; share-image export; auto-update or installer.
- Real boundaries: TTS-LF, zASR-SenseVoice, and zCaption Studio need their own local services. Z-Studio only launches the demo and warns clearly; it does not pretend to start those services.
- This is an open-source desktop shell. It does not contain the full implementations or model weights of the 6 demos; see each demo's GitHub README and license.

## License

MIT license; see [LICENSE](LICENSE) at the repository root. Provided “as is”, without express or implied warranties.

## Project Dependencies

- Build toolchain: Lazarus (LCL), FPC, and PascalMake.
- Runtime: Windows desktop; Z-Studio itself does not require Python, Node.js, or extra DLLs.
- Components: standard LCL controls, `Process`, `IniFiles`, and `fpjson` from FPC; UI screenshots are captured by the app through a Windows desktop DC.
- External demos: the 6 demos live outside this repository and are maintained in the GitHub repositories listed in `data/catalog.json`; users provide their local demo root.
- Optional relations: Z-series repositories describe their relationship with Z-Studio in their own READMEs; Z-Studio is only an entry shell and does not modify demo code or licenses.

## Token / Statistics

### Technology Systems

- Language and framework: Pascal (Lazarus + FPC, LCL).
- UI layer: 3 `.lfm` form design files paired with `.pas` units; body text is at least 12pt; no bulk creation of full-page controls in `FormCreate`.
- Project layer: `pmmake.pms` generates `src/zstudio.lpi` and builds in Release mode; no hand-written absolute paths.
- Data layer: 1 JSON catalog (6 demos, 6 domains) and 6 real screenshot assets.
- Test layer: `--check`, `--list`, `--launch`, `--smoke`, and automated UI screenshot assertions.

### Code Statistics

- Pascal units (`.pas`): 6 files, 1,666 lines.
- Main program entry (`.lpr`): 1 file, 448 lines.
- Form design files (`.lfm`): 3 files, 1,578 lines.
- Catalog data (`data/catalog.json`): 1 file, 218 lines.
- Total: 3,692 lines of Pascal source and form design plus 218 lines of catalog JSON; 6 real demo screenshot assets and 3 acceptance screenshots of Z-Studio itself.

### Hypothetical AI Regeneration Cost Estimate

- Scope note: this is a hypothetical estimate, not a statement of actual incurred cost, and the code was not necessarily generated entirely by AI.
- Assuming regeneration of the current 3,692 lines of Pascal source/form design and 218 lines of JSON plus 3 compile/smoke/screenshot iterations, the input and generation volume is roughly 150k–300k tokens.
- At an assumed blended price of USD 3 per million tokens, that is about USD 0.45–0.90. Actual cost depends on the model, context length, retry count, and reuse of the existing toolchain; this project makes no cost guarantee.

## Demo Screenshots

Main window: all 6 real demo cards visible, with search, category filters, quick-start entries, and bottom local status.

![Z-Studio main window](docs/screenshots/zstudio_main.jpg)

Filtered result after searching “语音”: only TTS-LF and zASR-SenseVoice remain, and the status bar shows 2/6 visible.

![Z-Studio filtered search](docs/screenshots/zstudio_filtered.jpg)

Detail window: Z-Chart real screenshot, problem, scenarios, input/output, dependencies, click path, GitHub repository, and action buttons.

![Z-Studio detail window](docs/screenshots/zstudio_detail.jpg)

All 3 screenshots were captured from real running windows by the `--smoke` flow, not from mockups. The 6 thumbnails inside the demo cards come from real demo screenshots.

## About the Author

Lao Zhang (QQ: 600585)

- GitHub profile: [https://github.com/PassByYou888](https://github.com/PassByYou888)
- Goal: bring scattered, real technical capabilities into one searchable, verifiable, extensible entry point. Issues and pull requests are welcome.
- Please compile and verify demo behavior locally before adoption. The project has been maintained since 2026.