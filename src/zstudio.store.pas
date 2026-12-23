unit ZStudio.Store;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, SQLite3Dyn, FileUtil,
  ZStudio.Db, ZStudio.Util;

type
  TSearchItem = class
  public
    Kind: string;
    Id: string;
    Title: string;
    Subtitle: string;
    Category: string;
    RepoId: string;
    Image: string;
    Featured: Integer;
    LocalStatus: string;
    Url: string;
    GiteeUrl: string;
    Language: string;
    License: string;
    Visibility: string;
    Task: string;
    ProjectId: string;
    Source: string;
    Status: string;
    Product: string;
    Summary: string;
    Problem: string;
    Scenarios: string;
    InputOutput: string;
    Dependencies: string;
    ClickPath: string;
    BuildHint: string;
    Body: string;
    ExeName: string;
    ExeRel: string;
    LocalDirHint: string;
    PrimaryDemoId: string;
    RequiresLocalService: Boolean;
    HasCode: Boolean;
    Archived: Boolean;
    Downloads: Int64;
    Likes: Int64;
    CodeLines: Int64;
    SizeMb: Double;
    DownloadCount: Integer;
    RepoCount: Integer;
    ModelCount: Integer;
    constructor Create;
  end;

  TZStudioCounts = record
    Repos: Integer;
    Demos: Integer;
    Models: Integer;
    Knowledge: Integer;
  end;

  TZStudioStore = class
  private
    FDb: TZStudioDb;
    procedure FillSearchItem(Item: TSearchItem; Q: TZStudioQuery);
    function BuildWhere(const Query, Kind, Category: string; Params: TStringList): string;
  public
    constructor Create(const DbFile: string);
    destructor Destroy; override;
    property Db: TZStudioDb read FDb;
    procedure LoadCounts(out Counts: TZStudioCounts);
    function GetMeta(const Key: string): string;
    function Search(const Query, Kind, Category: string; Limit: Integer; out Total: Integer): TList;
    function GetItem(const Kind, Id: string): TSearchItem;
    function GetCategories(const Kind: string): TStringList;
    function ImportKnowledgeDir(const Dir: string; out Imported, Skipped: Integer; out Error: string): Boolean;
    procedure SetLocalState(const Kind, Id, Status, LocalPath, Detail: string);
    function GetLocalState(const Kind, Id: string): string;
    function AddJob(const Kind, EntityId: string): Int64;
    procedure FinishJob(JobId: Int64; const Status, Message, Log: string);
    function CountByKind(const Kind: string): Integer;
  end;

implementation

function NowText: string;
begin
  Result := FormatDateTime('yyyy-mm-dd hh:nn:ss', Now);
end;

constructor TSearchItem.Create;
begin
  inherited Create;
  Featured := 0;
  RequiresLocalService := False;
  HasCode := True;
  Archived := False;
  Downloads := 0;
  Likes := 0;
  CodeLines := 0;
  SizeMb := 0;
  DownloadCount := 0;
  RepoCount := 0;
  ModelCount := 0;
end;

constructor TZStudioStore.Create(const DbFile: string);
begin
  inherited Create;
  FDb := TZStudioDb.Create;
  FDb.Open(DbFile);
end;

destructor TZStudioStore.Destroy;
begin
  FDb.Free;
  inherited Destroy;
end;

procedure TZStudioStore.LoadCounts(out Counts: TZStudioCounts);
var
  Q: TZStudioQuery;
begin
  Counts.Repos := 0;
  Counts.Demos := 0;
  Counts.Models := 0;
  Counts.Knowledge := 0;
  Q := FDb.Query('SELECT (SELECT COUNT(*) FROM repos),(SELECT COUNT(*) FROM demos),(SELECT COUNT(*) FROM models),(SELECT COUNT(*) FROM knowledge)');
  try
    if Q.Step then
    begin
      Counts.Repos := Q.ColInt(0);
      Counts.Demos := Q.ColInt(1);
      Counts.Models := Q.ColInt(2);
      Counts.Knowledge := Q.ColInt(3);
    end;
  finally
    Q.Free;
  end;
end;

function TZStudioStore.CountByKind(const Kind: string): Integer;
var
  Q: TZStudioQuery;
