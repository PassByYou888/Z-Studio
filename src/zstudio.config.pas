unit ZStudio.Config;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, IniFiles, Process, ShellApi, FileUtil,
  {$IFDEF MSWINDOWS}Windows,{$ENDIF}
  ZStudio.Util, ZStudio.Db;

const
  PIP_MIRROR_CHOICES = 7;
  PIP_MIRROR_COUNT = 6;
  PIP_MIRROR_CHOICE_KEYS: array[0..PIP_MIRROR_CHOICES - 1] of string =
    ('auto', 'tsinghua', 'aliyun', 'tencent', 'ustc', 'huawei', 'pypi');
  PIP_MIRROR_CHOICE_NAMES: array[0..PIP_MIRROR_CHOICES - 1] of string =
    ('自动测速', '清华 TUNA', '阿里云', '腾讯云', '中科大 USTC', '华为云', 'PyPI 官方');
  PIP_MIRROR_KEYS: array[0..PIP_MIRROR_COUNT - 1] of string =
    ('tsinghua', 'aliyun', 'tencent', 'ustc', 'huawei', 'pypi');
  PIP_MIRROR_NAMES: array[0..PIP_MIRROR_COUNT - 1] of string =
    ('清华 TUNA', '阿里云', '腾讯云', '中科大 USTC', '华为云', 'PyPI 官方');
  PIP_MIRROR_INDEX_URLS: array[0..PIP_MIRROR_COUNT - 1] of string =
    ('https://pypi.tuna.tsinghua.edu.cn/simple',
     'https://mirrors.aliyun.com/pypi/simple/',
     'https://mirrors.cloud.tencent.com/pypi/simple',
     'https://mirrors.ustc.edu.cn/pypi/simple/',
     'https://repo.huaweicloud.com/repository/pypi/simple/',
     'https://pypi.org/simple/');

type
  TZStudioMode = (zmGui, zmCheck, zmCheckEnv, zmPrepareEnv, zmProbePip, zmList, zmSearch, zmLaunch, zmRunRepo,
    zmDownloadRepo, zmDownloadModel, zmDownloadBundle, zmImportKb, zmSmoke, zmSyncSite, zmIntegrateProject,
    zmDeps, zmDownloadDep, zmDownloadUrl, zmProjectEnv);

  TZStudioOptions = record
    Mode: TZStudioMode;
    DbOverride: string;
    SeedDbOverride: string;
    DemoRootOverride: string;
    InstallRootOverride: string;
    ModelsRootOverride: string;
    KnowledgeRootOverride: string;
    PmmakeOverride: string;
    ModelscopeOverride: string;
    PythonOverride: string;
    ToolsOverride: string;
    Source: string;
    PipMirror: string;
    OutFile: string;
    ShotDir: string;
    Query: string;
    Kind: string;
    Category: string;
    Target: string;
    ProjectName: string;
    ProjectDir: string;
    DestDir: string;
    RepoName: string;
    IncludePattern: string;
    SiteBase: string;
    PythonVersion: string;
    TorchVariant: string;
    Url: string;
    Limit: Integer;
    AllowBuild: Boolean;
    Force: Boolean;
    WithTorch: Boolean;
    ResetDb: Boolean;
  end;

  TZStudioPaths = record
    DemoRoot: string;
    InstallRoot: string;
    ModelsRoot: string;
    KnowledgeRoot: string;
    PmmakeExe: string;
    ModelscopeExe: string;
    PythonExe: string;
    ToolsDir: string;
  end;

var
  GOptions: TZStudioOptions;
  GDownloadSource: string;
  GPipMirrorChoice: string;
  GTorchVariant: string;

