unit ZStudio.Engine;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Math, Process, SyncObjs, FileUtil, ZStudio.Config, ZStudio.Store, ZStudio.Util;

type
  TJobOutcome = record
    Success: Boolean;
    Message: string;
    Path: string;
    Log: string;
    ExitCode: Integer;
  end;

  TZStudioWorker = class(TThread)
  private
    FKind: string;
    FRepoId, FRepoUrl, FGiteeUrl, FDemoId, FExeRel, FExeName: string;
    FModelId, FIncludePattern, FLogFile: string;
    FPaths: TZStudioPaths;
    FAllowBuild, FForce: Boolean;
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
  protected
    procedure Execute; override;
  public
    constructor CreateRepo(const RepoId, RepoUrl, GiteeUrl: string; const Paths: TZStudioPaths; Force: Boolean);
    constructor CreateModel(const ModelId, IncludePattern: string; const Paths: TZStudioPaths);
    constructor CreateDemo(const DemoId, RepoId, RepoUrl, GiteeUrl, ExeRel, ExeName: string;
      const Paths: TZStudioPaths; AllowBuild: Boolean);
    destructor Destroy; override;
    procedure ReportProgress(StageCode, Percent: Integer; const StageText, Detail: string;
      BytesDone, BytesTotal: Int64);
    procedure RequestCancel;
    function CancelRequested: Boolean;
    procedure Snapshot(out StageCode, Percent: Integer; out StageText, Detail: string;
      out BytesDone, BytesTotal: Int64; out UpdatedTick, StartTick: QWord; out Cancelled: Boolean);
    property Outcome: TJobOutcome read FOutcome;
    property LogFile: string read FLogFile;
    property Done: Boolean read GetDone;
  end;

function FindExecutableInPath(const FileName: string): string;
function FindCommand(const OverridePath, EnvName, DefaultName: string): string;
procedure AppendLog(const LogFile, Line: string);
function RunProcessCapture(const ExePath: string; Args: TStrings; const WorkDir: string;
  TimeoutMs: Integer; const LogFile: string; out ExitCode: Integer): string;
function ResolveDemoExe(const ExeRel, ExeName, RepoId: string; const Paths: TZStudioPaths): string;
function EnsureRepoDownloaded(const RepoId, RepoUrl, GiteeUrl: string; const Paths: TZStudioPaths;
  Force: Boolean; const LogFile: string; out RepoPath: string; out Log: string): Boolean;
function DownloadModel(const ModelId, IncludePattern: string; const Paths: TZStudioPaths;
  const LogFile: string; out ModelPath: string; out Log: string): Boolean;
function BuildRepo(const RepoPath: string; const Paths: TZStudioPaths; const LogFile: string;
  out Log: string): Boolean;
function EnsureDemoAndLaunch(const DemoId, RepoId, RepoUrl, GiteeUrl, ExeRel, ExeName: string;
  const Paths: TZStudioPaths; AllowBuild: Boolean; const LogFile: string; out Outcome: TJobOutcome): Boolean;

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
          DeleteFile(Full);
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
  end;
  {$IFDEF MSWINDOWS}
  RemoveDir(Path);
  {$ENDIF}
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
  TarExe, ShellExe: string;
  Args: TStringList;
  Out: string;
begin
  Result := False;
  Log := '';
  ForceDirectories(ExtractDir);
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
  CurlExe, ZipFile, ExtractDir, SubDir, CopyErr, FullUrl: string;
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
    DeleteFile(ZipFile);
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

function EnsureRepoDownloaded(const RepoId, RepoUrl, GiteeUrl: string; const Paths: TZStudioPaths;
  Force: Boolean; const LogFile: string; out RepoPath: string; out Log: string): Boolean;
var
  Dest, GitExe, Out, TryLog: string;
  Args: TStringList;
  ExitCode, I: Integer;
  Urls: TStringList;
  BaseUrl, Url: string;
