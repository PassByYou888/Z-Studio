unit ZStudio.Db;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, SQLite3Dyn;

type
  TZStudioDb = class;

  TZStudioQuery = class
  private
    FDb: TZStudioDb;
    FStmt: Psqlite3_stmt;
    FSql: string;
    FParamIdx: Integer;
  public
    constructor Create(ADb: TZStudioDb; AStmt: Psqlite3_stmt; const ASql: string);
    destructor Destroy; override;
    procedure BindText(Value: string);
    procedure BindInt(Value: Int64);
    function Step: Boolean;
    function ColText(Index: Integer): string;
    function ColInt(Index: Integer): Int64;
    function ColBlob(Index: Integer): RawByteString;
    procedure Finalize;
  end;

  TZStudioDb = class
  private
    FHandle: Psqlite3;
    FFileName: string;
    FOpen: Boolean;
    function GetLastError: string;
    function GetLastInsertRowId: Int64;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Open(const FileName: string);
    procedure Close;
    procedure Exec(const SQL: string);
    function Prepare(const SQL: string): Psqlite3_stmt;
    procedure Finalize(var Stmt: Psqlite3_stmt);
    procedure BindText(Stmt: Psqlite3_stmt; Index: Integer; Value: string);
    procedure BindInt(Stmt: Psqlite3_stmt; Index: Integer; Value: Int64);
    function Step(Stmt: Psqlite3_stmt): Integer;
    function ColText(Stmt: Psqlite3_stmt; Index: Integer): string;
    function ColInt(Stmt: Psqlite3_stmt; Index: Integer): Int64;
    function Query(const SQL: string): TZStudioQuery;
    property FileName: string read FFileName;
    property IsOpen: Boolean read FOpen;
    property LastError: string read GetLastError;
    property LastInsertRowId: Int64 read GetLastInsertRowId;
  end;

procedure EnsureSqliteLibrary;
function SyncSeedDatabaseImages(const TargetDbFile, SeedDbFile: string; out Imported: Integer): Boolean;

implementation

function TransientDestructor: sqlite3_destructor_type; inline;
begin
  Result := sqlite3_destructor_type(Pointer(-1));
end;

var
  GSqliteReady: Boolean = False;

procedure EnsureSqliteLibrary;
begin
  if GSqliteReady then
    Exit;
{$IFDEF MSWINDOWS}
  if FileExists(IncludeTrailingPathDelimiter(SysUtils.GetEnvironmentVariable('SystemRoot')) + 'System32\winsqlite3.dll') then
    SQLiteDefaultLibrary := 'winsqlite3.dll'
  else
    SQLiteDefaultLibrary := 'sqlite3.dll';
{$ENDIF}
  if InitializeSQLite(SQLiteDefaultLibrary) <= 0 then
    raise Exception.Create('SQLite library could not be loaded: ' + SQLiteDefaultLibrary);
  GSqliteReady := True;
end;

{ TZStudioQuery }

constructor TZStudioQuery.Create(ADb: TZStudioDb; AStmt: Psqlite3_stmt; const ASql: string);
begin
  inherited Create;
  FDb := ADb;
  FStmt := AStmt;
  FSql := ASql;
  FParamIdx := 0;
end;

destructor TZStudioQuery.Destroy;
begin
  Finalize;
  inherited Destroy;
end;

procedure TZStudioQuery.Finalize;
begin
  if FStmt <> nil then
  begin
    sqlite3_finalize(FStmt);
    FStmt := nil;
  end;
end;

procedure TZStudioQuery.BindText(Value: string);
var
  N: Integer;
begin
  if FStmt = nil then
    raise Exception.Create('query is not prepared');
  Inc(FParamIdx);
  if Length(Value) = 0 then
  begin
    sqlite3_bind_text(FStmt, FParamIdx, nil, 0, TransientDestructor);
    Exit;
  end;
  N := Length(Value);
  sqlite3_bind_text(FStmt, FParamIdx, PAnsiChar(Value), N, TransientDestructor);
end;

procedure TZStudioQuery.BindInt(Value: Int64);
begin
  if FStmt = nil then
    raise Exception.Create('query is not prepared');
  Inc(FParamIdx);
  sqlite3_bind_int64(FStmt, FParamIdx, Value);
end;

function TZStudioQuery.Step: Boolean;
var
  R: Integer;
begin
  if FStmt = nil then
    Exit(False);
  R := sqlite3_step(FStmt);
  if R = SQLITE_ROW then
    Exit(True);
  if R = SQLITE_DONE then
    Exit(False);
  raise Exception.Create('SQLite step failed: ' + FDb.LastError);
end;

function TZStudioQuery.ColText(Index: Integer): string;
var
  P: PAnsiChar;
  N: Integer;
begin
  if FStmt = nil then
    Exit('');
  P := sqlite3_column_text(FStmt, Index);
  if P = nil then
    Exit('');
  N := StrLen(P);
  if N <= 0 then
    Exit('');
  SetString(Result, P, N);
end;

function TZStudioQuery.ColInt(Index: Integer): Int64;
begin
  if FStmt = nil then
    Exit(0);
  Result := sqlite3_column_int64(FStmt, Index);