procedure ResetOptions(var Options: TZStudioOptions);
function LocalAppDir: string;
function SettingsFilePath: string;
function ManagedToolsDir: string;
function ManagedModelscopeVenvDir: string;
function ManagedModelscopeExe: string;
function FindSeedDb(const OverridePath: string): string;
function EnsureDatabase(var Options: TZStudioOptions): string;
function BaseDirForDb(const DbFile: string): string;
function AssetPathFor(const DbFile, RelImage: string): string;
function LoadSettings: TZStudioPaths;
function SaveSettings(const Paths: TZStudioPaths): Boolean;
function LoadThemePreference: string;
function SaveThemePreference(const ThemeName: string): Boolean;
function ResolvePaths(const Options: TZStudioOptions): TZStudioPaths;
function ResolveToolsDir(const Override: string): string;
function BundledToolPath(const RelPath: string): string;
function NormalizeSourceName(const Value: string): string;
function LoadDownloadSource: string;
function SaveDownloadSource(const Source: string): Boolean;
function NormalizePipMirrorChoice(const Value: string): string;
function PipMirrorDisplayName(const Choice: string): string;
function PipMirrorIndexUrl(const Choice: string): string;
function NextPipMirrorChoice(const Choice: string): string;
function LoadPipMirrorPreference: string;
function SavePipMirrorPreference(const Choice: string): Boolean;
function NormalizeTorchVariant(const Value: string): string;
function TorchVariantDisplayName(const Variant: string): string;
function NextTorchVariant(const Variant: string): string;
function LoadTorchVariantPreference: string;
function SaveTorchVariantPreference(const Variant: string): Boolean;
function LaunchDetached(const ExePath, WorkDir: string; out PID: Integer; out ErrMsg: string): Boolean;
function OpenExternalUrl(const URL: string): Boolean;
function OpenFolder(const Dir: string): Boolean;

implementation

procedure ResetOptions(var Options: TZStudioOptions);
begin
  FillChar(Options, SizeOf(Options), 0);
  Options.Mode := zmGui;
  Options.SiteBase := 'https://zpascal.net';
  Options.Limit := 100;
  Options.AllowBuild := True;
  Options.Source := '';
  Options.PipMirror := '';
end;

function LocalAppDir: string;
var
  Base: string;
begin
  Base := SysUtils.GetEnvironmentVariable('LOCALAPPDATA');
  if Base = '' then
    Base := GetAppConfigDir(False);
  Result := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(Base) + PathDelim + 'ZStudio');
end;

function SettingsFilePath: string;
begin
  Result := LocalAppDir + 'settings.ini';
end;

function ManagedToolsDir: string;
begin
  Result := IncludeTrailingPathDelimiter(LocalAppDir + 'tools');
end;

function ManagedModelscopeVenvDir: string;
begin
  Result := IncludeTrailingPathDelimiter(ManagedToolsDir + 'modelscope-venv');
end;

function ManagedModelscopeExe: string;
begin
{$IFDEF MSWINDOWS}
  Result := ManagedModelscopeVenvDir + 'Scripts' + PathDelim + 'modelscope.exe';
{$ELSE}
  Result := ManagedModelscopeVenvDir + 'bin' + PathDelim + 'modelscope';
{$ENDIF}
end;

function ResolveToolsDir(const Override: string): string;
var
  ExeDir, ParentDir, V, Candidate: string;
begin
  if Trim(Override) <> '' then
    Exit(ExcludeTrailingPathDelimiter(ExpandFileName(Trim(Override))));
  V := Trim(SysUtils.GetEnvironmentVariable('ZSTUDIO_TOOLS'));
  if V <> '' then
    Exit(ExcludeTrailingPathDelimiter(ExpandFileName(V)));
  ExeDir := ExcludeTrailingPathDelimiter(ExtractFileDir(ParamStr(0)));
  Candidate := IncludeTrailingPathDelimiter(ExeDir) + 'tools';
  if DirectoryExists(Candidate) then
    Exit(Candidate);
  ParentDir := ExcludeTrailingPathDelimiter(ExtractFileDir(ExeDir));
  Candidate := IncludeTrailingPathDelimiter(ParentDir) + 'tools';
  if DirectoryExists(Candidate) then
    Exit(Candidate);
  Candidate := IncludeTrailingPathDelimiter(GetCurrentDir) + 'tools';
  if DirectoryExists(Candidate) then
    Exit(Candidate);
  Result := IncludeTrailingPathDelimiter(ExeDir) + 'tools';
end;

function BundledToolPath(const RelPath: string): string;
var
  Root, Candidate: string;
