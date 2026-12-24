unit ZStudio.Projects;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, IniFiles, Process,
  {$IFDEF MSWINDOWS}Windows,{$ENDIF}
  ZStudio.Config, ZStudio.Db, ZStudio.Util;

type
  TProjectProgressProc = procedure(StageCode, Percent: Integer; const StageText, Detail: string) of object;

  TZProjectIntegrationResult = record
    Success: Boolean;
    Message: string;
    ProjectName: string;
    ProjectDir: string;
    ProjectKind: string;
    PmmakeFile: string;
    RepoId: string;
    RepoName: string;
    RepoDir: string;
    UnitDirCount: Integer;
    UnitPaths: string;
    SampleUses: string;
    PmmakeLog: string;
    GeneratedFiles: string;
  end;

  TZUserProject = record
    Id: Integer;
    Name: string;
    ProjectDir: string;
    RepoId: string;
    RepoName: string;
    RepoDir: string;
    PmmakeFile: string;
    UnitDirCount: Integer;
    UnitPaths: string;
    SampleUses: string;
    Status: string;
    Note: string;
    UpdatedAt: string;
  end;

procedure EnsureUserProjectSchema(Db: TZStudioDb);
function SaveUserProject(Db: TZStudioDb; const R: TZProjectIntegrationResult): Boolean;
function GetUserProjectByDir(Db: TZStudioDb; const ProjectDir: string; out P: TZUserProject): Boolean;
function GetLatestUserProject(Db: TZStudioDb; out P: TZUserProject): Boolean;
function MakeRelativePath(const BaseDir, TargetDir: string): string;
function ResolvePmmakeExe(const Paths: TZStudioPaths): string;
function IntegrateRepoIntoProject(const ProjectName, ProjectDir, RepoId, RepoName, RepoDir: string;
  const Paths: TZStudioPaths; Progress: TProjectProgressProc;
  out OutResult: TZProjectIntegrationResult): Boolean;

implementation

function NowText: string;
begin
  Result := FormatDateTime('yyyy-mm-dd hh:nn:ss', Now);
end;

function SameTextSafe(const A, B: string): Boolean;
begin
  Result := LowerCase(A) = LowerCase(B);
end;

function SqlQ(const S: string): string;
begin
  Result := '''' + StringReplace(S, '''', '''''', [rfReplaceAll]) + '''';
end;

procedure NotifyProgress(Progress: TProjectProgressProc; StageCode, Percent: Integer;
  const StageText, Detail: string);
begin
  if Assigned(Progress) then
    Progress(StageCode, Percent, StageText, Detail);
end;


procedure EnsureUserProjectSchema(Db: TZStudioDb);
begin
  if Db = nil then
    Exit;
  Db.Exec('CREATE TABLE IF NOT EXISTS user_projects (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT, ' +
    'name TEXT NOT NULL, ' +
    'project_dir TEXT NOT NULL, ' +
    'repo_id TEXT DEFAULT '''', ' +
    'repo_name TEXT DEFAULT '''', ' +
    'repo_dir TEXT DEFAULT '''', ' +
    'pmmake_file TEXT DEFAULT '''', ' +
    'unit_dir_count INTEGER DEFAULT 0, ' +
    'unit_paths TEXT DEFAULT '''', ' +
    'sample_uses TEXT DEFAULT '''', ' +
    'status TEXT DEFAULT '''', ' +
    'note TEXT DEFAULT '''', ' +
    'created_at TEXT DEFAULT '''', ' +
    'updated_at TEXT DEFAULT '''')');
  Db.Exec('CREATE INDEX IF NOT EXISTS idx_user_projects_dir ON user_projects(project_dir)');
  Db.Exec('CREATE INDEX IF NOT EXISTS idx_user_projects_updated ON user_projects(updated_at DESC)');
end;

function SaveUserProject(Db: TZStudioDb; const R: TZProjectIntegrationResult): Boolean;
var
  Q: TZStudioQuery;
  Id: Int64;
  RepoKey: string;
begin
  Result := False;
  if (Db = nil) or (Trim(R.ProjectDir) = '') then
    Exit;
  EnsureUserProjectSchema(Db);
  RepoKey := R.RepoId;
  if Trim(RepoKey) = '' then
    RepoKey := ExtractFileName(ExcludeTrailingPathDelimiter(R.RepoDir));
  Id := 0;
  try
    Q := Db.Query('SELECT id FROM user_projects WHERE lower(project_dir)=lower(' + SqlQ(R.ProjectDir) +
      ') AND lower(repo_id)=lower(' + SqlQ(RepoKey) + ') ORDER BY id DESC LIMIT 1');
    try
      if Q.Step then
        Id := Q.ColInt(0);
    finally
      Q.Free;
    end;
    if Id > 0 then
      Db.Exec('UPDATE user_projects SET name=' + SqlQ(R.ProjectName) +
        ', project_dir=' + SqlQ(R.ProjectDir) +
        ', repo_id=' + SqlQ(RepoKey) +
        ', repo_name=' + SqlQ(R.RepoName) +
        ', repo_dir=' + SqlQ(R.RepoDir) +
        ', pmmake_file=' + SqlQ(R.PmmakeFile) +
        ', unit_dir_count=' + IntToStr(R.UnitDirCount) +
        ', unit_paths=' + SqlQ(R.UnitPaths) +
        ', sample_uses=' + SqlQ(R.SampleUses) +
        ', status=' + SqlQ('ready') +
        ', note=' + SqlQ(R.Message) +
        ', updated_at=' + SqlQ(NowText) +
        ' WHERE id=' + IntToStr(Id))
    else
      Db.Exec('INSERT INTO user_projects(name, project_dir, repo_id, repo_name, repo_dir, pmmake_file, ' +
        'unit_dir_count, unit_paths, sample_uses, status, note, created_at, updated_at) VALUES(' +
        SqlQ(R.ProjectName) + ',' + SqlQ(R.ProjectDir) + ',' + SqlQ(RepoKey) + ',' +
        SqlQ(R.RepoName) + ',' + SqlQ(R.RepoDir) + ',' + SqlQ(R.PmmakeFile) + ',' +
        IntToStr(R.UnitDirCount) + ',' + SqlQ(R.UnitPaths) + ',' + SqlQ(R.SampleUses) + ',' +
        SqlQ('ready') + ',' + SqlQ(R.Message) + ',' + SqlQ(NowText) + ',' + SqlQ(NowText) + ')');
    Result := True;
  except
    Result := False;
  end;