begin
  Q := FDb.Query('SELECT COUNT(*) FROM search_index WHERE kind=?');
  try
    Q.BindText(Kind);
    if Q.Step then
      Result := Q.ColInt(0)
    else
      Result := 0;
  finally
    Q.Free;
  end;
end;

function TZStudioStore.GetMeta(const Key: string): string;
var
  Q: TZStudioQuery;
begin
  Result := '';
  Q := FDb.Query('SELECT value FROM meta WHERE key=?');
  try
    Q.BindText(Key);
    if Q.Step then
      Result := Q.ColText(0);
  finally
    Q.Free;
  end;
end;

function TZStudioStore.BuildWhere(const Query, Kind, Category: string; Params: TStringList): string;
var
  Token, S: string;
  I: Integer;

  procedure AddToken(const T: string);
  var
    Pat: string;
  begin
    if T = '' then
      Exit;
    Pat := '%' + EscapeLike(T) + '%';
    Result := Result + ' AND (s.title LIKE ? ESCAPE ''\'' OR s.search_text LIKE ? ESCAPE ''\'')';
    Params.Add(Pat);
    Params.Add(Pat);
  end;

begin
  Result := ' WHERE 1=1';
  Params.Clear;
  if Trim(Kind) <> '' then
  begin
    if not SameText(Kind, 'all') then
    begin
      Result := Result + ' AND s.kind = ?';
      Params.Add(LowerCase(Trim(Kind)));
    end;
  end;
  if Trim(Category) <> '' then
  begin
    if not SameText(Category, 'all') then
    begin
      Result := Result + ' AND s.category = ?';
      Params.Add(Trim(Category));
    end;
  end;
  S := Trim(Query);
  Token := '';
  for I := 1 to Length(S) do
  begin
    if S[I] <= ' ' then
    begin
      AddToken(Trim(Token));
      Token := '';
    end
    else
      Token := Token + S[I];
  end;
  AddToken(Trim(Token));
end;

procedure TZStudioStore.FillSearchItem(Item: TSearchItem; Q: TZStudioQuery);
begin
  Item.Kind := Q.ColText(0);
  Item.Id := Q.ColText(1);
  Item.Title := Q.ColText(2);
  Item.Subtitle := Q.ColText(3);
  Item.Category := Q.ColText(4);
  Item.RepoId := Q.ColText(5);
  Item.Image := Q.ColText(6);
  Item.Featured := Q.ColInt(7);
  Item.LocalStatus := Q.ColText(8);
end;

function TZStudioStore.Search(const Query, Kind, Category: string; Limit: Integer; out Total: Integer): TList;
var
  Params: TStringList;
  Where, Sql, CountSql: string;
  I: Integer;
  Q: TZStudioQuery;
  Item: TSearchItem;
  EffLimit: Integer;