begin
  Root := ResolveToolsDir(GOptions.ToolsOverride);
  Candidate := IncludeTrailingPathDelimiter(Root) + NormalizeSlashes(RelPath);
  if FileExists(Candidate) then
    Exit(ExpandFileName(Candidate));
  Result := '';
end;

function NormalizeSourceName(const Value: string): string;
var
  V: string;
begin
  V := LowerCase(Trim(Value));
  if (V = 'gitee') or (V = 'github') then
    Result := V
  else if (V = 'zpascal') or (V = 'site') or (V = 'mirror') then
    Result := 'zpascal'
  else
    Result := 'github';
end;

function LoadDownloadSource: string;
var
  Ini: TIniFile;
begin
  Result := 'github';
  if not FileExists(SettingsFilePath) then
    Exit;
  try
    Ini := TIniFile.Create(SettingsFilePath);
    try
      Result := NormalizeSourceName(Ini.ReadString('download', 'source', 'github'));
    finally
      Ini.Free;
    end;
  except
    Result := 'github';
  end;
end;

function SaveDownloadSource(const Source: string): Boolean;
var
  Ini: TIniFile;
begin
  Result := False;
  try
    ForceDirectories(LocalAppDir);
    Ini := TIniFile.Create(SettingsFilePath);
    try
      Ini.WriteString('download', 'source', NormalizeSourceName(Source));
      Result := True;
    finally
      Ini.Free;
    end;
  except
    Result := False;
  end;
end;

function NormalizePipMirrorChoice(const Value: string): string;
var
  V: string;
  I: Integer;
begin
  V := LowerCase(Trim(Value));
  if (Copy(V, 1, 7) = 'http://') or (Copy(V, 1, 8) = 'https://') then
    Exit(V);
  if V = 'tuna' then
    V := 'tsinghua'
  else if (V = 'ali') or (V = 'aliyun') or (V = 'mirrors.aliyun') then
    V := 'aliyun'
  else if (V = 'tencent') or (V = 'qcloud') then
    V := 'tencent'
  else if (V = 'ustc') or (V = 'ustc-edu-cn') then
    V := 'ustc'
  else if (V = 'huaweicloud') or (V = 'huawei-cloud') then
    V := 'huawei'
  else if (V = 'official') or (V = 'pypi.org') then
    V := 'pypi';
  for I := 0 to PIP_MIRROR_CHOICES - 1 do
    if V = PIP_MIRROR_CHOICE_KEYS[I] then
      Exit(V);
  Result := 'auto';
end;

function PipMirrorDisplayName(const Choice: string): string;
var
  V: string;
  I: Integer;
begin
  V := NormalizePipMirrorChoice(Choice);
  if (Copy(V, 1, 7) = 'http://') or (Copy(V, 1, 8) = 'https://') then
    Exit('自定义镜像');
  for I := 0 to PIP_MIRROR_CHOICES - 1 do
    if V = PIP_MIRROR_CHOICE_KEYS[I] then
      Exit(PIP_MIRROR_CHOICE_NAMES[I]);
  Result := PIP_MIRROR_CHOICE_NAMES[0];
end;

function PipMirrorIndexUrl(const Choice: string): string;
var
  V: string;
  I: Integer;
begin
  V := NormalizePipMirrorChoice(Choice);
  if (Copy(V, 1, 7) = 'http://') or (Copy(V, 1, 8) = 'https://') then
    Exit(V);
  for I := 0 to PIP_MIRROR_COUNT - 1 do
    if V = PIP_MIRROR_KEYS[I] then
      Exit(PIP_MIRROR_INDEX_URLS[I]);
  Result := '';
end;

function NextPipMirrorChoice(const Choice: string): string;
var
  V: string;
  I: Integer;
begin
  V := NormalizePipMirrorChoice(Choice);
  for I := 0 to PIP_MIRROR_CHOICES - 1 do
    if V = PIP_MIRROR_CHOICE_KEYS[I] then
      Exit(PIP_MIRROR_CHOICE_KEYS[(I + 1) mod PIP_MIRROR_CHOICES]);
  Result := 'auto';
end;

