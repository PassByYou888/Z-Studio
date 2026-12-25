unit ZStudio.Store;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, SQLite3Dyn, FileUtil, fpjson, jsonparser,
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
    Stars: Int64;
    Forks: Int64;
    OpenIssues: Int64;
    PushedDaysAgo: Integer;
    RepoUrl: string;
    RepoLabel: string;
    PushedAt: string;
    SiteUpdatedAt: string;
    UpdatedAt: string;
    LatestRelease: string;
    LatestReleaseAt: string;
    LatestReleaseUrl: string;
    Topics: string;
    EventDate: string;
    EventTag: string;
    constructor Create;
  end;

  TZDemoImage = class
  public
    Id: string;
    Caption: string;
    Mime: string;
    Width: Integer;
    Height: Integer;
    Bytes: Integer;
    Kind: string;
    Url: string;
    { 2.11: preview images are no longer shipped inside the client database.
      Data stays empty unless a caller fills it from the online image cache. }
    Data: RawByteString;
  end;

  TZStudioCounts = record
    Repos: Integer;
    Demos: Integer;
    Models: Integer;
    Knowledge: Integer;
    Projects: Integer;
    Updates: Integer;
    Images: Integer;
    DemoImages: Integer;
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
    function GetDemoImages(const DemoId: string): TList;
    function GetCategories(const Kind: string): TStringList;
    function ImportKnowledgeDir(const Dir: string; out Imported, Skipped: Integer; out Error: string): Boolean;
    function ReplaceSiteContent(const SiteBase, ProjectsJson, UpdatesJson: string;
      out ProjectCount, UpdateCount: Integer; out Error: string): Boolean;
    { 2.11 runtime bootstrap: replaces repos/demos/models/knowledge/search_index
      plus the remote preview-image catalog and download rules in one call.
      The bundle is the JSON served by <site>/api/zstudio/bootstrap.json. }
    function ReplaceRuntimeBundle(const SiteBase, BundleJson: string;
      out Counts: TZStudioCounts; out DatasetVersion: string; out Error: string): Boolean;
    procedure SetLocalState(const Kind, Id, Status, LocalPath, Detail: string);
    function GetLocalState(const Kind, Id: string): string;
    function AddJob(const Kind, EntityId: string): Int64;
    procedure FinishJob(JobId: Int64; const Status, Message, Log: string);
    function CountByKind(const Kind: string): Integer;
    function RecommendedModelForRepo(const RepoId: string): string;
  end;

implementation

uses
  ZStudio.Online;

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
  Stars := 0;
  Forks := 0;
  OpenIssues := 0;
  PushedDaysAgo := -1;
end;

