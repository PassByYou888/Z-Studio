param(
  [string]$InnoCompiler = "C:\Tools\InnoSetup7\ISCC.exe",
  [string]$OutputDir = "",
  [string[]]$Editions = @("cpu", "vulkan", "cuda"),
  [switch]$ForceRebuild,
  [switch]$SkipCompile
)
$ErrorActionPreference = "Stop"

$Suite = $PSScriptRoot
$Root = Split-Path -Parent $Suite
if ([string]::IsNullOrEmpty($OutputDir)) { $OutputDir = Join-Path $Root "release\package" }
if (-not (Test-Path -LiteralPath (Join-Path $Suite "ztoolbox.exe"))) {
  throw "ztoolbox.exe 不存在，请先编译 Release：lazbuild suite\ztoolbox.lpi --bm=Release"
}
if (-not $SkipCompile -and -not (Test-Path -LiteralPath $InnoCompiler)) {
  throw "找不到 Inno Setup 编译器: $InnoCompiler"
}

$Stage = Join-Path $Suite "dist\stage-full"
$ReadyMarker = Join-Path $Stage ".full-ready"
$TempRoot = Join-Path $Suite "dist\_payload_temp"

function Invoke-Robocopy {
  param([string]$Src, [string]$Dst, [string[]]$ExcludeDirs = @(), [string[]]$ExcludeFiles = @(), [string]$Extra = "")
  if (-not (Test-Path -LiteralPath $Src)) { throw "源目录不存在: $Src" }
  New-Item -ItemType Directory -Force -Path $Dst | Out-Null
  $roArgs = @($Src, $Dst, "/E", "/NFL", "/NDL", "/NJH", "/NJS", "/NP", "/R:2", "/W:1")
  if ($ExcludeDirs.Count -gt 0) { $roArgs += "/XD"; $roArgs += $ExcludeDirs }
  if ($ExcludeFiles.Count -gt 0) { $roArgs += "/XF"; $roArgs += $ExcludeFiles }
  if ($Extra) { $roArgs += $Extra.Split(' ') }
  & robocopy @roArgs | Out-Null
  if ($LASTEXITCODE -gt 7) { throw "robocopy failed ($LASTEXITCODE): $Src -> $Dst" }
}