function LoadPipMirrorPreference: string;
var
  Ini: TIniFile;
begin
  Result := 'auto';
  if not FileExists(SettingsFilePath) then
    Exit;
  try
    Ini := TIniFile.Create(SettingsFilePath);
    try
      Result := NormalizePipMirrorChoice(Ini.ReadString('python', 'pip_mirror', 'auto'));
    finally
      Ini.Free;
    end;
  except
    Result := 'auto';
  end;
end;

function SavePipMirrorPreference(const Choice: string): Boolean;
var
  Ini: TIniFile;
begin
  Result := False;
  try
    ForceDirectories(LocalAppDir);
    Ini := TIniFile.Create(SettingsFilePath);
    try
      Ini.WriteString('python', 'pip_mirror', NormalizePipMirrorChoice(Choice));
      Result := True;
    finally
      Ini.Free;
    end;
  except
    Result := False;
  end;
end;

function NormalizeTorchVariant(const Value: string): string;
var
  V: string;
begin
  V := LowerCase(Trim(Value));
  if (V = 'cpu') or (V = 'cu121') or (V = 'cu124') or (V = 'cu118') then
    Result := V
  else
    Result := 'auto';
end;

function TorchVariantDisplayName(const Variant: string): string;
var
  V: string;
begin
  V := NormalizeTorchVariant(Variant);
  if V = 'cpu' then
    Result := 'CPU 轻量'
  else if V = 'cu118' then
    Result := 'CUDA 11.8'
  else if V = 'cu121' then
    Result := 'CUDA 12.1'
  else if V = 'cu124' then
    Result := 'CUDA 12.4'
  else
    Result := '自动识别';
end;

function NextTorchVariant(const Variant: string): string;
const
  KEYS: array[0..3] of string = ('auto', 'cpu', 'cu121', 'cu124');
var
  V: string;
  I: Integer;
begin
  V := NormalizeTorchVariant(Variant);
  for I := 0 to High(KEYS) do
    if V = KEYS[I] then
      Exit(KEYS[(I + 1) mod Length(KEYS)]);
  Result := 'auto';
end;

function LoadTorchVariantPreference: string;
var
  Ini: TIniFile;
  V: string;
begin
  V := Trim(SysUtils.GetEnvironmentVariable('ZSTUDIO_TORCH_VARIANT'));
  if V <> '' then
    Exit(NormalizeTorchVariant(V));
  if not FileExists(SettingsFilePath) then
    Exit('auto');
  try
    Ini := TIniFile.Create(SettingsFilePath);
    try
      Result := NormalizeTorchVariant(Ini.ReadString('python', 'torch_variant', 'auto'));
    finally
      Ini.Free;
    end;
  except
    Result := 'auto';
  end;
end;

function SaveTorchVariantPreference(const Variant: string): Boolean;
var
  Ini: TIniFile;
begin
  Result := False;
  try
    ForceDirectories(LocalAppDir);
    Ini := TIniFile.Create(SettingsFilePath);
    try
      Ini.WriteString('python', 'torch_variant', NormalizeTorchVariant(Variant));
      Result := True;
    finally
      Ini.Free;
    end;
  except
    Result := False;
  end;
end;

function FindSeedDb(const OverridePath: string): string;
var
  ExeDir, ParentDir, Cwd, Candidate: string;
begin
  if Trim(OverridePath) <> '' then
    Exit(ExpandFileName(OverridePath));
  ExeDir := ExcludeTrailingPathDelimiter(ExtractFileDir(ParamStr(0)));
  Candidate := IncludeTrailingPathDelimiter(ExeDir) + 'data' + PathDelim + 'zstudio.db';
  if FileExists(Candidate) then
    Exit(Candidate);
  ParentDir := ExcludeTrailingPathDelimiter(ExtractFileDir(ExeDir));
  Candidate := IncludeTrailingPathDelimiter(ParentDir) + 'data' + PathDelim + 'zstudio.db';
  if FileExists(Candidate) then
    Exit(Candidate);
  Cwd := ExcludeTrailingPathDelimiter(GetCurrentDir);
  Candidate := IncludeTrailingPathDelimiter(Cwd) + 'data' + PathDelim + 'zstudio.db';
  if FileExists(Candidate) then
    Exit(Candidate);
  Result := IncludeTrailingPathDelimiter(ExeDir) + 'data' + PathDelim + 'zstudio.db';
