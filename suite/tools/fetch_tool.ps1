param(
  [Parameter(Mandatory = $true)][Alias("Id")][string]$ToolId,
  [string]$Edition = "cpu",
  [Alias("Catalog")][string]$CatalogPath = "",
  [string]$AppsDir = "",
  [string]$DownloadDir = "",
  [switch]$NoInstall,
  [switch]$Passive
)

$ErrorActionPreference = "Stop"
$SuiteDir = Split-Path -Parent $PSScriptRoot
if ($CatalogPath -eq "") { $CatalogPath = Join-Path $SuiteDir "manifest\tools_catalog.json" }
if ($AppsDir -eq "") { $AppsDir = Join-Path $SuiteDir "apps" }
if ($DownloadDir -eq "") { $DownloadDir = Join-Path $env:TEMP "ZToolBoxDownloads" }
if (-not (Test-Path -LiteralPath $CatalogPath)) { throw "工具清单不存在: $CatalogPath" }
New-Item -ItemType Directory -Force -Path $AppsDir, $DownloadDir | Out-Null

$Catalog = Get-Content -LiteralPath $CatalogPath -Raw -Encoding UTF8 | ConvertFrom-Json
$Tool = @($Catalog.tools | Where-Object { $_.id -eq $ToolId }) | Select-Object -First 1
if ($null -eq $Tool) { throw "工具清单中没有: $ToolId" }
if ($null -eq $Tool.download) { throw "工具没有下载配置: $ToolId" }

$Dl = $Tool.download
$Url = ""
if ($Dl.cpu -or $Dl.cuda) {
  if ($Edition -eq "cuda" -and $Dl.cuda) { $Url = [string]$Dl.cuda }
  elseif ($Dl.cpu) { $Url = [string]$Dl.cpu }
  elseif ($Dl.cuda) { $Url = [string]$Dl.cuda }
}
if ($Url -eq "" -and $Dl.url) { $Url = [string]$Dl.url }
if ($Url -eq "") { throw "工具没有适用于 $Edition 版本的下载地址: $ToolId" }

$FileName = [IO.Path]::GetFileName(([Uri]$Url).AbsolutePath)
if ([string]::IsNullOrWhiteSpace($FileName)) { $FileName = "$ToolId-$Edition.zip" }
$Target = Join-Path $DownloadDir $FileName

Write-Host "==> 下载 $($Tool.name) [$Edition]"
Write-Host "    $Url"
if ($Passive) {
  & curl.exe -L --fail --retry 2 --progress-bar -o $Target $Url
} else {
  & curl.exe -L --fail --retry 2 -o $Target $Url
}
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $Target)) { throw "下载失败: $Url" }
Write-Host ("    已保存: {0} ({1:N1} MB)" -f $Target, ((Get-Item -LiteralPath $Target).Length / 1MB))

if ($NoInstall) { exit 0 }

$Kind = [string]$Dl.kind
if ($Kind -eq "zip") {
  $Dest = Join-Path $AppsDir $Tool.id
  if (Test-Path -LiteralPath $Dest) { Remove-Item -LiteralPath $Dest -Recurse -Force }
  New-Item -ItemType Directory -Force -Path $Dest | Out-Null
  Expand-Archive -LiteralPath $Target -DestinationPath $Dest -Force
  $Entries = @(Get-ChildItem -LiteralPath $Dest -Force)
  if ($Entries.Count -eq 1 -and $Entries[0].PSIsContainer) {
    $Top = $Entries[0].FullName
    foreach ($Child in @(Get-ChildItem -LiteralPath $Top -Force)) {
      Move-Item -LiteralPath $Child.FullName -Destination $Dest -Force
    }
    Remove-Item -LiteralPath $Top -Recurse -Force
    Write-Host "==> 已拍平单一顶层目录 $($Entries[0].Name)"
  }
  Write-Host "==> 已解压到 $Dest"
} elseif ($Kind -eq "inno" -or $Kind -eq "exe") {
  if ($Url -notmatch '\.exe($|\?)') { throw "安装包格式不是 exe: $Url" }
  $Args = @("/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/SP-")
  $Proc = Start-Process -FilePath $Target -ArgumentList $Args -Wait -PassThru
  if ($Proc.ExitCode -ne 0) { throw "安装器退出码 $($Proc.ExitCode): $FileName" }
  Write-Host "==> 安装完成: $($Tool.name)"
} else {
  Write-Host "==> 已下载到 $Target，请手动安装（kind=$Kind）"
}
Write-Host "完成。回到 ZToolBox 点击“重新探测状态”。"