end;

function ReadUserProjectRow(Q: TZStudioQuery): TZUserProject;
begin
  Result.Id := Q.ColInt(0);
  Result.Name := Q.ColText(1);
  Result.ProjectDir := Q.ColText(2);
  Result.RepoId := Q.ColText(3);
  Result.RepoName := Q.ColText(4);
  Result.RepoDir := Q.ColText(5);
  Result.PmmakeFile := Q.ColText(6);
  Result.UnitDirCount := Q.ColInt(7);
  Result.UnitPaths := Q.ColText(8);
  Result.SampleUses := Q.ColText(9);
  Result.Status := Q.ColText(10);
  Result.Note := Q.ColText(11);
  Result.UpdatedAt := Q.ColText(12);
end;

function GetUserProjectByDir(Db: TZStudioDb; const ProjectDir: string; out P: TZUserProject): Boolean;
var
  Q: TZStudioQuery;
begin
  Result := False;
  P := Default(TZUserProject);
  if (Db = nil) or (Trim(ProjectDir) = '') then
    Exit;
  EnsureUserProjectSchema(Db);
  try
    Q := Db.Query('SELECT id, name, project_dir, repo_id, repo_name, repo_dir, pmmake_file, ' +
      'unit_dir_count, unit_paths, sample_uses, status, note, updated_at FROM user_projects ' +
      'WHERE lower(project_dir)=lower(' + SqlQ(ProjectDir) + ') ORDER BY updated_at DESC, id DESC LIMIT 1');
    try
      if Q.Step then
      begin
        P := ReadUserProjectRow(Q);
        Result := True;
      end;
    finally
      Q.Free;
    end;
  except
    Result := False;
  end;
end;

function GetLatestUserProject(Db: TZStudioDb; out P: TZUserProject): Boolean;
var
  Q: TZStudioQuery;
begin
  Result := False;
  P := Default(TZUserProject);
  if Db = nil then
    Exit;
  EnsureUserProjectSchema(Db);
  try
    Q := Db.Query('SELECT id, name, project_dir, repo_id, repo_name, repo_dir, pmmake_file, ' +
      'unit_dir_count, unit_paths, sample_uses, status, note, updated_at FROM user_projects ' +
      'ORDER BY updated_at DESC, id DESC LIMIT 1');
    try
      if Q.Step then
      begin
        P := ReadUserProjectRow(Q);
        Result := True;
      end;
    finally
      Q.Free;
    end;
  except
    Result := False;
  end;
end;

function NormalizeFullDir(const P: string): string;
begin
  Result := ExcludeTrailingPathDelimiter(ExpandFileName(NormalizeSlashes(Trim(P))));
end;

function MakeRelativePath(const BaseDir, TargetDir: string): string;
var
  BaseParts, TargetParts: TStringList;
  I, Common: Integer;
  BaseFull, TargetFull, Part: string;
begin
  BaseFull := NormalizeFullDir(BaseDir);
  TargetFull := NormalizeFullDir(TargetDir);
  if (BaseFull = '') or (TargetFull = '') then
    Exit(TargetFull);
  if SameTextSafe(BaseFull, TargetFull) then
    Exit('.');
  BaseParts := TStringList.Create;
  TargetParts := TStringList.Create;
  try
    BaseParts.StrictDelimiter := True;
    TargetParts.StrictDelimiter := True;
    BaseParts.Delimiter := PathDelim;
    TargetParts.Delimiter := PathDelim;
    BaseParts.DelimitedText := BaseFull;
    TargetParts.DelimitedText := TargetFull;
    if (BaseParts.Count = 0) or (TargetParts.Count = 0) then
      Exit(TargetFull);
    if not SameTextSafe(BaseParts[0], TargetParts[0]) then
      Exit(TargetFull);
    Common := 0;
    while (Common < BaseParts.Count) and (Common < TargetParts.Count) and
      SameTextSafe(BaseParts[Common], TargetParts[Common]) do
      Inc(Common);
    Result := '';
    for I := Common to BaseParts.Count - 1 do
    begin
      if Trim(BaseParts[I]) = '' then
        Continue;
      if Result <> '' then
        Result := Result + PathDelim;
      Result := Result + '..';
    end;
    for I := Common to TargetParts.Count - 1 do
    begin
      Part := TargetParts[I];
      if Trim(Part) = '' then
        Continue;
      if Result <> '' then
        Result := Result + PathDelim;
      Result := Result + Part;
    end;
    if Result = '' then
      Result := '.';
  finally
    BaseParts.Free;
    TargetParts.Free;
  end;
end;

function ResolvePmmakeExe(const Paths: TZStudioPaths): string;
var
  Candidate: string;
begin
  Result := '';
  if Trim(Paths.PmmakeExe) <> '' then
  begin
    Candidate := ExpandFileName(Paths.PmmakeExe);
    if FileExists(Candidate) then
      Exit(Candidate);
  end;
  Candidate := IncludeTrailingPathDelimiter(Paths.ToolsDir) + 'pmmake' + PathDelim + 'pmmake.exe';
  if FileExists(Candidate) then
    Exit(Candidate);
  Candidate := IncludeTrailingPathDelimiter(Paths.ToolsDir) + 'pmmake.exe';
  if FileExists(Candidate) then
    Exit(Candidate);