end;

function EnsureDatabase(var Options: TZStudioOptions): string;
var
  Seed, TargetDir: string;
  Imported: Integer;
begin
  if Trim(Options.DbOverride) <> '' then
    Result := ExpandFileName(Trim(Options.DbOverride))
  else
    Result := LocalAppDir + 'zstudio.db';
  Seed := FindSeedDb(Options.SeedDbOverride);
  if (not FileExists(Result)) or Options.ResetDb or (FileUtil.FileSize(Result) = 0) then
  begin
    if (not FileExists(Seed)) then
      raise Exception.Create('Seed database not found: ' + Seed);
    if SameText(ExpandFileName(Seed), ExpandFileName(Result)) then
    begin
      Options.ResetDb := False;
      Exit;
    end;
    TargetDir := ExtractFileDir(Result);
    if TargetDir <> '' then
      ForceDirectories(TargetDir);
    if FileExists(Result) then
      SysUtils.DeleteFile(Result);
    if not FileUtil.CopyFile(Seed, Result) then
      raise Exception.Create('Cannot copy seed database to: ' + Result);
    Options.ResetDb := False;
  end;
  { 2.10+: keep an existing per-user database, but import the newer shipped
    Demo preview image catalog (images + demo_images BLOBs) when needed. }
  if FileExists(Seed) and (not SameText(ExpandFileName(Seed), ExpandFileName(Result))) then
  begin
    try
      SyncSeedDatabaseImages(Result, Seed, Imported);
    except
    end;
  end;
end;

function BaseDirForDb(const DbFile: string): string;
var
  Dir: string;
begin
  Dir := ExcludeTrailingPathDelimiter(ExtractFileDir(ExpandFileName(DbFile)));
  if SameText(ExtractFileName(Dir), 'data') then
    Result := ExcludeTrailingPathDelimiter(ExtractFileDir(Dir))
  else
    Result := Dir;
end;

function AssetPathFor(const DbFile, RelImage: string): string;
var
  Rel: string;
  Candidates: array[0..3] of string;
  I: Integer;
  ExeDir: string;
begin
  if Trim(RelImage) = '' then
    Exit('');
  Rel := NormalizeSlashes(RelImage);
  if ExtractFileDrive(Rel) <> '' then
    Exit(Rel);
  ExeDir := ExcludeTrailingPathDelimiter(ExtractFileDir(ParamStr(0)));
  Candidates[0] := IncludeTrailingPathDelimiter(BaseDirForDb(DbFile)) + Rel;
  Candidates[1] := IncludeTrailingPathDelimiter(ExeDir) + Rel;
  Candidates[2] := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(ExtractFileDir(ExeDir))) + Rel;
  Candidates[3] := IncludeTrailingPathDelimiter(GetCurrentDir) + Rel;
  for I := 0 to High(Candidates) do
    if FileExists(Candidates[I]) then
      Exit(Candidates[I]);
  Result := Candidates[0];
end;

function LoadSettings: TZStudioPaths;
var
  Ini: TIniFile;
begin
  Result.DemoRoot := '';
  Result.InstallRoot := '';
  Result.ModelsRoot := '';
  Result.KnowledgeRoot := '';
  Result.PmmakeExe := '';
  Result.ModelscopeExe := '';
  Result.PythonExe := '';
  Result.ToolsDir := '';
  if not FileExists(SettingsFilePath) then
    Exit;
  try
    Ini := TIniFile.Create(SettingsFilePath);
    try
      Result.DemoRoot := Trim(Ini.ReadString('paths', 'demo_root', ''));
      Result.InstallRoot := Trim(Ini.ReadString('paths', 'install_root', ''));
      Result.ModelsRoot := Trim(Ini.ReadString('paths', 'models_root', ''));
      Result.KnowledgeRoot := Trim(Ini.ReadString('paths', 'knowledge_root', ''));
      Result.PmmakeExe := Trim(Ini.ReadString('tools', 'pmmake', ''));
      Result.ModelscopeExe := Trim(Ini.ReadString('tools', 'modelscope', ''));
      Result.PythonExe := Trim(Ini.ReadString('tools', 'python', ''));
    finally
      Ini.Free;
    end;
  except
  end;
