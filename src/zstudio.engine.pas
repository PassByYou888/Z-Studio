unit ZStudio.Engine;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Math, Process, SyncObjs, FileUtil, fpjson,
  ZStudio.Config, ZStudio.Store, ZStudio.Util,
  ZStudio.Env, ZStudio.Projects, ZStudio.Online;

type
  TJobOutcome = record
    Success: Boolean;
    Message: string;
    Path: string;
    Log: string;
    ExitCode: Integer;
  end;

  TPipMirrorProbe = record
    Key, Name, IndexUrl, TestUrl: string;
    HttpCode: Integer;
    SpeedBps, TimeSec: Double;
    Ok: Boolean;
    Note: string;
  end;
  TPipMirrorProbeArray = array of TPipMirrorProbe;

  TZStudioWorker = class(TThread)
  private
    FKind: string;
    FRepoId, FRepoUrl, FGiteeUrl, FDemoId, FExeRel, FExeName: string;
    FModelId, FIncludePattern, FLogFile: string;
    FProjectName, FProjectDir, FRepoName, FRepoDir: string;
    FIntegration: TZProjectIntegrationResult;
    FPaths: TZStudioPaths;
    FAllowBuild, FForce: Boolean;
    FDepChannels: TZDownloadChannels;
    FDestDir, FPreferredKey, FPyVersion, FTorchVariant: string;
    FForcePackages: Boolean;
    FOutcome: TJobOutcome;
    FDone: Boolean;
    FLock: TCriticalSection;
    FStageCode: Integer;
    FPercent: Integer;
    FStageText, FDetail: string;
    FBytesDone, FBytesTotal: Int64;
    FUpdatedTick, FStartTick: QWord;
    FCancelRequested: Boolean;
    procedure InitProgress;
    function GetDone: Boolean;
    procedure IntegrationProgress(StageCode, Percent: Integer; const StageText, Detail: string);
  protected
    procedure Execute; override;
  public
    constructor CreateRepo(const RepoId, RepoUrl, GiteeUrl: string; const Paths: TZStudioPaths; Force: Boolean);
    constructor CreateModel(const ModelId, IncludePattern: string; const Paths: TZStudioPaths);
    constructor CreatePrepareEnv(const Paths: TZStudioPaths);
    constructor CreateDemo(const DemoId, RepoId, RepoUrl, GiteeUrl, ExeRel, ExeName: string;
      const Paths: TZStudioPaths; AllowBuild: Boolean; const ModelId: string = '');
    constructor CreateBundle(const RepoId, RepoUrl, GiteeUrl, ModelId: string;
      const Paths: TZStudioPaths; Force: Boolean);
    constructor CreateIntegrate(const ProjectName, ProjectDir, RepoId, RepoName, RepoDir: string;
      const Paths: TZStudioPaths);
    constructor CreateAssetDownload(const Channels: TZDownloadChannels; const DestDir, PreferredKey: string);
    constructor CreateProjectEnv(const ProjectDir, PythonVersion, TorchVariant: string;
      const Paths: TZStudioPaths; ForcePackages: Boolean);
    destructor Destroy; override;
    procedure ReportProgress(StageCode, Percent: Integer; const StageText, Detail: string;
      BytesDone, BytesTotal: Int64);
    procedure RequestCancel;
    function CancelRequested: Boolean;
    procedure Snapshot(out StageCode, Percent: Integer; out StageText, Detail: string;
      out BytesDone, BytesTotal: Int64; out UpdatedTick, StartTick: QWord; out Cancelled: Boolean);
    property Outcome: TJobOutcome read FOutcome;
    property IntegrationResult: TZProjectIntegrationResult read FIntegration;
    property LogFile: string read FLogFile;
    property Done: Boolean read GetDone;
  end;

function FindExecutableInPath(const FileName: string): string;
function FindCommand(const OverridePath, EnvName, DefaultName: string): string;
procedure AppendLog(const LogFile, Line: string);
function RunProcessCapture(const ExePath: string; Args: TStrings; const WorkDir: string;
  TimeoutMs: Integer; const LogFile: string; out ExitCode: Integer): string;
function ResolveDemoExe(const ExeRel, ExeName, RepoId: string; const Paths: TZStudioPaths): string;
function RepoDirectoryFor(const RepoId: string; const Paths: TZStudioPaths): string;
function FindPythonExe(const Paths: TZStudioPaths): string;
function ResolveModelscopeCLI(const Paths: TZStudioPaths; const LogFile: string;
  AllowBootstrap: Boolean; BootstrapBase, BootstrapSpan: Integer; out Cli, Log: string): Boolean;
function PreparePythonEnvironment(const RepoPath: string; const Paths: TZStudioPaths;
  const LogFile: string; BasePercent, SpanPercent: Integer; out Log: string): Boolean;
function ProbePipMirrors(const LogFile: string): TPipMirrorProbeArray;
function BuildPipMirrorOrder(const Preferred, LogFile: string; out OrderedUrls: TStringList;
  out Log: string): Boolean;
function ResolvePipMirror(const Preferred, LogFile: string;
  out Choice, MirrorName, IndexUrl, Log: string): Boolean;
function HasBuildConfig(const RepoPath: string): Boolean;
function EnsureRepoDownloaded(const RepoId, RepoUrl, GiteeUrl: string; const Paths: TZStudioPaths;
  Force: Boolean; const LogFile: string; out RepoPath: string; out Log: string): Boolean;
function DownloadModel(const ModelId, IncludePattern: string; const Paths: TZStudioPaths;
  const LogFile: string; out ModelPath: string; out Log: string): Boolean;
function DownloadModelRange(const ModelId, IncludePattern: string; const Paths: TZStudioPaths;
  const LogFile: string; BasePercent, SpanPercent: Integer; Force: Boolean;
  out ModelPath: string; out Log: string): Boolean;
function BuildRepo(const RepoPath: string; const Paths: TZStudioPaths; const LogFile: string;
  out Log: string): Boolean;
function EnsureDemoAndLaunch(const DemoId, RepoId, RepoUrl, GiteeUrl, ExeRel, ExeName, ModelId: string;
  const Paths: TZStudioPaths; AllowBuild: Boolean; const LogFile: string; out Outcome: TJobOutcome): Boolean;
function DownloadAssetWithFallback(const Channels: TZDownloadChannels; const DestDir,
  PreferredKey, LogFile: string; BasePercent, SpanPercent: Integer;
  out SavedPath, UsedKey, Log: string): Boolean;
function DetectTorchVariant(const Requested: string): string;
function PrepareProjectEnv(const ProjectDir, PythonVersion, TorchVariant: string;
  ForcePackages: Boolean; const Paths: TZStudioPaths; const LogFile: string;
  BasePercent, SpanPercent: Integer; out Log: string): Boolean;
function ReadProjectPythonVersion(const ProjectDir: string): string;
function ReadProjectTorchVariant(const ProjectDir, Fallback: string): string;

implementation

const
  MAX_LOG = 20000;

function TailOf(const S: string; MaxLen: Integer): string;
begin
  if Length(S) <= MaxLen then
    Result := S
  else
    Result := Copy(S, Length(S) - MaxLen + 1, MaxLen);
end;

procedure AppendLog(const LogFile, Line: string);
var
  FS: TFileStream;
  Dir, Text: string;
