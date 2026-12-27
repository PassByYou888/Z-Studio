param(
  [string]$ToolsDir = "",
  [string]$AgentHubDir = "",
  [string]$InnoCompiler = "ISCC.exe",
  [string]$OutDir = ""
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
if ($OutDir -eq "") { $OutDir = Join-Path $Root "dist" }
if ($ToolsDir -eq "") { $ToolsDir = Join-Path $Root "dist\bundle-tools" }

$AppVersion = "2.15.0"
$SetupName = "ZStudio-Setup-$AppVersion.exe"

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
foreach ($Exe in @("bin\ZStudio.exe", "bin\zstudio-cli.exe")) {
  if (-not (Test-Path -LiteralPath (Join-Path $Root $Exe))) {
    throw "$Exe not found. Build the Release target first: pmmake pmmake.pms --build --mode=Release"
  }
}

# Locate the Z-AgentHub source repository and require its compiled desktop exe.
function Test-AgentHubDir([string]$Dir) {
  if ([string]::IsNullOrWhiteSpace($Dir)) { return $false }
  if (-not (Test-Path -LiteralPath $Dir)) { return $false }
  return (Test-Path -LiteralPath (Join-Path $Dir "src\hub_mcp_server.py")) -and
         (Test-Path -LiteralPath (Join-Path $Dir "bin\ZAgentHub.Desktop.exe"))
}
if ([string]::IsNullOrWhiteSpace($AgentHubDir)) {
  $Candidates = @()
  if ($env:Z_AGENTHUB_SOURCE) { $Candidates += $env:Z_AGENTHUB_SOURCE }
  $Candidates += (Join-Path (Split-Path -Parent $Root) "Z-AgentHub")
  foreach ($Candidate in $Candidates) {
    if (Test-AgentHubDir $Candidate) { $AgentHubDir = $Candidate; break }
  }
}
if (-not (Test-AgentHubDir $AgentHubDir)) {
  throw "Z-AgentHub source with compiled bin\ZAgentHub.Desktop.exe not found. Pass -AgentHubDir <repo>."
}
if (-not (Test-Path -LiteralPath (Join-Path $Root "installer\agenthub\z_agenthub.template.json"))) {
  throw "Missing installer\agenthub\z_agenthub.template.json"
}

$Stage = Join-Path $Root "dist\stage"
if (Test-Path -LiteralPath $Stage) { Remove-Item -LiteralPath $Stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $Stage | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $Stage "assets") | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $Stage "tools") | Out-Null

Copy-Item -LiteralPath (Join-Path $Root "bin\ZStudio.exe") -Destination (Join-Path $Stage "ZStudio.exe") -Force
Copy-Item -LiteralPath (Join-Path $Root "bin\zstudio-cli.exe") -Destination (Join-Path $Stage "zstudio-cli.exe") -Force
# 2.11: no data\zstudio.db is staged — catalog, preview-image URLs and download
# rules are downloaded from https://zpascal.net/api/zstudio/bootstrap.json on startup.
Copy-Item -Path (Join-Path $Root "assets\*.png") -Destination (Join-Path $Stage "assets") -Force
if (Test-Path -LiteralPath (Join-Path $Root "assets\icons")) {
  New-Item -ItemType Directory -Force -Path (Join-Path $Stage "assets\icons") | Out-Null
  Copy-Item -LiteralPath (Join-Path $Root "assets\icons\zstudio.ico") -Destination (Join-Path $Stage "assets\icons\zstudio.ico") -Force
}
if (Test-Path -LiteralPath (Join-Path $Root "assets\icons\ui")) {
  New-Item -ItemType Directory -Force -Path (Join-Path $Stage "assets\icons\ui") | Out-Null
  Copy-Item -Path (Join-Path $Root "assets\icons\ui\*.png") -Destination (Join-Path $Stage "assets\icons\ui") -Force
}
foreach ($Doc in @("LICENSE", "README.md", "README_en.md", "llms.txt")) {
  Copy-Item -LiteralPath (Join-Path $Root $Doc) -Destination (Join-Path $Stage $Doc) -Force
}
Copy-Item -Path (Join-Path $ToolsDir "*") -Destination (Join-Path $Stage "tools") -Recurse -Force

# ---------------------------------------------------------------------------
# Z-AgentHub runtime: clean tracked snapshot from git HEAD + freshly built
# desktop exe + Z-Studio integration template. Using git archive keeps local
# uncommitted work out of the installer and makes packaging reproducible.
# ---------------------------------------------------------------------------
$AgentHubStage = Join-Path $Stage "agenthub"
New-Item -ItemType Directory -Force -Path $AgentHubStage | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $AgentHubStage "bin") | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $AgentHubStage "workspace") | Out-Null
$ArchiveZip = Join-Path ([IO.Path]::GetTempPath()) ("zstudio_agenthub_" + [Guid]::NewGuid().ToString("N") + ".zip")
try {
  & git -C $AgentHubDir archive --format=zip -o $ArchiveZip HEAD `
      src benchmarks assets LICENSES docs `
      README.md README_en.md LICENSE LICENSE_OVERVIEW.md THIRD_PARTY_NOTICES.md `
      requirements.txt llms.txt z_agenthub.example.json
  if ($LASTEXITCODE -ne 0) { throw "git archive Z-AgentHub failed with exit code $LASTEXITCODE" }
  Expand-Archive -LiteralPath $ArchiveZip -DestinationPath $AgentHubStage -Force
} finally {
  if (Test-Path -LiteralPath $ArchiveZip) { Remove-Item -LiteralPath $ArchiveZip -Force }
}
Copy-Item -LiteralPath (Join-Path $AgentHubDir "bin\ZAgentHub.Desktop.exe") -Destination (Join-Path $AgentHubStage "bin\ZAgentHub.Desktop.exe") -Force
Copy-Item -LiteralPath (Join-Path $Root "installer\agenthub\z_agenthub.template.json") -Destination (Join-Path $AgentHubStage "z_agenthub.template.json") -Force
Copy-Item -LiteralPath (Join-Path $Root "installer\agenthub\workspace\Z-AGENTHUB.md") -Destination (Join-Path $AgentHubStage "workspace\Z-AGENTHUB.md") -Force

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$Iss = Join-Path $Root "installer\ZStudio.iss"
& $InnoCompiler "/DStageDir=$Stage" "/DOutputDir=$OutDir" $Iss
if ($LASTEXITCODE -ne 0) { throw "ISCC failed with exit code $LASTEXITCODE" }

$Setup = Join-Path $OutDir $SetupName
if (-not (Test-Path -LiteralPath $Setup)) { throw "Installer output not found: $Setup" }
$Hash = (Get-FileHash -LiteralPath $Setup -Algorithm SHA256).Hash.ToLowerInvariant()
$Size = (Get-Item -LiteralPath $Setup).Length
Write-Host ""
Write-Host "Installer : $Setup"
Write-Host "Size      : $Size bytes"
Write-Host "SHA256    : $Hash"
Write-Host "AgentHub  : $AgentHubDir (git HEAD runtime + bin\ZAgentHub.Desktop.exe)"