end;

function SaveSettings(const Paths: TZStudioPaths): Boolean;
var
  Ini: TIniFile;
begin
  Result := False;
  try
    ForceDirectories(LocalAppDir);
    Ini := TIniFile.Create(SettingsFilePath);
    try
      Ini.WriteString('paths', 'demo_root', Trim(Paths.DemoRoot));
      Ini.WriteString('paths', 'install_root', Trim(Paths.InstallRoot));
      Ini.WriteString('paths', 'models_root', Trim(Paths.ModelsRoot));
      Ini.WriteString('paths', 'knowledge_root', Trim(Paths.KnowledgeRoot));
      Ini.WriteString('tools', 'pmmake', Trim(Paths.PmmakeExe));
      Ini.WriteString('tools', 'modelscope', Trim(Paths.ModelscopeExe));
      Ini.WriteString('tools', 'python', Trim(Paths.PythonExe));
      Result := True;
    finally
      Ini.Free;
    end;
  except
    Result := False;
  end;
end;

function LoadThemePreference: string;
var
  Ini: TIniFile;
begin
  Result := 'light';
  if not FileExists(SettingsFilePath) then
    Exit;
  try
    Ini := TIniFile.Create(SettingsFilePath);
    try
      Result := LowerCase(Trim(Ini.ReadString('ui', 'theme', 'light')));
    finally
      Ini.Free;
    end;
  except
    Result := 'light';
  end;
  if Result <> 'light' then
    Result := 'light';
end;

function SaveThemePreference(const ThemeName: string): Boolean;
var
  Ini: TIniFile;
  V: string;
begin
  Result := False;
  V := LowerCase(Trim(ThemeName));
  if V <> 'light' then
    V := 'dark';
  try
    ForceDirectories(LocalAppDir);
    Ini := TIniFile.Create(SettingsFilePath);
    try
      Ini.WriteString('ui', 'theme', V);
      Result := True;
    finally
      Ini.Free;
    end;
  except
    Result := False;
  end;
end;

function FindOnPath(const ExeName: string): string;
begin
  Result := SysUtils.FileSearch(ExeName, SysUtils.GetEnvironmentVariable('PATH'));
end;

function ResolveOne(const Cli, EnvName, Saved, DefaultValue: string): string;
var
  V: string;
begin
  if Trim(Cli) <> '' then
    Exit(ExpandFileName(Trim(Cli)));
  V := Trim(SysUtils.GetEnvironmentVariable(EnvName));
  if V <> '' then
    Exit(V);
  if Trim(Saved) <> '' then
    Exit(ExpandFileName(Trim(Saved)));
  Result := DefaultValue;
end;

function ResolvePaths(const Options: TZStudioOptions): TZStudioPaths;
var
  S: TZStudioPaths;
  BT: string;