begin
  Result := TList.Create;
  Total := 0;
  EffLimit := Limit;
  if EffLimit <= 0 then
    EffLimit := 500;
  Params := TStringList.Create;
  try
    Where := BuildWhere(Query, Kind, Category, Params);
    CountSql := 'SELECT COUNT(*) FROM search_index s' + Where;
    Q := FDb.Query(CountSql);
    try
      for I := 0 to Params.Count - 1 do
        Q.BindText(Params[I]);
      if Q.Step then
        Total := Q.ColInt(0);
    finally
      Q.Free;
    end;
    Sql := 'SELECT s.kind,s.entity_id,s.title,s.subtitle,s.category,s.repo_id,s.image,s.featured, ' +
      'COALESCE(ls.status,'''') FROM search_index s ' +
      'LEFT JOIN local_state ls ON ls.entity_type=s.kind AND ls.entity_id=s.entity_id' +
      Where +
      ' ORDER BY s.featured DESC, CASE s.kind WHEN ''demo'' THEN 1 WHEN ''repo'' THEN 2 WHEN ''model'' THEN 3 ELSE 4 END, s.title COLLATE NOCASE' +
      ' LIMIT ?';
    Q := FDb.Query(Sql);
    try
      for I := 0 to Params.Count - 1 do
        Q.BindText(Params[I]);
      Q.BindInt(EffLimit);
      while Q.Step do
      begin
        Item := TSearchItem.Create;
        FillSearchItem(Item, Q);
        Result.Add(Item);
      end;
    finally
      Q.Free;
    end;
  finally
    Params.Free;
  end;
end;

function TZStudioStore.GetItem(const Kind, Id: string): TSearchItem;
var
  Q: TZStudioQuery;
  K: string;
begin
  Result := nil;
  K := LowerCase(Trim(Kind));
  try
    if K = 'demo' then
    begin
      Q := FDb.Query(
        'SELECT d.id,d.repo_id,d.name,d.product,d.category,d.summary,d.problem,d.scenarios,' +
        'd.input_output,d.dependencies,d.requires_local_service,d.exe_name,d.exe_rel,d.local_dir_hint,' +
        'd.image,d.status,d.click_path,d.build_hint,d.featured,COALESCE(r.url,''''),COALESCE(r.gitee_url,''''),' +
        'COALESCE(r.language,''''),COALESCE(r.license,''''),COALESCE(ls.status,''''),COALESCE(r.gitee_url,'''') ' +
        'FROM demos d LEFT JOIN repos r ON r.id=d.repo_id ' +
        'LEFT JOIN local_state ls ON ls.entity_type=''demo'' AND ls.entity_id=d.id WHERE d.id=?');
      try
        Q.BindText(Id);
        if Q.Step then
        begin
          Result := TSearchItem.Create;
          Result.Kind := 'demo';
          Result.Id := Q.ColText(0);
          Result.RepoId := Q.ColText(1);
          Result.Product := Q.ColText(1);
          Result.Title := Q.ColText(2);
          Result.Subtitle := Q.ColText(1) + ' · ' + Q.ColText(11);
          Result.Category := Q.ColText(4);
          Result.Summary := Q.ColText(5);
          Result.Problem := Q.ColText(6);
          Result.Scenarios := Q.ColText(7);
          Result.InputOutput := Q.ColText(8);
          Result.Dependencies := Q.ColText(9);
          Result.RequiresLocalService := Q.ColInt(10) <> 0;
          Result.ExeName := Q.ColText(11);
          Result.ExeRel := Q.ColText(12);
          Result.LocalDirHint := Q.ColText(13);
          Result.Image := Q.ColText(14);
          Result.Status := Q.ColText(15);
          Result.ClickPath := Q.ColText(16);
          Result.BuildHint := Q.ColText(17);
          Result.Featured := Q.ColInt(18);
          Result.Url := Q.ColText(19);
          Result.GiteeUrl := Q.ColText(20);
          Result.Language := Q.ColText(21);
          Result.License := Q.ColText(22);
          Result.LocalStatus := Q.ColText(23);
          Result.GiteeUrl := Q.ColText(24);
        end;
      finally
        Q.Free;
      end;
      Exit;
    end;
    if K = 'repo' then
    begin
      Q := FDb.Query(
        'SELECT r.id,r.name,r.url,r.gitee_url,r.category,r.language,r.summary,r.license,' +
        'r.size_mb,r.updated_at,r.has_code,r.code_lines,r.code_files,r.archived,r.featured,' +
        'r.primary_demo_id,r.build_hint,(SELECT COUNT(*) FROM demos d WHERE d.repo_id=r.id),' +
        '(SELECT COUNT(*) FROM models m WHERE m.project_id=r.id),COALESCE(ls.status,'''') ' +
        'FROM repos r LEFT JOIN local_state ls ON ls.entity_type=''repo'' AND ls.entity_id=r.id WHERE r.id=?');
      try
        Q.BindText(Id);
        if Q.Step then
        begin
          Result := TSearchItem.Create;
          Result.Kind := 'repo';
          Result.Id := Q.ColText(0);
          Result.Title := Q.ColText(1);
          Result.Url := Q.ColText(2);
          Result.GiteeUrl := Q.ColText(3);
          Result.Category := Q.ColText(4);
          Result.Language := Q.ColText(5);
          Result.Summary := Q.ColText(6);
          Result.License := Q.ColText(7);
          Result.SizeMb := StrToFloatDef(Q.ColText(8), 0);
          Result.Status := Q.ColText(9);
          Result.HasCode := Q.ColInt(10) <> 0;
          Result.Archived := Q.ColInt(13) <> 0;
          Result.CodeLines := Q.ColInt(11);
          Result.DownloadCount := Q.ColInt(12);
          Result.RepoCount := Q.ColInt(17);
          Result.ModelCount := Q.ColInt(18);
          Result.LocalStatus := Q.ColText(19);
          Result.BuildHint := Q.ColText(16);
          Result.PrimaryDemoId := Q.ColText(15);
          Result.ExeRel := Q.ColText(15);
          Result.Subtitle := Result.Category + ' · ' + Result.Language + ' · ' + Result.License;
        end;
      finally
        Q.Free;
      end;
      Exit;
    end;
    if K = 'model' then
    begin
      Q := FDb.Query(
        'SELECT m.id,m.owner,m.name,m.url,m.visibility,m.task,m.project_id,m.downloads,m.likes,' +
        'm.license,m.summary,COALESCE(r.url,''''),COALESCE(ls.status,'''') ' +
        'FROM models m LEFT JOIN repos r ON r.id=m.project_id ' +
        'LEFT JOIN local_state ls ON ls.entity_type=''model'' AND ls.entity_id=m.id WHERE m.id=?');
      try
        Q.BindText(Id);
        if Q.Step then
        begin
          Result := TSearchItem.Create;
          Result.Kind := 'model';
          Result.Id := Q.ColText(0);
          Result.ProjectId := Q.ColText(6);
          Result.Title := Q.ColText(0);
          Result.Url := Q.ColText(3);
          Result.Visibility := Q.ColText(4);
          Result.Task := Q.ColText(5);
          Result.Category := Q.ColText(5);
          Result.Downloads := Q.ColInt(7);
          Result.Likes := Q.ColInt(8);
          Result.License := Q.ColText(9);
          Result.Summary := Q.ColText(10);
          Result.GiteeUrl := '';
          Result.Subtitle := Result.Task + ' · ' + Result.Visibility + ' · ' + Result.License;
          Result.LocalStatus := Q.ColText(12);
          Result.RepoId := Result.ProjectId;
        end;
      finally
        Q.Free;
      end;
      Exit;
    end;
    if K = 'knowledge' then
    begin
      Q := FDb.Query('SELECT slug,title,kind,category,source,summary,body,updated_at,featured FROM knowledge WHERE slug=?');
      try
        Q.BindText(Id);
        if Q.Step then
        begin
          Result := TSearchItem.Create;
          Result.Kind := 'knowledge';
          Result.Id := Q.ColText(0);
          Result.Title := Q.ColText(1);
          Result.Status := Q.ColText(2);
          Result.Category := Q.ColText(3);
          Result.Source := Q.ColText(4);
          Result.Url := Result.Source;
          Result.Summary := Q.ColText(5);
          Result.Subtitle := Result.Category;
          Result.Body := Q.ColText(6);
          Result.LocalDirHint := Q.ColText(7);
          Result.Featured := Q.ColInt(8);
        end;
      finally
        Q.Free;
      end;
    end;
  except
    Result := nil;
  end;
