unit ZStudio.Env;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, FileUtil, ZStudio.Config;

type
  TZStudioEnvInfo = record
    PythonExe: string;
    GitExe: string;
    CMakeExe: string;
    GppExe: string;
    ClangPpExe: string;
    ClExe: string;
    MSBuildExe: string;
    MakeExe: string;
    NinjaExe: string;
    PmmakeExe: string;
    ModelscopeExe: string;
    ManagedModelscopeExe: string;
    VSInstallDir: string;
    VSGenerator: string;
  end;

function DetectEnv(const Paths: TZStudioPaths): TZStudioEnvInfo;
function ShortExeName(const Path: string): string;

implementation

function FindPathExe(const FileName: string): string;
begin
  Result := SysUtils.FileSearch(FileName, SysUtils.GetEnvironmentVariable('PATH'));
end;

function FindPreferredExe(const BundledRel, FileName: string): string;
begin
  Result := BundledToolPath(BundledRel);
  if Result = '' then
    Result := FindPathExe(FileName);
end;

function ShortExeName(const Path: string): string;
begin
  if Trim(Path) = '' then
    Result := ''
  else
    Result := ExtractFileName(Path);
end;

function FindMsvcCl(const EditionRoot: string): string;
var
  Base, Candidate: string;
  SR: TSearchRec;
begin
  Result := '';
  Base := IncludeTrailingPathDelimiter(EditionRoot) + 'VC' + PathDelim + 'Tools' + PathDelim + 'MSVC';
  if not DirectoryExists(Base) then
    Exit;
  if FindFirst(IncludeTrailingPathDelimiter(Base) + '*', faDirectory, SR) <> 0 then
    Exit;
  try
    repeat
      if (SR.Name = '.') or (SR.Name = '..') then
        Continue;
      if (SR.Attr and faDirectory) = 0 then
        Continue;
      Candidate := IncludeTrailingPathDelimiter(Base) + SR.Name + PathDelim + 'bin' + PathDelim +
        'Hostx64' + PathDelim + 'x64' + PathDelim + 'cl.exe';
      if FileExists(Candidate) then
      begin
        Result := Candidate;
        Exit;
      end;
    until FindNext(SR) <> 0;
  finally
    FindClose(SR);
  end;
end;

procedure ScanVisualStudioRoot(const Base: string; var Info: TZStudioEnvInfo);
var
  VSBase, YearRoot, EditionRoot, MSBuildPath: string;
  SRYear, SREdition: TSearchRec;
begin
  if (Info.MSBuildExe <> '') or (Trim(Base) = '') then
    Exit;
  VSBase := IncludeTrailingPathDelimiter(Base) + 'Microsoft Visual Studio';
  if not DirectoryExists(VSBase) then
    Exit;
  if FindFirst(IncludeTrailingPathDelimiter(VSBase) + '*', faDirectory, SRYear) <> 0 then
    Exit;
  try
    repeat
      if (SRYear.Name = '.') or (SRYear.Name = '..') then
        Continue;
      if (SRYear.Attr and faDirectory) = 0 then
        Continue;
      YearRoot := IncludeTrailingPathDelimiter(VSBase) + SRYear.Name;
      if FindFirst(IncludeTrailingPathDelimiter(YearRoot) + '*', faDirectory, SREdition) <> 0 then
        Continue;
      try
        repeat
          if (SREdition.Name = '.') or (SREdition.Name = '..') then
            Continue;
          if (SREdition.Attr and faDirectory) = 0 then
            Continue;
          EditionRoot := IncludeTrailingPathDelimiter(YearRoot) + SREdition.Name;
          MSBuildPath := IncludeTrailingPathDelimiter(EditionRoot) +
            'MSBuild' + PathDelim + 'Current' + PathDelim + 'Bin' + PathDelim + 'MSBuild.exe';
          if FileExists(MSBuildPath) then
          begin
            Info.MSBuildExe := MSBuildPath;
            Info.VSInstallDir := EditionRoot;
            if SRYear.Name = '2022' then
              Info.VSGenerator := 'Visual Studio 17 2022'
            else if SRYear.Name = '2019' then
              Info.VSGenerator := 'Visual Studio 16 2019'
            else if SRYear.Name = '2017' then
              Info.VSGenerator := 'Visual Studio 15 2017';
            Info.ClExe := FindMsvcCl(EditionRoot);
            Exit;
          end;
        until FindNext(SREdition) <> 0;
      finally
        FindClose(SREdition);
      end;
    until FindNext(SRYear) <> 0;
  finally
    FindClose(SRYear);
  end;
end;

procedure DetectVisualStudio(var Info: TZStudioEnvInfo);
var
  PathOnPath: string;
begin
  ScanVisualStudioRoot(SysUtils.GetEnvironmentVariable('ProgramFiles'), Info);
  if Info.MSBuildExe = '' then
    ScanVisualStudioRoot(SysUtils.GetEnvironmentVariable('ProgramFiles(x86)'), Info);
  if Info.MSBuildExe = '' then
  begin
    PathOnPath := FindPathExe('msbuild.exe');
    if PathOnPath <> '' then
      Info.MSBuildExe := PathOnPath;
  end;
  if Info.ClExe = '' then
  begin
    PathOnPath := FindPathExe('cl.exe');
    if PathOnPath <> '' then
      Info.ClExe := PathOnPath;
  end;
end;

function DetectEnv(const Paths: TZStudioPaths): TZStudioEnvInfo;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.PythonExe := Trim(Paths.PythonExe);
  if (Result.PythonExe = '') or (not FileExists(Result.PythonExe)) then
    Result.PythonExe := FindPreferredExe('python\python.exe', 'python.exe');
  if (Result.PythonExe = '') or (not FileExists(Result.PythonExe)) then
    Result.PythonExe := FindPathExe('py.exe');
  Result.GitExe := FindPreferredExe('git\cmd\git.exe', 'git.exe');
  Result.CMakeExe := FindPathExe('cmake.exe');
  Result.GppExe := FindPathExe('g++.exe');
  Result.ClangPpExe := FindPathExe('clang++.exe');
  Result.MakeExe := FindPathExe('mingw32-make.exe');
  if Result.MakeExe = '' then
    Result.MakeExe := FindPathExe('make.exe');
  Result.NinjaExe := FindPathExe('ninja.exe');
  Result.PmmakeExe := Trim(Paths.PmmakeExe);
  if (Result.PmmakeExe = '') or (not FileExists(Result.PmmakeExe)) then
    Result.PmmakeExe := FindPreferredExe('pmmake\pmmake.exe', 'pmmake.exe');
  Result.ModelscopeExe := Trim(Paths.ModelscopeExe);
  if (Result.ModelscopeExe = '') or (not FileExists(Result.ModelscopeExe)) then
    Result.ModelscopeExe := FindPreferredExe('python\Scripts\modelscope.exe', 'modelscope.exe');
  if FileExists(ManagedModelscopeExe) then
    Result.ManagedModelscopeExe := ManagedModelscopeExe;
  DetectVisualStudio(Result);
end;

end.