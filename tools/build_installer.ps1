param(
  [string]$ToolsDir = "",
  [string]$InnoCompiler = "ISCC.exe",
  [string]$OutDir = ""
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
if ($OutDir -eq "") { $OutDir = Join-Path $Root "dist" }
if ($ToolsDir -eq "") { $ToolsDir = Join-Path $Root "dist\bundle-tools" }

$Required = @(
  "git\cmd\git.exe",
  "curl\bin\curl.exe",
  "7zip\7z.exe",
  "python\python.exe",
  "pmmake\pmmake.exe"
)
if (-not (Test-Path -LiteralPath $ToolsDir)) {
  throw "Bundled tools directory not found: $ToolsDir. Pass -ToolsDir pointing to git/curl/7zip/python/pmmake."
}
foreach ($Rel in $Required) {
  if (-not (Test-Path -LiteralPath (Join-Path $ToolsDir $Rel))) {
    throw "Bundled tool missing: $Rel (under $ToolsDir)"
  }
}
if (-not (Test-Path -LiteralPath (Join-Path $Root "bin\ZStudio.exe"))) {
  throw "bin\ZStudio.exe not found. Build the Release target first: pmmake pmmake.pms --build --mode=Release"
}

$Stage = Join-Path $Root "dist\stage"
if (Test-Path -LiteralPath $Stage) { Remove-Item -LiteralPath $Stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $Stage | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $Stage "assets") | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $Stage "tools") | Out-Null

Copy-Item -LiteralPath (Join-Path $Root "bin\ZStudio.exe") -Destination (Join-Path $Stage "ZStudio.exe") -Force
# 2.11: no data\zstudio.db is staged — catalog, preview-image URLs and download
# rules are downloaded from https://zpascal.net/api/zstudio/bootstrap.json on startup.
Copy-Item -Path (Join-Path $Root "assets\*.png") -Destination (Join-Path $Stage "assets") -Force
if (Test-Path -LiteralPath (Join-Path $Root "assets\icons")) {
  New-Item -ItemType Directory -Force -Path (Join-Path $Stage "assets\icons") | Out-Null
  Copy-Item -LiteralPath (Join-Path $Root "assets\icons\zstudio.ico") -Destination (Join-Path $Stage "assets\icons\zstudio.ico") -Force
}
foreach ($Doc in @("LICENSE", "README.md", "README_en.md", "llms.txt")) {
  Copy-Item -LiteralPath (Join-Path $Root $Doc) -Destination (Join-Path $Stage $Doc) -Force
}
Copy-Item -Path (Join-Path $ToolsDir "*") -Destination (Join-Path $Stage "tools") -Recurse -Force

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$Iss = Join-Path $Root "installer\ZStudio.iss"
& $InnoCompiler "/DStageDir=$Stage" "/DOutputDir=$OutDir" $Iss
if ($LASTEXITCODE -ne 0) { throw "ISCC failed with exit code $LASTEXITCODE" }

$Setup = Join-Path $OutDir "ZStudio-Setup-2.11.0.exe"
if (-not (Test-Path -LiteralPath $Setup)) { throw "Installer output not found: $Setup" }
$Hash = (Get-FileHash -LiteralPath $Setup -Algorithm SHA256).Hash.ToLowerInvariant()
$Size = (Get-Item -LiteralPath $Setup).Length
Write-Host ""
Write-Host "Installer : $Setup"
Write-Host "Size      : $Size bytes"
Write-Host "SHA256    : $Hash"
