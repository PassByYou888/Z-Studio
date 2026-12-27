param(
  [string]$InnoCompiler = "C:\Tools\InnoSetup7\ISCC.exe",
  [string]$OutputDir = ""
)
$ErrorActionPreference = "Stop"
$Suite = $PSScriptRoot
if ([string]::IsNullOrEmpty($Suite)) { $Suite = Split-Path -Parent $MyInvocation.MyCommand.Path }
$Root = Split-Path -Parent $Suite
if ($OutputDir -eq "") { $OutputDir = Join-Path $Root "release\package" }

if (-not (Test-Path -LiteralPath (Join-Path $Suite "ztoolbox.exe"))) {
  throw "ztoolbox.exe 不存在，请先编译 Release：lazbuild suite\ztoolbox.lpi --bm=Release"
}
if (-not (Test-Path -LiteralPath $InnoCompiler)) { throw "找不到 Inno Setup 编译器: $InnoCompiler" }

# 图标资源：从 Z-Studio 主工程同步到 suite（2.15 渲染单元会从 suite 向上查找 assets\icons\ui）
$IconSrc = Join-Path $Root "assets\icons"
$IconDst = Join-Path $Suite "assets\icons"
Write-Host "Suite=[$Suite] Root=[$Root] IconSrc=[$IconSrc] IconDst=[$IconDst]"
New-Item -ItemType Directory -Force -Path (Join-Path $IconDst "ui") | Out-Null
if (Test-Path -LiteralPath (Join-Path $IconSrc "ui")) {
  Copy-Item -Path (Join-Path $IconSrc "ui\*") -Destination (Join-Path $IconDst "ui") -Force
}
if (Test-Path -LiteralPath (Join-Path $IconSrc "zstudio.ico")) {
  Copy-Item -LiteralPath (Join-Path $IconSrc "zstudio.ico") -Destination (Join-Path $IconDst "zstudio.ico") -Force
}

$LicenseSrc = Join-Path $Root "LICENSE"
if (Test-Path -LiteralPath $LicenseSrc) {
  Copy-Item -LiteralPath $LicenseSrc -Destination (Join-Path $Suite "LICENSE") -Force
}

New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
$UpdateCenterSrc = "R:\Z-UpdateCenter\dist\Z-UpdateCenter-1.0.0-win64"
if (-not (Test-Path -LiteralPath (Join-Path $UpdateCenterSrc "zupdatecenter.exe"))) {
  throw "找不到 Z-UpdateCenter 便携版目录: $UpdateCenterSrc"
}
$Editions = @(
  @{ Name = "cpu";    Guid = "{{A7E4C2D1-6B5F-4E3A-9C8D-1F2A3B4C5D6E}" },
  @{ Name = "cuda";   Guid = "{{B8F5D3E2-7C60-4F4B-AD9E-203B4C5D6E7F}" },
  @{ Name = "worker"; Guid = "{{C9A6E4F3-8D71-405C-BEAF-314C5D6E7F80}" }
)

foreach ($Ed in $Editions) {
  $Name = $Ed.Name
  $Stage = Join-Path $Suite "dist\stage-$Name"
  if (Test-Path -LiteralPath $Stage) { Remove-Item -LiteralPath $Stage -Recurse -Force }
  New-Item -ItemType Directory -Force -Path $Stage | Out-Null
  New-Item -ItemType Directory -Force -Path (Join-Path $Stage "manifest"), (Join-Path $Stage "tools"), (Join-Path $Stage "assets"), (Join-Path $Stage "apps\z-updatecenter") | Out-Null

  Copy-Item -LiteralPath (Join-Path $Suite "ztoolbox.exe") -Destination (Join-Path $Stage "ztoolbox.exe") -Force
  Copy-Item -Path (Join-Path $Suite "manifest\*") -Destination (Join-Path $Stage "manifest") -Recurse -Force
  Copy-Item -Path (Join-Path $Suite "tools\*") -Destination (Join-Path $Stage "tools") -Recurse -Force
  Copy-Item -Path (Join-Path $Suite "assets\*") -Destination (Join-Path $Stage "assets") -Recurse -Force
  Copy-Item -Path (Join-Path $UpdateCenterSrc "*") -Destination (Join-Path $Stage "apps\z-updatecenter") -Recurse -Force
  $BundledUcData = Join-Path $Stage "apps\z-updatecenter\data"
  if (Test-Path -LiteralPath $BundledUcData) { Remove-Item -LiteralPath $BundledUcData -Recurse -Force }
  Copy-Item -LiteralPath (Join-Path $Suite "README.md") -Destination (Join-Path $Stage "README.md") -Force
  if (Test-Path -LiteralPath (Join-Path $Suite "docs")) {
    New-Item -ItemType Directory -Force -Path (Join-Path $Stage "docs") | Out-Null
    Copy-Item -Path (Join-Path $Suite "docs\*") -Destination (Join-Path $Stage "docs") -Recurse -Force
  }
  if (Test-Path -LiteralPath (Join-Path $Suite "LICENSE")) {
    Copy-Item -LiteralPath (Join-Path $Suite "LICENSE") -Destination (Join-Path $Stage "LICENSE") -Force
  }
  Set-Content -LiteralPath (Join-Path $Stage "edition.txt") -Value $Name -Encoding ASCII

  $Iss = Join-Path $Suite "installer\ZToolBox.iss"
  & $InnoCompiler "/DStageDir=$Stage" "/DOutputDir=$OutputDir" "/DEdition=$Name" "/DAppGuid=$($Ed.Guid)" $Iss
  if ($LASTEXITCODE -ne 0) { throw "ISCC failed for edition $Name (exit $LASTEXITCODE)" }
  Write-Host "Built: $OutputDir\ZToolBox-Suite-1.2.0-$Name.exe"
}

$Lines = @()
Get-ChildItem -LiteralPath $OutputDir -Filter "ZToolBox-Suite-1.2.0-*.exe" | Sort-Object Name | ForEach-Object {
  $Hash = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
  $Lines += ("{0}  {1}  {2}" -f $Hash, $_.Length, $_.Name)
}
Set-Content -LiteralPath (Join-Path $OutputDir "SHA256SUMS.txt") -Value $Lines -Encoding ASCII
$Lines | ForEach-Object { Write-Host $_ }