begin
  S := LoadSettings;
  Result.ToolsDir := ResolveToolsDir(Options.ToolsOverride);
  Result.DemoRoot := ResolveOne(Options.DemoRootOverride, 'ZSTUDIO_DEMO_ROOT', S.DemoRoot, '');
  Result.InstallRoot := ResolveOne(Options.InstallRootOverride, 'ZSTUDIO_INSTALL_ROOT', S.InstallRoot,
    IncludeTrailingPathDelimiter(LocalAppDir + 'repos'));
  Result.ModelsRoot := ResolveOne(Options.ModelsRootOverride, 'ZSTUDIO_MODELS_ROOT', S.ModelsRoot,
    IncludeTrailingPathDelimiter(LocalAppDir + 'models'));
  Result.KnowledgeRoot := ResolveOne(Options.KnowledgeRootOverride, 'ZSTUDIO_KNOWLEDGE_ROOT', S.KnowledgeRoot, '');
  if Trim(Options.PmmakeOverride) <> '' then
    Result.PmmakeExe := ExpandFileName(Trim(Options.PmmakeOverride))
  else if Trim(SysUtils.GetEnvironmentVariable('ZSTUDIO_PMMAKE')) <> '' then
    Result.PmmakeExe := ExpandFileName(Trim(SysUtils.GetEnvironmentVariable('ZSTUDIO_PMMAKE')))
  else if Trim(S.PmmakeExe) <> '' then
    Result.PmmakeExe := ExpandFileName(Trim(S.PmmakeExe))
  else
  begin
    Result.PmmakeExe := FindOnPath('pmmake.exe');
    if Result.PmmakeExe = '' then
    begin
      BT := BundledToolPath('pmmake\pmmake.exe');
      if BT <> '' then
        Result.PmmakeExe := BT;
    end;
  end;
  if Trim(Options.ModelscopeOverride) <> '' then
    Result.ModelscopeExe := ExpandFileName(Trim(Options.ModelscopeOverride))
  else if Trim(SysUtils.GetEnvironmentVariable('ZSTUDIO_MODELSCOPE')) <> '' then
    Result.ModelscopeExe := ExpandFileName(Trim(SysUtils.GetEnvironmentVariable('ZSTUDIO_MODELSCOPE')))
  else if Trim(S.ModelscopeExe) <> '' then
    Result.ModelscopeExe := ExpandFileName(Trim(S.ModelscopeExe))
  else
    Result.ModelscopeExe := FindOnPath('modelscope.exe');
  if Trim(Options.PythonOverride) <> '' then
    Result.PythonExe := ExpandFileName(Trim(Options.PythonOverride))
  else if Trim(SysUtils.GetEnvironmentVariable('ZSTUDIO_PYTHON')) <> '' then
    Result.PythonExe := ExpandFileName(Trim(SysUtils.GetEnvironmentVariable('ZSTUDIO_PYTHON')))
  else if Trim(S.PythonExe) <> '' then
    Result.PythonExe := ExpandFileName(Trim(S.PythonExe))
  else
  begin
    BT := BundledToolPath('python\python.exe');
    if BT <> '' then
      Result.PythonExe := BT
    else
      Result.PythonExe := FindOnPath('python.exe');
  end;
end;

function LaunchDetached(const ExePath, WorkDir: string; out PID: Integer; out ErrMsg: string): Boolean;
var
  Proc: TProcess;
begin
  Result := False;
  PID := 0;
  ErrMsg := '';
  if not FileExists(ExePath) then
  begin
    ErrMsg := 'Executable not found: ' + ExePath;
    Exit;
  end;
  Proc := TProcess.Create(nil);
  try
    try
      Proc.Executable := ExePath;
      if Trim(WorkDir) <> '' then
        Proc.CurrentDirectory := WorkDir
      else
        Proc.CurrentDirectory := ExtractFileDir(ExePath);
      Proc.Options := [];
      Proc.Execute;
      PID := Proc.ProcessID;
      Result := PID > 0;
      if not Result then
        ErrMsg := 'Process did not return a PID';
    except
      on E: Exception do
      begin
        ErrMsg := E.Message;
        Result := False;
      end;
    end;
  finally
    Proc.Free;
  end;
end;

function OpenExternalUrl(const URL: string): Boolean;
var
  Lower: string;
begin
  Result := False;
  Lower := LowerCase(Trim(URL));
  if (Copy(Lower, 1, 8) <> 'https://') and (Copy(Lower, 1, 7) <> 'http://') then
    Exit;
  Result := PtrInt(ShellExecute(0, 'open', PAnsiChar(Trim(URL)), nil, nil, SW_SHOWNORMAL)) > 32;
end;

function OpenFolder(const Dir: string): Boolean;
var
  Path: string;
begin
  Path := Trim(Dir);
  if (Path = '') or (not DirectoryExists(Path)) then
    Exit(False);
  Result := PtrInt(ShellExecute(0, 'open', PAnsiChar(Path), nil, nil, SW_SHOWNORMAL)) > 32;
end;

initialization
  GPipMirrorChoice := 'auto';
end.