end;

function TZStudioQuery.ColBlob(Index: Integer): RawByteString;
var
  P: Pointer;
  N: Integer;
begin
  Result := '';
  if FStmt = nil then
    Exit;
  N := sqlite3_column_bytes(FStmt, Index);
  if N <= 0 then
    Exit;
  P := sqlite3_column_blob(FStmt, Index);
  if P = nil then
    Exit;
  SetLength(Result, N);
  Move(P^, Result[1], N);
end;

{ TZStudioDb }

constructor TZStudioDb.Create;
begin
  inherited Create;
  FHandle := nil;
  FFileName := '';
  FOpen := False;
end;

destructor TZStudioDb.Destroy;
begin
  Close;
  inherited Destroy;
end;

function TZStudioDb.GetLastError: string;
var
  P: PAnsiChar;
begin
  if FHandle = nil then
    Exit('database is not open');
  P := sqlite3_errmsg(FHandle);
  if P = nil then
    Exit('unknown SQLite error');
  Result := string(AnsiString(P));
end;

function TZStudioDb.GetLastInsertRowId: Int64;
begin
  if FHandle = nil then
    Exit(0);
  Result := sqlite3_last_insert_rowid(FHandle);
end;

procedure TZStudioDb.Open(const FileName: string);
var
  RC: Integer;
  Dir: string;
begin
  Close;
  EnsureSqliteLibrary;
  Dir := ExtractFileDir(ExpandFileName(FileName));
  if Dir <> '' then
    ForceDirectories(Dir);
  FFileName := ExpandFileName(FileName);
  RC := sqlite3_open_v2(PAnsiChar(FFileName), @FHandle,
    SQLITE_OPEN_READWRITE or SQLITE_OPEN_CREATE, nil);
  if RC <> SQLITE_OK then
  begin
    if FHandle <> nil then
      sqlite3_close(FHandle);
    FHandle := nil;
    raise Exception.CreateFmt('cannot open SQLite database (code %d): %s', [RC, FileName]);
  end;
  FOpen := True;
  sqlite3_busy_timeout(FHandle, 5000);
  Exec('PRAGMA foreign_keys = ON');
end;

procedure TZStudioDb.Close;
begin
  if FHandle <> nil then
  begin
    sqlite3_close(FHandle);
    FHandle := nil;
  end;
  FOpen := False;
end;

function TZStudioDb.Prepare(const SQL: string): Psqlite3_stmt;
var
  RC: Integer;
  Stmt: Psqlite3_stmt;
begin
  Result := nil;
  if not FOpen then
    raise Exception.Create('database is not open');
  Stmt := nil;
  RC := sqlite3_prepare_v2(FHandle, PAnsiChar(SQL), Length(SQL), @Stmt, nil);
  if RC <> SQLITE_OK then
    raise Exception.Create('SQLite prepare failed: ' + LastError + ' | SQL: ' + Copy(SQL, 1, 120));
  Result := Stmt;
end;

procedure TZStudioDb.Finalize(var Stmt: Psqlite3_stmt);
begin
  if Stmt <> nil then
  begin
    sqlite3_finalize(Stmt);
    Stmt := nil;
  end;
end;

procedure TZStudioDb.Exec(const SQL: string);
var
  ErrMsg: PAnsiChar;
  RC: Integer;
  ErrText: string;
begin
  if not FOpen then
    raise Exception.Create('database is not open');
  ErrMsg := nil;
  RC := sqlite3_exec(FHandle, PAnsiChar(SQL), nil, nil, @ErrMsg);
  if RC <> SQLITE_OK then
  begin
    if ErrMsg <> nil then
    begin
      ErrText := string(AnsiString(ErrMsg));
      sqlite3_free(ErrMsg);
      raise Exception.Create('SQLite exec failed: ' + ErrText);
    end;
    raise Exception.Create('SQLite exec failed: ' + LastError);
  end;
end;

procedure TZStudioDb.BindText(Stmt: Psqlite3_stmt; Index: Integer; Value: string);
begin
  if Length(Value) = 0 then
  begin
    sqlite3_bind_text(Stmt, Index, nil, 0, TransientDestructor);
    Exit;
  end;
  sqlite3_bind_text(Stmt, Index, PAnsiChar(Value), Length(Value), TransientDestructor);
end;

procedure TZStudioDb.BindInt(Stmt: Psqlite3_stmt; Index: Integer; Value: Int64);
begin
  sqlite3_bind_int64(Stmt, Index, Value);
end;

function TZStudioDb.Step(Stmt: Psqlite3_stmt): Integer;
begin
  Result := sqlite3_step(Stmt);
end;

function TZStudioDb.ColText(Stmt: Psqlite3_stmt; Index: Integer): string;
var
  P: PAnsiChar;
  N: Integer;
begin
  P := sqlite3_column_text(Stmt, Index);
  if P = nil then
    Exit('');
  N := StrLen(P);
  if N <= 0 then
    Exit('');
  SetString(Result, P, N);
end;

function TZStudioDb.ColInt(Stmt: Psqlite3_stmt; Index: Integer): Int64;
begin
  Result := sqlite3_column_int64(Stmt, Index);