constructor TZStudioStore.Create(const DbFile: string);
begin
  inherited Create;
  FDb := TZStudioDb.Create;
  FDb.Open(DbFile);
  { 兼容 2.0 本机旧库：Schema 2 原地补齐到 Schema 3，保留 local_state 与导入的知识。 }
  try
    FDb.Exec('ALTER TABLE search_index ADD COLUMN url TEXT DEFAULT ''''');
  except
  end;
  FDb.Exec('CREATE TABLE IF NOT EXISTS site_projects (' +
    'id TEXT PRIMARY KEY, slug TEXT DEFAULT '''', product TEXT DEFAULT '''', title TEXT NOT NULL,' +
    'category TEXT DEFAULT '''', summary TEXT DEFAULT '''', repo_url TEXT DEFAULT '''', repo_label TEXT DEFAULT '''',' +
    'page_url TEXT DEFAULT '''', status TEXT DEFAULT '''', archived INTEGER DEFAULT 0, github_source TEXT DEFAULT '''',' +
    'stars INTEGER DEFAULT 0, forks INTEGER DEFAULT 0, open_issues INTEGER DEFAULT 0, pushed_at TEXT DEFAULT '''',' +
    'pushed_days_ago INTEGER DEFAULT -1, updated_at TEXT DEFAULT '''', created_at TEXT DEFAULT '''',' +
    'language TEXT DEFAULT '''', license TEXT DEFAULT '''', topics TEXT DEFAULT '''', latest_release TEXT DEFAULT '''',' +
    'latest_release_name TEXT DEFAULT '''', latest_release_at TEXT DEFAULT '''', latest_release_url TEXT DEFAULT '''',' +
    'repo_id TEXT DEFAULT '''', gitee_url TEXT DEFAULT '''', keywords TEXT DEFAULT '''', search_text TEXT DEFAULT '''')');
  try
    FDb.Exec('ALTER TABLE site_projects ADD COLUMN gitee_url TEXT DEFAULT ''''');
  except
  end;
  FDb.Exec('CREATE TABLE IF NOT EXISTS site_updates (' +
    'id TEXT PRIMARY KEY, date TEXT DEFAULT '''', tag TEXT DEFAULT '''', title TEXT NOT NULL,' +
    'summary TEXT DEFAULT '''', link TEXT DEFAULT '''', source TEXT DEFAULT '''', search_text TEXT DEFAULT '''')');
  FDb.Exec('CREATE TABLE IF NOT EXISTS user_projects (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, project_dir TEXT NOT NULL,' +
    'repo_id TEXT DEFAULT '''', repo_name TEXT DEFAULT '''', repo_dir TEXT DEFAULT '''',' +
    'pmmake_file TEXT DEFAULT '''', unit_dir_count INTEGER DEFAULT 0, unit_paths TEXT DEFAULT '''',' +
    'sample_uses TEXT DEFAULT '''', status TEXT DEFAULT '''', note TEXT DEFAULT '''',' +
    'created_at TEXT DEFAULT '''', updated_at TEXT DEFAULT '''')');
  FDb.Exec('CREATE INDEX IF NOT EXISTS idx_user_projects_dir ON user_projects(project_dir)');
  FDb.Exec('CREATE INDEX IF NOT EXISTS idx_user_projects_updated ON user_projects(updated_at DESC)');
  FDb.Exec('CREATE INDEX IF NOT EXISTS idx_site_projects_category ON site_projects(category)');
  FDb.Exec('CREATE INDEX IF NOT EXISTS idx_site_updates_date ON site_updates(date DESC)');
  FDb.Exec('CREATE TABLE IF NOT EXISTS images (' +
    'id TEXT PRIMARY KEY, repo_id TEXT DEFAULT '''', source_path TEXT DEFAULT '''', ' +
    'source_url TEXT DEFAULT '''', caption TEXT DEFAULT '''', mime TEXT DEFAULT ''image/jpeg'', ' +
    'width INTEGER DEFAULT 0, height INTEGER DEFAULT 0, bytes INTEGER DEFAULT 0, ' +
    'sha256 TEXT DEFAULT '''', data BLOB NOT NULL)');
  FDb.Exec('CREATE TABLE IF NOT EXISTS demo_images (' +
    'demo_id TEXT NOT NULL, image_id TEXT NOT NULL, sort_order INTEGER DEFAULT 0, ' +
    'caption TEXT DEFAULT '''', PRIMARY KEY (demo_id, image_id))');
  FDb.Exec('CREATE INDEX IF NOT EXISTS idx_demo_images_demo ON demo_images(demo_id, sort_order)');
  { 2.11: online preview image catalog (URLs only, no BLOBs inside the client). }
  FDb.Exec('CREATE TABLE IF NOT EXISTS remote_images (' +
    'id TEXT PRIMARY KEY, repo_id TEXT DEFAULT '''', caption TEXT DEFAULT '''', ' +
    'mime TEXT DEFAULT ''image/jpeg'', width INTEGER DEFAULT 0, height INTEGER DEFAULT 0, ' +
    'bytes INTEGER DEFAULT 0, kind TEXT DEFAULT '''', url TEXT DEFAULT '''')');
  FDb.Exec('CREATE TABLE IF NOT EXISTS remote_demo_images (' +
    'demo_id TEXT NOT NULL, image_id TEXT NOT NULL, sort_order INTEGER DEFAULT 0, ' +
    'caption TEXT DEFAULT '''', PRIMARY KEY (demo_id, image_id))');
  FDb.Exec('CREATE INDEX IF NOT EXISTS idx_remote_demo_images_demo ON remote_demo_images(demo_id, sort_order)');
  FDb.Exec('CREATE TABLE IF NOT EXISTS runtime_rules (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
  FDb.Exec('CREATE TABLE IF NOT EXISTS search_index (' +
    'kind TEXT NOT NULL, entity_id TEXT NOT NULL, title TEXT NOT NULL, subtitle TEXT DEFAULT '''', ' +
    'category TEXT DEFAULT '''', repo_id TEXT DEFAULT '''', image TEXT DEFAULT '''', featured INTEGER DEFAULT 0, ' +
    'search_text TEXT DEFAULT '''', url TEXT DEFAULT '''', PRIMARY KEY (kind, entity_id))');
  FDb.Exec('CREATE TABLE IF NOT EXISTS meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
  FDb.Exec('CREATE TABLE IF NOT EXISTS local_state (' +
    'entity_type TEXT NOT NULL, entity_id TEXT NOT NULL, status TEXT DEFAULT '''', local_path TEXT DEFAULT '''', ' +
    'detail TEXT DEFAULT '''', updated_at TEXT DEFAULT '''', PRIMARY KEY (entity_type, entity_id))');
  FDb.Exec('CREATE TABLE IF NOT EXISTS jobs (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT, kind TEXT NOT NULL, entity_id TEXT NOT NULL DEFAULT '''', ' +
    'status TEXT NOT NULL, message TEXT DEFAULT '''', log TEXT DEFAULT '''', created_at TEXT DEFAULT '''', ' +
    'finished_at TEXT DEFAULT '''')');
  { 2.10 legacy: search_index url backfill for old seed databases was removed
    in 2.11 — search_index is rebuilt with urls by ReplaceRuntimeBundle. }
  FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''schema_version'',''6'')');
  FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''app_version'',''2.11.0'')');
  { 2.11: the catalog columns repos/demos/models/knowledge/search_index are
    filled by ReplaceRuntimeBundle from the website bootstrap payload. Make
    sure every table exists on a brand-new empty database. }
  FDb.Exec('CREATE TABLE IF NOT EXISTS repos (' +
    'id TEXT PRIMARY KEY, name TEXT NOT NULL, owner TEXT NOT NULL DEFAULT ''PassByYou888'', ' +
    'url TEXT NOT NULL, gitee_url TEXT DEFAULT '''', category TEXT DEFAULT '''', language TEXT DEFAULT '''', ' +
    'summary TEXT DEFAULT '''', license TEXT DEFAULT '''', size_mb REAL DEFAULT 0, updated_at TEXT DEFAULT '''', ' +
    'has_code INTEGER DEFAULT 1, code_lines INTEGER DEFAULT 0, code_files INTEGER DEFAULT 0, ' +
    'archived INTEGER DEFAULT 0, featured INTEGER DEFAULT 0, primary_demo_id TEXT DEFAULT '''', ' +
    'build_hint TEXT DEFAULT '''', keywords TEXT DEFAULT '''', search_text TEXT DEFAULT '''')');
  FDb.Exec('CREATE TABLE IF NOT EXISTS demos (' +
    'id TEXT PRIMARY KEY, repo_id TEXT NOT NULL DEFAULT '''', name TEXT NOT NULL, product TEXT DEFAULT '''', ' +
    'category TEXT DEFAULT '''', summary TEXT DEFAULT '''', problem TEXT DEFAULT '''', scenarios TEXT DEFAULT '''', ' +
    'input_output TEXT DEFAULT '''', dependencies TEXT DEFAULT '''', requires_local_service INTEGER DEFAULT 0, ' +
    'exe_name TEXT DEFAULT '''', exe_rel TEXT DEFAULT '''', local_dir_hint TEXT DEFAULT '''', image TEXT DEFAULT '''', ' +
    'keywords TEXT DEFAULT '''', status TEXT DEFAULT '''', click_path TEXT DEFAULT '''', build_hint TEXT DEFAULT '''', ' +
    'featured INTEGER DEFAULT 0, updated_at TEXT DEFAULT '''', search_text TEXT DEFAULT '''')');
  FDb.Exec('CREATE TABLE IF NOT EXISTS models (' +
    'id TEXT PRIMARY KEY, owner TEXT NOT NULL, name TEXT NOT NULL, url TEXT NOT NULL, ' +
    'visibility TEXT DEFAULT ''public'', task TEXT DEFAULT '''', project_id TEXT DEFAULT '''', ' +
    'downloads INTEGER DEFAULT 0, likes INTEGER DEFAULT 0, license TEXT DEFAULT '''', ' +
    'summary TEXT DEFAULT '''', keywords TEXT DEFAULT '''', updated_at TEXT DEFAULT '''', search_text TEXT DEFAULT '''')');
  FDb.Exec('CREATE TABLE IF NOT EXISTS knowledge (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT, slug TEXT UNIQUE NOT NULL, title TEXT NOT NULL, ' +
    'kind TEXT DEFAULT ''guide'', category TEXT DEFAULT '''', source TEXT DEFAULT '''', summary TEXT DEFAULT '''', ' +
    'body TEXT DEFAULT '''', keywords TEXT DEFAULT '''', featured INTEGER DEFAULT 0, ' +
    'updated_at TEXT DEFAULT '''', search_text TEXT DEFAULT '''')');
  FDb.Exec('CREATE TABLE IF NOT EXISTS search_index (' +
    'kind TEXT NOT NULL, entity_id TEXT NOT NULL, title TEXT NOT NULL, subtitle TEXT DEFAULT '''', ' +
    'category TEXT DEFAULT '''', repo_id TEXT DEFAULT '''', image TEXT DEFAULT '''', featured INTEGER DEFAULT 0, ' +
    'search_text TEXT DEFAULT '''', url TEXT DEFAULT '''', PRIMARY KEY (kind, entity_id))');
  FDb.Exec('CREATE TABLE IF NOT EXISTS local_state (' +
    'entity_type TEXT NOT NULL, entity_id TEXT NOT NULL, status TEXT DEFAULT '''', local_path TEXT DEFAULT '''', ' +
    'detail TEXT DEFAULT '''', updated_at TEXT DEFAULT '''', PRIMARY KEY (entity_type, entity_id))');
  FDb.Exec('CREATE TABLE IF NOT EXISTS jobs (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT, kind TEXT NOT NULL, entity_id TEXT NOT NULL DEFAULT '''', ' +
    'status TEXT NOT NULL, message TEXT DEFAULT '''', log TEXT DEFAULT '''', created_at TEXT DEFAULT '''', ' +
    'finished_at TEXT DEFAULT '''')');
  FDb.Exec('CREATE TABLE IF NOT EXISTS meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
  FDb.Exec('CREATE INDEX IF NOT EXISTS idx_search_kind ON search_index(kind)');
  FDb.Exec('CREATE INDEX IF NOT EXISTS idx_search_category ON search_index(category)');
  FDb.Exec('CREATE INDEX IF NOT EXISTS idx_demos_repo ON demos(repo_id)');
  FDb.Exec('CREATE INDEX IF NOT EXISTS idx_models_project ON models(project_id)');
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
  Counts.Projects := 0;
  Counts.Updates := 0;
  Counts.Images := 0;
  Counts.DemoImages := 0;
  Q := FDb.Query('SELECT (SELECT COUNT(*) FROM repos),(SELECT COUNT(*) FROM demos),' +
    '(SELECT COUNT(*) FROM models),(SELECT COUNT(*) FROM knowledge),' +
    '(SELECT COUNT(*) FROM site_projects),(SELECT COUNT(*) FROM site_updates),' +
    '(SELECT COUNT(*) FROM remote_images),(SELECT COUNT(*) FROM remote_demo_images)');
  try
    if Q.Step then
    begin
      Counts.Repos := Q.ColInt(0);
      Counts.Demos := Q.ColInt(1);
      Counts.Models := Q.ColInt(2);
      Counts.Knowledge := Q.ColInt(3);
      Counts.Projects := Q.ColInt(4);
      Counts.Updates := Q.ColInt(5);
      Counts.Images := Q.ColInt(6);
      Counts.DemoImages := Q.ColInt(7);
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

function TZStudioStore.RecommendedModelForRepo(const RepoId: string): string;
var
  Q: TZStudioQuery;
  Pref: string;
  R: string;
begin
  Result := '';
  R := Trim(RepoId);
  if R = '' then
    Exit;
  Pref := '';
  if SameText(R, 'TTS-LF') then
    Pref := 'PassByYou888/tts-lf-qwen3-tts-12hz-0.6b-customvoice'
  else if SameText(R, 'zTTS-Kokoro') then
    Pref := 'PassByYou888/tts-lf-kokoro'
  else if SameText(R, 'zASR-SenseVoice') then
    Pref := 'PassByYou888/SenseVoiceSmall-GGUF'
  else if SameText(R, 'zASR-Qwen3-ASR') then
    Pref := 'PassByYou888/Qwen3-ASR-0.6B'
  else if SameText(R, 'StableDiffusion4P') then
    Pref := 'PassByYou888/sd-models'
  else if SameText(R, 'SAM3.Pascal') then
    Pref := 'PassByYou888/sam3-gguf'
  else if SameText(R, 'LayaForPascal') then
    Pref := 'PassByYou888/laya'
  else if SameText(R, 'CTranslate2-LF') then
    Pref := 'PassByYou888/ctranslate2-lf-models';
  if Pref <> '' then
  begin
    Q := FDb.Query('SELECT id FROM models WHERE id=? AND lower(COALESCE(visibility,''public''))<>''private'' LIMIT 1');
    try
      Q.BindText(Pref);
      if Q.Step then
      begin
        Result := Q.ColText(0);
        Exit;
      end;
    finally
      Q.Free;
    end;
  end;
  Q := FDb.Query('SELECT id FROM models WHERE project_id=? AND lower(COALESCE(visibility,''public''))<>''private'' ' +
    'ORDER BY CASE WHEN lower(name) LIKE ''%gguf%'' OR name LIKE ''%0.6B%'' OR lower(name) LIKE ''%nano%'' OR ' +
    'lower(name) LIKE ''%small%'' THEN 0 ELSE 1 END, downloads DESC, likes DESC, id ASC LIMIT 1');
  try
    Q.BindText(R);
    if Q.Step then
      Result := Trim(Q.ColText(0));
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
  Item.Url := Q.ColText(9);
  Item.ExeName := Q.ColText(10);
  Item.ExeRel := Q.ColText(11);
  Item.UpdatedAt := Q.ColText(12);
  Item.Summary := Q.ColText(13);
  Item.RepoUrl := Q.ColText(14);
  Item.GiteeUrl := Q.ColText(15);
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
      'CASE s.kind ' +
      'WHEN ''project'' THEN COALESCE((SELECT CAST(stars AS TEXT) FROM site_projects p WHERE p.id=s.entity_id),'''') ' +
      'WHEN ''update'' THEN COALESCE((SELECT date FROM site_updates u WHERE u.id=s.entity_id),'''') ' +
      'ELSE COALESCE(ls.status,'''') END, ' +
      'COALESCE(s.url,''''), ' +
      'COALESCE(d.exe_name,''''), COALESCE(d.exe_rel,''''), ' +
      'COALESCE(CASE s.kind ' +
      'WHEN ''repo'' THEN (SELECT r.updated_at FROM repos r WHERE r.id=s.entity_id) ' +
      'WHEN ''demo'' THEN COALESCE(NULLIF(d.updated_at,''''),(SELECT r.updated_at FROM repos r WHERE r.id=s.repo_id)) ' +
      'WHEN ''model'' THEN COALESCE(NULLIF((SELECT m.updated_at FROM models m WHERE m.id=s.entity_id),''''),(SELECT r.updated_at FROM repos r WHERE r.id=s.repo_id)) ' +
      'WHEN ''knowledge'' THEN (SELECT k.updated_at FROM knowledge k WHERE k.slug=s.entity_id) ' +
      'WHEN ''project'' THEN (SELECT p.updated_at FROM site_projects p WHERE p.id=s.entity_id) ' +
      'WHEN ''update'' THEN (SELECT u.date FROM site_updates u WHERE u.id=s.entity_id) ' +
      'ELSE '''' END,''''), ' +
      'COALESCE(CASE s.kind ' +
      'WHEN ''repo'' THEN (SELECT r.summary FROM repos r WHERE r.id=s.entity_id) ' +
      'WHEN ''demo'' THEN COALESCE(d.summary,'''') ' +
      'WHEN ''model'' THEN (SELECT m.summary FROM models m WHERE m.id=s.entity_id) ' +
      'WHEN ''knowledge'' THEN (SELECT k.summary FROM knowledge k WHERE k.slug=s.entity_id) ' +
      'WHEN ''project'' THEN (SELECT p.summary FROM site_projects p WHERE p.id=s.entity_id) ' +
      'WHEN ''update'' THEN (SELECT u.summary FROM site_updates u WHERE u.id=s.entity_id) ' +
      'ELSE '''' END,''''), ' +
      'COALESCE(CASE s.kind ' +
      'WHEN ''project'' THEN (SELECT CASE WHEN lower(COALESCE(p.repo_url,'''')) LIKE ''%gitee.com%'' THEN '''' ELSE p.repo_url END FROM site_projects p WHERE p.id=s.entity_id) ' +
      'WHEN ''knowledge'' THEN '''' WHEN ''update'' THEN '''' ' +
      'ELSE COALESCE((SELECT r.url FROM repos r WHERE r.id=s.repo_id),'''') END,''''), ' +
      'COALESCE(CASE s.kind ' +
      'WHEN ''project'' THEN (SELECT CASE WHEN lower(COALESCE(p.repo_url,'''')) LIKE ''%gitee.com%'' THEN p.repo_url ELSE COALESCE(NULLIF(p.gitee_url,''''),(SELECT r.gitee_url FROM repos r WHERE r.id=p.repo_id),'''') END FROM site_projects p WHERE p.id=s.entity_id) ' +
      'WHEN ''knowledge'' THEN '''' WHEN ''update'' THEN '''' ' +
      'ELSE COALESCE((SELECT r.gitee_url FROM repos r WHERE r.id=s.repo_id),'''') END,'''') ' +
      'FROM search_index s ' +
      'LEFT JOIN local_state ls ON ls.entity_type=s.kind AND ls.entity_id=s.entity_id ' +
      'LEFT JOIN demos d ON s.kind=''demo'' AND d.id=s.entity_id' +
      Where +
      ' ORDER BY s.featured DESC, CASE s.kind WHEN ''demo'' THEN 1 WHEN ''repo'' THEN 2 WHEN ''model'' THEN 3 ' +
      'WHEN ''project'' THEN 4 WHEN ''update'' THEN 5 ELSE 6 END, ' +
      'CASE WHEN s.kind = ''update'' THEN COALESCE((SELECT date FROM site_updates u WHERE u.id=s.entity_id),'''') ELSE '''' END DESC, ' +
      's.title COLLATE NOCASE LIMIT ?';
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
    if K = 'project' then
    begin
      Q := FDb.Query(
        'SELECT id,slug,product,title,category,summary,repo_url,repo_label,page_url,status,' +
        'archived,github_source,stars,forks,open_issues,pushed_at,pushed_days_ago,updated_at,' +
        'created_at,language,license,topics,latest_release,latest_release_name,latest_release_at,' +
        'latest_release_url,repo_id,gitee_url FROM site_projects WHERE id=?');
      try
        Q.BindText(Id);
        if Q.Step then
        begin
          Result := TSearchItem.Create;
          Result.Kind := 'project';
          Result.Id := Q.ColText(0);
          Result.Product := Q.ColText(2);
          Result.Title := Q.ColText(2);
          if Result.Title = '' then
            Result.Title := Q.ColText(3);
          Result.Subtitle := Q.ColText(3);
          Result.Category := Q.ColText(4);
          Result.Summary := Q.ColText(5);
          if Result.Summary = '' then
            Result.Summary := Result.Subtitle;
          Result.RepoUrl := Q.ColText(6);
          Result.RepoLabel := Q.ColText(7);
          Result.Url := Q.ColText(8);
          if Result.Url = '' then
            Result.Url := Result.RepoUrl;
          Result.Status := Q.ColText(9);
          Result.Archived := Q.ColInt(10) <> 0;
          Result.Stars := Q.ColInt(12);
          Result.Forks := Q.ColInt(13);
          Result.OpenIssues := Q.ColInt(14);
          Result.PushedAt := Q.ColText(15);
          Result.PushedDaysAgo := Q.ColInt(16);
          Result.SiteUpdatedAt := Q.ColText(17);
          Result.UpdatedAt := Q.ColText(17);
          Result.Language := Q.ColText(19);
          Result.License := Q.ColText(20);
          Result.Topics := Q.ColText(21);
          Result.LatestRelease := Q.ColText(22);
          Result.LatestReleaseAt := Q.ColText(24);
          Result.LatestReleaseUrl := Q.ColText(25);
          Result.RepoId := Q.ColText(26);
          Result.GiteeUrl := Q.ColText(27);
        end;
      finally
        Q.Free;
      end;
      Exit;
    end;
    if K = 'update' then
    begin
      Q := FDb.Query('SELECT id,date,tag,title,summary,link,source FROM site_updates WHERE id=?');
      try
        Q.BindText(Id);
        if Q.Step then
        begin
          Result := TSearchItem.Create;
          Result.Kind := 'update';
          Result.Id := Q.ColText(0);
          Result.EventDate := Q.ColText(1);
          Result.UpdatedAt := Q.ColText(1);
          Result.EventTag := Q.ColText(2);
          Result.Title := Q.ColText(3);
          Result.Summary := Q.ColText(4);
          Result.Url := Q.ColText(5);
          Result.Source := Q.ColText(6);
          Result.Status := Result.Source;
          Result.Category := Result.EventTag;
          Result.Subtitle := Result.EventDate + ' · ' + Result.EventTag;
        end;
      finally
        Q.Free;
      end;
      Exit;
    end;
    if K = 'demo' then
    begin
      Q := FDb.Query(
        'SELECT d.id,d.repo_id,d.name,d.product,d.category,d.summary,d.problem,d.scenarios,' +
        'd.input_output,d.dependencies,d.requires_local_service,d.exe_name,d.exe_rel,d.local_dir_hint,' +
        'd.image,d.status,d.click_path,d.build_hint,d.featured,COALESCE(r.url,''''),COALESCE(r.gitee_url,''''),' +
        'COALESCE(r.language,''''),COALESCE(r.license,''''),COALESCE(ls.status,''''),COALESCE(r.gitee_url,''''),' +
        'COALESCE(NULLIF(d.updated_at,''''),COALESCE(r.updated_at,'''')) ' +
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
          Result.UpdatedAt := Q.ColText(25);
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
          Result.UpdatedAt := Q.ColText(9);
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
        'm.license,m.summary,COALESCE(r.url,''''),COALESCE(ls.status,''''),' +
        'COALESCE(NULLIF(m.updated_at,''''),COALESCE(r.updated_at,'''')) ' +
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
          Result.UpdatedAt := Q.ColText(13);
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
          Result.UpdatedAt := Q.ColText(7);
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

function TZStudioStore.GetDemoImages(const DemoId: string): TList;
var
  Q: TZStudioQuery;
  Img: TZDemoImage;
begin
  Result := TList.Create;
  if (Trim(DemoId) = '') or (FDb = nil) then
    Exit;
  try
    { 2.11: online preview images first (URLs resolved by the client on demand). }
    Q := FDb.Query(
      'SELECT i.id,COALESCE(NULLIF(di.caption,''''),i.caption),COALESCE(i.mime,''image/jpeg''),' +
      'i.width,i.height,i.bytes,i.url,COALESCE(i.kind,'''') ' +
      'FROM remote_demo_images di JOIN remote_images i ON i.id=di.image_id ' +
      'WHERE di.demo_id=? ORDER BY di.sort_order,i.id');
    try
      Q.BindText(DemoId);
      while Q.Step do
      begin
        Img := TZDemoImage.Create;
        Img.Id := Q.ColText(0);
        Img.Caption := Q.ColText(1);
        Img.Mime := Q.ColText(2);
        Img.Width := Q.ColInt(3);
        Img.Height := Q.ColInt(4);
        Img.Bytes := Q.ColInt(5);
        Img.Url := Q.ColText(6);
        Img.Kind := Q.ColText(7);
        Img.Data := '';
        Result.Add(Img);
      end;
    finally
      Q.Free;
    end;
    { Legacy 2.10 databases that still carry embedded BLOBs. }
    if Result.Count = 0 then
      try
        Q := FDb.Query(
          'SELECT i.id,COALESCE(NULLIF(di.caption,''''),i.caption),i.mime,i.width,i.height,i.bytes,i.data ' +
          'FROM demo_images di JOIN images i ON i.id=di.image_id ' +
          'WHERE di.demo_id=? ORDER BY di.sort_order,i.id');
        try
          Q.BindText(DemoId);
          while Q.Step do
          begin
            Img := TZDemoImage.Create;
            Img.Id := Q.ColText(0);
            Img.Caption := Q.ColText(1);
            Img.Mime := Q.ColText(2);
            Img.Width := Q.ColInt(3);
            Img.Height := Q.ColInt(4);
            Img.Bytes := Q.ColInt(5);
            Img.Data := Q.ColBlob(6);
            Img.Url := '';
            Result.Add(Img);
          end;
        finally
          Q.Free;
        end;
      except
      end;
  except
    while Result.Count > 0 do
    begin
      TObject(Result[0]).Free;
      Result.Delete(0);
    end;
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

function JsonText(Obj: TJSONObject; const Key: string): string;
var
  D: TJSONData;
begin
  Result := '';
  if Obj = nil then
    Exit;
  D := Obj.Find(Key);
  if D = nil then
    Exit;
  try
    if D.JSONType = jtString then
      Result := D.AsString
    else if D.JSONType = jtNumber then
      Result := IntToStr(D.AsInt64)
    else if D.JSONType = jtBoolean then
    begin
      if D.AsBoolean then
        Result := '1'
      else
        Result := '0';
    end;
  except
    Result := '';
  end;
end;

function JsonInt(Obj: TJSONObject; const Key: string; DefaultValue: Int64): Int64;
var
  D: TJSONData;
begin
  Result := DefaultValue;
  if Obj = nil then
    Exit;
  D := Obj.Find(Key);
  if D = nil then
    Exit;
  try
    if D.JSONType = jtNumber then
      Result := D.AsInt64
    else if D.JSONType = jtString then
      Result := StrToInt64Def(Trim(D.AsString), DefaultValue);
  except
    Result := DefaultValue;
  end;
end;

function JsonBool(Obj: TJSONObject; const Key: string): Boolean;
var
  D: TJSONData;
begin
  Result := False;
  if Obj = nil then
    Exit;
  D := Obj.Find(Key);
  if D = nil then
    Exit;
  try
    if D.JSONType = jtBoolean then
      Result := D.AsBoolean
    else if D.JSONType = jtNumber then
      Result := D.AsInt64 <> 0;
  except
    Result := False;
  end;
end;

function JsonObjField(Obj: TJSONObject; const Key: string): TJSONObject;
var
  D: TJSONData;
begin
  Result := nil;
  if Obj = nil then
    Exit;
  D := Obj.Find(Key);
  if (D <> nil) and (D is TJSONObject) then
    Result := TJSONObject(D);
end;

function JsonArrField(Obj: TJSONObject; const Key: string): TJSONArray;
var
  D: TJSONData;
begin
  Result := nil;
  if Obj = nil then
    Exit;
  D := Obj.Find(Key);
  if (D <> nil) and (D is TJSONArray) then
    Result := TJSONArray(D);
end;

function JoinUrl(const Base, Link: string): string;
var
  B, L: string;
begin
  L := Trim(Link);
  if L = '' then
    Exit('');
  if (Copy(L, 1, 7) = 'http://') or (Copy(L, 1, 8) = 'https://') then
    Exit(L);
  B := TrimRight(Trim(Base));
  while (Length(B) > 0) and (B[Length(B)] = '/') do
    Delete(B, Length(B), 1);
  while (Length(L) > 0) and (L[1] = '/') do
    Delete(L, 1, 1);
  Result := B + '/' + L;
end;

function DetailSlug(const DetailPath: string): string;
var
  P: string;
  Slash: Integer;
begin
  Result := Trim(DetailPath);
  while (Length(Result) > 0) and (Result[Length(Result)] = '/') do
    Delete(Result, Length(Result), 1);
  Slash := LastDelimiter('/', Result);
  if Slash > 0 then
    Result := Copy(Result, Slash + 1, MaxInt);
  if LowerCase(Copy(Result, Length(Result) - 4, 5)) = '.html' then
    Delete(Result, Length(Result) - 4, 5);
  P := LowerCase(Result);
  Result := '';
  for Slash := 1 to Length(P) do
    if P[Slash] in ['a'..'z', '0'..'9', '-', '_'] then
      Result := Result + P[Slash]
    else if P[Slash] in [' ', '.'] then
      Result := Result + '-';
  while Pos('--', Result) > 0 do
    Result := StringReplace(Result, '--', '-', [rfReplaceAll]);
  Result := Trim(Result);
  while (Length(Result) > 0) and (Result[1] = '-') do
    Delete(Result, 1, 1);
  while (Length(Result) > 0) and (Result[Length(Result)] = '-') do
    Delete(Result, Length(Result), 1);
end;

function JoinTopics(Arr: TJSONArray): string;
var
  I: Integer;
  D: TJSONData;
begin
  Result := '';
  if Arr = nil then
    Exit;
  for I := 0 to Arr.Count - 1 do
  begin
    D := Arr.Items[I];
    if (D <> nil) and (D.JSONType = jtString) then
    begin
      if Result <> '' then
        Result := Result + ' ';
      Result := Result + D.AsString;
    end;
  end;
end;

function TZStudioStore.ReplaceSiteContent(const SiteBase, ProjectsJson, UpdatesJson: string;
  out ProjectCount, UpdateCount: Integer; out Error: string): Boolean;
var
  PData, UData: TJSONData;
  PObj, UObj, Obj, Gh, Release, GhTmp: TJSONObject;
  PArr, UArr: TJSONArray;
  I: Integer;
  Base, RawId, Slug, Product, TitleText, Category, Description, Summary: string;
  RepoUrl, RepoLabel, PageUrl, Status, GithubSource, PushedAt, CreatedAt: string;
  Language, LicenseName, Topics, ReleaseTag, ReleaseName, ReleaseAt, ReleaseUrl: string;
  RepoId, GiteeUrl, Keywords, SearchText, EventDate, EventTag, EventTitle, EventSummary: string;
  Link, Source, EventId: string;
  Archived: Boolean;
  Stars, Forks, OpenIssues, PushedDays: Int64;
  Stmt: Psqlite3_stmt;

  function CountPhrase: string;
  begin
    Result := '';
  end;

  function UpsertProject: Boolean;
  var
    S: Psqlite3_stmt;
  begin
    S := FDb.Prepare(
      'INSERT INTO site_projects(id,slug,product,title,category,summary,repo_url,repo_label,page_url,' +
      'status,archived,github_source,stars,forks,open_issues,pushed_at,pushed_days_ago,updated_at,' +
      'created_at,language,license,topics,latest_release,latest_release_name,latest_release_at,' +
      'latest_release_url,repo_id,gitee_url,keywords,search_text) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?) ' +
      'ON CONFLICT(id) DO UPDATE SET slug=excluded.slug,product=excluded.product,title=excluded.title,' +
      'category=excluded.category,summary=excluded.summary,repo_url=excluded.repo_url,repo_label=excluded.repo_label,' +
      'page_url=excluded.page_url,status=excluded.status,archived=excluded.archived,github_source=excluded.github_source,' +
      'stars=excluded.stars,forks=excluded.forks,open_issues=excluded.open_issues,pushed_at=excluded.pushed_at,' +
      'pushed_days_ago=excluded.pushed_days_ago,updated_at=excluded.updated_at,created_at=excluded.created_at,' +
      'language=excluded.language,license=excluded.license,topics=excluded.topics,latest_release=excluded.latest_release,' +
      'latest_release_name=excluded.latest_release_name,latest_release_at=excluded.latest_release_at,' +
      'latest_release_url=excluded.latest_release_url,repo_id=excluded.repo_id,gitee_url=excluded.gitee_url,' +
      'keywords=excluded.keywords,search_text=excluded.search_text');
    try
      FDb.BindText(S, 1, Slug);
      FDb.BindText(S, 2, Slug);
      FDb.BindText(S, 3, Product);
      FDb.BindText(S, 4, TitleText);
      FDb.BindText(S, 5, Category);
      FDb.BindText(S, 6, Summary);
      FDb.BindText(S, 7, RepoUrl);
      FDb.BindText(S, 8, RepoLabel);
      FDb.BindText(S, 9, PageUrl);
      FDb.BindText(S, 10, Status);
      FDb.BindInt(S, 11, Ord(Archived));
      FDb.BindText(S, 12, GithubSource);
      FDb.BindInt(S, 13, Stars);
      FDb.BindInt(S, 14, Forks);
      FDb.BindInt(S, 15, OpenIssues);
      FDb.BindText(S, 16, PushedAt);
      FDb.BindInt(S, 17, PushedDays);
      FDb.BindText(S, 18, JsonText(Gh, 'updatedAt'));
      FDb.BindText(S, 19, CreatedAt);
      FDb.BindText(S, 20, Language);
      FDb.BindText(S, 21, LicenseName);
      FDb.BindText(S, 22, Topics);
      FDb.BindText(S, 23, ReleaseTag);
      FDb.BindText(S, 24, ReleaseName);
      FDb.BindText(S, 25, ReleaseAt);
      FDb.BindText(S, 26, ReleaseUrl);
      FDb.BindText(S, 27, RepoId);
      FDb.BindText(S, 28, GiteeUrl);
      FDb.BindText(S, 29, Keywords);
      FDb.BindText(S, 30, SearchText);
      Result := FDb.Step(S) = SQLITE_DONE;
      if not Result then
        Error := 'project upsert failed: ' + FDb.LastError;
    finally
      FDb.Finalize(S);
    end;
  end;

  function UpsertUpdate: Boolean;
  var
    S: Psqlite3_stmt;
  begin
    S := FDb.Prepare(
      'INSERT INTO site_updates(id,date,tag,title,summary,link,source,search_text) VALUES(?,?,?,?,?,?,?,?) ' +
      'ON CONFLICT(id) DO UPDATE SET date=excluded.date,tag=excluded.tag,title=excluded.title,' +
      'summary=excluded.summary,link=excluded.link,source=excluded.source,search_text=excluded.search_text');
    try
      FDb.BindText(S, 1, EventId);
      FDb.BindText(S, 2, EventDate);
      FDb.BindText(S, 3, EventTag);
      FDb.BindText(S, 4, EventTitle);
      FDb.BindText(S, 5, EventSummary);
      FDb.BindText(S, 6, Link);
      FDb.BindText(S, 7, Source);
      FDb.BindText(S, 8, SearchText);
      Result := FDb.Step(S) = SQLITE_DONE;
      if not Result then
        Error := 'update upsert failed: ' + FDb.LastError;
    finally
      FDb.Finalize(S);
    end;
  end;

  procedure InsertSearch(const Kind, EntityId, Heading, Subtitle, Cat, Repo, Txt, UrlValue: string);
  var
    S: Psqlite3_stmt;
  begin
    S := FDb.Prepare(
      'INSERT INTO search_index(kind,entity_id,title,subtitle,category,repo_id,image,featured,search_text,url) ' +
      'VALUES(?,?,?,?,?,?,?,?,?,?)');
    try
      FDb.BindText(S, 1, Kind);
      FDb.BindText(S, 2, EntityId);
      FDb.BindText(S, 3, Heading);
      FDb.BindText(S, 4, Subtitle);
      FDb.BindText(S, 5, Cat);
      FDb.BindText(S, 6, Repo);
      FDb.BindText(S, 7, '');
      FDb.BindInt(S, 8, 0);
      FDb.BindText(S, 9, Txt);
      FDb.BindText(S, 10, UrlValue);
      if FDb.Step(S) <> SQLITE_DONE then
        raise Exception.Create('search index insert failed: ' + FDb.LastError);
    finally
      FDb.Finalize(S);
    end;
  end;

begin
  Result := False;
  Error := '';
  ProjectCount := 0;
  UpdateCount := 0;
  Base := TrimRight(Trim(SiteBase));
  if Base = '' then
    Base := 'https://zpascal.net';
  PData := nil;
  UData := nil;
  try
    try
      PData := GetJSON(ProjectsJson);
      UData := GetJSON(UpdatesJson);
      if not (PData is TJSONObject) then
      begin
        Error := 'projects JSON is not an object';
        Exit;
      end;
      if not (UData is TJSONObject) then
      begin
        Error := 'updates JSON is not an object';
        Exit;
      end;
      PArr := JsonArrField(TJSONObject(PData), 'items');
      UArr := JsonArrField(TJSONObject(UData), 'items');
      if PArr = nil then
      begin
        Error := 'projects JSON has no items array';
        Exit;
      end;
      if UArr = nil then
      begin
        Error := 'updates JSON has no items array';
        Exit;
      end;

      FDb.Exec('BEGIN IMMEDIATE');
      try
        FDb.Exec('DELETE FROM search_index WHERE kind IN (''project'',''update'')');
        FDb.Exec('DELETE FROM site_projects');
        FDb.Exec('DELETE FROM site_updates');

        for I := 0 to PArr.Count - 1 do
        begin
          if not (PArr.Items[I] is TJSONObject) then
            Continue;
          Obj := TJSONObject(PArr.Items[I]);
          Gh := JsonObjField(Obj, 'github');
          Release := JsonObjField(Gh, 'latestRelease');
          RawId := Trim(JsonText(Obj, 'id'));
          Product := Trim(JsonText(Obj, 'product'));
          if Product = '' then
            Product := RawId;
          TitleText := Trim(JsonText(Obj, 'title'));
          if TitleText = '' then
            TitleText := Product;
          Category := Trim(JsonText(Obj, 'category'));
          Slug := DetailSlug(JsonText(Obj, 'detailPath'));
          if Slug = '' then
            Slug := 'project-' + Copy(Fnv1aHex(Product + '|' + RawId), 1, 10);
          Description := Trim(JsonText(Gh, 'description'));
          Summary := Description;
          if Summary = '' then
            Summary := TitleText;
          RepoUrl := Trim(JsonText(Obj, 'repo'));
          if RepoUrl = '' then
            RepoUrl := Trim(JsonText(Gh, 'htmlUrl'));
          GiteeUrl := Trim(JsonText(Obj, 'gitee'));
          RepoLabel := Trim(JsonText(Obj, 'repoLabel'));
          PageUrl := JoinUrl(Base, JsonText(Obj, 'detailPath'));
          Status := Trim(JsonText(Obj, 'status'));
          if Status = '' then
            Status := 'active';
          Archived := JsonBool(Obj, 'archived') or JsonBool(Gh, 'archived');
          GithubSource := Trim(JsonText(Obj, 'githubSource'));
          if GithubSource = '' then
            GithubSource := Trim(JsonText(Gh, 'source'));
          Stars := JsonInt(Gh, 'stars', 0);
          Forks := JsonInt(Gh, 'forks', 0);
          OpenIssues := JsonInt(Gh, 'openIssues', 0);
          PushedAt := Trim(JsonText(Gh, 'pushedAt'));
          PushedDays := JsonInt(Obj, 'pushedDaysAgo', -1);
          CreatedAt := Trim(JsonText(Gh, 'createdAt'));
          Language := Trim(JsonText(Gh, 'language'));
          LicenseName := Trim(JsonText(Gh, 'license'));
          Topics := JoinTopics(JsonArrField(Gh, 'topics'));
          ReleaseTag := Trim(JsonText(Release, 'tag'));
          ReleaseName := Trim(JsonText(Release, 'name'));
          ReleaseAt := Trim(JsonText(Release, 'publishedAt'));
          ReleaseUrl := Trim(JsonText(Release, 'url'));
          RepoId := '';
          if RawId <> '' then
          begin
            GhTmp := nil;
            if Pos('/', RawId) > 1 then
              RepoId := Copy(RawId, Pos('/', RawId) + 1, MaxInt);
          end;
          Keywords := Trim(Product + ' ' + Category + ' ' + Language + ' ' + Topics);
          SearchText := Trim(Product + ' ' + TitleText + ' ' + Category + ' ' + Summary + ' ' +
            Description + ' ' + Language + ' ' + LicenseName + ' ' + Topics + ' ' + RepoLabel + ' ' +
            RepoId + ' 站点 项目 看板 GitHub Stars Release');
          if not UpsertProject then
            Exit;
          InsertSearch('project', Slug, Product, TitleText, Category, RepoId, SearchText,
            PageUrl);
          Inc(ProjectCount);
        end;

        for I := 0 to UArr.Count - 1 do
        begin
          if not (UArr.Items[I] is TJSONObject) then
            Continue;
          UObj := TJSONObject(UArr.Items[I]);
          EventDate := Trim(JsonText(UObj, 'date'));
          EventTag := Trim(JsonText(UObj, 'tag'));
          if EventTag = '' then
            EventTag := '动态';
          EventTitle := Trim(JsonText(UObj, 'title'));
          if EventTitle = '' then
            EventTitle := '更新动态';
          EventSummary := Trim(JsonText(UObj, 'summary'));
          Link := JoinUrl(Base, JsonText(UObj, 'link'));
          Source := Trim(JsonText(UObj, 'source'));
          if Source = '' then
            Source := 'site';
          EventId := 'upd-' + Copy(Fnv1aHex(EventDate + '|' + EventTitle), 1, 12);
          SearchText := Trim(EventDate + ' ' + EventTag + ' ' + EventTitle + ' ' + EventSummary + ' ' +
            Source + ' 更新 动态 站点');
          if not UpsertUpdate then
            Exit;
          InsertSearch('update', EventId, EventTitle, EventDate + ' · ' + EventTag, EventTag, '',
            SearchText, Link);
          Inc(UpdateCount);
        end;

        FDb.Exec('COMMIT');
        Result := True;
      except
        on E: Exception do
        begin
          try
            FDb.Exec('ROLLBACK');
          except
          end;
          Error := E.Message;
          Result := False;
        end;
      end;
    except
      on E: Exception do
      begin
        Error := E.Message;
        Result := False;
      end;
    end;
  finally
    PData.Free;
    UData.Free;
  end;
end;

function TZStudioStore.ReplaceRuntimeBundle(const SiteBase, BundleJson: string;
  out Counts: TZStudioCounts; out DatasetVersion: string; out Error: string): Boolean;
const
  Q1 = #39;
  Q2 = #39#39;
  DOT = #39' · '#39;
  SP1 = #39' '#39;
var
  Root: TJSONData;
  RootObj, ProjectsObj, UpdatesObj, Obj: TJSONObject;
  Arr: TJSONArray;
  I, PC, UC: Integer;
  PkgsTxt, AssetsTxt, ProjectsTxt, UpdatesTxt, Version, NowIso: string;
  PkgStmt, AssetStmt: Psqlite3_stmt;
  Q: TZStudioQuery;
  Rid, NameV, OwnerV, UrlV, GiteeV, CatV, LangV, SumV, LicV, UpdV: string;
  HintV, PrimV, KeyV, SearchV, MId, MOwner, MName, MUrl, VisV, TaskV, ProjV: string;
  KSlug, KTitle, KKind, KCat, KSource, KSum, KBody, KKeyV, KUpdV, KSearch: string;
  ImgId, ImgRepo, ImgCap, ImgMime, ImgKind, ImgUrl: string;
  DemoIdV, ImgRefV, CapV: string;
  Dummy: Integer;

  function SqlLit(const S: string): string;
  begin
    Result := StringReplace(S, '''', '''''', [rfReplaceAll]);
  end;

  function JNum(O: TJSONObject; const Key: string): Double;
  var
    D: TJSONData;
  begin
    Result := 0;
    if O = nil then
      Exit;
    D := O.Find(Key);
    if D = nil then
      Exit;
    try
      if D.JSONType = jtNumber then
        Result := D.AsFloat
      else if D.JSONType = jtString then
        Result := StrToFloatDef(Trim(D.AsString), 0);
    except
      Result := 0;
    end;
  end;

begin
  Result := False;
  Error := '';
  DatasetVersion := '';
  FillChar(Counts, SizeOf(Counts), 0);
  Root := nil;
  PkgStmt := nil;
  AssetStmt := nil;
  try
    try
      Root := GetJSON(BundleJson);
      if not (Root is TJSONObject) then
      begin
        Error := 'bootstrap JSON is not an object';
        Exit;
      end;
      RootObj := TJSONObject(Root);
      Version := Trim(JsonText(RootObj, 'dataset_version'));
      DatasetVersion := Version;
      if Trim(SiteBase) = '' then
        Error := '';
      PkgsTxt := '';
      Arr := JsonArrField(RootObj, 'download_packages');
      if Arr <> nil then
        PkgsTxt := Arr.AsJSON;
      AssetsTxt := '';
      Arr := JsonArrField(RootObj, 'dependency_assets');
      if Arr <> nil then
        AssetsTxt := Arr.AsJSON;
      ProjectsTxt := '';
      UpdatesTxt := '';
      ProjectsObj := JsonObjField(RootObj, 'projects');
      UpdatesObj := JsonObjField(RootObj, 'updates');
      if ProjectsObj <> nil then
        ProjectsTxt := ProjectsObj.AsJSON;
      if UpdatesObj <> nil then
        UpdatesTxt := UpdatesObj.AsJSON;
      NowIso := FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Now);

      FDb.Exec('BEGIN IMMEDIATE');
      try
        FDb.Exec('DELETE FROM repos');
        FDb.Exec('DELETE FROM demos');
        FDb.Exec('DELETE FROM models');
        FDb.Exec('DELETE FROM knowledge WHERE slug NOT LIKE ''local-%''');
        FDb.Exec('DELETE FROM search_index WHERE kind IN (''repo'',''demo'',''model'',''knowledge'')');
        FDb.Exec('DELETE FROM remote_images');
        FDb.Exec('DELETE FROM remote_demo_images');

        { ---------- repos ---------- }
        Arr := JsonArrField(RootObj, 'repos');
        if Arr <> nil then
        begin
          PkgStmt := FDb.Prepare('INSERT OR REPLACE INTO repos(id,name,owner,url,gitee_url,category,language,summary,' +
            'license,size_mb,updated_at,has_code,code_lines,code_files,archived,featured,primary_demo_id,build_hint,' +
            'keywords,search_text) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)');
          try
            for I := 0 to Arr.Count - 1 do
            begin
              if not (Arr.Items[I] is TJSONObject) then
                Continue;
              Obj := TJSONObject(Arr.Items[I]);
              Rid := Trim(JsonText(Obj, 'id'));
              if Rid = '' then
                Continue;
              NameV := Trim(JsonText(Obj, 'name'));
              if NameV = '' then
                NameV := Rid;
              OwnerV := Trim(JsonText(Obj, 'owner'));
              if OwnerV = '' then
                OwnerV := 'PassByYou888';
              UrlV := Trim(JsonText(Obj, 'url'));
              if UrlV = '' then
                UrlV := 'https://github.com/PassByYou888/' + Rid;
              GiteeV := Trim(JsonText(Obj, 'gitee_url'));
              CatV := Trim(JsonText(Obj, 'category'));
              LangV := Trim(JsonText(Obj, 'language'));
              SumV := Trim(JsonText(Obj, 'summary'));
              LicV := Trim(JsonText(Obj, 'license'));
              UpdV := Trim(JsonText(Obj, 'updated_at'));
              HintV := Trim(JsonText(Obj, 'build_hint'));
              PrimV := Trim(JsonText(Obj, 'primary_demo_id'));
              KeyV := Trim(JsonText(Obj, 'keywords'));
              SearchV := Trim(JsonText(Obj, 'search_text'));
              if SearchV = '' then
                SearchV := Trim(NameV + ' ' + CatV + ' ' + SumV + ' ' + KeyV);
              FDb.BindText(PkgStmt, 1, Rid);
              FDb.BindText(PkgStmt, 2, NameV);
              FDb.BindText(PkgStmt, 3, OwnerV);
              FDb.BindText(PkgStmt, 4, UrlV);
              FDb.BindText(PkgStmt, 5, GiteeV);
              FDb.BindText(PkgStmt, 6, CatV);
              FDb.BindText(PkgStmt, 7, LangV);
              FDb.BindText(PkgStmt, 8, SumV);
              FDb.BindText(PkgStmt, 9, LicV);
              FDb.BindText(PkgStmt, 10, StringReplace(FloatToStrF(JNum(Obj, 'size_mb'), ffFixed, 18, 3), ',', '.', [rfReplaceAll]));
              FDb.BindText(PkgStmt, 11, UpdV);
              FDb.BindInt(PkgStmt, 12, JsonInt(Obj, 'has_code', 1));
              FDb.BindInt(PkgStmt, 13, JsonInt(Obj, 'code_lines', 0));
              FDb.BindInt(PkgStmt, 14, JsonInt(Obj, 'code_files', 0));
              FDb.BindInt(PkgStmt, 15, JsonInt(Obj, 'archived', 0));
              FDb.BindInt(PkgStmt, 16, JsonInt(Obj, 'featured', 0));
              FDb.BindText(PkgStmt, 17, PrimV);
              FDb.BindText(PkgStmt, 18, HintV);
              FDb.BindText(PkgStmt, 19, KeyV);
              FDb.BindText(PkgStmt, 20, SearchV);
              if FDb.Step(PkgStmt) <> SQLITE_DONE then
                raise Exception.Create('repo insert failed: ' + FDb.LastError);
              sqlite3_reset(PkgStmt);
            end;
          finally
            FDb.Finalize(PkgStmt);
            PkgStmt := nil;
          end;
        end;

        { ---------- demos ---------- }
        Arr := JsonArrField(RootObj, 'demos');
        if Arr <> nil then
        begin
          PkgStmt := FDb.Prepare('INSERT OR REPLACE INTO demos(id,repo_id,name,product,category,summary,problem,' +
            'scenarios,input_output,dependencies,requires_local_service,exe_name,exe_rel,local_dir_hint,image,' +
            'keywords,status,click_path,build_hint,featured,updated_at,search_text) ' +
            'VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)');
          try
            for I := 0 to Arr.Count - 1 do
            begin
              if not (Arr.Items[I] is TJSONObject) then
                Continue;
              Obj := TJSONObject(Arr.Items[I]);
              Rid := Trim(JsonText(Obj, 'id'));
              if Rid = '' then
                Continue;
              NameV := Trim(JsonText(Obj, 'name'));
              if NameV = '' then
                NameV := Rid;
              SearchV := Trim(JsonText(Obj, 'search_text'));
              if SearchV = '' then
                SearchV := Trim(Rid + ' ' + NameV + ' ' + JsonText(Obj, 'category') + ' ' + JsonText(Obj, 'summary'));
              FDb.BindText(PkgStmt, 1, Rid);
              FDb.BindText(PkgStmt, 2, Trim(JsonText(Obj, 'repo_id')));
              FDb.BindText(PkgStmt, 3, NameV);
              FDb.BindText(PkgStmt, 4, Trim(JsonText(Obj, 'product')));
              FDb.BindText(PkgStmt, 5, Trim(JsonText(Obj, 'category')));
              FDb.BindText(PkgStmt, 6, Trim(JsonText(Obj, 'summary')));
              FDb.BindText(PkgStmt, 7, Trim(JsonText(Obj, 'problem')));
              FDb.BindText(PkgStmt, 8, Trim(JsonText(Obj, 'scenarios')));
              FDb.BindText(PkgStmt, 9, Trim(JsonText(Obj, 'input_output')));
              FDb.BindText(PkgStmt, 10, Trim(JsonText(Obj, 'dependencies')));
              FDb.BindInt(PkgStmt, 11, JsonInt(Obj, 'requires_local_service', 0));
              FDb.BindText(PkgStmt, 12, Trim(JsonText(Obj, 'exe_name')));
              FDb.BindText(PkgStmt, 13, Trim(JsonText(Obj, 'exe_rel')));
              FDb.BindText(PkgStmt, 14, Trim(JsonText(Obj, 'local_dir_hint')));
              FDb.BindText(PkgStmt, 15, Trim(JsonText(Obj, 'image')));
              FDb.BindText(PkgStmt, 16, Trim(JsonText(Obj, 'keywords')));
              FDb.BindText(PkgStmt, 17, Trim(JsonText(Obj, 'status')));
              FDb.BindText(PkgStmt, 18, Trim(JsonText(Obj, 'click_path')));
              FDb.BindText(PkgStmt, 19, Trim(JsonText(Obj, 'build_hint')));
              FDb.BindInt(PkgStmt, 20, JsonInt(Obj, 'featured', 0));
              FDb.BindText(PkgStmt, 21, Trim(JsonText(Obj, 'updated_at')));
              FDb.BindText(PkgStmt, 22, SearchV);
              if FDb.Step(PkgStmt) <> SQLITE_DONE then
                raise Exception.Create('demo insert failed: ' + FDb.LastError);
              sqlite3_reset(PkgStmt);
            end;
          finally
            FDb.Finalize(PkgStmt);
            PkgStmt := nil;
          end;
        end;

        { ---------- models ---------- }
        Arr := JsonArrField(RootObj, 'models');
        if Arr <> nil then
        begin
          PkgStmt := FDb.Prepare('INSERT OR REPLACE INTO models(id,owner,name,url,visibility,task,project_id,' +
            'downloads,likes,license,summary,keywords,updated_at,search_text) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?)');
          try
            for I := 0 to Arr.Count - 1 do
            begin
              if not (Arr.Items[I] is TJSONObject) then
                Continue;
              Obj := TJSONObject(Arr.Items[I]);
              MId := Trim(JsonText(Obj, 'id'));
              if MId = '' then
                Continue;
              MOwner := Trim(JsonText(Obj, 'owner'));
              MName := Trim(JsonText(Obj, 'name'));
              MUrl := Trim(JsonText(Obj, 'url'));
              if MUrl = '' then
                MUrl := 'https://www.modelscope.cn/models/' + MId;
              VisV := Trim(JsonText(Obj, 'visibility'));
              if VisV = '' then
                VisV := 'public';
              TaskV := Trim(JsonText(Obj, 'task'));
              ProjV := Trim(JsonText(Obj, 'project_id'));
              SearchV := Trim(JsonText(Obj, 'search_text'));
              if SearchV = '' then
                SearchV := Trim(MId + ' ' + TaskV + ' ' + ProjV + ' ' + JsonText(Obj, 'summary'));
              FDb.BindText(PkgStmt, 1, MId);
              FDb.BindText(PkgStmt, 2, MOwner);
              FDb.BindText(PkgStmt, 3, MName);
              FDb.BindText(PkgStmt, 4, MUrl);
              FDb.BindText(PkgStmt, 5, VisV);
              FDb.BindText(PkgStmt, 6, TaskV);
              FDb.BindText(PkgStmt, 7, ProjV);
              FDb.BindInt(PkgStmt, 8, JsonInt(Obj, 'downloads', 0));
              FDb.BindInt(PkgStmt, 9, JsonInt(Obj, 'likes', 0));
              FDb.BindText(PkgStmt, 10, Trim(JsonText(Obj, 'license')));
              FDb.BindText(PkgStmt, 11, Trim(JsonText(Obj, 'summary')));
              FDb.BindText(PkgStmt, 12, Trim(JsonText(Obj, 'keywords')));
              FDb.BindText(PkgStmt, 13, Trim(JsonText(Obj, 'updated_at')));
              FDb.BindText(PkgStmt, 14, SearchV);
              if FDb.Step(PkgStmt) <> SQLITE_DONE then
                raise Exception.Create('model insert failed: ' + FDb.LastError);
              sqlite3_reset(PkgStmt);
            end;
          finally
            FDb.Finalize(PkgStmt);
            PkgStmt := nil;
          end;
        end;

        { ---------- knowledge ---------- }
        Arr := JsonArrField(RootObj, 'knowledge');
        if Arr <> nil then
        begin
          PkgStmt := FDb.Prepare('INSERT OR REPLACE INTO knowledge(slug,title,kind,category,source,summary,body,' +
            'keywords,featured,updated_at,search_text) VALUES(?,?,?,?,?,?,?,?,?,?,?)');
          try
            for I := 0 to Arr.Count - 1 do
            begin
              if not (Arr.Items[I] is TJSONObject) then
                Continue;
              Obj := TJSONObject(Arr.Items[I]);
              KSlug := Trim(JsonText(Obj, 'slug'));
              if KSlug = '' then
                Continue;
              KTitle := Trim(JsonText(Obj, 'title'));
              if KTitle = '' then
                KTitle := KSlug;
              KKind := Trim(JsonText(Obj, 'kind'));
              if KKind = '' then
                KKind := 'guide';
              KCat := Trim(JsonText(Obj, 'category'));
              KSource := Trim(JsonText(Obj, 'source'));
              KSum := Trim(JsonText(Obj, 'summary'));
              KBody := JsonText(Obj, 'body');
              KKeyV := Trim(JsonText(Obj, 'keywords'));
              KUpdV := Trim(JsonText(Obj, 'updated_at'));
              KSearch := Trim(JsonText(Obj, 'search_text'));
              if KSearch = '' then
                KSearch := Trim(KTitle + ' ' + KSum + ' ' + KBody + ' ' + KKeyV);
              FDb.BindText(PkgStmt, 1, KSlug);
              FDb.BindText(PkgStmt, 2, KTitle);
              FDb.BindText(PkgStmt, 3, KKind);
              FDb.BindText(PkgStmt, 4, KCat);
              FDb.BindText(PkgStmt, 5, KSource);
              FDb.BindText(PkgStmt, 6, KSum);
              FDb.BindText(PkgStmt, 7, KBody);
              FDb.BindText(PkgStmt, 8, KKeyV);
              FDb.BindInt(PkgStmt, 9, JsonInt(Obj, 'featured', 0));
              FDb.BindText(PkgStmt, 10, KUpdV);
              FDb.BindText(PkgStmt, 11, KSearch);
              if FDb.Step(PkgStmt) <> SQLITE_DONE then
                raise Exception.Create('knowledge insert failed: ' + FDb.LastError);
              sqlite3_reset(PkgStmt);
            end;
          finally
            FDb.Finalize(PkgStmt);
            PkgStmt := nil;
          end;
        end;

        { ---------- remote preview image catalog ---------- }
        Arr := JsonArrField(RootObj, 'images');
        if Arr <> nil then
        begin
          PkgStmt := FDb.Prepare('INSERT OR REPLACE INTO remote_images(id,repo_id,caption,mime,width,height,bytes,kind,url) ' +
            'VALUES(?,?,?,?,?,?,?,?,?)');
          try
            for I := 0 to Arr.Count - 1 do
            begin
              if not (Arr.Items[I] is TJSONObject) then
                Continue;
              Obj := TJSONObject(Arr.Items[I]);
              ImgId := Trim(JsonText(Obj, 'id'));
              if ImgId = '' then
                Continue;
              ImgRepo := Trim(JsonText(Obj, 'repo_id'));
              ImgCap := JsonText(Obj, 'caption');
              ImgMime := Trim(JsonText(Obj, 'mime'));
              if ImgMime = '' then
                ImgMime := 'image/jpeg';
              ImgKind := Trim(JsonText(Obj, 'kind'));
              ImgUrl := Trim(JsonText(Obj, 'url'));
              FDb.BindText(PkgStmt, 1, ImgId);
              FDb.BindText(PkgStmt, 2, ImgRepo);
              FDb.BindText(PkgStmt, 3, ImgCap);
              FDb.BindText(PkgStmt, 4, ImgMime);
              FDb.BindInt(PkgStmt, 5, JsonInt(Obj, 'width', 0));
              FDb.BindInt(PkgStmt, 6, JsonInt(Obj, 'height', 0));
              FDb.BindInt(PkgStmt, 7, JsonInt(Obj, 'bytes', 0));
              FDb.BindText(PkgStmt, 8, ImgKind);
              FDb.BindText(PkgStmt, 9, ImgUrl);
              if FDb.Step(PkgStmt) <> SQLITE_DONE then
                raise Exception.Create('remote image insert failed: ' + FDb.LastError);
              sqlite3_reset(PkgStmt);
            end;
          finally
            FDb.Finalize(PkgStmt);
            PkgStmt := nil;
          end;
        end;

        Arr := JsonArrField(RootObj, 'demo_images');
        if Arr <> nil then
        begin
          PkgStmt := FDb.Prepare('INSERT OR REPLACE INTO remote_demo_images(demo_id,image_id,sort_order,caption) VALUES(?,?,?,?)');
          try
            for I := 0 to Arr.Count - 1 do
            begin
              if not (Arr.Items[I] is TJSONObject) then
                Continue;
              Obj := TJSONObject(Arr.Items[I]);
              DemoIdV := Trim(JsonText(Obj, 'demo_id'));
              ImgRefV := Trim(JsonText(Obj, 'image_id'));
              if (DemoIdV = '') or (ImgRefV = '') then
                Continue;
              CapV := JsonText(Obj, 'caption');
              FDb.BindText(PkgStmt, 1, DemoIdV);
              FDb.BindText(PkgStmt, 2, ImgRefV);
              FDb.BindInt(PkgStmt, 3, JsonInt(Obj, 'sort_order', 0));
              FDb.BindText(PkgStmt, 4, CapV);
              if FDb.Step(PkgStmt) <> SQLITE_DONE then
                raise Exception.Create('remote demo_image insert failed: ' + FDb.LastError);
              sqlite3_reset(PkgStmt);
            end;
          finally
            FDb.Finalize(PkgStmt);
            PkgStmt := nil;
          end;
        end;

        { ---------- search index derived from catalog tables ---------- }
        FDb.Exec('INSERT OR REPLACE INTO search_index(kind,entity_id,title,subtitle,category,repo_id,image,featured,search_text,url) ' +
          'SELECT ' + Q1 + 'repo' + Q1 + ',id,name,summary,category,id,' + Q2 + ',featured,' +
          'TRIM(COALESCE(search_text,' + Q2 + ')||' + SP1 + '||COALESCE(keywords,' + Q2 + ')),url FROM repos');
        FDb.Exec('INSERT OR REPLACE INTO search_index(kind,entity_id,title,subtitle,category,repo_id,image,featured,search_text,url) ' +
          'SELECT ' + Q1 + 'demo' + Q1 + ',d.id,d.name,d.repo_id||' + DOT + '||COALESCE(d.exe_name,' + Q2 + '),d.category,d.repo_id,' + Q2 + ',d.featured,' +
          'TRIM(COALESCE(d.search_text,' + Q2 + ')||' + SP1 + '||COALESCE(d.keywords,' + Q2 + ')),' +
          'COALESCE((SELECT r.url FROM repos r WHERE r.id=d.repo_id),' + Q2 + ') FROM demos d');
        FDb.Exec('INSERT OR REPLACE INTO search_index(kind,entity_id,title,subtitle,category,repo_id,image,featured,search_text,url) ' +
          'SELECT ' + Q1 + 'model' + Q1 + ',id,id,TRIM(COALESCE(task,' + Q2 + ')||' + DOT + '||COALESCE(visibility,' + Q1 + 'public' + Q1 + ')||' + DOT + '||COALESCE(license,' + Q2 + ')),' +
          'task,project_id,' + Q2 + ',0,TRIM(COALESCE(search_text,' + Q2 + ')||' + SP1 + '||COALESCE(keywords,' + Q2 + ')),url FROM models');
        FDb.Exec('INSERT OR REPLACE INTO search_index(kind,entity_id,title,subtitle,category,repo_id,image,featured,search_text,url) ' +
          'SELECT ' + Q1 + 'knowledge' + Q1 + ',slug,title,summary,category,' + Q2 + ',' + Q2 + ',featured,' +
          'TRIM(COALESCE(search_text,' + Q2 + ')||' + SP1 + '||COALESCE(keywords,' + Q2 + ')),source FROM knowledge WHERE slug NOT LIKE ' + Q1 + 'local-%' + Q1);

        { ---------- runtime download rules ---------- }
        FDb.Exec('DELETE FROM runtime_rules');
        PkgStmt := FDb.Prepare('INSERT OR REPLACE INTO runtime_rules(key,value) VALUES(?,?)');
        try
          FDb.BindText(PkgStmt, 1, 'download_packages');
          FDb.BindText(PkgStmt, 2, PkgsTxt);
          if FDb.Step(PkgStmt) <> SQLITE_DONE then
            raise Exception.Create('runtime_rules write failed: ' + FDb.LastError);
          FDb.Finalize(PkgStmt);
          PkgStmt := FDb.Prepare('INSERT OR REPLACE INTO runtime_rules(key,value) VALUES(?,?)');
          FDb.BindText(PkgStmt, 1, 'dependency_assets');
          FDb.BindText(PkgStmt, 2, AssetsTxt);
          if FDb.Step(PkgStmt) <> SQLITE_DONE then
            raise Exception.Create('runtime_rules write failed: ' + FDb.LastError);
        finally
          FDb.Finalize(PkgStmt);
          PkgStmt := nil;
        end;

        { ---------- meta ---------- }
        LoadCounts(Counts);
        FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''dataset_version'',''' + SqlLit(Version) + ''')');
        FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''updated_at'',''' + SqlLit(Version) + ''')');
        FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''dataset_synced_at'',''' + SqlLit(NowIso) + ''')');
        FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''site_url'',''' + SqlLit(Trim(SiteBase)) + ''')');
        FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''repo_count'',''' + IntToStr(Counts.Repos) + ''')');
        FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''demo_count'',''' + IntToStr(Counts.Demos) + ''')');
        FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''model_count'',''' + IntToStr(Counts.Models) + ''')');
        FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''knowledge_count'',''' + IntToStr(Counts.Knowledge) + ''')');
        FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''image_count'',''' + IntToStr(Counts.Images) + ''')');
        FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''demo_image_rows'',''' + IntToStr(Counts.DemoImages) + ''')');
        FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''schema_version'',''6'')');
        FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''app_version'',''2.11.0'')');
        Q := FDb.Query('SELECT COUNT(DISTINCT demo_id) FROM remote_demo_images');
        try
          if Q.Step then
            Dummy := Q.ColInt(0)
          else
            Dummy := 0;
        finally
          Q.Free;
        end;
        FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''demos_with_images'',''' + IntToStr(Dummy) + ''')');
        FDb.Exec('COMMIT');
      except
        on E: Exception do
        begin
          try
            FDb.Exec('ROLLBACK');
          except
          end;
          Error := E.Message;
          Exit;
        end;
      end;

      { Rules take effect immediately for download channels / dependency center. }
      ApplyRuntimeRulesJson(PkgsTxt, AssetsTxt);

      { Projects / updates live payload (same shape as /api/site/projects.json). }
      if (ProjectsTxt <> '') and (UpdatesTxt <> '') then
      begin
        if not ReplaceSiteContent(SiteBase, ProjectsTxt, UpdatesTxt, PC, UC, Error) then
          Exit;
        FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''project_count'',''' + IntToStr(PC) + ''')');
        FDb.Exec('INSERT OR REPLACE INTO meta(key,value) VALUES(''update_count'',''' + IntToStr(UC) + ''')');
        Counts.Projects := PC;
        Counts.Updates := UC;
      end;
      Result := True;
    except
      on E: Exception do
      begin
        Error := E.Message;
        Result := False;
      end;
    end;
  finally
    if PkgStmt <> nil then
      FDb.Finalize(PkgStmt);
    Root.Free;
  end;
end;

end.