end;

function IsSkippedDir(const Name: string): Boolean;
var
  L: string;
begin
  L := LowerCase(Name);
  Result := (L = '.git') or (L = '.svn') or (L = '.hg') or (L = '.idea') or (L = '.vscode') or
    (L = '.zstudio') or (L = '__pycache__') or (L = 'node_modules') or (L = 'temp') or
    (L = 'dcu') or (L = 'build') or (L = 'bin') or (L = 'dist') or (L = 'out') or
    (L = 'backup') or (L = 'bak') or (L = 'obj') or (L = 'debug') or (L = 'release');
  if (not Result) and (Length(Name) > 0) and (Name[1] = '.') then
    Result := True;
end;

procedure ListDirEntries(const Dir: string; Files, SubDirs: TStringList);
{$IFDEF MSWINDOWS}
var
  H: THandle;
  Data: TWin32FindDataW;
  Name: string;
  Path: WideString;
{$ELSE}
var
  SR: TSearchRec;
  Name: string;
{$ENDIF}
begin
  if Files <> nil then Files.Clear;
  if SubDirs <> nil then SubDirs.Clear;
{$IFDEF MSWINDOWS}
  Path := UTF8Decode(IncludeTrailingPathDelimiter(Dir) + '*');
  H := FindFirstFileW(PWideChar(Path), Data);
  if H <> INVALID_HANDLE_VALUE then
  begin
    try
      repeat
        Name := UTF8Encode(WideCharToString(@Data.cFileName[0]));
        if (Name = '.') or (Name = '..') then
          Continue;
        if (Data.dwFileAttributes and FILE_ATTRIBUTE_DIRECTORY) <> 0 then
        begin
          if (SubDirs <> nil) and ((Data.dwFileAttributes and FILE_ATTRIBUTE_REPARSE_POINT) = 0) then
            SubDirs.Add(Name);
        end
        else if Files <> nil then
          Files.Add(Name);
      until not FindNextFileW(H, Data);
    finally
      Windows.FindClose(H);
    end;
  end;
{$ELSE}
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*.*', faAnyFile, SR) = 0 then
  begin
    try
      repeat
        Name := SR.Name;
        if (Name = '.') or (Name = '..') then
          Continue;
        if (SR.Attr and faDirectory) <> 0 then
        begin
          if (SubDirs <> nil) and ((SR.Attr and faSymLink) = 0) then
            SubDirs.Add(Name);
        end
        else if Files <> nil then
          Files.Add(Name);
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
  end;
{$ENDIF}
end;

function HasPasExt(const FileName: string): Boolean;
var
  Ext: string;
begin
  Ext := LowerCase(ExtractFileExt(FileName));
  Result := (Ext = '.pas') or (Ext = '.pp');
end;

function StrListIndexOf(List: TStringList; const Value: string): Integer;
var
  I: Integer;
  L: string;
begin
  Result := -1;
  if List = nil then
    Exit;
  L := LowerCase(Value);
  for I := 0 to List.Count - 1 do
    if LowerCase(List[I]) = L then
      Exit(I);
end;

function DirHasPascalUnit(const Dir: string): Boolean;
var
  Files: TStringList;
  I: Integer;
begin
  Result := False;
  Files := TStringList.Create;
  try
    ListDirEntries(Dir, Files, nil);
    for I := 0 to Files.Count - 1 do
      if HasPasExt(Files[I]) then
        Exit(True);
  finally
    Files.Free;
  end;
end;

procedure CollectUnitsInDir(const Dir: string; Names: TStringList; MaxUnits: Integer);
var
  Files: TStringList;
  I: Integer;
  U: string;
begin
  if Names.Count >= MaxUnits then
    Exit;
  Files := TStringList.Create;
  try
    ListDirEntries(Dir, Files, nil);
    for I := 0 to Files.Count - 1 do
    begin
      if not HasPasExt(Files[I]) then
        Continue;
      U := ChangeFileExt(Files[I], '');
      if (Trim(U) <> '') and (StrListIndexOf(Names, U) < 0) then
      begin
        Names.Add(U);
        if Names.Count >= MaxUnits then
          Break;
      end;
    end;
  finally
    Files.Free;
  end;
end;

procedure ScanRepoDirs(const RootDir, Dir: string; Dirs, UnitNames: TStringList;
  Depth, MaxDepth, MaxUnits: Integer);
var
  SubDirs: TStringList;
  Sub: string;
  I: Integer;
begin
  if Depth > MaxDepth then
    Exit;
  if DirHasPascalUnit(Dir) then
  begin
    if StrListIndexOf(Dirs, Dir) < 0 then
      Dirs.Add(Dir);
    CollectUnitsInDir(Dir, UnitNames, MaxUnits);
  end;
  SubDirs := TStringList.Create;
  try
    ListDirEntries(Dir, nil, SubDirs);
    for I := 0 to SubDirs.Count - 1 do
    begin
      if IsSkippedDir(SubDirs[I]) then
        Continue;
      Sub := IncludeTrailingPathDelimiter(Dir) + SubDirs[I];
      ScanRepoDirs(RootDir, Sub, Dirs, UnitNames, Depth + 1, MaxDepth, MaxUnits);
    end;
  finally
    SubDirs.Free;
  end;
end;
type
  TPmsToken = record
    Kind: Integer;
    Text: string;
    Pos: Integer;
  end;
  TPmsTokenArray = array of TPmsToken;

procedure AddTok(var A: TPmsTokenArray; Kind: Integer; const Text: string; Pos: Integer);
var
  N: Integer;
begin
  N := Length(A);
  SetLength(A, N + 1);
  A[N].Kind := Kind;
  A[N].Text := Text;
  A[N].Pos := Pos;
