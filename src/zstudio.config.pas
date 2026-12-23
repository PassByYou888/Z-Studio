unit ZStudio.Config;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, IniFiles, Process, ShellApi, Windows, ZStudio.Util;

type
  TZStudioOptions = record
    CatalogOverride: string;
    DemoRootOverride: string;
    OutFile: string;
    ShotDir: string;
    Smoke: Boolean;
    Check: Boolean;
    ListMode: Boolean;
    Launch: Boolean;
    LaunchKey: string;
  end;

var
  GOptions: TZStudioOptions;

procedure ResetOptions(var Options: TZStudioOptions);
function FindCatalogFile(const OverridePath: string): string;
function BaseDirForCatalog(const CatalogFile: string): string;
function AssetPathFor(const CatalogFile, RelImage: string): string;
function SettingsFilePath: string;
function LoadSettingsDemoRoot: string;
function SaveSettingsDemoRoot(const Root: string): Boolean;
function ResolveDemoRoot(const CliOverride: string): string;
function ExePathFor(const DemoRoot, LocalExe: string): string;
function LaunchProcess(const ExePath: string; out PID: Integer; out ErrMsg: string): Boolean;
function OpenExternalUrl(const URL: string): Boolean;

implementation

procedure ResetOptions(var Options: TZStudioOptions);
begin
  Options.CatalogOverride := '';
  Options.DemoRootOverride := '';
  Options.OutFile := '';
  Options.ShotDir := '';
  Options.Smoke := False;
  Options.Check := False;
  Options.ListMode := False;
  Options.Launch := False;
  Options.LaunchKey := '';
end;

function FindCatalogFile(const OverridePath: string): string;
var
  ExeDir, ParentDir, Cwd, Candidate: string;
begin
  if Trim(OverridePath) <> '' then
    Exit(ExpandFileName(OverridePath));
  ExeDir := ExcludeTrailingPathDelimiter(ExtractFileDir(ParamStr(0)));
  Candidate := IncludeTrailingPathDelimiter(ExeDir) + 'data' + PathDelim + 'catalog.json';
  if FileExists(Candidate) then
    Exit(Candidate);
  ParentDir := ExcludeTrailingPathDelimiter(ExtractFileDir(ExeDir));
  Candidate := IncludeTrailingPathDelimiter(ParentDir) + 'data' + PathDelim + 'catalog.json';
  if FileExists(Candidate) then
    Exit(Candidate);
  Cwd := ExcludeTrailingPathDelimiter(GetCurrentDir);
  Candidate := IncludeTrailingPathDelimiter(Cwd) + 'data' + PathDelim + 'catalog.json';
  if FileExists(Candidate) then
    Exit(Candidate);
  Result := IncludeTrailingPathDelimiter(ExeDir) + 'data' + PathDelim + 'catalog.json';
end;

function BaseDirForCatalog(const CatalogFile: string): string;
var
  Dir: string;
begin
  Dir := ExcludeTrailingPathDelimiter(ExtractFileDir(CatalogFile));
  if SameText(ExtractFileName(Dir), 'data') then
    Result := ExcludeTrailingPathDelimiter(ExtractFileDir(Dir))
  else
    Result := Dir;
end;

function AssetPathFor(const CatalogFile, RelImage: string): string;
begin
  if Trim(RelImage) = '' then
    Exit('');
  Result := IncludeTrailingPathDelimiter(BaseDirForCatalog(CatalogFile)) + NormalizeSlashes(RelImage);
end;

function SettingsFilePath: string;
var
  Base: string;
begin
  Base := SysUtils.GetEnvironmentVariable('LOCALAPPDATA');
  if Base = '' then
    Base := GetAppConfigDir(False);
  Base := ExcludeTrailingPathDelimiter(Base);
  Result := IncludeTrailingPathDelimiter(IncludeTrailingPathDelimiter(Base) + 'ZStudio') + 'settings.ini';
end;

function LoadSettingsDemoRoot: string;
var
  Ini: TIniFile;
begin
  Result := '';
  if not FileExists(SettingsFilePath) then
    Exit;
  try
    Ini := TIniFile.Create(SettingsFilePath);
    try
      Result := Trim(Ini.ReadString('paths', 'demo_root', ''));
    finally
      Ini.Free;
    end;
  except
    Result := '';
  end;
end;

function SaveSettingsDemoRoot(const Root: string): Boolean;
var
  Ini: TIniFile;
  Dir: string;
begin
  Result := False;
  try
    Dir := ExtractFileDir(SettingsFilePath);
    if Dir <> '' then
      ForceDirectories(Dir);
    Ini := TIniFile.Create(SettingsFilePath);
    try
      Ini.WriteString('paths', 'demo_root', Trim(Root));
      Result := True;
    finally
      Ini.Free;
    end;
  except
    Result := False;
  end;
end;

function ResolveDemoRoot(const CliOverride: string): string;
var
  EnvValue: string;
begin
  if Trim(CliOverride) <> '' then
    Exit(ExpandFileName(Trim(CliOverride)));
  EnvValue := Trim(SysUtils.GetEnvironmentVariable('ZSTUDIO_DEMO_ROOT'));
  if EnvValue <> '' then
    Exit(ExpandFileName(EnvValue));
  Result := LoadSettingsDemoRoot;
  if Result <> '' then
    Result := ExpandFileName(Result);
end;

function ExePathFor(const DemoRoot, LocalExe: string): string;
begin
  Result := '';
  if (Trim(DemoRoot) = '') or (Trim(LocalExe) = '') then
    Exit;
  Result := IncludeTrailingPathDelimiter(ExpandFileName(Trim(DemoRoot))) + NormalizeSlashes(LocalExe);
end;

function LaunchProcess(const ExePath: string; out PID: Integer; out ErrMsg: string): Boolean;
var
  Proc: TProcess;
begin
  Result := False;
  PID := 0;
  ErrMsg := '';
  if not FileExists(ExePath) then
  begin
    ErrMsg := 'Demo executable not found';
    Exit;
  end;
  Proc := TProcess.Create(nil);
  try
    try
      Proc.Executable := ExePath;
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

end.