begin
  Result := False;
  Log := '';
  RepoPath := RepoDirectoryFor(RepoId, Paths);
  Dest := RepoPath;
  if RepoHasContent(Dest) and (not Force) then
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
  GitExe := FindCommand('', 'ZSTUDIO_GIT', 'git');
  if GitExe <> '' then
  begin
    Args := TStringList.Create;
    try
      if RepoHasContent(Dest) and DirectoryExists(Dest + PathDelim + '.git') then
      begin
        Args.Add('-C');
        Args.Add(Dest);
        Args.Add('pull');
        Args.Add('--ff-only');
        BeginProgressStage(1, GRepoPercentStart, Max(1, GRepoPercentEnd - GRepoPercentStart - 2),
          '更新仓库', 'git pull --ff-only  ' + RepoId);
        Out := RunProcessCapture(GitExe, Args, Dest, 300000, LogFile, ExitCode);
        Log := Log + Out;
        if ExitCode = 125 then
          Exit;
        if ExitCode = 0 then
        begin
          EmitProgress(GRepoPercentEnd, '仓库文件校验通过：' + RepoId);
          Result := True;
          Exit;
        end;
      end
      else
      begin
        if RepoHasContent(Dest) then
          DeleteTree(Dest);
        ForceDirectories(ExtractFileDir(Dest));
        Args.Add('clone');
        Args.Add('--depth');
        Args.Add('1');
        Args.Add('--progress');
        Args.Add(RepoUrl);
        Args.Add(Dest);
        BeginProgressStage(1, GRepoPercentStart, Max(1, GRepoPercentEnd - GRepoPercentStart - 2),
          '下载仓库', 'git clone --depth 1  ' + RepoId);
        Out := RunProcessCapture(GitExe, Args, ExtractFileDir(Dest), 300000, LogFile, ExitCode);
        Log := Log + Out;
        if ExitCode = 125 then
          Exit;
        if (ExitCode = 0) and RepoHasContent(Dest) then
        begin
          EmitProgress(GRepoPercentEnd, '仓库文件校验通过：' + RepoId);
          Result := True;
          Exit;
        end;
        if DirectoryExists(Dest) then
          DeleteTree(Dest);
      end;
    finally
      Args.Free;
    end;
  end
  else
    AppendLog(LogFile, 'git not found; trying archive fallback');

  Urls := TStringList.Create;
  try
    BaseUrl := Trim(RepoUrl);
    if BaseUrl <> '' then
    begin
      BaseUrl := StringReplace(BaseUrl, '.git', '', [rfReplaceAll]);
      while (Length(BaseUrl) > 0) and (BaseUrl[Length(BaseUrl)] = '/') do
        Delete(BaseUrl, Length(BaseUrl), 1);
      Urls.Add(BaseUrl + '/archive/refs/heads/main.zip');
      Urls.Add(BaseUrl + '/archive/refs/heads/master.zip');
    end;
    if Trim(GiteeUrl) <> '' then
    begin
      BaseUrl := Trim(GiteeUrl);
      while (Length(BaseUrl) > 0) and (BaseUrl[Length(BaseUrl)] = '/') do
        Delete(BaseUrl, Length(BaseUrl), 1);
      Urls.Add(BaseUrl + '/repository/archive/main.zip');
      Urls.Add(BaseUrl + '/repository/archive/master.zip');
    end;
    for I := 0 to Urls.Count - 1 do
    begin
      Url := Urls[I];
      AppendLog(LogFile, 'archive fallback: ' + Url);
      BeginProgressStage(1, GRepoPercentStart, Max(1, GRepoPercentEnd - GRepoPercentStart - 2),
        '下载仓库', 'ZIP 镜像：' + Url);
      if TryZipDownload(Url, Dest, LogFile, TryLog) then
      begin
        Log := Log + TryLog;
        EmitProgress(GRepoPercentEnd, '仓库文件校验通过：' + RepoId);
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
  Log := TailOf(Log, MAX_LOG);
  if Log = '' then
    Log := '仓库下载失败：' + RepoId;
end;

function DownloadModel(const ModelId, IncludePattern: string; const Paths: TZStudioPaths;
  const LogFile: string; out ModelPath: string; out Log: string): Boolean;
var
  Cli, Out, Owner, Name: string;
  Args: TStringList;
  ExitCode: Integer;
  Slash: Integer;
begin
  Result := False;
  Log := '';
  Owner := ModelId;
  Name := ModelId;
  Slash := Pos('/', ModelId);
  if Slash > 0 then
  begin
    Owner := Copy(ModelId, 1, Slash - 1);
    Name := Copy(ModelId, Slash + 1, MaxInt);
  end;
  ModelPath := IncludeTrailingPathDelimiter(ExpandFileName(Paths.ModelsRoot)) +
    SafeFileComponent(Owner) + PathDelim + SafeFileComponent(Name);
  ForceDirectories(ModelPath);
  BeginProgressStage(10, 4, 0, '下载模型', '正在准备 ModelScope 下载：' + ModelId);
  Cli := FindCommand(Paths.ModelscopeExe, 'ZSTUDIO_MODELSCOPE', 'modelscope');
  if Cli = '' then
  begin
    Log := '未找到 modelscope 命令。请先安装 ModelScope CLI 并确保 modelscope 在 PATH 中，或在设置中填写 modelscope 路径。';
    EmitProgress(4, '未找到 modelscope 命令，请在设置中填写路径');
    AppendLog(LogFile, Log);
    Exit;
  end;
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
    BeginProgressStage(10, 5, 90, '下载模型', 'ModelScope 开始下载：' + ModelId);
    Out := RunProcessCapture(Cli, Args, ModelPath, 1800000, LogFile, ExitCode);
    Log := TailOf(Out, MAX_LOG);
    Result := ExitCode = 0;
    if Result then
    begin
      EmitProgress(98, '校验模型目录：' + ExtractFileName(ModelPath));
      Log := '模型已下载到：' + ModelPath + LineEnding + Log;
    end
    else
    begin
      if ExitCode = 125 then
        EmitProgress(5, '下载已取消，已下载的分片会保留以便续传')
      else
        EmitProgress(5, '模型下载失败（退出码 ' + IntToStr(ExitCode) + '）');
      Log := '模型下载失败（退出码 ' + IntToStr(ExitCode) + '）：' + LineEnding + Log;
    end;
  finally
    Args.Free;
  end;