end;

function TZStudioDb.Query(const SQL: string): TZStudioQuery;
var
  Stmt: Psqlite3_stmt;
begin
  Stmt := Prepare(SQL);
  Result := TZStudioQuery.Create(Self, Stmt, SQL);
end;

function SqlQuotePath(const Value: string): string;
begin
  Result := StringReplace(Value, '''', '''''', [rfReplaceAll]);
end;

function ReadMetaValue(Db: TZStudioDb; const SchemaPrefix, Key: string): string;
var
  Q: TZStudioQuery;
begin
  Result := '';
  try
    Q := Db.Query('SELECT value FROM ' + SchemaPrefix + 'meta WHERE key=?');
    try
      Q.BindText(Key);
      if Q.Step then
        Result := Q.ColText(0);
    finally
      Q.Free;
    end;
  except
    Result := '';
  end;
end;

function CountTable(Db: TZStudioDb; const TableName: string): Integer;
var
  Q: TZStudioQuery;
begin
  Result := 0;
  try
    Q := Db.Query('SELECT COUNT(*) FROM ' + TableName);
    try
      if Q.Step then
        Result := Q.ColInt(0);
    finally
      Q.Free;
    end;
  except
    Result := 0;
  end;
end;

function SyncSeedDatabaseImages(const TargetDbFile, SeedDbFile: string; out Imported: Integer): Boolean;
const
  IMAGE_DDL =
    'CREATE TABLE IF NOT EXISTS images (' +
    'id TEXT PRIMARY KEY, repo_id TEXT DEFAULT '''', source_path TEXT DEFAULT '''', ' +
    'source_url TEXT DEFAULT '''', caption TEXT DEFAULT '''', mime TEXT DEFAULT ''image/jpeg'', ' +
    'width INTEGER DEFAULT 0, height INTEGER DEFAULT 0, bytes INTEGER DEFAULT 0, ' +
    'sha256 TEXT DEFAULT '''', data BLOB NOT NULL);' +
    'CREATE TABLE IF NOT EXISTS demo_images (' +
    'demo_id TEXT NOT NULL, image_id TEXT NOT NULL, sort_order INTEGER DEFAULT 0, ' +
    'caption TEXT DEFAULT '''', PRIMARY KEY (demo_id, image_id));' +
    'CREATE INDEX IF NOT EXISTS idx_demo_images_demo ON demo_images(demo_id, sort_order);';
var
  Db: TZStudioDb;
  SeedVersion, LocalVersion: string;
  LocalCount, Rows: Integer;
begin
  Result := False;
  Imported := 0;
  if (Trim(TargetDbFile) = '') or (Trim(SeedDbFile) = '') then
    Exit;
  if not FileExists(TargetDbFile) then
    Exit;
  if not FileExists(SeedDbFile) then
    Exit;
  if SameText(ExpandFileName(TargetDbFile), ExpandFileName(SeedDbFile)) then
    Exit;
  Db := TZStudioDb.Create;
  try
    Db.Open(TargetDbFile);
    try
      try
        Db.Exec(IMAGE_DDL);
      except
      end;
      try
        Db.Exec('ATTACH DATABASE ''' + SqlQuotePath(ExpandFileName(SeedDbFile)) + ''' AS seeddb');
        try
          SeedVersion := Trim(ReadMetaValue(Db, 'seeddb.', 'demo_images_version'));
          if SeedVersion = '' then
            Exit;
          LocalVersion := Trim(ReadMetaValue(Db, '', 'demo_images_version'));
          LocalCount := CountTable(Db, 'images');
          if (LocalVersion = SeedVersion) and (LocalCount > 0) then
            Exit;
          Rows := CountTable(Db, 'seeddb.demo_images');
          if Rows <= 0 then
            Exit;
          Db.Exec('BEGIN IMMEDIATE');
          try
            Db.Exec('DELETE FROM demo_images');
            Db.Exec('DELETE FROM images');
            Db.Exec('INSERT INTO images(id,repo_id,source_path,source_url,caption,mime,width,height,bytes,sha256,data) ' +
              'SELECT id,repo_id,source_path,source_url,caption,mime,width,height,bytes,sha256,data FROM seeddb.images');
            Db.Exec('INSERT INTO demo_images(demo_id,image_id,sort_order,caption) ' +
              'SELECT demo_id,image_id,sort_order,caption FROM seeddb.demo_images');
            Db.Exec('INSERT OR REPLACE INTO meta(key,value) SELECT key,value FROM seeddb.meta ' +
              'WHERE key IN (''schema_version'',''app_version'',''demo_images_version'',''image_count'',''demo_image_rows'',''demos_with_images'',''demo_images_built_at'')');
            Db.Exec('COMMIT');
            Imported := Rows;
            Result := True;
          except
            try
              Db.Exec('ROLLBACK');
            except
            end;
            raise;
          end;
        finally
          try
            Db.Exec('DETACH DATABASE seeddb');
          except
          end;
        end;
      except
        Result := False;
      end;
    finally
    end;
  finally
    Db.Free;
  end;
end;

end.