end;

function TZStudioStore.GetCategories(const Kind: string): TStringList;
var
  Q: TZStudioQuery;
  K: string;
begin
  Result := TStringList.Create;
  Result.Sorted := True;
  Result.Duplicates := dupIgnore;
  K := LowerCase(Trim(Kind));
  if SameText(K, 'all') then
    K := '';
  Q := FDb.Query('SELECT DISTINCT category FROM search_index WHERE category<>'''' AND (?='''' OR kind=?) ORDER BY category');
  try
    Q.BindText(K);
    Q.BindText(K);
    while Q.Step do
      Result.Add(Q.ColText(0));
  finally
    Q.Free;
  end;
end;

procedure TZStudioStore.SetLocalState(const Kind, Id, Status, LocalPath, Detail: string);
var
  Stmt: Psqlite3_stmt;
begin
  Stmt := FDb.Prepare(
    'INSERT INTO local_state(entity_type,entity_id,status,local_path,detail,updated_at) VALUES(?,?,?,?,?,?) ' +
    'ON CONFLICT(entity_type,entity_id) DO UPDATE SET status=excluded.status,local_path=excluded.local_path,' +
    'detail=excluded.detail,updated_at=excluded.updated_at');
  try
    FDb.BindText(Stmt, 1, LowerCase(Trim(Kind)));
    FDb.BindText(Stmt, 2, Id);
    FDb.BindText(Stmt, 3, Status);
    FDb.BindText(Stmt, 4, LocalPath);
    FDb.BindText(Stmt, 5, Detail);
    FDb.BindText(Stmt, 6, NowText);
    if FDb.Step(Stmt) <> SQLITE_DONE then
      raise Exception.Create('local_state write failed: ' + FDb.LastError);
  finally
    FDb.Finalize(Stmt);
  end;