function Expand-ZipFlat {
  param([string]$ZipPath, [string]$Dest)
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  if (Test-Path -LiteralPath $Dest) { Remove-Item -LiteralPath $Dest -Recurse -Force }
  New-Item -ItemType Directory -Force -Path $Dest | Out-Null
  $z = [IO.Compression.ZipFile]::OpenRead($ZipPath)
  try {
    foreach ($e in $z.Entries) {
      $rel = $e.FullName.Replace('/', '\').TrimStart('\')
      if (-not $rel -or $rel.EndsWith('\')) { continue }
      $target = Join-Path $Dest $rel
      $dir = Split-Path -Parent $target
      if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
      if (Test-Path -LiteralPath $target) { continue }
      [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $target, $true)
    }
  } finally { $z.Dispose() }
}

function Expand-ZipStripTop {
  param([string]$ZipPath, [string]$Dest)
  $tmp = Join-Path $TempRoot ("zip_" + [IO.Path]::GetFileNameWithoutExtension($ZipPath))
  if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
  Expand-Archive -LiteralPath $ZipPath -DestinationPath $tmp -Force
  $tops = @(Get-ChildItem -LiteralPath $tmp -Force)
  $src = $tmp
  if ($tops.Count -eq 1 -and $tops[0].PSIsContainer) { $src = $tops[0].FullName }
  if (Test-Path -LiteralPath $Dest) { Remove-Item -LiteralPath $Dest -Recurse -Force }
  New-Item -ItemType Directory -Force -Path $Dest | Out-Null
  Invoke-Robocopy -Src $src -Dst $Dest
  Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

function Copy-MissingTopLevel {
  param([string]$FromSitePackages, [string]$ToSitePackages)
  if (-not (Test-Path -LiteralPath $FromSitePackages)) { return }
  Get-ChildItem -LiteralPath $FromSitePackages -Force | ForEach-Object {
    $dst = Join-Path $ToSitePackages $_.Name
    if (-not (Test-Path -LiteralPath $dst)) {
      if ($_.PSIsContainer) {
        Invoke-Robocopy -Src $_.FullName -Dst $dst
      } else {
        Copy-Item -LiteralPath $_.FullName -Destination $dst -Force
      }
    }
  }
}

function Build-ZCaptionApp {
  param([string]$AppDir)
  $src = "R:\zCaption-LF"
  if (-not (Test-Path -LiteralPath (Join-Path $src "caption_lf_service.py"))) { throw "zCaption 源目录不完整: $src" }
  if (Test-Path -LiteralPath $AppDir) { Remove-Item -LiteralPath $AppDir -Recurse -Force }
  Invoke-Robocopy -Src $src -Dst $AppDir -ExcludeDirs @(
    (Join-Path $src ".git"), (Join-Path $src "demos"), (Join-Path $src "Temp"),
    (Join-Path $src "logs"), (Join-Path $src "source-data"), (Join-Path $src "tests"),
    (Join-Path $src "data")
  )

  # 便携 Python 3.11 + 合并后的 PyTorch/Transformers/ModelScope 运行环境
  $pyDst = Join-Path $AppDir "data\envs\unified"
  $basePy = "U:\TTS-LF\pythons\cpython-3.11.18-windows-x86_64-none"
  if (-not (Test-Path -LiteralPath (Join-Path $basePy "python.exe"))) { throw "缺少 Python 3.11 运行时: $basePy" }
  Invoke-Robocopy -Src $basePy -Dst $pyDst
  $spDst = Join-Path $pyDst "Lib\site-packages"
  foreach ($envName in @("florence", "ofa", "mplug")) {
    $spSrc = "D:\Caption-LAB\envs\$envName\Lib\site-packages"
    if (-not (Test-Path -LiteralPath $spSrc)) { throw "缺少 Caption 环境: $spSrc" }
    if ($envName -eq "florence") {
      Invoke-Robocopy -Src $spSrc -Dst $spDst -ExcludeDirs @("__pycache__")
    } else {
      Copy-MissingTopLevel -FromSitePackages $spSrc -ToSitePackages $spDst
    }
  }

  # 上游 OFA 源码树（OFA-CN 模型运行所需）
  $ofaDst = Join-Path $AppDir "data\repos\OFA"
  Invoke-Robocopy -Src "D:\Caption-LAB\repos\OFA" -Dst $ofaDst
  New-Item -ItemType Directory -Force -Path (Join-Path $AppDir "data\models") | Out-Null

  # 改写 service.json：全部模型统一使用随包 Python；启动不预加载（缺模型时按需自动下载）
  $cfgPath = Join-Path $AppDir "config\service.json"
  $cfg = Get-Content -LiteralPath $cfgPath -Raw | ConvertFrom-Json
  $cfg.preload = @()
  foreach ($prop in $cfg.models.PSObject.Properties) {
    $m = $prop.Value
    if ($m.PSObject.Properties.Name -contains "python") {
      $m.python = '${CAPTION_LAB_ROOT}/envs/unified/python.exe'
    }
  }
  $cfg | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $cfgPath -Encoding UTF8

  # 补齐首次调用模型时自动下载缺失权重
  $enginePath = Join-Path $AppDir "src\captionlf\engine.py"
  & "C:\Python314\python.exe" (Join-Path $Suite "tools\patch_caption_engine.py") $enginePath
  if ($LASTEXITCODE -ne 0) { throw "patch_caption_engine.py 失败 (exit $LASTEXITCODE)" }

  $fetch = @'
param([string]$Model = "florence-2-base")
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$env:CAPTION_LAB_ROOT = Join-Path $Root "data"
$Py = Join-Path $Root "data\envs\unified\python.exe"
$Script = Join-Path $Root "scripts\download_models.py"
& $Py -X utf8 $Script --model $Model
if ($LASTEXITCODE -ne 0) { throw "模型下载失败: $Model" }
& $Py -X utf8 $Script --check --model $Model
'@
  Set-Content -LiteralPath (Join-Path $AppDir "fetch_models.ps1") -Value $fetch -Encoding UTF8
}

Write-Host "[1/4] 构建全量公共载荷: $Stage"
if ($ForceRebuild -and (Test-Path -LiteralPath $Stage)) { Remove-Item -LiteralPath $Stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $TempRoot | Out-Null

if ($ForceRebuild -or -not (Test-Path -LiteralPath $ReadyMarker)) {
  if (Test-Path -LiteralPath $Stage) { Remove-Item -LiteralPath $Stage -Recurse -Force }
  $apps = Join-Path $Stage "apps"
  New-Item -ItemType Directory -Force -Path $apps, (Join-Path $Stage "manifest"), (Join-Path $Stage "tools"), (Join-Path $Stage "assets"), (Join-Path $Stage "docs") | Out-Null

  Copy-Item -LiteralPath (Join-Path $Suite "ztoolbox.exe") -Destination (Join-Path $Stage "ztoolbox.exe") -Force
  Copy-Item -Path (Join-Path $Suite "manifest\*") -Destination (Join-Path $Stage "manifest") -Recurse -Force
  Copy-Item -Path (Join-Path $Suite "tools\*") -Destination (Join-Path $Stage "tools") -Recurse -Force
  Copy-Item -Path (Join-Path $Suite "assets\*") -Destination (Join-Path $Stage "assets") -Recurse -Force
  Copy-Item -LiteralPath (Join-Path $Suite "README.md") -Destination (Join-Path $Stage "README.md") -Force
  if (Test-Path -LiteralPath (Join-Path $Suite "docs")) {
    Copy-Item -Path (Join-Path $Suite "docs\*") -Destination (Join-Path $Stage "docs") -Recurse -Force
  }
  if (Test-Path -LiteralPath (Join-Path $Suite "LICENSE")) {
    Copy-Item -LiteralPath (Join-Path $Suite "LICENSE") -Destination (Join-Path $Stage "LICENSE") -Force
  }

  Write-Host "  - Z-UpdateCenter"
  Invoke-Robocopy -Src "R:\Z-UpdateCenter\dist\Z-UpdateCenter-1.0.0-win64" -Dst (Join-Path $apps "z-updatecenter") -ExcludeDirs @("data")

  Write-Host "  - Z-AgentHub (公共部分，llama 变体稍后按版本复制)"
  $hubDst = Join-Path $apps "z-agenthub"
  Invoke-Robocopy -Src "R:\Z-AgentHub\installer\stage" -Dst $hubDst -ExcludeDirs @("llama") -ExcludeFiles @("z_agenthub.json", "service.local.json", "wiki-service.json")
  if (Test-Path -LiteralPath (Join-Path $hubDst "runtime\llama")) { Remove-Item -LiteralPath (Join-Path $hubDst "runtime\llama") -Recurse -Force }

  Write-Host "  - Z-AgentChat"
  Invoke-Robocopy -Src "R:\Z-AgentChat\dist\portable\Z-AgentChat" -Dst (Join-Path $apps "z-agentchat") -ExcludeDirs @("models")

  Write-Host "  - ZSearch Studio"
  Invoke-Robocopy -Src "R:\ZSearch-Studio\dist\stage" -Dst (Join-Path $apps "zsearch-studio") -ExcludeDirs @("logs")

  Write-Host "  - zWiki-LF"
  Invoke-Robocopy -Src "R:\zWiki-LF\installer\stage\payload" -Dst (Join-Path $apps "zwiki-lf") -ExcludeFiles @("service.local.json", "wiki-service.json")

  Write-Host "  - Z.ImLang Workbench"
  $imDir = Join-Path $apps "z-imlang"
  New-Item -ItemType Directory -Force -Path $imDir | Out-Null
  $imSrc = "G:\Z-ImLang\demos\lazarus\Binary"
  Copy-Item -LiteralPath (Join-Path $imSrc "_343_ImLangWorkbench.exe") -Destination (Join-Path $imDir "Z.ImLang.Workbench.exe") -Force
  foreach ($n in @("_337_ImLangCLI.exe", "_338_ImLangStudio.exe", "_339_ImLangPack.exe", "_340_ImLangFusion.exe", "_341_ImLangBatch.exe", "_342_ImLangAPI.exe", "imlang-mcp.exe")) {
    if (Test-Path -LiteralPath (Join-Path $imSrc $n)) { Copy-Item -LiteralPath (Join-Path $imSrc $n) -Destination (Join-Path $imDir $n) -Force }
  }
  if (Test-Path -LiteralPath (Join-Path $imSrc "tools")) {
    Invoke-Robocopy -Src (Join-Path $imSrc "tools") -Dst (Join-Path $imDir "tools")
  }

  Write-Host "  - Z-FontStudio"
  Invoke-Robocopy -Src "R:\Z-FontStudio\release\stage\Z-FontStudio-1.0.0" -Dst (Join-Path $apps "z-fontstudio")

  Write-Host "  - Z-FontBuilder"
  Invoke-Robocopy -Src "R:\Z-FontBuilder\release\Z-FontBuilder-1.1.2-win64" -Dst (Join-Path $apps "z-fontbuilder")

  Write-Host "  - Z-IconStudio 2.1.0"
  Expand-ZipStripTop -ZipPath "R:\Z-IconStudio\release\dist\Z-IconStudio-2.1.0-win64.zip" -Dest (Join-Path $apps "z-iconstudio")
  if (Test-Path -LiteralPath (Join-Path $apps "z-iconstudio\assets\screenshots")) {
    Remove-Item -LiteralPath (Join-Path $apps "z-iconstudio\assets\screenshots") -Recurse -Force
  }

  Write-Host "  - Z-MediaStudio"
  $mediaDir = Join-Path $apps "z-mediastudio"
  New-Item -ItemType Directory -Force -Path $mediaDir | Out-Null
  Copy-Item -LiteralPath "R:\Z-MediaStudio\dist\zmediastudio.exe" -Destination (Join-Path $mediaDir "zmediastudio.exe") -Force
  Copy-Item -LiteralPath "R:\Z-MediaStudio\dist\z_ipc_64.dll" -Destination (Join-Path $mediaDir "z_ipc_64.dll") -Force

  Write-Host "  - zCaption Studio + 便携 Python 运行环境（可能耗时 1-2 分钟）"
  Build-ZCaptionApp -AppDir (Join-Path $apps "zcaption")

  Write-Host "  - zFileTunnel-LF"
  Invoke-Robocopy -Src "R:\zFileTunnel-LF\Binary" -Dst (Join-Path $apps "zfiletunnel\bin")

  Write-Host "  - zTTS-Studio"
  Invoke-Robocopy -Src "R:\zTTS-Studio\dist\stage" -Dst (Join-Path $apps "ztts-studio") -ExcludeDirs @((Join-Path "R:\zTTS-Studio\dist\stage" "logs"), (Join-Path "R:\zTTS-Studio\dist\stage" "data"))

  Write-Host "  - zASR-Studio"
  Invoke-Robocopy -Src "R:\zASR-Studio\dist\stage" -Dst (Join-Path $apps "zasr-studio") -ExcludeDirs @((Join-Path "R:\zASR-Studio\dist\stage" "logs"), (Join-Path "R:\zASR-Studio\dist\stage" "data"))
  & 'C:\Python314\python.exe' 'G:\Z-Studio\suite\tools\patch_zasr_autofetch.py' (Join-Path $apps 'zasr-studio\zasr_studio.py') | Out-Host

  Write-Host "  - Z-Snap 2.2.0"
  Expand-ZipStripTop -ZipPath "R:\Z-Snap\release\ZSnap-2.2.0-win64-portable.zip" -Dest (Join-Path $apps "z-snap")
  if (Test-Path -LiteralPath (Join-Path $apps "z-snap\screenshots")) {
    Remove-Item -LiteralPath (Join-Path $apps "z-snap\screenshots") -Recurse -Force
  }

  Write-Host "  - ZInstaller2.0"
  $instDir = Join-Path $apps "zinstaller"
  New-Item -ItemType Directory -Force -Path $instDir | Out-Null
  foreach ($n in @("zInstaller2FMX.exe", "zInstaller2BuildTool.exe", "zInstaller2LCL.exe", "zInstaller2VCL.exe", "zInstaller2LCLBuildTool.exe")) {
    $p = Join-Path "R:\ZInstaller2.0\bin" $n
    if (Test-Path -LiteralPath $p) { Copy-Item -LiteralPath $p -Destination (Join-Path $instDir $n) -Force }
  }

  Set-Content -LiteralPath $ReadyMarker -Value "full suite common payload" -Encoding ASCII
} else {
  Write-Host "  - 复用已构建的公共载荷（使用 -ForceRebuild 可强制重建）"
}

function Switch-EditionPayload {
  param([string]$Edition)
  Write-Host "[2/4] 切换版本专有运行库: $Edition"

  # zSD Studio CPU / Vulkan / CUDA
  $sdSrc = "R:\zSDCPP-LF\dist\stage-$Edition"
  if (-not (Test-Path -LiteralPath $sdSrc)) { throw "缺少 zSD 版本目录: $sdSrc" }
  Invoke-Robocopy -Src $sdSrc -Dst (Join-Path $Stage "apps\zsd-studio") -Extra "/PURGE"
  Set-Content -LiteralPath (Join-Path $Stage "apps\zsd-studio\edition.txt") -Value $Edition -Encoding ASCII

  # Z-AgentHub llama.cpp 变体：CPU / Vulkan / CUDA
  $hubLlama = Join-Path $Stage "apps\z-agenthub\runtime\llama"
  if (Test-Path -LiteralPath $hubLlama) { Remove-Item -LiteralPath $hubLlama -Recurse -Force }
  if ($Edition -eq "cuda") {
    Invoke-Robocopy -Src "R:\Z-AgentHub\installer\stage\runtime\llama\cuda" -Dst (Join-Path $hubLlama "cuda")
  } else {
    $cache = "R:\Z-AgentHub\installer\cache\llama\b13723"
    $asset = @{
      cpu = "llama-b13723-bin-win-cpu-x64.zip"
      vulkan = "llama-b13723-bin-win-vulkan-x64.zip"
    }[$Edition]
    Expand-ZipFlat -ZipPath (Join-Path $cache $asset) -Dest (Join-Path $hubLlama $Edition)
  }
  $hubVariantMarker = @{
    cpu = "runtime\llama\cpu\ggml-cpu-x64.dll"
    vulkan = "runtime\llama\vulkan\ggml-vulkan.dll"
    cuda = "runtime\llama\cuda\ggml-cuda.dll"
  }[$Edition]
  if (-not (Test-Path -LiteralPath (Join-Path $Stage "apps\z-agenthub\$hubVariantMarker"))) {
    throw "Z-AgentHub $Edition 运行库未就位: $hubVariantMarker"
  }

  Set-Content -LiteralPath (Join-Path $Stage "edition.txt") -Value $Edition -Encoding ASCII
}

New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
foreach ($ed in $Editions) {
  Switch-EditionPayload -Edition $ed
  if ($SkipCompile) { continue }
  Write-Host "[3/4] 编译全量安装包: $ed"
  $iss = Join-Path $Suite "installer\ZToolBox.iss"
  $guid = @{
    cpu = "{{A7E4C2D1-6B5F-4E3A-9C8D-1F2A3B4C5D6E}"
    vulkan = "{{D0B7F5A4-9E82-416D-CFB0-425D6E7F8091}"
    cuda = "{{B8F5D3E2-7C60-4F4B-AD9E-203B4C5D6E7F}"
  }[$ed]
  & $InnoCompiler "/DStageDir=$Stage" "/DOutputDir=$OutputDir" "/DEdition=$ed" "/DAppGuid=$guid" $iss
  if ($LASTEXITCODE -ne 0) { throw "ISCC failed for edition $ed (exit $LASTEXITCODE)" }
  $out = Join-Path $OutputDir ("ZToolBox-Suite-2.0.0-$ed.exe")
  if (-not (Test-Path -LiteralPath $out)) { throw "未生成安装包: $out" }
  $item = Get-Item -LiteralPath $out
  Write-Host ("  -> {0} ({1:N1} MB)" -f $item.FullName, ($item.Length / 1MB))
}

Write-Host "[4/4] 生成 SHA256SUMS.txt"
$Lines = @()
Get-ChildItem -LiteralPath $OutputDir -Filter "ZToolBox-Suite-2.0.0-*.exe" | Sort-Object Name | ForEach-Object {
  $Hash = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
  $Lines += ("{0}  {1}  {2}" -f $Hash, $_.Length, $_.Name)
}
if ($Lines.Count -gt 0) {
  Set-Content -LiteralPath (Join-Path $OutputDir "SHA256SUMS.txt") -Value $Lines -Encoding ASCII
  $Lines | ForEach-Object { Write-Host $_ }
}