begin
  if Trim(LogFile) = '' then
    Exit;
  Dir := ExtractFileDir(LogFile);
  if Dir <> '' then
    ForceDirectories(Dir);
  Text := Line;
  if (Text = '') or (Text[Length(Text)] <> #10) then
    Text := Text + LineEnding;
  try
    if FileExists(LogFile) then
      FS := TFileStream.Create(LogFile, fmOpenWrite or fmShareDenyNone)
    else
      FS := TFileStream.Create(LogFile, fmCreate or fmShareDenyNone);
    try
      FS.Seek(0, soEnd);
      if Length(Text) > 0 then
        FS.WriteBuffer(Text[1], Length(Text));
    finally
      FS.Free;
    end;
  except
  end;
end;

function FindExecutableInPath(const FileName: string): string;
var
  PathEnv, Dir, Candidate: string;
  Dirs: TStringList;
  I, J: Integer;
  Exts: array[0..2] of string;
  Names: TStringList;
begin
  Result := '';
  if Trim(FileName) = '' then
    Exit;
  if FileExists(FileName) then
    Exit(ExpandFileName(FileName));
  Names := TStringList.Create;
  try
{$IFDEF MSWINDOWS}
    if ExtractFileExt(FileName) <> '' then
      Names.Add(FileName)
    else
    begin
      Names.Add(FileName + '.exe');
      Names.Add(FileName + '.cmd');
      Names.Add(FileName + '.bat');
      Names.Add(FileName);
    end;
{$ELSE}
    Names.Add(FileName);
{$ENDIF}
    PathEnv := SysUtils.GetEnvironmentVariable('PATH');
    Dirs := TStringList.Create;
    try
      Dirs.Delimiter := PathSeparator;
      Dirs.StrictDelimiter := True;
      Dirs.DelimitedText := PathEnv;
      for I := 0 to Dirs.Count - 1 do
      begin
        Dir := Trim(Dirs[I]);
        if Dir = '' then
          Continue;
        for J := 0 to Names.Count - 1 do
        begin
          Candidate := IncludeTrailingPathDelimiter(Dir) + Names[J];
          if FileExists(Candidate) then
            Exit(Candidate);
        end;
      end;
    finally
      Dirs.Free;
    end;
  finally
    Names.Free;
  end;
end;

function BundledCandidateFor(const DefaultName: string): string;
var
  N, Rel: string;
begin
  Result := '';
  N := LowerCase(ExtractFileName(DefaultName));
  Rel := '';
  if (N = 'git') or (N = 'git.exe') then
    Rel := 'git\cmd\git.exe'
  else if (N = 'curl') or (N = 'curl.exe') then
    Rel := 'curl\bin\curl.exe'
  else if (N = 'python') or (N = 'python.exe') then
    Rel := 'python\python.exe'
  else if (N = 'pmmake') or (N = 'pmmake.exe') then
    Rel := 'pmmake\pmmake.exe'
  else if (N = '7z') or (N = '7z.exe') then
    Rel := '7zip\7z.exe'
  else if (N = 'modelscope') or (N = 'modelscope.exe') then
    Rel := 'python\Scripts\modelscope.exe';
  if Rel <> '' then
    Result := BundledToolPath(Rel);
end;

function FindCommand(const OverridePath, EnvName, DefaultName: string): string;
var
  V: string;
begin
  if Trim(OverridePath) <> '' then
  begin
    if FileExists(OverridePath) then
      Exit(ExpandFileName(OverridePath));
    Result := FindExecutableInPath(OverridePath);
    if Result <> '' then
      Exit;
  end;
  V := Trim(SysUtils.GetEnvironmentVariable(EnvName));
  if V <> '' then
  begin
    if FileExists(V) then
      Exit(ExpandFileName(V));
    Result := FindExecutableInPath(V);
    if Result <> '' then
      Exit;
  end;
  Result := BundledCandidateFor(DefaultName);
  if Result <> '' then
    Exit;
  Result := FindExecutableInPath(DefaultName);
end;

var
  GActiveWorker: TZStudioWorker = nil;
  GStageCode: Integer = 0;
  GStageText: string = '';
  GStageBase: Integer = 0;
  GStageSpan: Integer = 0;
  GRepoPercentStart: Integer = 6;
  GRepoPercentEnd: Integer = 90;
  GScanBuf: string = '';
  GLastReportPercent: Integer = -1;
  GLastReportDetail: string = '';
  GLastReportTick: QWord = 0;

function CleanProgressText(const S: string): string;
var
  I: Integer;
begin
  Result := S;
  if Pos(#27, Result) > 0 then
  begin
    I := 1;
    while I <= Length(Result) do
    begin
      if Result[I] = #27 then
      begin
        Delete(Result, I, 1);
        while (I <= Length(Result)) and not (Result[I] in ['A'..'Z', 'a'..'z']) do
          Delete(Result, I, 1);
        if I <= Length(Result) then
          Delete(Result, I, 1);
      end
      else
        Inc(I);
    end;
  end;
  Result := Trim(StringReplace(Result, #9, ' ', [rfReplaceAll]));
  if Length(Result) > 118 then
    Result := Copy(Result, 1, 115) + '...';
end;

procedure ReportCurrentProgress(Percent: Integer; const Detail: string);
var
  D: string;
  NowTick: QWord;
begin
  if GActiveWorker = nil then
    Exit;
  if Percent < 0 then
    Percent := 0;
  if Percent > 100 then
    Percent := 100;
  D := CleanProgressText(Detail);
  NowTick := GetTickCount64;
  if (Percent = GLastReportPercent) and (D = GLastReportDetail) and (NowTick - GLastReportTick < 400) then
    Exit;
  GLastReportPercent := Percent;
  GLastReportDetail := D;
  GLastReportTick := NowTick;
  try
    GActiveWorker.ReportProgress(GStageCode, Percent, GStageText, D, 0, 0);
  except
  end;
end;

procedure BeginProgressStage(StageCode, BasePercent, SpanPercent: Integer;
  const StageText, Detail: string);
begin
  GStageCode := StageCode;
  GStageText := StageText;
  GStageBase := BasePercent;
  GStageSpan := SpanPercent;
  if GStageSpan < 0 then
    GStageSpan := 0;
  GScanBuf := '';
  GLastReportPercent := -1;
  GLastReportDetail := '';
  GLastReportTick := 0;
  ReportCurrentProgress(BasePercent, Detail);
end;

procedure EmitProgress(Percent: Integer; const Detail: string);
begin
  ReportCurrentProgress(Percent, Detail);
end;

function ProgressCancelled: Boolean;
begin
  Result := False;
  if GActiveWorker = nil then
    Exit;
  try
    Result := GActiveWorker.CancelRequested;
  except
    Result := False;
  end;
end;

procedure ScanProgressText(const Chunk: string);
var
  Combined: string;
  I, Start, P, J, Mapped: Integer;
  Seg, NumText, Detail: string;
  Val: Double;
begin
  if (GActiveWorker = nil) or (Chunk = '') then
    Exit;
  Combined := GScanBuf + Chunk;
  if Length(Combined) > 4096 then
    Combined := Copy(Combined, Length(Combined) - 2047, 2048);
  Start := 1;
  I := 1;
  while I <= Length(Combined) do
  begin
    if Combined[I] in [#10, #13] then
    begin
      Seg := Copy(Combined, Start, I - Start);
      Start := I + 1;
      if (Seg <> '') and (Pos('%', Seg) > 0) then
      begin
        P := Length(Seg);
        while (P > 0) and (Seg[P] <> '%') do
          Dec(P);
        if P > 1 then
        begin
          J := P - 1;
          while (J > 0) and (Seg[J] in ['0'..'9', '.']) do
            Dec(J);
          NumText := Copy(Seg, J + 1, P - J - 1);
          Val := StrToFloatDef(NumText, -1);
          if (Val >= 0) and (Val <= 100) then
          begin
            Mapped := GStageBase + Round(Val / 100 * GStageSpan);
            Detail := CleanProgressText(Seg);
            ReportCurrentProgress(Mapped, Detail);
          end;
        end;
      end;
      if Start > Length(Combined) then
        Break;
    end;
    Inc(I);
  end;
  if Start <= Length(Combined) then
    GScanBuf := Copy(Combined, Start, Length(Combined) - Start + 1)
  else
    GScanBuf := '';
  if Length(GScanBuf) > 240 then
  begin
    Seg := GScanBuf;
    GScanBuf := '';
    if Pos('%', Seg) > 0 then
    begin
      P := Length(Seg);
      while (P > 0) and (Seg[P] <> '%') do
        Dec(P);
      if P > 1 then
      begin
        J := P - 1;
        while (J > 0) and (Seg[J] in ['0'..'9', '.']) do
          Dec(J);
        Val := StrToFloatDef(Copy(Seg, J + 1, P - J - 1), -1);
        if (Val >= 0) and (Val <= 100) then
        begin
          Mapped := GStageBase + Round(Val / 100 * GStageSpan);
          ReportCurrentProgress(Mapped, CleanProgressText(Seg));
        end;
      end;
    end;
  end;
end;

function RunProcessCapture(const ExePath: string; Args: TStrings; const WorkDir: string;
  TimeoutMs: Integer; const LogFile: string; out ExitCode: Integer): string;
var
  Proc: TProcess;
  Buf: array[0..8191] of Char;
  N: Integer;
  OutText, Chunk: string;
  StartTick: DWORD;
  TimedOut, Cancelled: Boolean;
begin
  Result := '';
  ExitCode := -1;
  TimedOut := False;
  Cancelled := False;
  AppendLog(LogFile, '> ' + ExtractFileName(ExePath) + ' ' + StringReplace(Args.Text, LineEnding, ' ', [rfReplaceAll]));
  Proc := TProcess.Create(nil);
  try
    try
      Proc.Executable := ExePath;
      Proc.Parameters.Assign(Args);
      if Trim(WorkDir) <> '' then
        Proc.CurrentDirectory := WorkDir;
      Proc.Options := [poUsePipes, poStderrToOutPut, poNoConsole];
      Proc.Execute;
      StartTick := GetTickCount;
      OutText := '';
      while Proc.Running do
      begin
        while Proc.Output.NumBytesAvailable > 0 do
        begin
          N := Proc.Output.Read(Buf[0], SizeOf(Buf));
          if N <= 0 then
            Break;
          SetString(Chunk, PChar(@Buf[0]), N);
          OutText := TailOf(OutText + Chunk, MAX_LOG);
          AppendLog(LogFile, Chunk);
          ScanProgressText(Chunk);
        end;
        if ProgressCancelled then
        begin
          Cancelled := True;
          AppendLog(LogFile, '! cancelled by user');
          Proc.Terminate(1);
          Break;
        end;
        if (TimeoutMs > 0) and (DWORD(GetTickCount - StartTick) > DWORD(TimeoutMs)) then
        begin
          TimedOut := True;
          AppendLog(LogFile, '! timeout after ' + IntToStr(TimeoutMs div 1000) + ' s');
          Proc.Terminate(1);
          Break;
        end;
        Sleep(40);
      end;
      while Proc.Output.NumBytesAvailable > 0 do
      begin
        N := Proc.Output.Read(Buf[0], SizeOf(Buf));
        if N <= 0 then
          Break;
        SetString(Chunk, PChar(@Buf[0]), N);
        OutText := TailOf(OutText + Chunk, MAX_LOG);
        AppendLog(LogFile, Chunk);
        ScanProgressText(Chunk);
      end;
      if Cancelled then
        ExitCode := 125
      else if TimedOut then
        ExitCode := 124
      else
      begin
        try
          ExitCode := Proc.ExitStatus;
        except
          ExitCode := -1;
        end;
      end;
      Result := OutText;
      AppendLog(LogFile, '! exit=' + IntToStr(ExitCode));
    except
      on E: Exception do
      begin
        Result := E.Message;
        ExitCode := -1;
        AppendLog(LogFile, '! exception: ' + E.Message);
      end;
    end;
  finally
    Proc.Free;
  end;
end;

function DeleteTree(const Path: string): Boolean;
var
  SR: TSearchRec;
  P, Full: string;
begin
  Result := True;
  if not DirectoryExists(Path) then
    Exit(True);
  if FindFirst(IncludeTrailingPathDelimiter(Path) + '*.*', faAnyFile, SR) = 0 then
  begin
    try
      repeat
        if (SR.Name = '.') or (SR.Name = '..') then
          Continue;
        Full := IncludeTrailingPathDelimiter(Path) + SR.Name;
        if (SR.Attr and faDirectory) <> 0 then
        begin
          if (SR.Attr and faSymLink) = 0 then
            DeleteTree(Full);
        end
        else
        begin
          FileSetAttr(Full, faArchive);
          if not DeleteFile(Full) then
            Result := False;
        end;
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
  end;
  {$IFDEF MSWINDOWS}
  FileSetAttr(Path, faDirectory);
  if not RemoveDir(Path) then
    Result := False;
  {$ENDIF}
end;

function RepoWorkingTreeReady(const Dir: string): Boolean;
var
  SR: TSearchRec;
  R: Integer;
begin
  Result := False;
  if (not DirectoryExists(Dir)) or (not DirectoryExists(IncludeTrailingPathDelimiter(Dir) + '.git')) then
    Exit;
  R := FindFirst(IncludeTrailingPathDelimiter(Dir) + '*.*', faAnyFile, SR);
  if R = 0 then
    try
      repeat
        if (SR.Name <> '.') and (SR.Name <> '..') and (not SameText(SR.Name, '.git')) then
          Exit(True);
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
end;

procedure MoveAsideDir(const Dir: string; out MovedTo: string);
var
  T: string;
  N: Integer;
  Tick: QWord;
begin
  MovedTo := '';
  if not DirectoryExists(Dir) then
    Exit;
  DeleteTree(Dir);
  if not DirectoryExists(Dir) then
    Exit;
  Tick := GetTickCount64;
  for N := 0 to 9 do
  begin
    T := Dir + '.stale_' + IntToStr(Tick) + '_' + IntToStr(N);
    if (not DirectoryExists(T)) and (not FileExists(T)) then
    begin
      if RenameFile(Dir, T) then
        MovedTo := T;
      Break;
    end;
  end;
end;

function FindExeRecursive(const Root, FileName: string; Depth: Integer; out Found: string): Boolean;
var
  SR: TSearchRec;
  P, SubFound: string;
begin
  Result := False;
  Found := '';
  if Depth < 0 then
    Exit;
  if FindFirst(IncludeTrailingPathDelimiter(Root) + '*.*', faAnyFile, SR) = 0 then
  begin
    try
      repeat
        if (SR.Name = '.') or (SR.Name = '..') then
          Continue;
        P := IncludeTrailingPathDelimiter(Root) + SR.Name;
        if (SR.Attr and faDirectory) <> 0 then
        begin
          if SameText(SR.Name, '.git') or SameText(SR.Name, 'Temp') or SameText(SR.Name, 'node_modules') or
             SameText(SR.Name, '__pycache__') or SameText(SR.Name, '.vs') then
            Continue;
          if (SR.Attr and faSymLink) = 0 then
            if FindExeRecursive(P, FileName, Depth - 1, SubFound) then
            begin
              Found := SubFound;
              Exit(True);
            end;
        end
        else if SameText(SR.Name, FileName) then
        begin
          Found := P;
          Exit(True);
        end;
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
  end;
end;

function ResolveDemoExe(const ExeRel, ExeName, RepoId: string; const Paths: TZStudioPaths): string;
var
  Candidate, InstalledDir, Found: string;
begin
  Result := '';
  if Trim(Paths.DemoRoot) <> '' then
  begin
    if Trim(ExeRel) <> '' then
    begin
      Candidate := IncludeTrailingPathDelimiter(ExpandFileName(Paths.DemoRoot)) + NormalizeSlashes(ExeRel);
      if FileExists(Candidate) then
        Exit(Candidate);
    end;
    if Trim(ExeName) <> '' then
    begin
      Candidate := IncludeTrailingPathDelimiter(ExpandFileName(Paths.DemoRoot)) + ExeName;
      if FileExists(Candidate) then
        Exit(Candidate);
    end;
  end;
  if (Trim(Paths.InstallRoot) <> '') and (Trim(RepoId) <> '') then
  begin
    InstalledDir := IncludeTrailingPathDelimiter(ExpandFileName(Paths.InstallRoot)) + SafeFileComponent(RepoId);
    if DirectoryExists(InstalledDir) then
    begin
      if Trim(ExeRel) <> '' then
      begin
        Candidate := IncludeTrailingPathDelimiter(InstalledDir) + NormalizeSlashes(ExeRel);
        if FileExists(Candidate) then
          Exit(Candidate);
      end;
      if Trim(ExeName) <> '' then
        if FindExeRecursive(InstalledDir, ExeName, 8, Found) then
          Exit(Found);
    end;
  end;
end;

function RepoDirectoryFor(const RepoId: string; const Paths: TZStudioPaths): string;
begin
  Result := IncludeTrailingPathDelimiter(ExpandFileName(Paths.InstallRoot)) + SafeFileComponent(RepoId);
end;

function RepoHasContent(const Dir: string): Boolean;
var
  SR: TSearchRec;
begin
  Result := False;
  if not DirectoryExists(Dir) then
    Exit;
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*.*', faAnyFile, SR) = 0 then
  begin
    try
      repeat
        if (SR.Name <> '.') and (SR.Name <> '..') then
          Exit(True);
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
  end;
end;

function TryExtractZip(const ZipFile, ExtractDir: string; const LogFile: string; out Log: string; out ExitCode: Integer): Boolean;
var
  SevenExe, TarExe, ShellExe: string;
  Args: TStringList;
  Out: string;
begin
  Result := False;
  Log := '';
  ForceDirectories(ExtractDir);
  SevenExe := FindCommand('', 'ZSTUDIO_7Z', '7z');
  if SevenExe <> '' then
  begin
    Args := TStringList.Create;
    try
      Args.Add('x');
      Args.Add('-y');
      Args.Add('-o' + ExtractDir);
      Args.Add(ZipFile);
      Out := RunProcessCapture(SevenExe, Args, ExtractDir, 180000, LogFile, ExitCode);
      Log := Log + Out;
      if ExitCode = 0 then
        Exit(True);
    finally
      Args.Free;
    end;
  end;
  TarExe := FindCommand('', 'ZSTUDIO_TAR', 'tar');
  if TarExe <> '' then
  begin
    Args := TStringList.Create;
    try
      Args.Add('-xf');
      Args.Add(ZipFile);
      Args.Add('-C');
      Args.Add(ExtractDir);
      Out := RunProcessCapture(TarExe, Args, ExtractDir, 180000, LogFile, ExitCode);
      Log := Log + Out;
      if ExitCode = 0 then
        Exit(True);
    finally
      Args.Free;
    end;
  end;
{$IFDEF MSWINDOWS}
  ShellExe := FindExecutableInPath('powershell.exe');
  if ShellExe <> '' then
  begin
    Args := TStringList.Create;
    try
      Args.Add('-NoProfile');
      Args.Add('-Command');
      Args.Add('Expand-Archive -LiteralPath ''' + ZipFile + ''' -DestinationPath ''' + ExtractDir + ''' -Force');
      Out := RunProcessCapture(ShellExe, Args, ExtractDir, 180000, LogFile, ExitCode);
      Log := Log + Out;
      Result := ExitCode = 0;
    finally
      Args.Free;
    end;
  end;
{$ENDIF}
end;

function FindSingleSubDir(const Dir: string): string;
var
  SR: TSearchRec;
  Cnt: Integer;
  LastDir: string;
begin
  Result := '';
  Cnt := 0;
  LastDir := '';
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*.*', faAnyFile, SR) = 0 then
  begin
    try
      repeat
        if (SR.Name = '.') or (SR.Name = '..') then
          Continue;
        if (SR.Attr and faDirectory) <> 0 then
        begin
          Inc(Cnt);
          LastDir := IncludeTrailingPathDelimiter(Dir) + SR.Name;
        end
        else
          Exit('');
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
  end;
  if Cnt = 1 then
    Result := LastDir;
end;

function TryZipDownload(const Url, Dest, LogFile: string; out Log: string): Boolean;
var
  CurlExe, ZipFile, ExtractDir, SubDir, CopyErr, FullUrl, Stale: string;
  Args: TStringList;
  ExitCode: Integer;
  Out, TryLog: string;
  Ext: string;
begin
  Result := False;
  Log := '';
  CurlExe := FindCommand('', 'ZSTUDIO_CURL', 'curl');
  if CurlExe = '' then
  begin
    Log := 'curl not found';
    Exit;
  end;
  ZipFile := IncludeTrailingPathDelimiter(ExtractFileDir(Dest)) + '.zstudio_' + Fnv1aHex(Url) + '.zip';
  ExtractDir := IncludeTrailingPathDelimiter(ExtractFileDir(Dest)) + '.zstudio_extract_' + Fnv1aHex(Url);
  ForceDirectories(ExtractFileDir(Dest));
  if FileExists(ZipFile) then
  begin
    FileSetAttr(ZipFile, faArchive);
    DeleteFile(ZipFile);
  end;
  if DirectoryExists(ExtractDir) then
    DeleteTree(ExtractDir);
  Args := TStringList.Create;
  try
    Args.Add('-L');
    Args.Add('--fail');
    if GActiveWorker <> nil then
      Args.Add('--progress-bar')
    else
      Args.Add('--silent');
    Args.Add('--show-error');
    Args.Add('--connect-timeout');
    Args.Add('12');
    Args.Add('--max-time');
    Args.Add('300');
    Args.Add('-o');
    Args.Add(ZipFile);
    Args.Add(Url);
    Out := RunProcessCapture(CurlExe, Args, ExtractFileDir(Dest), 320000, LogFile, ExitCode);
    Log := Log + Out;
    if ExitCode = 125 then
      Exit(False);
    if (ExitCode <> 0) or (not FileExists(ZipFile)) or (FileUtil.FileSize(ZipFile) < 128) then
      Exit(False);
    if not TryExtractZip(ZipFile, ExtractDir, LogFile, TryLog, ExitCode) then
    begin
      Log := Log + TryLog;
      Exit(False);
    end;
    Log := Log + TryLog;
    SubDir := FindSingleSubDir(ExtractDir);
    if SubDir = '' then
      SubDir := ExtractDir;
    if DirectoryExists(Dest) then
      DeleteTree(Dest);
    if DirectoryExists(Dest) then
    begin
      DeleteTree(Dest);
      if DirectoryExists(Dest) then
        MoveAsideDir(Dest, Stale);
    end;
    if not CopyTree(SubDir, Dest, CopyErr) then
    begin
      Log := Log + ' copy failed: ' + CopyErr;
      Exit(False);
    end;
    Result := RepoHasContent(Dest);
  finally
    Args.Free;
    if FileExists(ZipFile) then
      DeleteFile(ZipFile);
    if DirectoryExists(ExtractDir) then
      DeleteTree(ExtractDir);
  end;
end;

function RepoSourceLabel(const Url: string): string;
var
  L: string;
begin
  L := LowerCase(Trim(Url));
  if Pos('gitee.com', L) > 0 then
    Result := 'Gitee'
  else if Pos('github.com', L) > 0 then
    Result := 'GitHub'
  else if Pos('zpascal.net', L) > 0 then
    Result := 'zpascal 站内镜像'
  else
    Result := '远程源';
end;

procedure AddArchiveUrls(List: TStringList; const RawUrl: string; IsGitee: Boolean);
var
  Base: string;
begin
  Base := Trim(RawUrl);
  if Base = '' then
    Exit;
  if LowerCase(Copy(Base, Length(Base) - 3, 4)) = '.zip' then
  begin
    List.Add(Base);
    Exit;
  end;
  if IsGitee then
  begin
    while (Length(Base) > 0) and (Base[Length(Base)] = '/') do
      Delete(Base, Length(Base), 1);
    if Pos('/repository/archive/', Base) = 0 then
    begin
      List.Add(Base + '/repository/archive/main.zip');
      List.Add(Base + '/repository/archive/master.zip');
    end
    else
      List.Add(Base);
  end
  else
  begin
    Base := StringReplace(Base, '.git', '', [rfReplaceAll]);
    while (Length(Base) > 0) and (Base[Length(Base)] = '/') do
      Delete(Base, Length(Base), 1);
    if Pos('/archive/', Base) = 0 then
    begin
      List.Add(Base + '/archive/refs/heads/main.zip');
      List.Add(Base + '/archive/refs/heads/master.zip');
    end
    else
      List.Add(Base);
  end;
end;

function EnsureRepoDownloaded(const RepoId, RepoUrl, GiteeUrl: string; const Paths: TZStudioPaths;
  Force: Boolean; const LogFile: string; out RepoPath: string; out Log: string): Boolean;
var
  Dest, GitExe, Out, TryLog, Stale, SiteBase, SiteUrl: string;
  Args: TStringList;
  ExitCode, I: Integer;
  Urls, GitUrls: TStringList;
  Url, Src: string;
  PreferGitee, PreferSite: Boolean;
begin
  Result := False;
  Log := '';
  RepoPath := RepoDirectoryFor(RepoId, Paths);
  Dest := RepoPath;
  if RepoWorkingTreeReady(Dest) and (not Force) then
  begin
    Log := '仓库已在本机：' + RepoId;
    EmitProgress(GRepoPercentEnd, '仓库已在本机：' + RepoId);
    AppendLog(LogFile, Log);
    Result := True;
    Exit;
  end;
  BeginProgressStage(1, GRepoPercentStart, Max(1, GRepoPercentEnd - GRepoPercentStart - 2),
    '下载仓库', '准备获取仓库 ' + RepoId);
  ForceDirectories(Dest);

  PreferGitee := SameText(GDownloadSource, 'gitee');
  PreferSite := SameText(GDownloadSource, 'zpascal') or SameText(GDownloadSource, 'site');
  SiteBase := Trim(GOptions.SiteBase);
  if SiteBase = '' then
    SiteBase := DefaultSiteBase;
  while (Length(SiteBase) > 0) and (SiteBase[Length(SiteBase)] = '/') do
    Delete(SiteBase, Length(SiteBase), 1);
  SiteUrl := SiteBase + '/download/' + RepoId + '.zip';
  GitUrls := TStringList.Create;
  try
    if PreferGitee then
    begin
      if Trim(GiteeUrl) <> '' then GitUrls.Add(Trim(GiteeUrl));
      if Trim(RepoUrl) <> '' then GitUrls.Add(Trim(RepoUrl));
    end
    else
    begin
      if Trim(RepoUrl) <> '' then GitUrls.Add(Trim(RepoUrl));
      if Trim(GiteeUrl) <> '' then GitUrls.Add(Trim(GiteeUrl));
    end;

    GitExe := FindCommand('', 'ZSTUDIO_GIT', 'git');
    if GitExe <> '' then
    begin
      Args := TStringList.Create;
      try
        if RepoWorkingTreeReady(Dest) then
        begin
          for I := 0 to GitUrls.Count - 1 do
          begin
            Url := GitUrls[I];
            Src := RepoSourceLabel(Url);
            Args.Clear;
            Args.Add('-C'); Args.Add(Dest);
            Args.Add('remote'); Args.Add('set-url'); Args.Add('origin'); Args.Add(Url);
            RunProcessCapture(GitExe, Args, Dest, 30000, LogFile, ExitCode);
            Args.Clear;
            Args.Add('-C'); Args.Add(Dest);
            Args.Add('pull');
            Args.Add('--ff-only');
            BeginProgressStage(1, GRepoPercentStart, Max(1, GRepoPercentEnd - GRepoPercentStart - 2),
              '更新仓库', Src + ' · git pull --ff-only  ' + RepoId);
            Out := RunProcessCapture(GitExe, Args, Dest, 300000, LogFile, ExitCode);
            Log := Log + Out;
            if ExitCode = 125 then
              Exit;
            if ExitCode = 0 then
            begin
              EmitProgress(GRepoPercentEnd, Src + ' · 仓库文件校验通过：' + RepoId);
              Result := True;
              Exit;
            end;
            AppendLog(LogFile, Src + ' pull failed, trying next source');
          end;
        end
        else
        begin
          for I := 0 to GitUrls.Count - 1 do
          begin
            Url := GitUrls[I];
            Src := RepoSourceLabel(Url);
            if RepoHasContent(Dest) then
            begin
              DeleteTree(Dest);
              if RepoHasContent(Dest) then
                MoveAsideDir(Dest, Stale);
            end;
            ForceDirectories(ExtractFileDir(Dest));
            Args.Clear;
            Args.Add('clone');
            Args.Add('--depth');
            Args.Add('1');
            Args.Add('--progress');
            Args.Add(Url);
            Args.Add(Dest);
            BeginProgressStage(1, GRepoPercentStart, Max(1, GRepoPercentEnd - GRepoPercentStart - 2),
              '下载仓库', Src + ' · git clone --depth 1  ' + RepoId);
            Out := RunProcessCapture(GitExe, Args, ExtractFileDir(Dest), 300000, LogFile, ExitCode);
            Log := Log + Out;
            if ExitCode = 125 then
              Exit;
            if (ExitCode = 0) and RepoHasContent(Dest) then
            begin
              EmitProgress(GRepoPercentEnd, Src + ' · 仓库文件校验通过：' + RepoId);
              Result := True;
              Exit;
            end;
            if DirectoryExists(Dest) then
            begin
              DeleteTree(Dest);
              if RepoHasContent(Dest) then
                MoveAsideDir(Dest, Stale);
            end;
            AppendLog(LogFile, Src + ' git clone failed, trying next source');
          end;
        end;
      finally
        Args.Free;
      end;
    end
    else
      AppendLog(LogFile, 'git not found; trying archive fallback');

    Urls := TStringList.Create;
    try
      if PreferGitee then
      begin
        AddArchiveUrls(Urls, GiteeUrl, True);
        AddArchiveUrls(Urls, SiteUrl, False);
        AddArchiveUrls(Urls, RepoUrl, False);
      end
      else if PreferSite then
      begin
        AddArchiveUrls(Urls, SiteUrl, False);
        AddArchiveUrls(Urls, GiteeUrl, True);
        AddArchiveUrls(Urls, RepoUrl, False);
      end
      else
      begin
        AddArchiveUrls(Urls, RepoUrl, False);
        AddArchiveUrls(Urls, GiteeUrl, True);
        AddArchiveUrls(Urls, SiteUrl, False);
      end;
      for I := 0 to Urls.Count - 1 do
      begin
        Url := Urls[I];
        Src := RepoSourceLabel(Url);
        AppendLog(LogFile, Src + ' archive fallback: ' + Url);
        BeginProgressStage(1, GRepoPercentStart, Max(1, GRepoPercentEnd - GRepoPercentStart - 2),
          '下载仓库', Src + ' · ZIP 镜像：' + Url);
        if TryZipDownload(Url, Dest, LogFile, TryLog) then
        begin
          Log := Log + TryLog;
          EmitProgress(GRepoPercentEnd, Src + ' · 仓库文件校验通过：' + RepoId);
          Result := True;
          Exit;
        end;
        Log := Log + TryLog;
        if ProgressCancelled then
          Exit;
      end;
    finally
      Urls.Free;
    end;
  finally
    GitUrls.Free;
  end;
  Log := TailOf(Log, MAX_LOG);
  if Log = '' then
    Log := '仓库下载失败：' + RepoId;
end;

function DownloadAssetWithFallback(const Channels: TZDownloadChannels; const DestDir,
  PreferredKey, LogFile: string; BasePercent, SpanPercent: Integer;
  out SavedPath, UsedKey, Log: string): Boolean;
var
  Order: TZDownloadChannels;
  CurlExe, FileName, FinalPath, PartPath, OutText, Src, DstDir: string;
  Args: TStringList;
  I, Code, Span: Integer;
begin
  Result := False;
  SavedPath := '';
  UsedKey := '';
  Log := '';
  Order := ReorderChannels(Channels, PreferredKey);
  if Length(Order) = 0 then
  begin
    Log := '没有可用的下载通道';
    Exit;
  end;
  DstDir := ExcludeTrailingPathDelimiter(Trim(DestDir));
  if DstDir = '' then
    DstDir := IncludeTrailingPathDelimiter(LocalAppDir) + 'deps';
  DstDir := ExpandFileName(DstDir);
  ForceDirectories(DstDir);
  FileName := SafeFileComponent(GuessFileNameFromUrl(Order[0].Url));
  if Trim(FileName) = '' then
    FileName := 'dependency.bin';
  FinalPath := IncludeTrailingPathDelimiter(DstDir) + FileName;
  PartPath := FinalPath + '.part';
  CurlExe := FindCommand('', 'ZSTUDIO_CURL', 'curl');
  if CurlExe = '' then
  begin
    Log := 'curl not found; cannot download ' + FileName;
    AppendLog(LogFile, Log);
    Exit;
  end;
  Span := Max(1, SpanPercent div Length(Order));
  Args := TStringList.Create;
  try
    for I := 0 to High(Order) do
    begin
      if ProgressCancelled then
      begin
        Log := '已取消：下载 ' + FileName;
        Exit;
      end;
      Src := Order[I].Caption + ' (' + Order[I].Key + ')';
      BeginProgressStage(11, Min(95, BasePercent + I * Span), Span, '下载依赖库',
        '源 ' + IntToStr(I + 1) + '/' + IntToStr(Length(Order)) + ' · ' + Src + ' · ' + FileName);
      AppendLog(LogFile, 'download [' + IntToStr(I + 1) + '/' + IntToStr(Length(Order)) + '] ' +
        Order[I].Key + ' ' + Order[I].Url);
      if FileExists(PartPath) then
      begin
        FileSetAttr(PartPath, faArchive);
        DeleteFile(PartPath);
      end;
      Args.Clear;
      Args.Add('-L');
      Args.Add('--fail');
      Args.Add('--show-error');
      Args.Add('--progress-bar');
      Args.Add('--connect-timeout');
      Args.Add('15');
      Args.Add('--retry');
      Args.Add('1');
      Args.Add('--max-time');
      Args.Add('3600');
      Args.Add('-o');
      Args.Add(PartPath);
      Args.Add(Order[I].Url);
      OutText := RunProcessCapture(CurlExe, Args, DstDir, 3700000, LogFile, Code);
      Log := TailOf(Log + LineEnding + OutText, MAX_LOG);
      if Code = 125 then
      begin
        Log := '已取消：下载 ' + FileName;
        Exit;
      end;
      if (Code = 0) and FileExists(PartPath) and (FileUtil.FileSize(PartPath) > 0) then
      begin
        if FileExists(FinalPath) then
        begin
          FileSetAttr(FinalPath, faArchive);
          DeleteFile(FinalPath);
        end;
        if RenameFile(PartPath, FinalPath) then
        begin
          SavedPath := FinalPath;
          UsedKey := Order[I].Key;
          EmitProgress(BasePercent + SpanPercent, Src + ' · 已保存：' + FileName);
          AppendLog(LogFile, 'saved ' + FinalPath + ' bytes=' +
            IntToStr(FileUtil.FileSize(FinalPath)) + ' source=' + Order[I].Key);
          Log := '下载完成（' + Src + '）：' + FinalPath + LineEnding + TailOf(OutText, 800);
          Result := True;
          Exit;
        end;
      end;
      AppendLog(LogFile, Src + ' failed exit=' + IntToStr(Code) + '; trying next source');
      EmitProgress(Min(94, BasePercent + I * Span + Max(1, Span div 2)),
        Src + ' 失败，自动切换下一个下载源…');
      if FileExists(PartPath) then
        DeleteFile(PartPath);
    end;
  finally
    Args.Free;
  end;
  Log := TailOf('所有下载源均失败：' + FileName + LineEnding + Log, MAX_LOG);
  AppendLog(LogFile, Log);
end;

function FindPythonExe(const Paths: TZStudioPaths): string;
var
  E: TZStudioEnvInfo;
begin
  E := DetectEnv(Paths);
  Result := E.PythonExe;
end;

function VenvPythonPath(const VenvDir: string): string;
begin
{$IFDEF MSWINDOWS}
  Result := IncludeTrailingPathDelimiter(VenvDir) + 'Scripts' + PathDelim + 'python.exe';
{$ELSE}
  Result := IncludeTrailingPathDelimiter(VenvDir) + 'bin' + PathDelim + 'python';
{$ENDIF}
end;

function ExistingModelscopeCLI(const Paths: TZStudioPaths): string;
var
  C: string;
begin
  Result := '';
  C := FindCommand(Paths.ModelscopeExe, 'ZSTUDIO_MODELSCOPE', 'modelscope');
  if (C <> '') and FileExists(C) then
    Exit(C);
  if FileExists(ManagedModelscopeExe) then
    Exit(ManagedModelscopeExe);
end;

function ResolveCurlExe: string;
begin
  Result := BundledToolPath('curl\bin\curl.exe');
  if (Result = '') or (not FileExists(Result)) then
    Result := FindCommand('', 'ZSTUDIO_CURL', 'curl.exe');
  if (Result <> '') and (not FileExists(Result)) then
    Result := '';
end;

function ParseCurlWriteOutLine(const Line: string; out HttpCode: Integer;
  out SpeedBps, TimeSec: Double): Boolean;
var
  T, A, B, C: string;
  P: Integer;
  FS: TFormatSettings;
begin
  Result := False;
  HttpCode := 0;
  SpeedBps := 0;
  TimeSec := 0;
  T := Trim(Line);
  P := LastDelimiter(' ', T);
  if P <= 1 then
    Exit;
  C := Trim(Copy(T, P + 1, MaxInt));
  T := Trim(Copy(T, 1, P - 1));
  P := LastDelimiter(' ', T);
  if P <= 1 then
    Exit;
  B := Trim(Copy(T, P + 1, MaxInt));
  A := Trim(Copy(T, 1, P - 1));
  if not TryStrToInt(A, HttpCode) then
    Exit;
  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';
  FS.ThousandSeparator := #0;
  try
    SpeedBps := StrToFloat(B, FS);
    TimeSec := StrToFloat(C, FS);
    Result := True;
  except
    Result := False;
  end;
end;

function ParseCurlWriteOut(const Text: string; out HttpCode: Integer;
  out SpeedBps, TimeSec: Double): Boolean;
var
  Lines: TStringList;
  I: Integer;
begin
  Result := False;
  HttpCode := 0;
  SpeedBps := 0;
  TimeSec := 0;
  Lines := TStringList.Create;
  try
    Lines.Text := Text;
    for I := Lines.Count - 1 downto 0 do
      if ParseCurlWriteOutLine(Lines[I], HttpCode, SpeedBps, TimeSec) then
      begin
        Result := True;
        Exit;
      end;
  finally
    Lines.Free;
  end;
end;

function ProbeTempDir: string;
begin
  Result := Trim(GetEnvironmentVariable('TEMP'));
  if Result = '' then
    Result := Trim(GetEnvironmentVariable('TMP'));
  if Result = '' then
    Result := GetCurrentDir;
  Result := IncludeTrailingPathDelimiter(Result);
end;

function FileSizeOfPath(const FileName: string): Int64;
var
  FS: TFileStream;
begin
  Result := 0;
  if not FileExists(FileName) then
    Exit;
  try
    FS := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
    try
      Result := FS.Size;
    finally
      FS.Free;
    end;
  except
    Result := 0;
  end;
end;

function ParseLastHttpCodeFromFile(const FileName: string): Integer;
var
  Lines: TStringList;
  I, P: Integer;
  Line: string;
begin
  Result := 0;
  if not FileExists(FileName) then
    Exit;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
      if Copy(Lines[I], 1, 5) = 'HTTP/' then
      begin
        Line := Lines[I];
        P := Pos(' ', Line);
        if P > 0 then
          Result := StrToIntDef(Trim(Copy(Line, P + 1, 3)), 0);
      end;
  finally
    Lines.Free;
  end;
end;

function ProbePipMirrors(const LogFile: string): TPipMirrorProbeArray;
var
  I, Code, HttpCode: Integer;
  Curl, NullDev, HeaderFile, BodyFile: string;
  Args: TStringList;
  OutText, Note: string;
  SpeedBps, TimeSec, Elapsed: Double;
  SizeBytes: Int64;
  StartTick: QWord;
  Parsed: Boolean;
begin
  SetLength(Result, PIP_MIRROR_COUNT);
  Curl := ResolveCurlExe;
{$IFDEF MSWINDOWS}
  NullDev := 'NUL';
{$ELSE}
  NullDev := '/dev/null';
{$ENDIF}
  for I := 0 to PIP_MIRROR_COUNT - 1 do
  begin
    Result[I].Key := PIP_MIRROR_KEYS[I];
    Result[I].Name := PIP_MIRROR_NAMES[I];
    Result[I].IndexUrl := PIP_MIRROR_INDEX_URLS[I];
    if (Result[I].IndexUrl <> '') and (Result[I].IndexUrl[Length(Result[I].IndexUrl)] = '/') then
      Result[I].TestUrl := Result[I].IndexUrl + 'pip/'
    else
      Result[I].TestUrl := Result[I].IndexUrl + '/pip/';
    Result[I].HttpCode := 0;
    Result[I].SpeedBps := 0;
    Result[I].TimeSec := 0;
    Result[I].Ok := False;
    if Curl = '' then
    begin
      Result[I].Note := '未找到 curl，跳过测速';
      Continue;
    end;
    Args := TStringList.Create;
    try
      Args.Add('-L');
      Args.Add('-sS');
      Args.Add('--connect-timeout');
      Args.Add('3');
      Args.Add('--max-time');
      Args.Add('6');
      Args.Add('-o');
      Args.Add(NullDev);
      Args.Add('--write-out');
      Args.Add('%{http_code} %{speed_download} %{time_total}');
      Args.Add(Result[I].TestUrl);
      OutText := RunProcessCapture(Curl, Args, '', 9000, LogFile, Code);
    finally
      Args.Free;
    end;
    Parsed := ParseCurlWriteOut(OutText, HttpCode, SpeedBps, TimeSec);
    { Some curl builds fail at write-out with exit 43 on specific mirrors even
      though the GET succeeds. Re-probe that mirror without --write-out and
      measure the downloaded body plus the last HTTP status line instead. }
    if Code = 43 then
    begin
      HeaderFile := ProbeTempDir + 'zstudio_pip_probe_' + IntToStr(GetTickCount64) + '.hdr';
      BodyFile := ProbeTempDir + 'zstudio_pip_probe_' + IntToStr(GetTickCount64) + '.body';
      DeleteFile(HeaderFile);
      DeleteFile(BodyFile);
      Args := TStringList.Create;
      try
        Args.Add('-L');
        Args.Add('-sS');
        Args.Add('--connect-timeout');
        Args.Add('3');
        Args.Add('--max-time');
        Args.Add('6');
        Args.Add('-D');
        Args.Add(HeaderFile);
        Args.Add('-o');
        Args.Add(BodyFile);
        Args.Add(Result[I].TestUrl);
        StartTick := GetTickCount64;
        OutText := RunProcessCapture(Curl, Args, '', 9000, LogFile, Code);
        Elapsed := (GetTickCount64 - StartTick) / 1000.0;
      finally
        Args.Free;
      end;
      HttpCode := ParseLastHttpCodeFromFile(HeaderFile);
      SizeBytes := FileSizeOfPath(BodyFile);
      DeleteFile(HeaderFile);
      DeleteFile(BodyFile);
      if (Code = 0) and (HttpCode >= 200) and (HttpCode < 400) and (SizeBytes > 0) then
      begin
        if Elapsed < 0.001 then
          Elapsed := 0.001;
        SpeedBps := SizeBytes / Elapsed;
        TimeSec := Elapsed;
        Parsed := True;
      end
      else
        Parsed := False;
    end;
    Result[I].HttpCode := HttpCode;
    Result[I].SpeedBps := SpeedBps;
    Result[I].TimeSec := TimeSec;
    if Parsed and (Code = 0) and (HttpCode >= 200) and (HttpCode < 400) and (SpeedBps > 0) then
    begin
      Result[I].Ok := True;
      Note := Format('HTTP %d · %.2f MB/s · %.2f s',
        [HttpCode, SpeedBps / 1048576.0, TimeSec]);
    end
    else
    begin
      Result[I].Ok := False;
      if Parsed then
        Note := Format('HTTP %d · 不可用或超时（curl exit=%d）', [HttpCode, Code])
      else
        Note := Format('测速失败（curl exit=%d）', [Code]);
    end;
    Result[I].Note := Note;
    AppendLog(LogFile, '[pip-mirror] ' + Result[I].Name + ' (' + Result[I].Key + '): ' + Note);
  end;
end;

function BuildPipMirrorOrder(const Preferred, LogFile: string; out OrderedUrls: TStringList;
  out Log: string): Boolean;
var
  Pref, ExplicitUrl, PickUrl, PickName, Summary: string;
  Probes: TPipMirrorProbeArray;
  Used: array[0..PIP_MIRROR_COUNT - 1] of Boolean;
  I, J, BestIdx: Integer;
  BestSpeed: Double;
begin
  Result := False;
  Log := '';
  OrderedUrls.Clear;
  Pref := Trim(Preferred);
  if Pref = '' then
    Pref := Trim(GPipMirrorChoice);
  if Pref = '' then
    Pref := LoadPipMirrorPreference;
  Pref := NormalizePipMirrorChoice(Pref);
  Probes := ProbePipMirrors(LogFile);
  for I := 0 to PIP_MIRROR_COUNT - 1 do
    Used[I] := False;

  ExplicitUrl := '';
  PickName := '自动测速';
  if Pref <> 'auto' then
  begin
    ExplicitUrl := PipMirrorIndexUrl(Pref);
    PickName := PipMirrorDisplayName(Pref);
    if ExplicitUrl <> '' then
    begin
      OrderedUrls.Add(ExplicitUrl);
      for I := 0 to PIP_MIRROR_COUNT - 1 do
        if Probes[I].IndexUrl = ExplicitUrl then
          Used[I] := True;
    end;
  end;

  { auto mode (and fallback after an explicit mirror): choose the measured
    fastest healthy mirror first, then slower healthy mirrors by speed. }
  { Auto mode always prefers healthy domestic mirrors first (fastest first);
    official PyPI is only a last-resort fallback for automatic selection.
    If the user explicitly picked a mirror, that mirror remains first. }
  for I := 0 to PIP_MIRROR_COUNT - 1 do
  begin
    BestIdx := -1;
    BestSpeed := -1;
    for J := 0 to PIP_MIRROR_COUNT - 1 do
      if (not Used[J]) and Probes[J].Ok and (Probes[J].Key <> 'pypi') and
        (Probes[J].SpeedBps > BestSpeed) then
      begin
        BestIdx := J;
        BestSpeed := Probes[J].SpeedBps;
      end;
    if BestIdx >= 0 then
    begin
      Used[BestIdx] := True;
      OrderedUrls.Add(Probes[BestIdx].IndexUrl);
      if (I = 0) and (Pref = 'auto') then
        PickName := Probes[BestIdx].Name;
    end;
  end;
  if Pref <> 'pypi' then
    for J := 0 to PIP_MIRROR_COUNT - 1 do
      if (not Used[J]) and Probes[J].Ok and (Probes[J].Key = 'pypi') then
      begin
        Used[J] := True;
        if (Pref = 'auto') and (OrderedUrls.Count = 0) then
          PickName := Probes[J].Name;
        OrderedUrls.Add(Probes[J].IndexUrl);
      end;

  { even mirrors that failed the tiny probe remain retry candidates: a proxy
    or temporary timeout may not reflect a real pip install. }
  for I := 0 to PIP_MIRROR_COUNT - 1 do
    if not Used[I] then
    begin
      Used[I] := True;
      OrderedUrls.Add(Probes[I].IndexUrl);
    end;

  Result := OrderedUrls.Count > 0;
  Summary := 'Python 依赖镜像：' + PickName + '（偏好=' + Pref + '，共 '
    + IntToStr(OrderedUrls.Count) + ' 个候选）';
  if (OrderedUrls.Count > 1) and (Pref = 'auto') then
    Summary := Summary + '；首选 ' + OrderedUrls[0];
  Log := Summary;
  AppendLog(LogFile, '[pip-mirror] ' + Summary);
end;

function ResolvePipMirror(const Preferred, LogFile: string;
  out Choice, MirrorName, IndexUrl, Log: string): Boolean;
var
  Order: TStringList;
  I: Integer;
  Probe: TPipMirrorProbe;
  Pref: string;
begin
  Choice := '';
  MirrorName := '';
  IndexUrl := '';
  Result := False;
  Order := TStringList.Create;
  try
    Result := BuildPipMirrorOrder(Preferred, LogFile, Order, Log);
    if not Result then
      Exit;
    IndexUrl := Trim(Order[0]);
    Choice := NormalizePipMirrorChoice(IndexUrl);
    MirrorName := PipMirrorDisplayName(Choice);
    Pref := NormalizePipMirrorChoice(Preferred);
    if Pref = 'auto' then
    begin
      { recover the human-readable key of the fastest mirror for telemetry }
      for I := 0 to PIP_MIRROR_COUNT - 1 do
        if PIP_MIRROR_INDEX_URLS[I] = IndexUrl then
        begin
          Probe.Key := PIP_MIRROR_KEYS[I];
          Probe.Name := PIP_MIRROR_NAMES[I];
          Choice := Probe.Key;
          MirrorName := Probe.Name;
          Break;
        end;
    end;
    Log := Log + LineEnding + '已选择镜像：' + MirrorName + ' · ' + IndexUrl;
    AppendLog(LogFile, '[pip-mirror] 已选择 ' + MirrorName + ' -> ' + IndexUrl);
  finally
    Order.Free;
  end;
end;

function RunPipWithMirrors(const VenvPy, WorkDir: string; SpecArgs: TStrings;
  const LogFile, Preferred: string; out OutText, UsedMirror, Log: string;
  const ExtraIndex: string = ''): Integer;
var
  Order: TStringList;
  Args: TStringList;
  I, J, Code: Integer;
  AttemptOut: string;
begin
  OutText := '';
  UsedMirror := '';
  Log := '';
  Code := -1;
  Order := TStringList.Create;
  Args := TStringList.Create;
  try
    BuildPipMirrorOrder(Preferred, LogFile, Order, Log);
    if Order.Count = 0 then
    begin
      OutText := '没有可用的 pip 镜像候选';
      Result := -1;
      Exit;
    end;
    for I := 0 to Order.Count - 1 do
    begin
      Args.Clear;
      Args.Add('-m');
      Args.Add('pip');
      Args.Add('install');
      Args.Add('--disable-pip-version-check');
      Args.Add('--no-input');
      Args.Add('-i');
      Args.Add(Order[I]);
      Args.Add('--timeout');
      Args.Add('20');
      Args.Add('--retries');
      Args.Add('2');
      if Trim(ExtraIndex) <> '' then
      begin
        Args.Add('--extra-index-url');
        Args.Add(Trim(ExtraIndex));
      end;
      if SpecArgs <> nil then
        for J := 0 to SpecArgs.Count - 1 do
          Args.Add(SpecArgs[J]);
      AppendLog(LogFile, '[pip-mirror] 尝试第 ' + IntToStr(I + 1) + '/' +
        IntToStr(Order.Count) + ' 个镜像：' + Order[I]);
      AttemptOut := RunProcessCapture(VenvPy, Args, WorkDir, 1800000, LogFile, Code);
      OutText := TailOf(OutText + LineEnding + AttemptOut, MAX_LOG);
      if Code = 0 then
      begin
        UsedMirror := Order[I];
        Log := Log + LineEnding + Format('pip 安装成功：%s（第 %d/%d 个镜像）',
          [UsedMirror, I + 1, Order.Count]);
        AppendLog(LogFile, '[pip-mirror] ' + Log);
        Result := 0;
        Exit;
      end;
      if Code = 125 then
      begin
        Log := Log + LineEnding + '已取消：安装 Python 依赖';
        Result := 125;
        Exit;
      end;
      Log := Log + LineEnding + Format('镜像 %d/%d 安装失败（exit=%d），自动切换下一个镜像',
        [I + 1, Order.Count, Code]);
      AppendLog(LogFile, '[pip-mirror] 安装失败 exit=' + IntToStr(Code) + '，切换到下一个候选');
    end;
    Result := Code;
  finally
    Args.Free;
    Order.Free;
  end;
end;

function EnsureManagedModelscope(const Paths: TZStudioPaths; const LogFile: string;
  BasePercent, SpanPercent: Integer; out Cli, Log: string): Boolean;
var
  BasePy, VenvDir, VenvPy, OutText, StepLog, UsedMirror, PipLog: string;
  Args, Spec: TStringList;
  Code, StepBase, StepSpan: Integer;
begin
  Result := False;
  Cli := ManagedModelscopeExe;
  Log := '';
  if FileExists(ManagedModelscopeExe) then
  begin
    Log := '托管 ModelScope 环境已就绪：' + ManagedModelscopeExe;
    Exit(True);
  end;
  BasePy := FindPythonExe(Paths);
  if BasePy = '' then
  begin
    Log := '未找到 Python 解释器，无法创建托管 ModelScope 环境。请安装 Python 3.9+ 或在设置中填写 python.exe / 设置 ZSTUDIO_PYTHON。';
    AppendLog(LogFile, Log);
    Exit;
  end;
  VenvDir := ExcludeTrailingPathDelimiter(ManagedModelscopeVenvDir);
  VenvPy := VenvPythonPath(VenvDir);
  ForceDirectories(ManagedToolsDir);
  AppendLog(LogFile, 'Python base: ' + BasePy);
  if not FileExists(VenvPy) then
  begin
    StepSpan := Max(1, SpanPercent div 4);
    StepBase := BasePercent;
    BeginProgressStage(9, StepBase, StepSpan, '准备模型环境', '正在创建 ModelScope 独立 Python 虚拟环境…');
    Args := TStringList.Create;
    try
      Args.Add('-m');
      Args.Add('venv');
      Args.Add(VenvDir);
      OutText := RunProcessCapture(BasePy, Args, ManagedToolsDir, 300000, LogFile, Code);
      AppendLog(LogFile, OutText);
    finally
      Args.Free;
    end;
    if (Code <> 0) or (not FileExists(VenvPy)) then
    begin
      Log := '创建 ModelScope 虚拟环境失败（退出码 ' + IntToStr(Code) + '）：' + LineEnding + TailOf(OutText, 1200);
      AppendLog(LogFile, Log);
      Exit;
    end;
  end;
  StepSpan := SpanPercent - Max(1, SpanPercent div 4);
  if StepSpan < 1 then
    StepSpan := 1;
  StepBase := BasePercent + Max(1, SpanPercent div 4);
  if StepBase > 96 then
    StepBase := 96;
  BeginProgressStage(9, StepBase, StepSpan, '准备模型环境',
    '测速并选择国内 pip 镜像，安装 modelscope（首次可能需要几分钟）…');
  Spec := TStringList.Create;
  try
    Spec.Add('modelscope');
    Code := RunPipWithMirrors(VenvPy, VenvDir, Spec, LogFile, '', OutText, UsedMirror, PipLog);
    AppendLog(LogFile, OutText);
    if Trim(PipLog) <> '' then
      AppendLog(LogFile, PipLog);
  finally
    Spec.Free;
  end;
  if Code = 125 then
  begin
    Log := '已取消：安装 ModelScope 环境';
    Exit;
  end;
  if Code <> 0 then
  begin
    Log := 'pip 安装 modelscope 失败（退出码 ' + IntToStr(Code) + '）：' + LineEnding + TailOf(OutText, 1600);
    AppendLog(LogFile, Log);
    Exit;
  end;
  if not FileExists(ManagedModelscopeExe) then
  begin
    Log := 'modelscope 安装完成，但未找到入口：' + ManagedModelscopeExe + LineEnding + TailOf(OutText, 800);
    AppendLog(LogFile, Log);
    Exit;
  end;
  StepLog := '托管 ModelScope 环境已就绪：' + ManagedModelscopeExe;
  Log := StepLog;
  AppendLog(LogFile, StepLog);
  EmitProgress(StepBase + StepSpan, 'ModelScope 环境已就绪');
  Result := True;
end;

function ResolveModelscopeCLI(const Paths: TZStudioPaths; const LogFile: string;
  AllowBootstrap: Boolean; BootstrapBase, BootstrapSpan: Integer; out Cli, Log: string): Boolean;
begin
  Cli := ExistingModelscopeCLI(Paths);
  Log := '';
  if Cli <> '' then
  begin
    Log := '使用现有 ModelScope CLI：' + Cli;
    AppendLog(LogFile, Log);
    Exit(True);
  end;
  if not AllowBootstrap then
  begin
    Log := '未找到 modelscope 命令。请在设置中填写 modelscope 路径，或运行“准备模型环境”自动安装。';
    AppendLog(LogFile, Log);
    Exit(False);
  end;
  Result := EnsureManagedModelscope(Paths, LogFile, BootstrapBase, BootstrapSpan, Cli, Log);
end;

function IfThenStr(const Cond: Boolean; const A, B: string): string;
begin
  if Cond then
    Result := A
  else
    Result := B;
end;

function ProjectZStudioDir(const ProjectDir: string): string;
begin
  Result := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(ProjectDir)) + '.zstudio';
end;

function ProjectConfigFile(const ProjectDir: string): string;
begin
  Result := ProjectZStudioDir(ProjectDir) + PathDelim + 'env.json';
end;

function ReadProjectEnvField(const ProjectDir, Key: string): string;
var
  Data, FieldData: TJSONData;
  Obj: TJSONObject;
  FileName: string;
begin
  Result := '';
  FileName := ProjectConfigFile(ProjectDir);
  if not FileExists(FileName) then
    Exit;
  try
    Data := GetJSON(ReadRawTextFile(FileName));
    try
      if Data is TJSONObject then
      begin
        Obj := TJSONObject(Data);
        FieldData := Obj.Find(Key);
        if FieldData <> nil then
          Result := Trim(FieldData.AsString);
      end;
    finally
      Data.Free;
    end;
  except
    Result := '';
  end;
end;

function ReadProjectPythonVersion(const ProjectDir: string): string;
begin
  Result := Trim(ReadProjectEnvField(ProjectDir, 'python_version'));
end;

function ReadProjectTorchVariant(const ProjectDir, Fallback: string): string;
var
  V: string;
begin
  V := Trim(ReadProjectEnvField(ProjectDir, 'torch_variant'));
  if V = '' then
    V := Fallback;
  Result := NormalizeTorchVariant(V);
end;

function DetectTorchVariant(const Requested: string): string;
var
  V, Tool, OutText: string;
  Args: TStringList;
  Code: Integer;
begin
  V := NormalizeTorchVariant(Requested);
  if V <> 'auto' then
    Exit(V);
  Tool := FindExecutableInPath('nvidia-smi.exe');
  if Tool <> '' then
  begin
    Args := TStringList.Create;
    try
      Args.Add('-L');
      OutText := RunProcessCapture(Tool, Args, '', 8000, '', Code);
      if (Code = 0) and (Pos('GPU ', OutText) > 0) then
        Exit('cu124');
    finally
      Args.Free;
    end;
  end;
  Result := 'cpu';
end;

procedure AddTorchMirrorCandidates(const Variant: string; List: TStringList);
var
  V: string;
begin
  List.Clear;
  V := NormalizeTorchVariant(Variant);
  if (V = 'cu118') or (V = 'cu121') or (V = 'cu124') then
  begin
    List.Add('https://mirror.sjtu.edu.cn/pytorch-wheels/' + V + '/');
    List.Add('https://mirrors.aliyun.com/pytorch-wheels/' + V + '/');
  end;
end;

function ProbeTorchIndexes(const Variant, LogFile: string; out ChosenUrl, Log: string): Boolean;
var
  Urls: TStringList;
  CurlExe, Url: string;
  Args: TStringList;
  I, Code, Dummy: Integer;
begin
  Result := False;
  ChosenUrl := '';
  Log := '';
  Urls := TStringList.Create;
  Args := TStringList.Create;
  try
    AddTorchMirrorCandidates(Variant, Urls);
    if Urls.Count = 0 then
      Exit(False);
    CurlExe := FindCommand('', 'ZSTUDIO_CURL', 'curl');
    if CurlExe = '' then
    begin
      Log := 'curl not found for PyTorch mirror probe';
      Exit(False);
    end;
    for I := 0 to Urls.Count - 1 do
    begin
      Url := Urls[I];
      Args.Clear;
      Args.Add('-I'); Args.Add('-L'); Args.Add('-sS'); Args.Add('--fail');
      Args.Add('--connect-timeout'); Args.Add('8');
      Args.Add('--max-time'); Args.Add('15');
      Args.Add(Url + 'torch/');
      RunProcessCapture(CurlExe, Args, '', 20000, '', Code);
      AppendLog(LogFile, '[torch-mirror] probe ' + Url + 'torch/ exit=' + IntToStr(Code));
      if Code = 0 then
      begin
        ChosenUrl := Url;
        Log := 'PyTorch 国内镜像可用：' + ChosenUrl;
        AppendLog(LogFile, '[torch-mirror] ' + Log);
        Dummy := 0;
        Result := True;
        Exit;
      end;
    end;
    Log := '未找到可用的 PyTorch CUDA 国内镜像（候选：' + Urls.CommaText + '）';
    AppendLog(LogFile, '[torch-mirror] ' + Log);
  finally
    Args.Free;
    Urls.Free;
  end;
end;

function PythonVersionMatches(const ExePath, Requested: string): Boolean;
var
  Args: TStringList;
  OutText, Req: string;
  Code: Integer;
begin
  Result := False;
  if (Trim(ExePath) = '') or (not FileExists(ExePath)) then
    Exit;
  Req := Trim(Requested);
  if Req = '' then
    Exit(True);
  Args := TStringList.Create;
  try
    Args.Add('--version');
    OutText := RunProcessCapture(ExePath, Args, '', 10000, '', Code);
    if Code = 0 then
      Result := (Pos(Req, OutText) > 0);
  finally
    Args.Free;
  end;
end;

function FindPythonForVersion(const Requested: string; const Paths: TZStudioPaths): string;
var
  Req, PyLauncher, OutText, Candidate, LocalBase, VerNo: string;
  Args: TStringList;
  Lines: TStringList;
  Code, I: Integer;
  Cand: array[0..3] of string;
begin
  Result := '';
  Req := Trim(Requested);
  if Req = '' then
    Exit(FindPythonExe(Paths));
  Cand[0] := Paths.PythonExe;
  Cand[1] := IncludeTrailingPathDelimiter(Paths.ToolsDir) + 'python' + PathDelim + 'python.exe';
  Cand[2] := BundledToolPath('python' + PathDelim + 'python.exe');
  Cand[3] := FindExecutableInPath('python.exe');
  for I := Low(Cand) to High(Cand) do
    if PythonVersionMatches(Cand[I], Req) then
      Exit(Cand[I]);
  PyLauncher := FindExecutableInPath('py.exe');
  if PyLauncher <> '' then
  begin
    Args := TStringList.Create;
    try
      Args.Add('-' + Req);
      Args.Add('-c');
      Args.Add('import sys;print(sys.executable)');
      OutText := RunProcessCapture(PyLauncher, Args, '', 12000, '', Code);
      if Code = 0 then
      begin
        Lines := TStringList.Create;
        try
          Lines.Text := OutText;
          for I := Lines.Count - 1 downto 0 do
            if Trim(Lines[I]) <> '' then
            begin
              Candidate := Trim(Lines[I]);
              if FileExists(Candidate) and PythonVersionMatches(Candidate, Req) then
                Exit(Candidate);
              Break;
            end;
        finally
          Lines.Free;
        end;
      end;
    finally
      Args.Free;
    end;
  end;
  VerNo := StringReplace(Req, '.', '', [rfReplaceAll]);
  LocalBase := SysUtils.GetEnvironmentVariable('LOCALAPPDATA');
  Cand[0] := SysUtils.GetEnvironmentVariable('SystemDrive') + '\Python' + VerNo + PathDelim + 'python.exe';
  Cand[1] := IncludeTrailingPathDelimiter(LocalBase) + 'Programs' + PathDelim + 'Python' +
    PathDelim + 'Python' + VerNo + PathDelim + 'python.exe';
  Cand[2] := SysUtils.GetEnvironmentVariable('SystemDrive') + '\Python' + Req + PathDelim + 'python.exe';
  Cand[3] := IncludeTrailingPathDelimiter(LocalBase) + 'Programs' + PathDelim + 'Python' +
    PathDelim + 'Python' + Req + PathDelim + 'python.exe';
  for I := Low(Cand) to High(Cand) do
    if PythonVersionMatches(Cand[I], Req) then
      Exit(Cand[I]);
  Result := '';
end;

procedure WriteProjectEnvMetadata(const ProjectDir, PythonVersion, BasePy, TorchVariant,
  TorchIndex, VenvDir, UsedMirror, UsedExtraIndex: string);
var
  Obj: TJSONObject;
  StateDir, FileName, CmdFile, ShFile: string;
  Cmd: TStringList;
begin
  StateDir := ProjectZStudioDir(ProjectDir);
  ForceDirectories(StateDir);
  ForceDirectories(StateDir + PathDelim + 'deps');
  FileName := ProjectConfigFile(ProjectDir);
  Obj := TJSONObject.Create;
  try
    Obj.Add('schema', 1);
    Obj.Add('project_dir', StrToU8(ExpandFileName(ProjectDir)));
    Obj.Add('python_version', StrToU8(Trim(PythonVersion)));
    Obj.Add('python_base', StrToU8(Trim(BasePy)));
    Obj.Add('venv', '.venv');
    Obj.Add('torch_variant', StrToU8(NormalizeTorchVariant(TorchVariant)));
    Obj.Add('torch_index', StrToU8(Trim(TorchIndex)));
    Obj.Add('pip_mirror', StrToU8(Trim(UsedMirror)));
    Obj.Add('pip_extra_index', StrToU8(Trim(UsedExtraIndex)));
    Obj.Add('deps_dir', '.zstudio/deps');
    Obj.Add('run_script_windows', 'run-project.cmd');
    Obj.Add('run_script_posix', 'run-project.sh');
    Obj.Add('updated_at', StrToU8(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now)));
    WriteRawTextFile(FileName, U8ToStr(Obj.AsJSON));
  finally
    Obj.Free;
  end;
  CmdFile := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(ProjectDir)) + 'run-project.cmd';
  Cmd := TStringList.Create;
  try
    Cmd.Add('@echo off');
    Cmd.Add('setlocal');
    Cmd.Add('set "ZSTUDIO_PROJECT=%~dp0"');
    Cmd.Add('set "ZSTUDIO_DEPS=%~dp0.zstudio\deps"');
    Cmd.Add('if exist "%~dp0.venv\Scripts\python.exe" (');
    Cmd.Add('  set "PATH=%~dp0.venv\Scripts;%~dp0.zstudio\deps\bin;%PATH%"');
    Cmd.Add('  "%~dp0.venv\Scripts\python.exe" %*');
    Cmd.Add(') else (');
    Cmd.Add('  echo [Z-Studio] Python environment is not ready for this project.');
    Cmd.Add('  echo Run "Prepare project environment" in Z-Studio dependency center.');
    Cmd.Add('  exit /b 1');
    Cmd.Add(')');
    Cmd.SaveToFile(CmdFile);
  finally
    Cmd.Free;
  end;
  ShFile := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(ProjectDir)) + 'run-project.sh';
  Cmd := TStringList.Create;
  try
    Cmd.Add('#!/usr/bin/env sh');
    Cmd.Add('ROOT="$(cd "$(dirname "$0")" && pwd)"');
    Cmd.Add('export ZSTUDIO_PROJECT="$ROOT"');
    Cmd.Add('export ZSTUDIO_DEPS="$ROOT/.zstudio/deps"');
    Cmd.Add('export PATH="$ROOT/.venv/bin:$ROOT/.zstudio/deps/bin:$PATH"');
    Cmd.Add('if [ -x "$ROOT/.venv/bin/python" ]; then');
    Cmd.Add('  exec "$ROOT/.venv/bin/python" "$@"');
    Cmd.Add('fi');
    Cmd.Add('echo "[Z-Studio] Python environment is not ready; run dependency center first."');
    Cmd.Add('exit 1');
    WriteRawTextFile(ShFile, Cmd.Text);
  finally
    Cmd.Free;
  end;
end;

function ResolveTorchPlan(const DesiredVariant, LogFile: string;
  out FinalVariant, ExtraIndex, Log: string): Boolean;
var
  V: string;
begin
  Result := True;
  Log := '';
  ExtraIndex := '';
  V := NormalizeTorchVariant(DesiredVariant);
  if V = 'auto' then
    V := DetectTorchVariant('auto');
  if V = 'cpu' then
  begin
    FinalVariant := 'cpu';
    Exit(True);
  end;
  if not ProbeTorchIndexes(V, LogFile, ExtraIndex, Log) then
  begin
    if NormalizeTorchVariant(DesiredVariant) = 'auto' then
    begin
      FinalVariant := 'cpu';
      ExtraIndex := '';
      Log := Log + LineEnding + 'CUDA 镜像不可用，自动回退到 CPU 版 PyTorch。';
      Result := True;
      Exit;
    end;
    FinalVariant := V;
    Result := False;
    Exit;
  end;
  FinalVariant := V;
end;

function ManifestExistsIn(const Dir: string): Boolean;
begin
  Result := FileExists(IncludeTrailingPathDelimiter(Dir) + 'requirements.txt') or
    FileExists(IncludeTrailingPathDelimiter(Dir) + 'pyproject.toml') or
    FileExists(IncludeTrailingPathDelimiter(Dir) + 'setup.py');
end;

procedure CollectPythonEnvDirs(const RepoPath: string; List: TStringList);
const
  NAMES: array[0..6] of string = ('python', 'server', 'service', 'backend', 'api', 'worker', 'app');
var
  I: Integer;
  Candidate: string;
begin
  List.Clear;
  if ManifestExistsIn(RepoPath) then
  begin
    List.Add(IncludeTrailingPathDelimiter(RepoPath));
    Exit;
  end;
  for I := Low(NAMES) to High(NAMES) do
  begin
    Candidate := IncludeTrailingPathDelimiter(RepoPath) + NAMES[I];
    if DirectoryExists(Candidate) and ManifestExistsIn(Candidate) then
      List.Add(IncludeTrailingPathDelimiter(Candidate));
  end;
end;

function FileContentHash(const FileName: string): string;
var
  T: string;
begin
  try
    T := ReadRawTextFile(FileName);
    Result := Fnv1aHex(T);
  except
    Result := IntToStr(FileUtil.FileSize(FileName));
  end;
end;

function ManifestFingerprint(const Dir: string): string;
var
  D: string;
begin
  D := IncludeTrailingPathDelimiter(Dir);
  Result := '';
  if FileExists(D + 'requirements.txt') then
    Result := Result + 'req=' + FileContentHash(D + 'requirements.txt') + ';';
  if FileExists(D + 'pyproject.toml') then
    Result := Result + 'pyproj=' + FileContentHash(D + 'pyproject.toml') + ';';
  if FileExists(D + 'setup.py') then
    Result := Result + 'setup=' + FileContentHash(D + 'setup.py') + ';';
end;

function InstallProjectPythonEnv(Dir, DesiredPy, DesiredTorch: string;
  ForceTorch: Boolean; const Paths: TZStudioPaths; const LogFile: string;
  SubBase, StepSpan: Integer; out Log: string): Boolean;
var
  VenvDir, VenvPy, BasePy, Fp, Marker, ConfigFp, PlanLog, LogText, Stale: string;
  FinalVariant, ExtraIndex, UsedMirror, PipLog, OutText, ReqFile, ReqText: string;
  Args, Spec: TStringList;
  Code, PipBase, PipSpan, VenvSpan: Integer;
  WantTorch, ReqHasTorch: Boolean;
begin
  Result := False;
  Log := '';
  Dir := ExcludeTrailingPathDelimiter(Dir);
  if not DirectoryExists(Dir) then
  begin
    Log := '项目目录不存在：' + Dir;
    AppendLog(LogFile, Log);
    Exit;
  end;
  if Trim(DesiredTorch) = '' then
    DesiredTorch := 'auto';
  DesiredTorch := NormalizeTorchVariant(DesiredTorch);
  BasePy := FindPythonForVersion(DesiredPy, Paths);
  if BasePy = '' then
  begin
    if Trim(DesiredPy) = '' then
      Log := '未找到 Python 解释器。请安装 Python 3.9+、使用内嵌 tools\python，或在设置中指定 python.exe。'
    else
      Log := '当前项目需要 Python ' + DesiredPy + '，但本机未找到该版本解释器。' + LineEnding +
        '请安装对应版本（Z-Studio 支持 py 启动器自动定位不同版本），或在项目/.zstudio/env.json 中修改 python_version。';
    AppendLog(LogFile, Log);
    Exit;
  end;
  VenvDir := IncludeTrailingPathDelimiter(Dir) + '.venv';
  VenvPy := VenvPythonPath(VenvDir);
  Fp := ManifestFingerprint(Dir);
  ReqFile := IncludeTrailingPathDelimiter(Dir) + 'requirements.txt';
  ReqText := '';
  if FileExists(ReqFile) then
    ReqText := LowerCase(ReadRawTextFile(ReqFile));
  if FileExists(IncludeTrailingPathDelimiter(Dir) + 'pyproject.toml') then
    ReqText := ReqText + LineEnding + LowerCase(ReadRawTextFile(IncludeTrailingPathDelimiter(Dir) + 'pyproject.toml'));
  ReqHasTorch := (Pos('torch', ReqText) > 0);
  WantTorch := ForceTorch or ReqHasTorch;

  FinalVariant := DesiredTorch;
  ExtraIndex := '';
  if WantTorch then
  begin
    if not ResolveTorchPlan(DesiredTorch, LogFile, FinalVariant, ExtraIndex, PlanLog) then
    begin
      Log := PlanLog;
      AppendLog(LogFile, Log);
      Exit;
    end;
    if Trim(PlanLog) <> '' then
      Log := Log + PlanLog + LineEnding;
  end;

  ConfigFp := 'v=2;py=' + Trim(DesiredPy) + ';base=' + LowerCase(BasePy) +
    ';torch=' + FinalVariant + ';extra=' + ExtraIndex + ';force=' + BoolToStr(ForceTorch, True) + ';' + Fp;
  Marker := IncludeTrailingPathDelimiter(VenvDir) + '.zstudio-ready';
  if FileExists(VenvPy) and FileExists(Marker) then
  begin
    try
      if Trim(ReadRawTextFile(Marker)) = ConfigFp then
      begin
        WriteProjectEnvMetadata(Dir, DesiredPy, BasePy, FinalVariant, ExtraIndex, VenvDir, '', ExtraIndex);
        LogText := 'Python 环境已就绪（项目独立隔离，配置未变化）：' + VenvDir;
        AppendLog(LogFile, LogText);
        Log := LogText;
        Exit(True);
      end;
    except
    end;
  end;
  if DirectoryExists(VenvDir) then
  begin
    { Changing Python version or torch backend must not mutate another
      project's or the previous project's environment. Move the old isolated
      venv aside and rebuild it from the requested interpreter. }
    MoveAsideDir(VenvDir, Stale);
    if DirectoryExists(VenvDir) then
      DeleteTree(VenvDir);
  end;

  VenvSpan := Max(1, StepSpan div 4);
  PipBase := SubBase + VenvSpan;
  PipSpan := Max(1, StepSpan - VenvSpan);
  if not FileExists(VenvPy) then
  begin
    BeginProgressStage(7, SubBase, VenvSpan, '准备 Python 环境',
      '为项目创建独立 .venv（Python ' + IfThenStr(Trim(DesiredPy) <> '', DesiredPy, ExtractFileName(BasePy)) + '）：' + ExtractFileName(Dir));
    Args := TStringList.Create;
    try
      Args.Add('-m');
      Args.Add('venv');
      Args.Add(VenvDir);
      OutText := RunProcessCapture(BasePy, Args, Dir, 300000, LogFile, Code);
      AppendLog(LogFile, OutText);
      if (Code = 125) or ProgressCancelled then
      begin
        Log := '已取消：准备 Python 环境';
        Exit(False);
      end;
      if (Code <> 0) or (not FileExists(VenvPy)) then
      begin
        Log := '创建项目独立虚拟环境失败（退出码 ' + IntToStr(Code) + '）：' + Dir + LineEnding +
          TailOf(OutText, 1200);
        AppendLog(LogFile, Log);
        Exit(False);
      end;
    finally
      Args.Free;
    end;
  end;

  UsedMirror := '';
  PipLog := '';
  Args := TStringList.Create;
  Spec := TStringList.Create;
  try
    if WantTorch and (not ReqHasTorch) then
    begin
      BeginProgressStage(7, PipBase, Max(1, PipSpan div 2), '安装 PyTorch',
        '国内镜像安装 PyTorch（' + TorchVariantDisplayName(FinalVariant) + '），大包下载可能持续数分钟…');
      Spec.Clear;
      Spec.Add('torch');
      Spec.Add('torchvision');
      Spec.Add('torchaudio');
      Code := RunPipWithMirrors(VenvPy, Dir, Spec, LogFile, '', OutText, UsedMirror, PipLog, ExtraIndex);
      AppendLog(LogFile, OutText);
      if Trim(PipLog) <> '' then
        AppendLog(LogFile, PipLog);
      if Code = 125 then
      begin
        Log := '已取消：安装 PyTorch';
        Exit(False);
      end;
      if Code <> 0 then
      begin
        Log := 'PyTorch 安装失败（退出码 ' + IntToStr(Code) + '，变体 ' + FinalVariant + '）：' + LineEnding +
          TailOf(OutText, 1600);
        AppendLog(LogFile, Log);
        Exit(False);
      end;
      Log := Log + PipLog + LineEnding;
    end;
    if FileExists(ReqFile) then
    begin
      BeginProgressStage(7, PipBase, PipSpan, '安装 Python 依赖',
        '测速选择国内镜像并安装 requirements.txt（独立 .venv）：' + ExtractFileName(Dir));
      Args.Clear;
      Args.Add('-r');
      Args.Add('requirements.txt');
      Code := RunPipWithMirrors(VenvPy, Dir, Args, LogFile, '', OutText, UsedMirror, PipLog, ExtraIndex);
      AppendLog(LogFile, OutText);
      if Trim(PipLog) <> '' then
        AppendLog(LogFile, PipLog);
      if Code = 125 then
      begin
        Log := '已取消：准备 Python 环境';
        Exit(False);
      end;
      if Code <> 0 then
      begin
        Log := 'pip 安装依赖失败（退出码 ' + IntToStr(Code) + '）：' + Dir + LineEnding +
          PipLog + LineEnding + TailOf(OutText, 1600);
        AppendLog(LogFile, Log);
        Exit(False);
      end;
      Log := Log + PipLog + LineEnding;
    end
    else if ManifestExistsIn(Dir) then
    begin
      BeginProgressStage(7, PipBase, PipSpan, '安装 Python 依赖',
        '测速选择国内镜像并安装项目（独立 .venv）：' + ExtractFileName(Dir));
      Args.Clear;
      Args.Add('-e');
      Args.Add('.');
      Code := RunPipWithMirrors(VenvPy, Dir, Args, LogFile, '', OutText, UsedMirror, PipLog, ExtraIndex);
      if (Code <> 0) and (Code <> 125) then
      begin
        AppendLog(LogFile, 'pip install -e . failed; retrying: pip install .');
        Args.Clear;
        Args.Add('.');
        Code := RunPipWithMirrors(VenvPy, Dir, Args, LogFile, '', OutText, UsedMirror, PipLog, ExtraIndex);
      end;
      AppendLog(LogFile, OutText);
      if Trim(PipLog) <> '' then
        AppendLog(LogFile, PipLog);
      if Code = 125 then
      begin
        Log := '已取消：准备 Python 环境';
        Exit(False);
      end;
      if Code <> 0 then
      begin
        Log := 'pip 安装项目失败（退出码 ' + IntToStr(Code) + '）：' + Dir + LineEnding +
          PipLog + LineEnding + TailOf(OutText, 1600);
        AppendLog(LogFile, Log);
        Exit(False);
      end;
      Log := Log + PipLog + LineEnding;
    end
    else if not WantTorch then
    begin
      BeginProgressStage(7, PipBase, PipSpan, '准备 Python 环境',
        '项目未声明依赖，已创建独立 .venv，可供项目脚本直接使用');
    end;
  finally
    Args.Free;
    Spec.Free;
  end;
  WriteProjectEnvMetadata(Dir, DesiredPy, BasePy, FinalVariant, ExtraIndex, VenvDir, UsedMirror, ExtraIndex);
  WriteRawTextFile(Marker, ConfigFp);
  EmitProgress(SubBase + StepSpan, '项目独立环境已就绪：' + ExtractFileName(Dir));
  LogText := 'Python 环境已就绪（独立 .venv · Python ' + IfThenStr(Trim(DesiredPy) <> '', DesiredPy, '默认') +
    ' · Torch ' + TorchVariantDisplayName(FinalVariant) + '）：' + VenvDir;
  AppendLog(LogFile, LogText);
  Log := Log + LogText + LineEnding;
  Result := True;
end;

function PreparePythonEnvironment(const RepoPath: string; const Paths: TZStudioPaths;
  const LogFile: string; BasePercent, SpanPercent: Integer; out Log: string): Boolean;
var
  Dirs: TStringList;
  I, SubBase, StepSpan: Integer;
  Dir, DesiredPy, DesiredTorch, StepLog: string;
begin
  Result := True;
  Log := '';
  if not DirectoryExists(RepoPath) then
    Exit(True);
  Dirs := TStringList.Create;
  try
    CollectPythonEnvDirs(RepoPath, Dirs);
    if (Dirs.Count = 0) and FileExists(ProjectConfigFile(RepoPath)) and
      (NormalizeTorchVariant(ReadProjectTorchVariant(RepoPath, 'auto')) <> 'auto') then
      Dirs.Add(IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(RepoPath)));
    if Dirs.Count = 0 then
    begin
      Log := '未发现 Python 依赖清单（根目录 requirements.txt / pyproject.toml / setup.py），跳过 Python 环境准备。';
      AppendLog(LogFile, Log);
      Exit(True);
    end;
    for I := 0 to Dirs.Count - 1 do
    begin
      Dir := ExcludeTrailingPathDelimiter(Dirs[I]);
      StepSpan := Max(1, SpanPercent div Dirs.Count);
      SubBase := BasePercent + I * StepSpan;
      if SubBase > 96 then
        SubBase := 96;
      if SubBase + StepSpan > 99 then
        StepSpan := 99 - SubBase;
      if StepSpan < 1 then
        StepSpan := 1;
      DesiredPy := ReadProjectPythonVersion(Dir);
      DesiredTorch := ReadProjectTorchVariant(Dir, GTorchVariant);
      if not InstallProjectPythonEnv(Dir, DesiredPy, DesiredTorch, False, Paths, LogFile,
        SubBase, StepSpan, StepLog) then
      begin
        Log := StepLog;
        Exit(False);
      end;
      if Trim(StepLog) <> '' then
        Log := Log + StepLog + LineEnding;
    end;
    Result := True;
  finally
    Dirs.Free;
  end;
end;

function PrepareProjectEnv(const ProjectDir, PythonVersion, TorchVariant: string;
  ForcePackages: Boolean; const Paths: TZStudioPaths; const LogFile: string;
  BasePercent, SpanPercent: Integer; out Log: string): Boolean;
var
  Dir, OldBase, PyVer, Variant: string;
begin
  Result := False;
  Log := '';
  Dir := ExcludeTrailingPathDelimiter(ExpandFileName(Trim(ProjectDir)));
  if not DirectoryExists(Dir) then
  begin
    Log := '项目目录不存在：' + Dir;
    AppendLog(LogFile, Log);
    Exit;
  end;
  PyVer := Trim(PythonVersion);
  Variant := NormalizeTorchVariant(TorchVariant);
  if Variant = 'auto' then
    Variant := NormalizeTorchVariant(GTorchVariant);
  OldBase := ReadProjectEnvField(Dir, 'python_base');
  WriteProjectEnvMetadata(Dir, PyVer, OldBase, Variant,
    ReadProjectEnvField(Dir, 'torch_index'), IncludeTrailingPathDelimiter(Dir) + '.venv',
    ReadProjectEnvField(Dir, 'pip_mirror'), ReadProjectEnvField(Dir, 'pip_extra_index'));
  Result := InstallProjectPythonEnv(Dir, PyVer, Variant, ForcePackages, Paths, LogFile,
    BasePercent, SpanPercent, Log);
end;

function ShouldSkipBuildDir(const Name: string): Boolean;
begin
  Result := SameText(Name, '.git') or SameText(Name, '.venv') or SameText(Name, 'venv') or
    SameText(Name, 'node_modules') or SameText(Name, '__pycache__') or SameText(Name, '.vs') or
    SameText(Name, 'build') or SameText(Name, 'dist') or SameText(Name, 'third_party') or
    SameText(Name, 'vendor') or SameText(Name, 'external') or SameText(Name, 'deps') or
    SameText(Name, 'Temp') or SameText(Name, 'obj');
end;

function FindBuildFileBelow(const Root, Pattern: string; Depth: Integer; out Found: string): Boolean;
var
  SR: TSearchRec;
  P: string;
begin
  Result := False;
  Found := '';
  if Depth < 0 then
    Exit;
  if FindFirst(IncludeTrailingPathDelimiter(Root) + Pattern, faAnyFile, SR) = 0 then
  begin
    try
      repeat
        if (SR.Name <> '.') and (SR.Name <> '..') and ((SR.Attr and faDirectory) = 0) then
        begin
          Found := IncludeTrailingPathDelimiter(Root) + SR.Name;
          Exit(True);
        end;
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
  end;
  if Depth = 0 then
    Exit;
  if FindFirst(IncludeTrailingPathDelimiter(Root) + '*', faDirectory, SR) = 0 then
  begin
    try
      repeat
        if (SR.Name = '.') or (SR.Name = '..') then
          Continue;
        if (SR.Attr and faDirectory) = 0 then
          Continue;
        if ShouldSkipBuildDir(SR.Name) then
          Continue;
        P := IncludeTrailingPathDelimiter(Root) + SR.Name;
        if FindBuildFileBelow(P, Pattern, Depth - 1, Found) then
          Exit(True);
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
  end;
end;

function FindCMakeSourceDir(const RepoPath: string): string;
const
  NAMES: array[0..4] of string = ('src', 'source', 'cmake', 'app', 'client');
var
  I: Integer;
  Candidate: string;
begin
  Result := '';
  if FileExists(IncludeTrailingPathDelimiter(RepoPath) + 'CMakeLists.txt') then
    Exit(IncludeTrailingPathDelimiter(RepoPath));
  for I := Low(NAMES) to High(NAMES) do
  begin
    Candidate := IncludeTrailingPathDelimiter(RepoPath) + NAMES[I];
    if DirectoryExists(Candidate) and FileExists(IncludeTrailingPathDelimiter(Candidate) + 'CMakeLists.txt') then
      Exit(IncludeTrailingPathDelimiter(Candidate));
  end;
end;

function FindMakefileDir(const RepoPath: string): string;
begin
  if FileExists(IncludeTrailingPathDelimiter(RepoPath) + 'Makefile') or
     FileExists(IncludeTrailingPathDelimiter(RepoPath) + 'GNUmakefile') then
    Result := IncludeTrailingPathDelimiter(RepoPath)
  else
    Result := '';
end;

function HasBuildConfig(const RepoPath: string): Boolean;
var
  Sln: string;
begin
  if not DirectoryExists(RepoPath) then
    Exit(False);
  Result := FileExists(IncludeTrailingPathDelimiter(RepoPath) + 'pmmake.pms') or
    (FindCMakeSourceDir(RepoPath) <> '') or
    (FindMakefileDir(RepoPath) <> '') or
    FindBuildFileBelow(RepoPath, '*.sln', 2, Sln);
end;

function DownloadModelRange(const ModelId, IncludePattern: string; const Paths: TZStudioPaths;
  const LogFile: string; BasePercent, SpanPercent: Integer; Force: Boolean;
  out ModelPath: string; out Log: string): Boolean;
var
  Cli, Out, Owner, Name, Marker: string;
  Args: TStringList;
  ExitCode, CliBase, CliSpan, DownBase, DownSpan: Integer;
begin
  Result := False;
  Log := '';
  Owner := ModelId;
  Name := ModelId;
  ExitCode := Pos('/', ModelId);
  if ExitCode > 0 then
  begin
    Owner := Copy(ModelId, 1, ExitCode - 1);
    Name := Copy(ModelId, ExitCode + 1, MaxInt);
  end;
  ModelPath := IncludeTrailingPathDelimiter(ExpandFileName(Paths.ModelsRoot)) +
    SafeFileComponent(Owner) + PathDelim + SafeFileComponent(Name);
  ForceDirectories(ModelPath);
  Marker := IncludeTrailingPathDelimiter(ModelPath) + '.zstudio-ready';
  if FileExists(Marker) and (not Force) then
  begin
    BeginProgressStage(10, BasePercent, 0, '下载模型', '模型已在本机：' + ModelId);
    EmitProgress(BasePercent + SpanPercent, '模型已在本机，跳过下载：' + ModelId);
    Log := '模型已在本机：' + ModelPath;
    AppendLog(LogFile, Log);
    Result := True;
    Exit;
  end;
  BeginProgressStage(10, BasePercent, 0, '下载模型', '正在准备 ModelScope 下载：' + ModelId);
  CliBase := BasePercent + 2;
  CliSpan := Max(4, SpanPercent div 3);
  if not ResolveModelscopeCLI(Paths, LogFile, True, CliBase, CliSpan, Cli, Out) then
  begin
    Log := Out;
    EmitProgress(CliBase + CliSpan, '模型下载环境准备失败');
    AppendLog(LogFile, Log);
    Exit;
  end;
  DownBase := CliBase + CliSpan;
  DownSpan := Max(6, SpanPercent - (DownBase - BasePercent) - 4);
  Args := TStringList.Create;
  try
    Args.Add('download');
    Args.Add('--model');
    Args.Add(ModelId);
    Args.Add('--local-dir');
    Args.Add(ModelPath);
    if Trim(IncludePattern) <> '' then
    begin
      Args.Add('--include');
      Args.Add(Trim(IncludePattern));
    end;
    BeginProgressStage(10, DownBase, DownSpan, '下载模型', 'ModelScope 开始下载：' + ModelId);
    Out := RunProcessCapture(Cli, Args, ModelPath, 1800000, LogFile, ExitCode);
    Log := TailOf(Out, MAX_LOG);
    Result := ExitCode = 0;
    if Result then
    begin
      EmitProgress(BasePercent + SpanPercent - 2, '校验模型目录：' + ExtractFileName(ModelPath));
      Log := '模型已下载到：' + ModelPath + LineEnding + Log;
      try
        with TStringList.Create do
        try
          Text := 'ready ' + ModelId + LineEnding + FormatDateTime('yyyy-mm-dd hh:nn:ss', Now);
          SaveToFile(Marker);
        finally
          Free;
        end;
      except
      end;
      EmitProgress(BasePercent + SpanPercent, '模型已就绪：' + ModelId);
    end
    else
    begin
      if ExitCode = 125 then
        EmitProgress(DownBase, '下载已取消，已下载的分片会保留以便续传')
      else
        EmitProgress(DownBase, '模型下载失败（退出码 ' + IntToStr(ExitCode) + '）');
      Log := '模型下载失败（退出码 ' + IntToStr(ExitCode) + '）：' + LineEnding + Log;
    end;
  finally
    Args.Free;
  end;
end;

function DownloadModel(const ModelId, IncludePattern: string; const Paths: TZStudioPaths;
  const LogFile: string; out ModelPath: string; out Log: string): Boolean;
begin
  Result := DownloadModelRange(ModelId, IncludePattern, Paths, LogFile, 4, 92, False, ModelPath, Log);
end;

function TryCMakeCandidate(const CMakeExe, SourceDir, BuildDir, Generator, Arch: string;
  const LogFile: string; out Log: string): Boolean;
var
  Args: TStringList;
  OutText, BuildOut: string;
  Code: Integer;
  IsVS: Boolean;
begin
  Result := False;
  Log := '';
  ForceDirectories(BuildDir);
  IsVS := Pos('Visual Studio', Generator) > 0;
  Args := TStringList.Create;
  try
    Args.Add('-S');
    Args.Add(SourceDir);
    Args.Add('-B');
    Args.Add(BuildDir);
    Args.Add('-G');
    Args.Add(Generator);
    if IsVS and (Arch <> '') then
    begin
      Args.Add('-A');
      Args.Add(Arch);
    end;
    if not IsVS then
      Args.Add('-DCMAKE_BUILD_TYPE=Release');
    BeginProgressStage(3, 72, 4, '构建项目', 'CMake 配置（' + Generator + '）…');
    OutText := RunProcessCapture(CMakeExe, Args, SourceDir, 600000, LogFile, Code);
    AppendLog(LogFile, OutText);
    if Code = 125 then
    begin
      Log := '已取消：CMake 构建';
      Exit(False);
    end;
    if Code <> 0 then
    begin
      Log := 'CMake 配置失败（' + Generator + '，退出码 ' + IntToStr(Code) + '）：' + LineEnding +
        TailOf(OutText, 1600);
      Exit(False);
    end;
    Args.Clear;
    Args.Add('--build');
    Args.Add(BuildDir);
    Args.Add('--config');
    Args.Add('Release');
    Args.Add('--parallel');
    BeginProgressStage(3, 79, 15, '构建项目', 'CMake 编译 Release（' + Generator + '）…');
    BuildOut := RunProcessCapture(CMakeExe, Args, SourceDir, 1200000, LogFile, Code);
    AppendLog(LogFile, BuildOut);
    if Code = 125 then
    begin
      Log := '已取消：CMake 构建';
      Exit(False);
    end;
    Result := Code = 0;
    if Result then
    begin
      Log := 'CMake 构建完成（' + Generator + '）';
      EmitProgress(94, Log);
    end
    else
      Log := 'CMake 编译失败（' + Generator + '，退出码 ' + IntToStr(Code) + '）：' + LineEnding +
        TailOf(BuildOut, 1800);
  finally
    Args.Free;
  end;
end;

function BuildWithCMake(const RepoPath, SourceDir: string; const Paths: TZStudioPaths;
  const LogFile: string; out Log: string): Boolean;
var
  E: TZStudioEnvInfo;
  BuildBase, TryLog: string;
begin
  Result := False;
  Log := '';
  E := DetectEnv(Paths);
  if E.CMakeExe = '' then
  begin
    Log := '找到 CMakeLists.txt，但未找到 cmake 命令。请安装 CMake 并加入 PATH。';
    AppendLog(LogFile, Log);
    Exit;
  end;
  BuildBase := IncludeTrailingPathDelimiter(RepoPath) + 'build';
  if E.VSGenerator <> '' then
  begin
    if TryCMakeCandidate(E.CMakeExe, SourceDir, BuildBase + PathDelim + 'zstudio-vs',
      E.VSGenerator, 'x64', LogFile, TryLog) then
    begin
      Log := TryLog;
      Exit(True);
    end;
    Log := Log + TryLog + LineEnding;
    if ProgressCancelled then
      Exit(False);
  end;
  if (E.GppExe <> '') and (E.MakeExe <> '') and
     (Pos('mingw', LowerCase(ExtractFileName(E.MakeExe))) > 0) then
  begin
    if TryCMakeCandidate(E.CMakeExe, SourceDir, BuildBase + PathDelim + 'zstudio-mingw',
      'MinGW Makefiles', '', LogFile, TryLog) then
    begin
      Log := TailOf(Log + TryLog, MAX_LOG);
      Exit(True);
    end;
    Log := Log + TryLog + LineEnding;
    if ProgressCancelled then
      Exit(False);
  end;
  if (E.NinjaExe <> '') and ((E.GppExe <> '') or (E.ClangPpExe <> '')) then
  begin
    if TryCMakeCandidate(E.CMakeExe, SourceDir, BuildBase + PathDelim + 'zstudio-ninja',
      'Ninja', '', LogFile, TryLog) then
    begin
      Log := TailOf(Log + TryLog, MAX_LOG);
      Exit(True);
    end;
    Log := Log + TryLog + LineEnding;
    if ProgressCancelled then
      Exit(False);
  end;
  if Log = '' then
    Log := '找到 CMakeLists.txt，但未检测到可用的 C++ 生成器（Visual Studio / MinGW / Ninja）。';
  Log := TailOf(Log, MAX_LOG);
  AppendLog(LogFile, Log);
end;

function BuildWithMSBuild(const SlnFile: string; const Paths: TZStudioPaths;
  const LogFile: string; out Log: string): Boolean;
var
  E: TZStudioEnvInfo;
  Args: TStringList;
  OutText: string;
  Code: Integer;
begin
  Result := False;
  Log := '';
  E := DetectEnv(Paths);
  if E.MSBuildExe = '' then
  begin
    Log := '发现解决方案，但未找到 MSBuild：' + SlnFile;
    AppendLog(LogFile, Log);
    Exit;
  end;
  Args := TStringList.Create;
  try
    Args.Add(SlnFile);
    Args.Add('/nologo');
    Args.Add('/m');
    Args.Add('/p:Configuration=Release');
    BeginProgressStage(3, 72, 20, '构建项目', 'MSBuild 编译 Release…');
    OutText := RunProcessCapture(E.MSBuildExe, Args, ExtractFileDir(SlnFile), 900000, LogFile, Code);
    AppendLog(LogFile, OutText);
    Result := Code = 0;
    if Result then
    begin
      Log := 'MSBuild 构建完成';
      EmitProgress(94, Log);
    end
    else if Code = 125 then
      Log := '已取消：MSBuild 构建'
    else
      Log := 'MSBuild 构建失败（退出码 ' + IntToStr(Code) + '）：' + LineEnding + TailOf(OutText, 1800);
  finally
    Args.Free;
  end;
end;

function BuildWithMake(const MakeDir: string; const Paths: TZStudioPaths;
  const LogFile: string; out Log: string): Boolean;
var
  E: TZStudioEnvInfo;
  Args: TStringList;
  OutText: string;
  Code: Integer;
begin
  Result := False;
  Log := '';
  E := DetectEnv(Paths);
  if E.MakeExe = '' then
  begin
    Log := '找到 Makefile，但未找到 make / mingw32-make 命令。';
    AppendLog(LogFile, Log);
    Exit;
  end;
  Args := TStringList.Create;
  try
    Args.Add('-j4');
    BeginProgressStage(3, 72, 20, '构建项目', 'make 编译中…');
    OutText := RunProcessCapture(E.MakeExe, Args, MakeDir, 900000, LogFile, Code);
    AppendLog(LogFile, OutText);
    Result := Code = 0;
    if Result then
    begin
      Log := 'make 构建完成';
      EmitProgress(94, Log);
    end
    else if Code = 125 then
      Log := '已取消：make 构建'
    else
      Log := 'make 构建失败（退出码 ' + IntToStr(Code) + '）：' + LineEnding + TailOf(OutText, 1800);
  finally
    Args.Free;
  end;
end;

function BuildRepo(const RepoPath: string; const Paths: TZStudioPaths; const LogFile: string;
  out Log: string): Boolean;
var
  PmExe, OutText, PyLog, TryLog, CmakeDir, SlnFile, MakeDir: string;
  Args: TStringList;
  ExitCode: Integer;
begin
  Result := False;
  Log := '';
  if not PreparePythonEnvironment(RepoPath, Paths, LogFile, 68, 4, PyLog) then
  begin
    Log := PyLog;
    AppendLog(LogFile, Log);
    Exit(False);
  end;
  Log := PyLog;
  if ProgressCancelled then
    Exit(False);
  if FileExists(IncludeTrailingPathDelimiter(RepoPath) + 'pmmake.pms') then
  begin
    PmExe := FindCommand(Paths.PmmakeExe, 'ZSTUDIO_PMMAKE', 'pmmake');
    if PmExe = '' then
    begin
      Log := Log + '未找到 pmmake 命令，无法自动构建。请安装 PascalMake 或设置 pmmake 路径。';
      AppendLog(LogFile, Log);
      Exit(False);
    end;
    Args := TStringList.Create;
    try
      Args.Add('pmmake.pms');
      Args.Add('--build');
      Args.Add('--mode=Release');
      BeginProgressStage(3, 72, 22, '构建项目', 'pmmake Release 正在编译（可能需要几分钟）…');
      OutText := RunProcessCapture(PmExe, Args, RepoPath, 900000, LogFile, ExitCode);
      Result := ExitCode = 0;
      if Result then
      begin
        EmitProgress(95, 'pmmake 构建完成，正在定位可执行文件');
        Log := TailOf(Log + 'pmmake 构建完成。' + LineEnding + OutText, MAX_LOG);
      end
      else if ExitCode = 125 then
        Log := '已取消：pmmake 构建'
      else
        Log := TailOf(Log + 'pmmake 构建失败（退出码 ' + IntToStr(ExitCode) + '）：' + LineEnding + OutText, MAX_LOG);
    finally
      Args.Free;
    end;
    Exit;
  end;
  CmakeDir := FindCMakeSourceDir(RepoPath);
  if CmakeDir <> '' then
  begin
    if BuildWithCMake(RepoPath, CmakeDir, Paths, LogFile, TryLog) then
    begin
      Log := TailOf(Log + TryLog, MAX_LOG);
      Exit(True);
    end;
    Log := TailOf(Log + TryLog, MAX_LOG);
    AppendLog(LogFile, Log);
    Exit(False);
  end;
  SlnFile := '';
  if FindBuildFileBelow(RepoPath, '*.sln', 2, SlnFile) then
  begin
    if BuildWithMSBuild(SlnFile, Paths, LogFile, TryLog) then
    begin
      Log := TailOf(Log + TryLog, MAX_LOG);
      Exit(True);
    end;
    Log := TailOf(Log + TryLog, MAX_LOG);
    AppendLog(LogFile, Log);
    Exit(False);
  end;
  MakeDir := FindMakefileDir(RepoPath);
  if MakeDir <> '' then
  begin
    if BuildWithMake(MakeDir, Paths, LogFile, TryLog) then
    begin
      Log := TailOf(Log + TryLog, MAX_LOG);
      Exit(True);
    end;
    Log := TailOf(Log + TryLog, MAX_LOG);
    AppendLog(LogFile, Log);
    Exit(False);
  end;
  Log := TailOf(Log + '未发现可自动构建的工程文件（pmmake.pms / CMakeLists.txt / .sln / Makefile），跳过构建。', MAX_LOG);
  AppendLog(LogFile, Log);
  Result := True;
end;

function EnsureDemoAndLaunch(const DemoId, RepoId, RepoUrl, GiteeUrl, ExeRel, ExeName, ModelId: string;
  const Paths: TZStudioPaths; AllowBuild: Boolean; const LogFile: string; out Outcome: TJobOutcome): Boolean;
var
  ExePath, RepoPath, Log, BuildLog, PyLog, ErrMsg, ModelPath, ModelLog: string;
  PID, PyBase: Integer;
  PythonPrepared: Boolean;
  HasModel: Boolean;
begin
  Outcome.Success := False;
  Outcome.Message := '';
  Outcome.Path := '';
  Outcome.Log := '';
  Outcome.ExitCode := 0;
  GRepoPercentStart := 6;
  HasModel := Trim(ModelId) <> '';
  if HasModel then
    GRepoPercentEnd := 30
  else
    GRepoPercentEnd := 66;
  BeginProgressStage(0, 3, 0, '检查本机文件', '正在查找可执行文件 ' + ExeName);
  ExePath := ResolveDemoExe(ExeRel, ExeName, RepoId, Paths);
  if ExePath = '' then
  begin
    AppendLog(LogFile, '未在本机找到可执行文件，准备下载仓库：' + RepoId);
    BeginProgressStage(1, GRepoPercentStart, Max(1, GRepoPercentEnd - GRepoPercentStart - 2),
      '下载仓库', '准备获取仓库 ' + RepoId);
    if not EnsureRepoDownloaded(RepoId, RepoUrl, GiteeUrl, Paths, False, LogFile, RepoPath, Log) then
    begin
      if ProgressCancelled then
        Outcome.Message := '已取消：' + RepoId
      else
        Outcome.Message := '仓库下载失败：' + RepoId;
      Outcome.Log := Log;
      AppendLog(LogFile, Outcome.Message);
      Exit(False);
    end;
    BeginProgressStage(2, 66, 2, '定位可执行文件', '仓库已下载，正在准备运行环境');
  end;
  RepoPath := RepoDirectoryFor(RepoId, Paths);
  if HasModel then
  begin
    if not DownloadModelRange(ModelId, '', Paths, LogFile, 34, 30, False, ModelPath, ModelLog) then
    begin
      AppendLog(LogFile, ModelLog);
      if ProgressCancelled then
        Outcome.Message := '已取消：' + ModelId
      else
        Outcome.Message := '项目已获取，但配套模型下载失败：' + ModelId + '；详情见日志：' + LogFile;
      Outcome.Log := TailOf(ModelLog, MAX_LOG);
      Exit(False);
    end;
    AppendLog(LogFile, '配套模型已就绪：' + ModelId + ' -> ' + ModelPath);
  end;
  PythonPrepared := True;
  if DirectoryExists(RepoPath) then
  begin
    if ExePath = '' then
      PyBase := 68
    else if HasModel then
      PyBase := 68
    else
      PyBase := 30;
    PythonPrepared := PreparePythonEnvironment(RepoPath, Paths, LogFile, PyBase, 4, PyLog);
    AppendLog(LogFile, PyLog);
    if not PythonPrepared then
    begin
      EmitProgress(PyBase, 'Python 环境准备失败');
      Outcome.Message := 'Python 环境准备失败；详情见日志：' + LogFile;
      Outcome.Log := TailOf(PyLog, MAX_LOG);
      AppendLog(LogFile, Outcome.Message);
      Exit(False);
    end;
  end;
  ExePath := ResolveDemoExe(ExeRel, ExeName, RepoId, Paths);
  if (ExePath = '') and AllowBuild then
  begin
    if BuildRepo(RepoPath, Paths, LogFile, BuildLog) then
      AppendLog(LogFile, '构建流程完成，重新查找可执行文件')
    else
      AppendLog(LogFile, '自动构建未成功：' + TailOf(BuildLog, 800));
    BeginProgressStage(2, 95, 2, '定位可执行文件', '构建结束，正在定位 ' + ExeName);
    ExePath := ResolveDemoExe(ExeRel, ExeName, RepoId, Paths);
    if ExePath = '' then
    begin
      EmitProgress(95, '未找到可执行文件 ' + ExeName);
      Outcome.Message := '自动构建或定位可执行文件失败：' + ExeName + '；详情见日志：' + LogFile;
      Outcome.Log := TailOf(Log + LineEnding + BuildLog, MAX_LOG);
      Exit(False);
    end;
  end;
  if ExePath = '' then
  begin
    EmitProgress(95, '未找到可执行文件 ' + ExeName);
    Outcome.Message := '仓库已在本机，但未找到可执行文件 ' + ExeName +
      '；如仓库需要先构建，请查看仓库 README 或在命令行使用 --build 重试。';
    Outcome.Log := TailOf(Log, MAX_LOG);
    Exit(False);
  end;
  BeginProgressStage(4, 97, 2, '启动体验', '正在启动 ' + ExeName);
  if not LaunchDetached(ExePath, ExtractFileDir(ExePath), PID, ErrMsg) then
  begin
    EmitProgress(97, '启动失败：' + ErrMsg);
    Outcome.Message := '启动失败：' + ErrMsg;
    Outcome.Path := ExePath;
    Outcome.Log := Log;
    Exit(False);
  end;
  EmitProgress(100, '已启动 ' + ExtractFileName(ExePath));
  Outcome.Success := True;
  Outcome.Path := ExePath;
  Outcome.ExitCode := 0;
  Outcome.Message := '已启动 ' + ExtractFileName(ExePath) + '（PID ' + IntToStr(PID) + '）';
  Outcome.Log := TailOf(Log, MAX_LOG);
  AppendLog(LogFile, Outcome.Message);
  Result := True;
end;

{ TZStudioWorker }

function TZStudioWorker.GetDone: Boolean;
begin
  FLock.Enter;
  try
    Result := FDone;
  finally
    FLock.Leave;
  end;
end;

procedure TZStudioWorker.ReportProgress(StageCode, Percent: Integer; const StageText, Detail: string;
  BytesDone, BytesTotal: Int64);
begin
  if Percent < 0 then
    Percent := 0;
  if Percent > 100 then
    Percent := 100;
  FLock.Enter;
  try
    FStageCode := StageCode;
    FPercent := Percent;
    if StageText <> '' then
      FStageText := StageText;
    FDetail := Detail;
    FBytesDone := BytesDone;
    FBytesTotal := BytesTotal;
    FUpdatedTick := GetTickCount64;
  finally
    FLock.Leave;
  end;
end;

procedure TZStudioWorker.RequestCancel;
begin
  FLock.Enter;
  try
    FCancelRequested := True;
  finally
    FLock.Leave;
  end;
end;

function TZStudioWorker.CancelRequested: Boolean;
begin
  FLock.Enter;
  try
    Result := FCancelRequested;
  finally
    FLock.Leave;
  end;
end;

procedure TZStudioWorker.Snapshot(out StageCode, Percent: Integer; out StageText, Detail: string;
  out BytesDone, BytesTotal: Int64; out UpdatedTick, StartTick: QWord; out Cancelled: Boolean);
begin
  FLock.Enter;
  try
    StageCode := FStageCode;
    Percent := FPercent;
    StageText := FStageText;
    Detail := FDetail;
    BytesDone := FBytesDone;
    BytesTotal := FBytesTotal;
    UpdatedTick := FUpdatedTick;
    StartTick := FStartTick;
    Cancelled := FCancelRequested;
  finally
    FLock.Leave;
  end;
end;

destructor TZStudioWorker.Destroy;
begin
  FLock.Free;
  inherited Destroy;
end;

procedure TZStudioWorker.InitProgress;
begin
  FLock := TCriticalSection.Create;
  FStageCode := 0;
  FPercent := 0;
  FStageText := '准备任务';
  FDetail := '';
  FBytesDone := 0;
  FBytesTotal := 0;
  FStartTick := GetTickCount64;
  FUpdatedTick := FStartTick;
  FCancelRequested := False;
  FDone := False;
end;

constructor TZStudioWorker.CreateRepo(const RepoId, RepoUrl, GiteeUrl: string; const Paths: TZStudioPaths; Force: Boolean);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  InitProgress;
  FKind := 'repo';
  FRepoId := RepoId;
  FRepoUrl := RepoUrl;
  FGiteeUrl := GiteeUrl;
  FPaths := Paths;
  FForce := Force;
  FLogFile := LocalAppDir + 'logs' + PathDelim + 'repo_' + SafeFileComponent(RepoId) + '_' +
    FormatDateTime('yyyymmdd_hhnnss_zzz', Now) + '.log';
  AppendLog(FLogFile, 'Job repo ' + RepoId);
end;

constructor TZStudioWorker.CreateModel(const ModelId, IncludePattern: string; const Paths: TZStudioPaths);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  InitProgress;
  FKind := 'model';
  FModelId := ModelId;
  FIncludePattern := IncludePattern;
  FPaths := Paths;
  FLogFile := LocalAppDir + 'logs' + PathDelim + 'model_' + Fnv1aHex(ModelId) + '_' +
    FormatDateTime('yyyymmdd_hhnnss_zzz', Now) + '.log';
  AppendLog(FLogFile, 'Job model ' + ModelId);
end;

constructor TZStudioWorker.CreatePrepareEnv(const Paths: TZStudioPaths);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  InitProgress;
  FKind := 'env';
  FPaths := Paths;
  FLogFile := LocalAppDir + 'logs' + PathDelim + 'env_prepare_' +
    FormatDateTime('yyyymmdd_hhnnss_zzz', Now) + '.log';
  AppendLog(FLogFile, 'Job prepare-env');
end;

constructor TZStudioWorker.CreateDemo(const DemoId, RepoId, RepoUrl, GiteeUrl, ExeRel, ExeName: string;
  const Paths: TZStudioPaths; AllowBuild: Boolean; const ModelId: string);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  InitProgress;
  FKind := 'demo';
  FDemoId := DemoId;
  FRepoId := RepoId;
  FRepoUrl := RepoUrl;
  FGiteeUrl := GiteeUrl;
  FExeRel := ExeRel;
  FExeName := ExeName;
  FModelId := ModelId;
  FPaths := Paths;
  FAllowBuild := AllowBuild;
  FLogFile := LocalAppDir + 'logs' + PathDelim + 'demo_' + SafeFileComponent(DemoId) + '_' +
    FormatDateTime('yyyymmdd_hhnnss_zzz', Now) + '.log';
  AppendLog(FLogFile, 'Job demo ' + DemoId + ' model=' + ModelId);
end;

constructor TZStudioWorker.CreateBundle(const RepoId, RepoUrl, GiteeUrl, ModelId: string;
  const Paths: TZStudioPaths; Force: Boolean);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  InitProgress;
  FKind := 'bundle';
  FRepoId := RepoId;
  FRepoUrl := RepoUrl;
  FGiteeUrl := GiteeUrl;
  FModelId := ModelId;
  FPaths := Paths;
  FForce := Force;
  FLogFile := LocalAppDir + 'logs' + PathDelim + 'bundle_' + SafeFileComponent(RepoId) + '_' +
    FormatDateTime('yyyymmdd_hhnnss_zzz', Now) + '.log';
  AppendLog(FLogFile, 'Job bundle ' + RepoId + ' model=' + ModelId);
end;

procedure TZStudioWorker.IntegrationProgress(StageCode, Percent: Integer; const StageText, Detail: string);
begin
  GStageCode := StageCode;
  ReportProgress(StageCode, Percent, StageText, Detail, 0, 0);
end;

constructor TZStudioWorker.CreateIntegrate(const ProjectName, ProjectDir, RepoId, RepoName, RepoDir: string;
  const Paths: TZStudioPaths);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  InitProgress;
  FKind := 'integrate-project';
  FProjectName := ProjectName;
  FProjectDir := ProjectDir;
  FRepoId := RepoId;
  FRepoName := RepoName;
  FRepoDir := RepoDir;
  FPaths := Paths;
  FLogFile := LocalAppDir + 'logs' + PathDelim + 'integrate_' + SafeFileComponent(ProjectName) + '_' +
    FormatDateTime('yyyymmdd_hhnnss_zzz', Now) + '.log';
  AppendLog(FLogFile, 'Job integrate-project ' + ProjectName + ' repo=' + RepoName);
end;
constructor TZStudioWorker.CreateAssetDownload(const Channels: TZDownloadChannels;
  const DestDir, PreferredKey: string);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  InitProgress;
  FKind := 'asset-download';
  FDepChannels := Channels;
  FDestDir := DestDir;
  FPreferredKey := PreferredKey;
  FLogFile := LocalAppDir + 'logs' + PathDelim + 'asset_' +
    FormatDateTime('yyyymmdd_hhnnss_zzz', Now) + '.log';
  AppendLog(FLogFile, 'Job asset-download to ' + DestDir + ' preferred=' + PreferredKey);
end;

constructor TZStudioWorker.CreateProjectEnv(const ProjectDir, PythonVersion, TorchVariant: string;
  const Paths: TZStudioPaths; ForcePackages: Boolean);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  InitProgress;
  FKind := 'project-env';
  FProjectDir := ProjectDir;
  FPyVersion := PythonVersion;
  FTorchVariant := TorchVariant;
  FForcePackages := ForcePackages;
  FPaths := Paths;
  FLogFile := LocalAppDir + 'logs' + PathDelim + 'project_env_' +
    FormatDateTime('yyyymmdd_hhnnss_zzz', Now) + '.log';
  AppendLog(FLogFile, 'Job project-env ' + ProjectDir + ' python=' + PythonVersion +
    ' torch=' + TorchVariant + ' force=' + BoolToStr(ForcePackages, True));
end;

procedure TZStudioWorker.Execute;
var
  RepoPath, Log, ModelPath, ModelLog, SavedPath, UsedKey: string;
  DemoOutcome: TJobOutcome;
  Ok: Boolean;
begin
  GActiveWorker := Self;
  try
    try
      if FKind = 'asset-download' then
      begin
        Ok := DownloadAssetWithFallback(FDepChannels, FDestDir, FPreferredKey, FLogFile,
          5, 92, SavedPath, UsedKey, Log);
        FOutcome.Success := Ok;
        FOutcome.Path := SavedPath;
        FOutcome.Log := Log;
        if Ok then
        begin
          EmitProgress(100, '依赖已保存：' + ExtractFileName(SavedPath));
          FOutcome.Message := '依赖下载完成（源 ' + UsedKey + '）：' + ExtractFileName(SavedPath);
        end
        else if ProgressCancelled then
          FOutcome.Message := '已取消：依赖下载'
        else
          FOutcome.Message := '依赖下载失败，所有下载源均不可用';
      end
      else if FKind = 'project-env' then
      begin
        Ok := PrepareProjectEnv(FProjectDir, FPyVersion, FTorchVariant, FForcePackages,
          FPaths, FLogFile, 4, 92, Log);
        FOutcome.Success := Ok;
        FOutcome.Path := FProjectDir;
        FOutcome.Log := Log;
        if Ok then
        begin
          EmitProgress(100, '项目独立环境已就绪');
          FOutcome.Message := '项目独立环境已就绪：' + ExtractFileName(ExcludeTrailingPathDelimiter(FProjectDir));
        end
        else if ProgressCancelled then
          FOutcome.Message := '已取消：准备项目环境'
        else
          FOutcome.Message := '项目环境准备失败：' + ExtractFileName(ExcludeTrailingPathDelimiter(FProjectDir));
      end
      else if FKind = 'repo' then
      begin
        GRepoPercentStart := 6;
        GRepoPercentEnd := 88;
        BeginProgressStage(1, 6, 0, '下载仓库', '准备获取仓库 ' + FRepoId);
        Ok := EnsureRepoDownloaded(FRepoId, FRepoUrl, FGiteeUrl, FPaths, FForce, FLogFile, RepoPath, Log);
        FOutcome.Success := Ok;
        FOutcome.Path := RepoPath;
        FOutcome.Log := Log;
        if Ok then
        begin
          EmitProgress(100, '仓库已就绪：' + FRepoId);
          FOutcome.Message := '仓库已就绪：' + FRepoId;
        end
        else if CancelRequested then
          FOutcome.Message := '已取消：' + FRepoId
        else
          FOutcome.Message := '仓库下载失败：' + FRepoId;
      end
      else if FKind = 'bundle' then
      begin
        GRepoPercentStart := 4;
        GRepoPercentEnd := 54;
        BeginProgressStage(1, 4, 0, '下载仓库', '准备获取项目 ' + FRepoId);
        Ok := EnsureRepoDownloaded(FRepoId, FRepoUrl, FGiteeUrl, FPaths, FForce, FLogFile, RepoPath, Log);
        if Ok and (Trim(FModelId) <> '') then
        begin
          Ok := DownloadModelRange(FModelId, '', FPaths, FLogFile, 58, 38, FForce, ModelPath, ModelLog);
          Log := TailOf(Log + LineEnding + ModelLog, MAX_LOG);
        end;
        FOutcome.Success := Ok;
        if Trim(FModelId) <> '' then
          FOutcome.Path := ModelPath
        else
          FOutcome.Path := RepoPath;
        FOutcome.Log := Log;
        if Ok then
        begin
          EmitProgress(100, '项目与配套模型已就绪：' + FRepoId);
          if Trim(FModelId) <> '' then
            FOutcome.Message := '项目与配套模型已就绪：' + FRepoId + ' + ' + FModelId
          else
            FOutcome.Message := '仓库已就绪：' + FRepoId;
        end
        else if CancelRequested then
          FOutcome.Message := '已取消：' + FRepoId
        else if Trim(FModelId) <> '' then
          FOutcome.Message := '项目或配套模型下载失败：' + FRepoId + ' / ' + FModelId
        else
          FOutcome.Message := '仓库下载失败：' + FRepoId;
      end
      else if FKind = 'model' then
      begin
        Ok := DownloadModel(FModelId, FIncludePattern, FPaths, FLogFile, ModelPath, Log);
        FOutcome.Success := Ok;
        FOutcome.Path := ModelPath;
        FOutcome.Log := Log;
        if Ok then
        begin
          EmitProgress(100, '模型已就绪：' + FModelId);
          FOutcome.Message := '模型已下载：' + FModelId;
        end
        else if CancelRequested then
          FOutcome.Message := '已取消：' + FModelId
        else
          FOutcome.Message := '模型下载失败：' + FModelId;
      end
      else if FKind = 'env' then
      begin
        BeginProgressStage(9, 3, 0, '准备模型环境', '正在检查 Python 与 ModelScope 环境…');
        Ok := ResolveModelscopeCLI(FPaths, FLogFile, True, 5, 88, ModelPath, Log);
        FOutcome.Success := Ok;
        FOutcome.Path := ModelPath;
        FOutcome.Log := Log;
        if Ok then
        begin
          EmitProgress(100, '模型下载环境已就绪');
          FOutcome.Message := '模型下载环境已就绪：' + ExtractFileName(ModelPath);
        end
        else if CancelRequested then
          FOutcome.Message := '已取消：准备模型环境'
        else
          FOutcome.Message := '模型环境准备失败，详情见日志';
      end
      else if FKind = 'integrate-project' then
      begin
        BeginProgressStage(1, 6, 0, '工程', '检查工程目录与仓库目录…');
        Ok := IntegrateRepoIntoProject(FProjectName, FProjectDir, FRepoId, FRepoName, FRepoDir,
          FPaths, @IntegrationProgress, FIntegration);
        FOutcome.Success := Ok;
        FOutcome.Path := FIntegration.ProjectDir;
        FOutcome.Message := FIntegration.Message;
        FOutcome.Log := FIntegration.PmmakeLog;
        if Ok then
        begin
          EmitProgress(100, FIntegration.Message);
          AppendLog(FLogFile, 'OK ' + FIntegration.Message);
        end
        else if CancelRequested then
          FOutcome.Message := '已取消：项目接入'
        else
          AppendLog(FLogFile, 'FAIL ' + FOutcome.Message);
      end
      else if FKind = 'demo' then
      begin
        EnsureDemoAndLaunch(FDemoId, FRepoId, FRepoUrl, FGiteeUrl, FExeRel, FExeName, FModelId, FPaths,
          FAllowBuild, FLogFile, DemoOutcome);
        FOutcome := DemoOutcome;
        if (not FOutcome.Success) and CancelRequested then
          FOutcome.Message := '已取消：' + FDemoId;
      end
      else
      begin
        FOutcome.Success := False;
        FOutcome.Message := 'unknown job kind: ' + FKind;
      end;
    except
      on E: Exception do
      begin
        FOutcome.Success := False;
        FOutcome.Message := '后台任务异常：' + E.Message;
        FOutcome.Log := E.Message;
        AppendLog(FLogFile, FOutcome.Message);
      end;
    end;
  finally
    GActiveWorker := nil;
    FLock.Enter;
    try
      FDone := True;
      FUpdatedTick := GetTickCount64;
    finally
      FLock.Leave;
    end;
  end;
end;

end.