end;

function TZStudioStore.GetLocalState(const Kind, Id: string): string;
var
  Q: TZStudioQuery;
begin
  Result := '';
  Q := FDb.Query('SELECT COALESCE(status,'''') FROM local_state WHERE entity_type=? AND entity_id=?');
  try
    Q.BindText(LowerCase(Trim(Kind)));
    Q.BindText(Id);
    if Q.Step then
      Result := Q.ColText(0);
  finally
    Q.Free;
  end;
end;

function TZStudioStore.AddJob(const Kind, EntityId: string): Int64;
var
  Stmt: Psqlite3_stmt;
begin
  Stmt := FDb.Prepare('INSERT INTO jobs(kind,entity_id,status,message,log,created_at,finished_at) VALUES(?,?,?,?,?,?,?)');
  try
    FDb.BindText(Stmt, 1, Kind);
    FDb.BindText(Stmt, 2, EntityId);
    FDb.BindText(Stmt, 3, 'running');
    FDb.BindText(Stmt, 4, '');
    FDb.BindText(Stmt, 5, '');
    FDb.BindText(Stmt, 6, NowText);
    FDb.BindText(Stmt, 7, '');
    if FDb.Step(Stmt) <> SQLITE_DONE then
      raise Exception.Create('job create failed: ' + FDb.LastError);
    Result := FDb.LastInsertRowId;
  finally
    FDb.Finalize(Stmt);
  end;
end;

procedure TZStudioStore.FinishJob(JobId: Int64; const Status, Message, Log: string);
var
  Stmt: Psqlite3_stmt;
  TruncLog: string;
begin
  TruncLog := Log;
  if Length(TruncLog) > 16000 then
    TruncLog := Copy(TruncLog, Length(TruncLog) - 16000 + 1, 16000);
  Stmt := FDb.Prepare('UPDATE jobs SET status=?,message=?,log=?,finished_at=? WHERE id=?');
  try
    FDb.BindText(Stmt, 1, Status);
    FDb.BindText(Stmt, 2, Message);
    FDb.BindText(Stmt, 3, TruncLog);
    FDb.BindText(Stmt, 4, NowText);
    FDb.BindInt(Stmt, 5, JobId);
    if FDb.Step(Stmt) <> SQLITE_DONE then
      raise Exception.Create('job finish failed: ' + FDb.LastError);
  finally
    FDb.Finalize(Stmt);
  end;
end;

function ExtractTitleAndSummary(const Text, RelName: string; out Title, Summary: string): Boolean;
var
  Lines: TStringList;
  I: Integer;
  L: string;
begin
  Result := False;
  Title := ChangeFileExt(ExtractFileName(RelName), '');
  Summary := '';
  Lines := TStringList.Create;
  try
    Lines.Text := Text;
    for I := 0 to Lines.Count - 1 do
    begin
      L := Trim(Lines[I]);
      if (Length(L) > 2) and (Copy(L, 1, 2) = '# ') then
      begin
        Title := Trim(Copy(L, 3, MaxInt));
        Continue;
      end;
      if (Summary = '') and (L <> '') and (Copy(L, 1, 1) <> '#') then
      begin
        if Length(L) > 180 then
          L := Copy(L, 1, 180) + '...';
        Summary := L;
        Break;
      end;
    end;
    Result := (Title <> '') and (Length(Text) > 0);
  finally
    Lines.Free;
  end;
end;

procedure CollectMarkdown(const Dir: string; List: TStringList);
var
  SR: TSearchRec;
  P: string;
begin
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*.*', faAnyFile, SR) = 0 then
  begin
    try
      repeat
        if (SR.Name = '.') or (SR.Name = '..') then
          Continue;
        P := IncludeTrailingPathDelimiter(Dir) + SR.Name;
        if (SR.Attr and faDirectory) <> 0 then
        begin
          if SameText(SR.Name, '.git') or SameText(SR.Name, 'Temp') or SameText(SR.Name, 'node_modules') then
            Continue;
          if (SR.Attr and faSymLink) = 0 then
            CollectMarkdown(P, List);
        end
        else if SameText(ExtractFileExt(SR.Name), '.md') or SameText(ExtractFileExt(SR.Name), '.txt') then
          List.Add(P);
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
  end;
end;

function TZStudioStore.ImportKnowledgeDir(const Dir: string; out Imported, Skipped: Integer; out Error: string): Boolean;
var
  Files: TStringList;
  I: Integer;
  Full, Rel, Text, Title, Summary, Slug, SearchText: string;
  Size: Int64;
  Stmt: Psqlite3_stmt;
begin
  Imported := 0;
  Skipped := 0;
  Error := '';
  Result := False;
  if not DirectoryExists(Dir) then
  begin
    Error := 'Knowledge directory not found: ' + Dir;
    Exit;
  end;
  Files := TStringList.Create;
  try
    CollectMarkdown(Dir, Files);
    for I := 0 to Files.Count - 1 do
    begin
      Full := Files[I];
      Rel := ExtractRelativePath(IncludeTrailingPathDelimiter(Dir), Full);
      Size := FileUtil.FileSize(Full);
      if (Size <= 0) or (Size > 4 * 1024 * 1024) then
      begin
        Inc(Skipped);
        Continue;
      end;
      try
        Text := ReadRawTextFile(Full);
      except
        Inc(Skipped);
        Continue;
      end;
      if not ExtractTitleAndSummary(Text, Rel, Title, Summary) then
      begin
        Inc(Skipped);
        Continue;
      end;
      Slug := 'local-' + Fnv1aHex(Dir + '|' + Rel);
      SearchText := Title + ' ' + Summary + ' ' + Text + ' local 知识 导入';
      Stmt := FDb.Prepare(
        'INSERT INTO knowledge(slug,title,kind,category,source,summary,body,keywords,featured,updated_at,search_text) ' +
        'VALUES(?,?,?,?,?,?,?,?,?,?,?) ON CONFLICT(slug) DO UPDATE SET title=excluded.title,summary=excluded.summary,' +
        'body=excluded.body,source=excluded.source,updated_at=excluded.updated_at,search_text=excluded.search_text');
      try
        FDb.BindText(Stmt, 1, Slug);
        FDb.BindText(Stmt, 2, Title);
        FDb.BindText(Stmt, 3, 'local');
        FDb.BindText(Stmt, 4, '本地知识');
        FDb.BindText(Stmt, 5, Rel);
        FDb.BindText(Stmt, 6, Summary);
        FDb.BindText(Stmt, 7, Text);
        FDb.BindText(Stmt, 8, Title + ' 本地 知识 导入');
        FDb.BindInt(Stmt, 9, 0);
        FDb.BindText(Stmt, 10, FormatDateTime('yyyy-mm-dd', Now));
        FDb.BindText(Stmt, 11, SearchText);
        if FDb.Step(Stmt) <> SQLITE_DONE then
          raise Exception.Create('knowledge insert failed: ' + FDb.LastError);
      finally
        FDb.Finalize(Stmt);
      end;
      Stmt := FDb.Prepare(
        'INSERT INTO search_index(kind,entity_id,title,subtitle,category,repo_id,image,featured,search_text) ' +
        'VALUES(''knowledge'',?,?,?,?,?,?,?,?) ON CONFLICT(kind,entity_id) DO UPDATE SET title=excluded.title,' +
        'subtitle=excluded.subtitle,category=excluded.category,search_text=excluded.search_text');
      try
        FDb.BindText(Stmt, 1, Slug);
        FDb.BindText(Stmt, 2, Title);
        FDb.BindText(Stmt, 3, Summary);
        FDb.BindText(Stmt, 4, '本地知识');
        FDb.BindText(Stmt, 5, '');
        FDb.BindText(Stmt, 6, '');
        FDb.BindInt(Stmt, 7, 0);
        FDb.BindText(Stmt, 8, SearchText);
        if FDb.Step(Stmt) <> SQLITE_DONE then
          raise Exception.Create('search index insert failed: ' + FDb.LastError);
      finally
        FDb.Finalize(Stmt);
      end;
      Inc(Imported);
    end;
    Result := True;
  finally
    Files.Free;
  end;
end;

end.