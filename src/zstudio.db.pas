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

end.