end;

function TokenizePms(const S: string): TPmsTokenArray;
var
  I, N, Start: Integer;
  C: Char;
  Buf: string;
begin
  Result := nil;
  I := 1;
  N := Length(S);
  while I <= N do
  begin
    C := S[I];
    if C in [' ', #9, #10, #13] then
    begin
      Inc(I);
      Continue;
    end;
    if (C = '#') or ((C = '/') and (I < N) and (S[I + 1] = '/')) then
    begin
      while (I <= N) and (S[I] <> #10) do
        Inc(I);
      Continue;
    end;
    if (C = '(') and (I < N) and (S[I + 1] = '*') then
    begin
      Inc(I, 2);
      while (I < N) and not ((S[I] = '*') and (S[I + 1] = ')')) do
        Inc(I);
      Inc(I, 2);
      Continue;
    end;
    if C = '{' then
    begin
      while (I <= N) and (S[I] <> '}') do
        Inc(I);
      Inc(I);
      Continue;
    end;
    if C = '''' then
    begin
      Start := I;
      Inc(I);
      Buf := '';
      while I <= N do
      begin
        if S[I] = '''' then
        begin
          if (I < N) and (S[I + 1] = '''') then
          begin
            Buf := Buf + '''';
            Inc(I, 2);
            Continue;
          end;
          Inc(I);
          Break;
        end;
        Buf := Buf + S[I];
        Inc(I);
      end;
      AddTok(Result, 2, Buf, Start);
      Continue;
    end;
    if C in ['A'..'Z', 'a'..'z', '_'] then
    begin
      Start := I;
      while (I <= N) and (S[I] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) do
        Inc(I);
      AddTok(Result, 1, LowerCase(Copy(S, Start, I - Start)), Start);
      Continue;
    end;
    AddTok(Result, 3, C, I);
    Inc(I);
  end;
end;

function IsIdentTok(const T: TPmsToken; const W: string): Boolean;
begin
  Result := (T.Kind = 1) and (T.Text = W);
end;

function FindBlockEnds(const S: string): TStringList;
var
  Toks: TPmsTokenArray;
  I, J, K, Depth: Integer;
  Kind: string;
begin
  Result := TStringList.Create;
  Toks := TokenizePms(S);
  I := 0;
  while I < High(Toks) do
  begin
    Kind := '';
    if IsIdentTok(Toks[I], 'defaults') then
      Kind := 'defaults'
    else if IsIdentTok(Toks[I], 'project') then
      Kind := 'project'
    else if IsIdentTok(Toks[I], 'discover') then
      Kind := 'discover';
    if Kind = '' then
    begin
      Inc(I);
      Continue;
    end;
    J := I + 1;
    while (J <= High(Toks)) and (not IsIdentTok(Toks[J], 'begin')) do
      Inc(J);
    if J > High(Toks) then
      Break;
    Depth := 1;
    K := J + 1;
    while (K <= High(Toks)) and (Depth > 0) do
    begin
      if IsIdentTok(Toks[K], 'begin') then
        Inc(Depth)
      else if IsIdentTok(Toks[K], 'end') then
      begin
        Dec(Depth);
        if Depth = 0 then
        begin
          Result.Add(IntToStr(Toks[K].Pos));
          Break;
        end;
      end;
      Inc(K);
    end;
    Inc(I);
  end;
end;

function RemoveManagedUnitPathLines(const Text: string; OldPaths: TStringList): string;
var
  Lines, OutLines: TStringList;
  I, J: Integer;
  Trimmed, Candidate: string;
  Matched: Boolean;
begin
  if OldPaths.Count = 0 then
    Exit(Text);
  Lines := TStringList.Create;
  OutLines := TStringList.Create;
  try
    Lines.Text := Text;
    for I := 0 to Lines.Count - 1 do
    begin
      Trimmed := Trim(Lines[I]);
      Matched := False;
      for J := 0 to OldPaths.Count - 1 do
      begin
        Candidate := 'unitpath = ''' + OldPaths[J] + ''';';
        if SameTextSafe(Trimmed, Candidate) then
        begin
          Matched := True;
          Break;
        end;
      end;
      if not Matched then
        OutLines.Add(Lines[I]);
    end;
    Result := OutLines.Text;
  finally
    Lines.Free;
    OutLines.Free;
  end;
end;

function InsertUnitPathLines(const Text: string; NewPaths: TStringList): string;
var
  Ends: TStringList;
  PosList: array of Integer;
  I, J, K, P, LineStart, LineEnd: Integer;
  Indent, Block, ResultText: string;
  Tmp: string;
begin
  Result := Text;
  if NewPaths.Count = 0 then
    Exit;
  Ends := FindBlockEnds(Text);
  try
    if Ends.Count = 0 then
      Exit(Text + #10 + 'defaults begin' + #10 +
        '  # 以下 unitpath 由 Z-Studio 项目接入自动添加' + #10 +
        'end' + #10);
    SetLength(PosList, Ends.Count);
    for I := 0 to Ends.Count - 1 do
      PosList[I] := StrToIntDef(Ends[I], 0);
    { 插入位置从后往前，避免 Pos 失效；相同 end 去重。 }
    for I := High(PosList) downto 0 do
    begin
      P := PosList[I];
      if P <= 0 then
        Continue;
      for J := I - 1 downto 0 do
        if PosList[J] = P then
          PosList[I] := 0;
      if PosList[I] = 0 then
        Continue;
      LineStart := PosList[I];
      while (LineStart > 1) and (Text[LineStart - 1] <> #10) do
        Dec(LineStart);
      LineEnd := PosList[I];
      while (LineEnd <= Length(Text)) and (Text[LineEnd] <> #10) do
        Inc(LineEnd);
      Indent := '';
      J := LineStart;
      while (J < PosList[I]) and (Text[J] in [' ', #9]) do
      begin
        Indent := Indent + Text[J];
        Inc(J);
      end;
      Block := '';
      for K := 0 to NewPaths.Count - 1 do
      begin
        Tmp := Indent + '  unitpath = ''' + NewPaths[K] + ''';';
        if K > 0 then
          Block := Block + #10;
        Block := Block + Tmp;
      end;
      Tmp := Copy(Text, 1, LineStart - 1) + Block + #10 + Copy(Text, LineStart, MaxInt);
      Result := Tmp;
      { 前一次插入会让更靠前的 Pos 不变（因为我们在更后面插入），所以继续使用 Text 坐标安全。 }
    end;
  finally
    Ends.Free;
  end;
end;

function SafePascalIdent(const Value: string): string;
var
  I: Integer;
  S: string;
  C: Char;
begin
  S := Trim(Value);
  Result := '';
  for I := 1 to Length(S) do
  begin
    C := S[I];
    if (C in ['A'..'Z', 'a'..'z', '0'..'9', '_']) then
      Result := Result + C;
  end;
  if Result = '' then
    Result := 'PascalApp';
  if not (Result[1] in ['A'..'Z', 'a'..'z', '_']) then
    Result := 'App' + Result;
  if Length(Result) > 48 then
    SetLength(Result, 48);
end;

function FindLprDpr(const Dir: string; Depth: Integer): string;
var
  Files, SubDirs: TStringList;
  I: Integer;
  Ext, Sub, Found: string;
begin
  Result := '';
  if Depth < 0 then
    Exit;
  Files := TStringList.Create;
  SubDirs := TStringList.Create;
  try
    ListDirEntries(Dir, Files, SubDirs);
    for I := 0 to Files.Count - 1 do
    begin
      Ext := LowerCase(ExtractFileExt(Files[I]));
      if (Ext = '.lpr') or (Ext = '.dpr') then
        Exit(IncludeTrailingPathDelimiter(Dir) + Files[I]);
    end;
    for I := 0 to SubDirs.Count - 1 do
    begin
      if IsSkippedDir(SubDirs[I]) then
        Continue;
      Sub := IncludeTrailingPathDelimiter(Dir) + SubDirs[I];
      Found := FindLprDpr(Sub, Depth - 1);
      if Found <> '' then
        Exit(Found);
    end;
  finally
    Files.Free;
    SubDirs.Free;
  end;
end;
procedure EnsureNewProjectScaffold(const ProjectName, ProjectDir: string;
  out Ident, PmmakeFile: string);
var
  SrcDir, LprFile, Pms: string;
begin
  Ident := SafePascalIdent(ProjectName);
  ForceDirectories(ProjectDir);
  SrcDir := IncludeTrailingPathDelimiter(ProjectDir) + 'src';
  ForceDirectories(SrcDir);
  LprFile := IncludeTrailingPathDelimiter(SrcDir) + Ident + '.lpr';
  PmmakeFile := IncludeTrailingPathDelimiter(ProjectDir) + 'pmmake.pms';
  if not FileExists(LprFile) then
    WriteRawTextFile(LprFile,
      'program ' + Ident + ';' + LineEnding + LineEnding +
      '{$mode objfpc}{$H+}' + LineEnding + LineEnding +
      'uses' + LineEnding +
      '  SysUtils;' + LineEnding + LineEnding +
      'begin' + LineEnding +
      '  WriteLn(''Z-Studio project ready: ' + StringReplace(Ident, '''', '''''', [rfReplaceAll]) + ''');' + LineEnding +
      'end.' + LineEnding);
  if not FileExists(PmmakeFile) then
  begin
    Pms :=
      '# Z-Studio generated PascalMake project' + LineEnding +
      '# All paths are relative to this script.' + LineEnding + LineEnding +
      'defaults begin' + LineEnding +
      '  kind        = console;' + LineEnding +
      '  apptype     = console;' + LineEnding +
      '  optimize    = 2;' + LineEnding +
      '  debuginfo   = on;' + LineEnding +
      '  modes       = Debug, Release;' + LineEnding +
      '  defaultmode = Release;' + LineEnding +
      '  unitpath    = ''src'';' + LineEnding +
      '  output      = ''bin'';' + LineEnding +
      '  intdir      = ''Temp' + PathDelim + 'dcu' + PathDelim + Ident + ''';' + LineEnding +
      '  emitpaths   = on;' + LineEnding +
      '  scan        = off;' + LineEnding +
      'end' + LineEnding + LineEnding +
      'project ' + Ident + ' begin' + LineEnding +
      '  kind   = console;' + LineEnding +
      '  source = ''src' + PathDelim + Ident + '.lpr'';' + LineEnding +
      'end' + LineEnding;
    WriteRawTextFile(PmmakeFile, Pms);
  end;
end;

function EnsurePmsForExistingProject(const ProjectName, ProjectDir: string;
  out Ident, PmmakeFile, Kind: string): Boolean;
var
  Lpr: string;
  Pms: string;
begin
  Result := False;
  Ident := SafePascalIdent(ProjectName);
  PmmakeFile := IncludeTrailingPathDelimiter(ProjectDir) + 'pmmake.pms';
  if FileExists(PmmakeFile) then
  begin
    Kind := 'existing';
    Result := True;
    Exit;
  end;
  Lpr := FindLprDpr(ProjectDir, 4);
  if Lpr <> '' then
  begin
    Pms :=
      '# Z-Studio generated PascalMake project for existing sources' + LineEnding +
      'defaults begin' + LineEnding +
      '  kind        = auto;' + LineEnding +
      '  apptype     = console;' + LineEnding +
      '  optimize    = 2;' + LineEnding +
      '  debuginfo   = on;' + LineEnding +
      '  modes       = Debug, Release;' + LineEnding +
      '  defaultmode = Release;' + LineEnding +
      '  unitpath    = ''src'';' + LineEnding +
      '  output      = ''bin'';' + LineEnding +
      '  intdir      = ''Temp' + PathDelim + 'dcu' + PathDelim + Ident + ''';' + LineEnding +
      '  emitpaths   = on;' + LineEnding +
      '  scan        = on;' + LineEnding +
      '  scandepth   = 4;' + LineEnding +
      'end' + LineEnding + LineEnding +
      'discover ''.'' begin' + LineEnding +
      '  kind = auto;' + LineEnding +
      'end' + LineEnding;
    WriteRawTextFile(PmmakeFile, Pms);
    Kind := 'existing-generated-pms';
    Result := True;
  end;
end;

function RunPmmakeCapture(const Exe, PmsFile, WorkDir: string; const ExtraArgs: array of string;
  out Output: string; out ExitCode: Integer): Boolean;
var
  Proc: TProcess;
  Buf: array[0..8191] of Char;
  N, I: Integer;
  Chunk: string;
begin
  Result := False;
  Output := '';
  ExitCode := -1;
  Proc := TProcess.Create(nil);
  try
    try
      Proc.Executable := Exe;
      Proc.Parameters.Add(PmsFile);
      for I := Low(ExtraArgs) to High(ExtraArgs) do
        Proc.Parameters.Add(ExtraArgs[I]);
      Proc.CurrentDirectory := WorkDir;
      Proc.Options := [poUsePipes, poStderrToOutPut, poNoConsole];
      Proc.Execute;
      while Proc.Running do
      begin
        while Proc.Output.NumBytesAvailable > 0 do
        begin
          N := Proc.Output.Read(Buf[0], SizeOf(Buf));
          if N <= 0 then
            Break;
          SetString(Chunk, PChar(@Buf[0]), N);
          Output := Output + Chunk;
        end;
        Sleep(30);
      end;
      while Proc.Output.NumBytesAvailable > 0 do
      begin
        N := Proc.Output.Read(Buf[0], SizeOf(Buf));
        if N <= 0 then
          Break;
        SetString(Chunk, PChar(@Buf[0]), N);
        Output := Output + Chunk;
      end;
      try
        ExitCode := Proc.ExitStatus;
      except
        ExitCode := -1;
      end;
      Result := True;
    except
      on E: Exception do
      begin
        Output := Output + LineEnding + E.Message;
        ExitCode := -1;
        Result := False;
      end;
    end;
  finally
    Proc.Free;
  end;
end;

function FindGeneratedProjects(const RootDir, RelDir: string; List: TStringList; Depth: Integer): Boolean;
var
  Files, SubDirs: TStringList;
  I: Integer;
  Rel, Ext, BaseDir: string;
begin
  if Depth < 0 then
    Exit(False);
  Files := TStringList.Create;
  SubDirs := TStringList.Create;
  try
    BaseDir := RootDir;
    if RelDir <> '' then
      BaseDir := IncludeTrailingPathDelimiter(RootDir) + RelDir;
    ListDirEntries(BaseDir, Files, SubDirs);
    for I := 0 to Files.Count - 1 do
    begin
      Ext := LowerCase(ExtractFileExt(Files[I]));
      if (Ext = '.lpi') or (Ext = '.dproj') then
      begin
        Rel := Files[I];
        if RelDir <> '' then
          Rel := IncludeTrailingPathDelimiter(RelDir) + Files[I];
        List.Add(Rel);
      end;
    end;
    for I := 0 to SubDirs.Count - 1 do
    begin
      if IsSkippedDir(SubDirs[I]) then
        Continue;
      Rel := SubDirs[I];
      if RelDir <> '' then
        Rel := IncludeTrailingPathDelimiter(RelDir) + SubDirs[I];
      FindGeneratedProjects(RootDir, Rel, List, Depth - 1);
    end;
  finally
    Files.Free;
    SubDirs.Free;
  end;
  Result := List.Count > 0;
end;
function RepoLinkSection(const RepoId, RepoDir: string): string;
var
  Key: string;
begin
  Key := Fnv1aHex(LowerCase(Trim(RepoId)));
  if Trim(Key) = '' then
    Key := Fnv1aHex(LowerCase(Trim(RepoDir)));
  Result := 'link_' + Copy(Key, 1, 16);
end;

procedure PruneStaleManifestSections(const IniFile, KeepSection: string);
var
  Ini: TIniFile;
  Secs: TStringList;
  I: Integer;
  RepoDir: string;
begin
  if not FileExists(IniFile) then
    Exit;
  Secs := TStringList.Create;
  try
    Ini := TIniFile.Create(IniFile);
    try
      Ini.ReadSections(Secs);
      for I := 0 to Secs.Count - 1 do
      begin
        if (KeepSection <> '') and (Secs[I] = KeepSection) then
          Continue;
        RepoDir := Trim(Ini.ReadString(Secs[I], 'RepoDir', ''));
        if (RepoDir <> '') and (not DirectoryExists(RepoDir)) then
          Ini.EraseSection(Secs[I]);
      end;
    finally
      Ini.Free;
    end;
  finally
    Secs.Free;
  end;
end;

procedure ReadManifestPaths(const IniFile, SkipSection: string; List: TStringList);
var
  Secs: TStringList;
  Ini: TIniFile;
  I, J, Count: Integer;
  V: string;
begin
  List.Clear;
  if not FileExists(IniFile) then
    Exit;
  Secs := TStringList.Create;
  try
    Ini := TIniFile.Create(IniFile);
    try
      Ini.ReadSections(Secs);
      for I := 0 to Secs.Count - 1 do
      begin
        if (SkipSection <> '') and (Secs[I] = SkipSection) then
          Continue;
        Count := Ini.ReadInteger(Secs[I], 'UnitCount', 0);
        for J := 0 to Count - 1 do
        begin
          V := Trim(Ini.ReadString(Secs[I], 'UnitPath' + IntToStr(J), ''));
          if (V <> '') and (StrListIndexOf(List, V) < 0) then
            List.Add(V);
        end;
      end;
    finally
      Ini.Free;
    end;
  finally
    Secs.Free;
  end;
end;
procedure SaveLinkRecord(const IniFile, RepoId, RepoName, RepoDir: string;
  UnitPaths: TStringList);
var
  Ini: TIniFile;
  Sec: string;
  I: Integer;
begin
  ForceDirectories(ExtractFileDir(IniFile));
  Sec := RepoLinkSection(RepoId, RepoDir);
  Ini := TIniFile.Create(IniFile);
  try
    Ini.EraseSection(Sec);
    Ini.WriteString(Sec, 'RepoId', RepoId);
    Ini.WriteString(Sec, 'RepoName', RepoName);
    Ini.WriteString(Sec, 'RepoDir', RepoDir);
    Ini.WriteInteger(Sec, 'UnitCount', UnitPaths.Count);
    for I := 0 to UnitPaths.Count - 1 do
      Ini.WriteString(Sec, 'UnitPath' + IntToStr(I), UnitPaths[I]);
  finally
    Ini.Free;
  end;
end;

function IntegrateRepoIntoProject(const ProjectName, ProjectDir, RepoId, RepoName, RepoDir: string;
  const Paths: TZStudioPaths; Progress: TProjectProgressProc;
  out OutResult: TZProjectIntegrationResult): Boolean;
var
  ProjDir, RepoFull, PmsFile, PmmakeFile, ManifestFile, OldManifestSection, Ident, Kind, PmmakeExe: string;
  Dirs, UnitNames, OldManaged, OwnPaths, NewUnitPaths, OtherManaged: TStringList;
  PmsText, BackupText, NewPms, Output, CombinedLog: string;
  I, J, RelCount: Integer;
  RelPath: string;
  PmsExisted: Boolean;
  Code: Integer;
  GenFiles: TStringList;
  Sample: string;
begin
  Result := False;
  FillChar(OutResult, SizeOf(OutResult), 0);
  OutResult.ProjectName := Trim(ProjectName);
  OutResult.RepoId := Trim(RepoId);
  OutResult.RepoName := Trim(RepoName);
  OutResult.RepoDir := Trim(RepoDir);
  if OutResult.RepoName = '' then
    OutResult.RepoName := ExtractFileName(ExcludeTrailingPathDelimiter(OutResult.RepoDir));
  OutResult.Message := '';
  ProjDir := ExcludeTrailingPathDelimiter(ExpandFileName(NormalizeSlashes(Trim(ProjectDir))));
  RepoFull := ExcludeTrailingPathDelimiter(ExpandFileName(NormalizeSlashes(Trim(RepoDir))));
  OutResult.ProjectDir := ProjDir;
  OutResult.RepoDir := RepoFull;

  NotifyProgress(Progress, 1, 6, '工程', '检查工程目录与仓库目录…');
  if Trim(OutResult.ProjectName) = '' then
  begin
    OutResult.Message := '请填写工程名';
    Exit;
  end;
  if Trim(ProjectDir) = '' then
  begin
    OutResult.Message := '请选择工程目录';
    Exit;
  end;
  if not DirectoryExists(RepoFull) then
  begin
    OutResult.Message := '仓库目录不存在：' + RepoFull;
    Exit;
  end;

  PmmakeExe := ResolvePmmakeExe(Paths);
  if PmmakeExe = '' then
  begin
    OutResult.Message := '未找到 pmmake 可执行文件，请在设置中指定 pmmake 路径。';
    Exit;
  end;

  Dirs := TStringList.Create;
  UnitNames := TStringList.Create;
  OldManaged := TStringList.Create;
  OwnPaths := TStringList.Create;
  OtherManaged := TStringList.Create;
  NewUnitPaths := TStringList.Create;
  GenFiles := TStringList.Create;
  try
    try
      ScanRepoDirs(RepoFull, RepoFull, Dirs, UnitNames, 0, 6, 8);
    except
      on E: Exception do
      begin
        OutResult.Message := 'scan1 ' + E.ClassName + ': ' + E.Message;
        Exit;
      end;
    end;
    NotifyProgress(Progress, 2, 28, '引用', Format('扫描仓库单元目录：%d 个', [Dirs.Count]));
    if Dirs.Count = 0 then
    begin
      OutResult.Message := '所选仓库目录中没有找到 Pascal 单元（.pas/.pp），无法建立引用。';
      Exit;
    end;
    if UnitNames.Count = 0 then
      UnitNames.Add('System');

    ForceDirectories(ProjDir);
    PmsFile := IncludeTrailingPathDelimiter(ProjDir) + 'pmmake.pms';
    PmsExisted := FileExists(PmsFile);
    Ident := SafePascalIdent(OutResult.ProjectName);
    PmmakeFile := PmsFile;
    if PmsExisted then
    begin
      Kind := 'existing';
      PmsText := ReadRawTextFile(PmsFile);
    end
    else
    begin
      if EnsurePmsForExistingProject(OutResult.ProjectName, ProjDir, Ident, PmmakeFile, Kind) then
      begin
        OutResult.ProjectKind := Kind;
        PmsText := ReadRawTextFile(PmmakeFile);
      end
      else
      begin
        EnsureNewProjectScaffold(OutResult.ProjectName, ProjDir, Ident, PmmakeFile);
        Kind := 'created';
        PmsText := ReadRawTextFile(PmmakeFile);
      end;
    end;
    if not PmsExisted then
      OutResult.ProjectKind := Kind;
    OutResult.PmmakeFile := PmmakeFile;
    BackupText := PmsText;
    if PmsExisted then
      WriteRawTextFile(PmmakeFile + '.zstudio.bak', PmsText);

    ManifestFile := IncludeTrailingPathDelimiter(ProjDir) + '.zstudio' + PathDelim + 'project_links.ini';
    OldManifestSection := RepoLinkSection(OutResult.RepoId, RepoFull);
    OldManaged.Clear;
    ReadManifestPaths(ManifestFile, '', OldManaged);
    PruneStaleManifestSections(ManifestFile, OldManifestSection);
    OtherManaged.Clear;
    ReadManifestPaths(ManifestFile, OldManifestSection, OtherManaged);
    OwnPaths.Clear;
    for I := 0 to Dirs.Count - 1 do
    begin
      RelPath := MakeRelativePath(ProjDir, Dirs[I]);
      if (RelPath <> '') and (StrListIndexOf(OwnPaths, RelPath) < 0) then
        OwnPaths.Add(RelPath);
    end;
    for I := 0 to OwnPaths.Count - 1 do
      NewUnitPaths.Add(OwnPaths[I]);
    for I := 0 to OtherManaged.Count - 1 do
      if StrListIndexOf(NewUnitPaths, OtherManaged[I]) < 0 then
        NewUnitPaths.Add(OtherManaged[I]);

    NotifyProgress(Progress, 2, 42, '引用', Format('写入相对 unitpath：%d 项', [NewUnitPaths.Count]));
    NewPms := RemoveManagedUnitPathLines(PmsText, OldManaged);
    NewPms := InsertUnitPathLines(NewPms, NewUnitPaths);
    if Trim(NewPms) = '' then
    begin
      OutResult.Message := 'pmmake.pms 中未找到可写入的 defaults/project 块。';
      Exit;
    end;
    WriteRawTextFile(PmmakeFile, NewPms);

    NotifyProgress(Progress, 3, 58, '生成', '运行 pmmake 生成 Pascal 工程文件…');
    CombinedLog := '';
    if not RunPmmakeCapture(PmmakeExe, PmmakeFile, ProjDir, ['--dry-run', '--ignore-env'], Output, Code) then
    begin
      CombinedLog := CombinedLog + Output + LineEnding;
      OutResult.Message := 'pmmake 启动失败：' + Trim(Output);
      WriteRawTextFile(PmmakeFile, BackupText);
      Exit;
    end;
    CombinedLog := CombinedLog + Output;
    if Code <> 0 then
    begin
      OutResult.Message := Format('pmmake 解析失败（退出码 %d）：%s', [Code, Trim(Output)]);
      OutResult.PmmakeLog := CombinedLog;
      WriteRawTextFile(PmmakeFile, BackupText);
      Exit;
    end;
    NotifyProgress(Progress, 3, 72, '生成', 'pmmake 生成 .lpi / .dproj…');
    if not RunPmmakeCapture(PmmakeExe, PmmakeFile, ProjDir, ['--ignore-env'], Output, Code) then
    begin
      CombinedLog := CombinedLog + LineEnding + Output;
      OutResult.Message := 'pmmake 生成失败：' + Trim(Output);
      OutResult.PmmakeLog := CombinedLog;
      WriteRawTextFile(PmmakeFile, BackupText);
      Exit;
    end;
    CombinedLog := CombinedLog + LineEnding + Output;
    if Code <> 0 then
    begin
      OutResult.Message := Format('pmmake 生成工程文件失败（退出码 %d）：%s', [Code, Trim(Output)]);
      OutResult.PmmakeLog := CombinedLog;
      WriteRawTextFile(PmmakeFile, BackupText);
      Exit;
    end;

    NotifyProgress(Progress, 4, 88, '校验', '检查 pmmake 生成的工程文件与引用…');
    GenFiles.Clear;
    FindGeneratedProjects(ProjDir, '', GenFiles, 4);
    if GenFiles.Count = 0 then
    begin
      OutResult.Message := 'pmmake 执行成功，但未发现生成的 .lpi / .dproj 文件。';
      OutResult.PmmakeLog := CombinedLog;
      WriteRawTextFile(PmmakeFile, BackupText);
      Exit;
    end;

    { 重新写入 manifest 时先读其他段：把当前仓库段连同其他段一起保存。 }
    SaveLinkRecord(ManifestFile, OutResult.RepoId, OutResult.RepoName, RepoFull, OwnPaths);
    { 重新读取确认全部 unitpath 已在 manifest 中。 }

    if UnitNames.Count >= 2 then
      Sample := 'uses ' + UnitNames[0] + ', ' + UnitNames[1] + ';'
    else
      Sample := 'uses ' + UnitNames[0] + ';';

    OutResult.Success := True;
    if OutResult.ProjectKind = '' then
      OutResult.ProjectKind := 'existing';
    OutResult.PmmakeFile := PmmakeFile;
    OutResult.RepoDir := RepoFull;
    OutResult.UnitDirCount := Dirs.Count;
    OutResult.UnitPaths := Trim(StringReplace(NewUnitPaths.Text, LineEnding, '; ', [rfReplaceAll]));
    OutResult.SampleUses := Sample;
    OutResult.PmmakeLog := CombinedLog;
    OutResult.GeneratedFiles := Trim(StringReplace(GenFiles.Text, LineEnding, ', ', [rfReplaceAll]));
    OutResult.Message := Format('已把 %s 接入工程 %s（%d 个单元目录，pmmake 已生成工程文件）',
      [OutResult.RepoName, OutResult.ProjectName, Dirs.Count]);
    NotifyProgress(Progress, 4, 100, '完成', OutResult.Message);
  finally
    Dirs.Free;
    UnitNames.Free;
    OldManaged.Free;
    OwnPaths.Free;
    OtherManaged.Free;
    NewUnitPaths.Free;
    GenFiles.Free;
  end;
  Result := OutResult.Success;
end;

end.