end;

function BuildRepo(const RepoPath: string; const Paths: TZStudioPaths; const LogFile: string;
  out Log: string): Boolean;
var
  PmExe, Out: string;
  Args: TStringList;
  ExitCode: Integer;
begin
  Result := False;
  Log := '';
  if not FileExists(IncludeTrailingPathDelimiter(RepoPath) + 'pmmake.pms') then
  begin
    Log := '仓库没有 pmmake.pms，跳过自动构建。';
    AppendLog(LogFile, Log);
    Exit;
  end;
  PmExe := FindCommand(Paths.PmmakeExe, 'ZSTUDIO_PMMAKE', 'pmmake');
  if PmExe = '' then
  begin
    Log := '未找到 pmmake 命令，跳过自动构建。请安装 PascalMake 或设置 pmmake 路径。';
    AppendLog(LogFile, Log);
    Exit;
  end;
  Args := TStringList.Create;
  try
    Args.Add('pmmake.pms');
    Args.Add('--build');
    Args.Add('--mode=Release');
    BeginProgressStage(3, 72, 22, '构建项目', 'pmmake Release 正在编译（可能需要几分钟）…');
    Out := RunProcessCapture(PmExe, Args, RepoPath, 900000, LogFile, ExitCode);
    Log := TailOf(Out, MAX_LOG);
    Result := ExitCode = 0;
    if Result then
      EmitProgress(95, 'pmmake 构建完成，正在定位可执行文件')
    else
      Log := 'pmmake 构建失败（退出码 ' + IntToStr(ExitCode) + '）：' + LineEnding + Log;
  finally
    Args.Free;
  end;
end;

function EnsureDemoAndLaunch(const DemoId, RepoId, RepoUrl, GiteeUrl, ExeRel, ExeName: string;
  const Paths: TZStudioPaths; AllowBuild: Boolean; const LogFile: string; out Outcome: TJobOutcome): Boolean;
var
  ExePath, RepoPath, Log, BuildLog, ErrMsg: string;
  PID: Integer;
begin
  Outcome.Success := False;
  Outcome.Message := '';
  Outcome.Path := '';
  Outcome.Log := '';
  Outcome.ExitCode := 0;
  GRepoPercentStart := 6;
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
    BeginProgressStage(2, 68, 4, '定位可执行文件', '仓库已下载，正在查找 ' + ExeName);
  end;
  ExePath := ResolveDemoExe(ExeRel, ExeName, RepoId, Paths);
  if (ExePath = '') and AllowBuild then
  begin
    if BuildRepo(RepoPath, Paths, LogFile, BuildLog) then
      AppendLog(LogFile, 'pmmake 构建完成，重新查找可执行文件');
    BeginProgressStage(2, 95, 2, '定位可执行文件', '构建结束，正在定位 ' + ExeName);
    ExePath := ResolveDemoExe(ExeRel, ExeName, RepoId, Paths);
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

constructor TZStudioWorker.CreateDemo(const DemoId, RepoId, RepoUrl, GiteeUrl, ExeRel, ExeName: string;
  const Paths: TZStudioPaths; AllowBuild: Boolean);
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
  FPaths := Paths;
  FAllowBuild := AllowBuild;
  FLogFile := LocalAppDir + 'logs' + PathDelim + 'demo_' + SafeFileComponent(DemoId) + '_' +
    FormatDateTime('yyyymmdd_hhnnss_zzz', Now) + '.log';
  AppendLog(FLogFile, 'Job demo ' + DemoId);
end;

procedure TZStudioWorker.Execute;
var
  RepoPath, Log, ModelPath: string;
  DemoOutcome: TJobOutcome;
  Ok: Boolean;
begin
  GActiveWorker := Self;
  try
    try
      if FKind = 'repo' then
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
      else if FKind = 'demo' then
      begin
        EnsureDemoAndLaunch(FDemoId, FRepoId, FRepoUrl, FGiteeUrl, FExeRel, FExeName, FPaths,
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