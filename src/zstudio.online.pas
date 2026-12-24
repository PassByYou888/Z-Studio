unit ZStudio.Online;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes
  {$IFDEF MSWINDOWS}, Windows{$ENDIF};

function FetchTextUrl(const Url: string; TimeoutMs: Integer; out Body, Err: string): Boolean;
function PostJsonUrl(const Url, JsonBody: string; TimeoutMs: Integer; out Body, Err: string): Boolean;
function FetchSitePayloads(const Base: string; TimeoutMs: Integer;
  out ProjectsJson, UpdatesJson, Err: string): Boolean;
function DefaultSiteBase: string;

type
  TZDownloadChannel = record
    Key, Caption, Url: string;
  end;
  TZDownloadChannels = array of TZDownloadChannel;

{ Download channel policy (2026-12-24):
  Every package download entry shown to users MUST provide three one-click
  direct channels: zpascal.net site mirror, GitHub Releases and Gitee Releases.
  If Gitee is unavailable, at least two channels (zpascal.net + GitHub) are
  required. Add new package maps here; do not emit a single-channel download
  strip. }
TZDownloadPackageSpec = record
    IdMatch, RepoMatch, ProductMatch: string;
    RepoSlug, Tag, Asset: string;
  end;

{ Every downloadable binary/SDK shown in the client must come from this table.
  The three URLs are generated from one verified asset name, so the site mirror
  and both release assets can never drift apart. Add a new verified package
  here only after the same file has been uploaded to all three channels. }
const
  Z_DOWNLOAD_PACKAGES: array[0..1] of TZDownloadPackageSpec = (
    (IdMatch: 'zstudio-desktop'; RepoMatch: 'z-studio'; ProductMatch: 'z-studio';
     RepoSlug: 'Z-Studio'; Tag: 'v2.6.0'; Asset: 'ZStudio-Setup-2.6.0.exe'),
    (IdMatch: 'z-chart'; RepoMatch: 'z-chart'; ProductMatch: 'z-chart';
     RepoSlug: 'Z-Chart'; Tag: 'v1.0.0'; Asset: 'zchart-quickstart-win64-v1.0.0.zip')
  );

function ResolveDownloadChannels(const Kind, Id, RepoId, Product, RepoUrl,
  GiteeUrl, LatestReleaseUrl, SiteBase: string): TZDownloadChannels;

implementation

procedure AddDownloadChannel(var A: TZDownloadChannels; const Key, Caption, Url: string);
begin
  if Trim(Url) = '' then
    Exit;
  SetLength(A, Length(A) + 1);
  A[High(A)].Key := Key;
  A[High(A)].Caption := Caption;
  A[High(A)].Url := Trim(Url);
end;

function NormalizeMatchValue(const Value: string): string;
var
  V: string;
  P: Integer;
begin
  V := LowerCase(Trim(Value));
  while (Length(V) > 0) and (V[Length(V)] = '/') do
    Delete(V, Length(V), 1);
  P := LastDelimiter('/', V);
  if P > 0 then
    V := Copy(V, P + 1, MaxInt);
  if Copy(V, 1, 4) = 'www.' then
    Delete(V, 1, 4);
  Result := V;
end;

function PackageMatches(const Spec: TZDownloadPackageSpec; const Id, RepoId,
  Product, RepoUrl, GiteeUrl: string): Boolean;
var
  I, R, P, U, G: string;
begin
  I := LowerCase(Trim(Id));
  R := NormalizeMatchValue(RepoId);
  P := LowerCase(Trim(Product));
  U := NormalizeMatchValue(RepoUrl);
  G := NormalizeMatchValue(GiteeUrl);
  Result := ((Spec.IdMatch <> '') and (I = Spec.IdMatch)) or
    ((Spec.RepoMatch <> '') and ((R = Spec.RepoMatch) or (U = Spec.RepoMatch) or
      (G = Spec.RepoMatch))) or
    ((Spec.ProductMatch <> '') and (P = Spec.ProductMatch));
end;

procedure AddThreeChannelPackage(var A: TZDownloadChannels; const Base: string;
  const Spec: TZDownloadPackageSpec);
begin
  AddDownloadChannel(A, 'zpascal', 'zpascal.net 站内下载',
    Base + '/download/' + Spec.Asset);
  AddDownloadChannel(A, 'github', 'GitHub Releases 下载',
    'https://github.com/PassByYou888/' + Spec.RepoSlug + '/releases/download/' +
    Spec.Tag + '/' + Spec.Asset);
  AddDownloadChannel(A, 'gitee', 'Gitee Releases 下载',
    'https://gitee.com/passbyyou888/' + Spec.RepoSlug + '/releases/download/' +
    Spec.Tag + '/' + Spec.Asset);
end;

function ResolveDownloadChannels(const Kind, Id, RepoId, Product, RepoUrl,
  GiteeUrl, LatestReleaseUrl, SiteBase: string): TZDownloadChannels;
var
  Base: string;
  I: Integer;
begin
  Result := nil;
  if (Kind <> 'demo') and (Kind <> 'repo') and (Kind <> 'project') then
    Exit;
  Base := Trim(SiteBase);
  if Base = '' then
    Base := DefaultSiteBase;
  while (Length(Base) > 0) and (Base[Length(Base)] = '/') do
    Delete(Base, Length(Base), 1);
  for I := Low(Z_DOWNLOAD_PACKAGES) to High(Z_DOWNLOAD_PACKAGES) do
    if PackageMatches(Z_DOWNLOAD_PACKAGES[I], Id, RepoId, Product, RepoUrl, GiteeUrl) then
    begin
      AddThreeChannelPackage(Result, Base, Z_DOWNLOAD_PACKAGES[I]);
      Exit;
    end;
end;

function DefaultSiteBase: string;
begin
  Result := 'https://zpascal.net';
end;

{$IFDEF MSWINDOWS}

type
  THINTERNET = Pointer;
  TWinHttpOpen = function(pszAgent: PWideChar; dwAccessType: DWORD;
    pszProxyWide: PWideChar; pszProxyBypassWide: PWideChar; dwFlags: DWORD): THINTERNET; stdcall;
  TWinHttpConnect = function(hSession: THINTERNET; pszServerName: PWideChar;
    nServerPort: Word; dwReserved: DWORD): THINTERNET; stdcall;
  TWinHttpOpenRequest = function(hConnect: THINTERNET; pszVerb: PWideChar;
    pszObjectName: PWideChar; pszVersion: PWideChar; pszReferrer: PWideChar;
    pplszAcceptTypes: Pointer; dwFlags: DWORD): THINTERNET; stdcall;
  TWinHttpSetTimeouts = function(hInternet: THINTERNET; nResolveTimeout: Integer;
    nConnectTimeout: Integer; nSendTimeout: Integer; nReceiveTimeout: Integer): BOOL; stdcall;
  TWinHttpSendRequest = function(hRequest: THINTERNET; lpszHeaders: PWideChar;
    dwHeadersLength: DWORD; lpOptional: Pointer; dwOptionalLength: DWORD;
    dwTotalLength: DWORD; dwContext: DWORD_PTR): BOOL; stdcall;
  TWinHttpReceiveResponse = function(hRequest: THINTERNET; lpReserved: Pointer): BOOL; stdcall;
  TWinHttpQueryHeaders = function(hRequest: THINTERNET; dwInfoLevel: DWORD;
    pwszName: PWideChar; lpBuffer: Pointer; var lpdwBufferLength: DWORD;
    var lpdwIndex: DWORD): BOOL; stdcall;
  TWinHttpQueryDataAvailable = function(hRequest: THINTERNET;
    var lpdwNumberOfBytesAvailable: DWORD): BOOL; stdcall;
  TWinHttpReadData = function(hRequest: THINTERNET; lpBuffer: Pointer;
    dwNumberOfBytesToRead: DWORD; var lpdwNumberOfBytesRead: DWORD): BOOL; stdcall;
  TWinHttpCloseHandle = function(hInternet: THINTERNET): BOOL; stdcall;

var
  GWInHttpLib: HMODULE = 0;
  GWinHttpOpen: TWinHttpOpen = nil;
  GWinHttpConnect: TWinHttpConnect = nil;
  GWinHttpOpenRequest: TWinHttpOpenRequest = nil;
  GWinHttpSetTimeouts: TWinHttpSetTimeouts = nil;
  GWinHttpSendRequest: TWinHttpSendRequest = nil;
  GWinHttpReceiveResponse: TWinHttpReceiveResponse = nil;
  GWinHttpQueryHeaders: TWinHttpQueryHeaders = nil;
  GWinHttpQueryDataAvailable: TWinHttpQueryDataAvailable = nil;
  GWinHttpReadData: TWinHttpReadData = nil;
  GWinHttpCloseHandle: TWinHttpCloseHandle = nil;

function LoadWinHttp(out Err: string): Boolean;
begin
  Result := False;
  Err := '';
  if GWInHttpLib <> 0 then
    Exit(True);
  GWInHttpLib := LoadLibrary('winhttp.dll');
  if GWInHttpLib = 0 then
  begin
    Err := 'winhttp.dll could not be loaded';
    Exit;
  end;
  GWinHttpOpen := TWinHttpOpen(GetProcAddress(GWInHttpLib, 'WinHttpOpen'));
  GWinHttpConnect := TWinHttpConnect(GetProcAddress(GWInHttpLib, 'WinHttpConnect'));
  GWinHttpOpenRequest := TWinHttpOpenRequest(GetProcAddress(GWInHttpLib, 'WinHttpOpenRequest'));
  GWinHttpSetTimeouts := TWinHttpSetTimeouts(GetProcAddress(GWInHttpLib, 'WinHttpSetTimeouts'));
  GWinHttpSendRequest := TWinHttpSendRequest(GetProcAddress(GWInHttpLib, 'WinHttpSendRequest'));
  GWinHttpReceiveResponse := TWinHttpReceiveResponse(GetProcAddress(GWInHttpLib, 'WinHttpReceiveResponse'));
  GWinHttpQueryHeaders := TWinHttpQueryHeaders(GetProcAddress(GWInHttpLib, 'WinHttpQueryHeaders'));
  GWinHttpQueryDataAvailable := TWinHttpQueryDataAvailable(GetProcAddress(GWInHttpLib, 'WinHttpQueryDataAvailable'));
  GWinHttpReadData := TWinHttpReadData(GetProcAddress(GWInHttpLib, 'WinHttpReadData'));
  GWinHttpCloseHandle := TWinHttpCloseHandle(GetProcAddress(GWInHttpLib, 'WinHttpCloseHandle'));
  if (@GWinHttpOpen = nil) or (@GWinHttpConnect = nil) or (@GWinHttpOpenRequest = nil) or
    (@GWinHttpSendRequest = nil) or (@GWinHttpReceiveResponse = nil) or
    (@GWinHttpQueryHeaders = nil) or (@GWinHttpQueryDataAvailable = nil) or
    (@GWinHttpReadData = nil) or (@GWinHttpCloseHandle = nil) then
  begin
    Err := 'winhttp.dll is missing required exports';
    Exit;
  end;
  Result := True;
end;

function WideFromUtf8(const S: string): UnicodeString;
var
  N: Integer;
  WS: UnicodeString;
begin
  Result := '';
  if S = '' then
    Exit;
  N := MultiByteToWideChar(CP_UTF8, 0, PAnsiChar(S), Length(S), nil, 0);
  if N <= 0 then
    Exit;
  SetLength(WS, N);
  MultiByteToWideChar(CP_UTF8, 0, PAnsiChar(S), Length(S), PWideChar(WS), N);
  Result := WS;
end;

function ParseUrl(const Url: string; out Scheme, Host: string; out Port: Word;
  out Path: string; out IsHttps: Boolean; out Err: string): Boolean;
var
  Rest, HostPort, Tail: string;
  P, Q, CPort: Integer;
begin
  Result := False;
  Err := '';
  Scheme := '';
  Host := '';
  Port := 0;
  Path := '/';
  IsHttps := False;
  Rest := Trim(Url);
  P := Pos('://', Rest);
  if P <= 0 then
  begin
    Err := 'invalid URL: ' + Url;
    Exit;
  end;
  Scheme := LowerCase(Copy(Rest, 1, P - 1));
  if (Scheme <> 'http') and (Scheme <> 'https') then
  begin
    Err := 'unsupported URL scheme: ' + Scheme;
    Exit;
  end;
  IsHttps := Scheme = 'https';
  if IsHttps then
    Port := 443
  else
    Port := 80;
  Rest := Copy(Rest, P + 3, MaxInt);
  Q := Pos('/', Rest);
  if Q > 0 then
  begin
    HostPort := Copy(Rest, 1, Q - 1);
    Tail := Copy(Rest, Q, MaxInt);
  end
  else
  begin
    HostPort := Rest;
    Tail := '/';
  end;
  CPort := Pos(':', HostPort);
  if CPort > 0 then
  begin
    Host := Copy(HostPort, 1, CPort - 1);
    Port := Word(StrToIntDef(Copy(HostPort, CPort + 1, MaxInt), Port));
  end
  else
    Host := HostPort;
  if Host = '' then
  begin
    Err := 'URL has empty host: ' + Url;
    Exit;
  end;
  if Tail = '' then
    Tail := '/';
  Path := Tail;
  Result := True;
end;

function QueryStatusCode(hReq: THINTERNET): Integer;
var
  Code: DWORD;
  Len, Idx: DWORD;
begin
  Code := 0;
  Len := SizeOf(Code);
  Idx := 0;
  { WINHTTP_QUERY_STATUS_CODE = 19, WINHTTP_QUERY_FLAG_NUMBER = $20000000 }
  if GWinHttpQueryHeaders(hReq, 19 or $20000000, nil, @Code, Len, Idx) then
    Result := Integer(Code)
  else
    Result := 0;
end;

function RequestText(const Verb, Url, JsonBody: string; TimeoutMs: Integer;
  out Body, Err: string): Boolean;
var
  Scheme, Host, Path, Tmp: string;
  Port: Word;
  IsHttps: Boolean;
  Session, Conn, Req: THINTERNET;
  Agent, WHost, WPath, WVerb, WHeaders: UnicodeString;
  Flags: DWORD;
  Buf: array[0..16383] of Byte;
  Avail, Got: DWORD;
  StatusCode, BodyLen: Integer;
  PostPtr: Pointer;
begin
  Result := False;
  Body := '';
  Err := '';
  if not ParseUrl(Url, Scheme, Host, Port, Path, IsHttps, Err) then
    Exit;
  if not LoadWinHttp(Err) then
    Exit;
  Session := nil;
  Conn := nil;
  Req := nil;
  try
    Agent := WideFromUtf8('Z-Studio/2.6 (+https://zpascal.net)');
    { WINHTTP_ACCESS_TYPE_DEFAULT_PROXY = 0 }
    Session := GWinHttpOpen(PWideChar(Agent), 0, nil, nil, 0);
    if Session = nil then
    begin
      Err := 'WinHttpOpen failed: ' + IntToStr(GetLastError);
      Exit;
    end;
    if Assigned(GWinHttpSetTimeouts) then
      GWinHttpSetTimeouts(Session, TimeoutMs, TimeoutMs, TimeoutMs, TimeoutMs);
    WHost := WideFromUtf8(Host);
    Conn := GWinHttpConnect(Session, PWideChar(WHost), Port, 0);
    if Conn = nil then
    begin
      Err := 'WinHttpConnect failed: ' + IntToStr(GetLastError);
      Exit;
    end;
    WVerb := WideFromUtf8(Verb);
    WPath := WideFromUtf8(Path);
    Flags := 0;
    if IsHttps then
      Flags := $00800000; { WINHTTP_FLAG_SECURE }
    Req := GWinHttpOpenRequest(Conn, PWideChar(WVerb), PWideChar(WPath), nil, nil, nil, Flags);
    if Req = nil then
    begin
      Err := 'WinHttpOpenRequest failed: ' + IntToStr(GetLastError);
      Exit;
    end;
    BodyLen := Length(JsonBody);
    PostPtr := nil;
    if BodyLen > 0 then
      PostPtr := PAnsiChar(JsonBody);
    WHeaders := '';
    if Verb = 'POST' then
      WHeaders := WideFromUtf8('Content-Type: application/json; charset=utf-8'#13#10 +
        'Accept: application/json');
    if Verb = 'POST' then
    begin
      if not GWinHttpSendRequest(Req, PWideChar(WHeaders), DWORD(-1), PostPtr,
        DWORD(BodyLen), DWORD(BodyLen), 0) then
      begin
        Err := 'WinHttpSendRequest failed: ' + IntToStr(GetLastError);
        Exit;
      end;
    end
    else if not GWinHttpSendRequest(Req, nil, 0, nil, 0, 0, 0) then
    begin
      Err := 'WinHttpSendRequest failed: ' + IntToStr(GetLastError);
      Exit;
    end;
    if not GWinHttpReceiveResponse(Req, nil) then
    begin
      Err := 'WinHttpReceiveResponse failed: ' + IntToStr(GetLastError);
      Exit;
    end;
    StatusCode := QueryStatusCode(Req);
    if (StatusCode <> 0) and ((StatusCode < 200) or (StatusCode >= 300)) then
    begin
      Err := 'HTTP ' + IntToStr(StatusCode) + ' for ' + Url;
      Exit;
    end;
    repeat
      Avail := 0;
      if not GWinHttpQueryDataAvailable(Req, Avail) then
      begin
        Err := 'WinHttpQueryDataAvailable failed: ' + IntToStr(GetLastError);
        Exit;
      end;
      if Avail = 0 then
        Break;
      repeat
        Got := 0;
        if not GWinHttpReadData(Req, @Buf[0], SizeOf(Buf), Got) then
        begin
          Err := 'WinHttpReadData failed: ' + IntToStr(GetLastError);
          Exit;
        end;
        if Got = 0 then
          Break;
        SetString(Tmp, PAnsiChar(@Buf[0]), Got);
        Body := Body + Tmp;
      until Got < SizeOf(Buf);
    until False;
    Result := True;
  finally
    if Req <> nil then
      GWinHttpCloseHandle(Req);
    if Conn <> nil then
      GWinHttpCloseHandle(Conn);
    if Session <> nil then
      GWinHttpCloseHandle(Session);
  end;
end;

function FetchTextUrl(const Url: string; TimeoutMs: Integer; out Body, Err: string): Boolean;
begin
  Result := RequestText('GET', Url, '', TimeoutMs, Body, Err);
end;

function PostJsonUrl(const Url, JsonBody: string; TimeoutMs: Integer; out Body, Err: string): Boolean;
begin
  Result := RequestText('POST', Url, JsonBody, TimeoutMs, Body, Err);
end;

{$ELSE}

function FetchTextUrl(const Url: string; TimeoutMs: Integer; out Body, Err: string): Boolean;
begin
  Body := '';
  Err := 'WinHTTP runtime sync is only available on Windows';
  Result := False;
end;

function PostJsonUrl(const Url, JsonBody: string; TimeoutMs: Integer; out Body, Err: string): Boolean;
begin
  Body := '';
  Err := 'WinHTTP runtime sync is only available on Windows';
  Result := False;
end;

{$ENDIF}

function JoinEndpoint(const Base, Rel: string): string;
var
  B: string;
begin
  B := Trim(Base);
  if B = '' then
    B := DefaultSiteBase;
  while (Length(B) > 0) and (B[Length(B)] = '/') do
    Delete(B, Length(B), 1);
  if Rel = '' then
    Exit(B);
  if Rel[1] <> '/' then
    Result := B + '/' + Rel
  else
    Result := B + Rel;
end;

function FetchSitePayloads(const Base: string; TimeoutMs: Integer;
  out ProjectsJson, UpdatesJson, Err: string): Boolean;
begin
  Result := False;
  ProjectsJson := '';
  UpdatesJson := '';
  Err := '';
  if not FetchTextUrl(JoinEndpoint(Base, '/api/site/projects.json'), TimeoutMs, ProjectsJson, Err) then
    Exit;
  if not FetchTextUrl(JoinEndpoint(Base, '/api/site/updates.json'), TimeoutMs, UpdatesJson, Err) then
    Exit;
  Result := True;
end;

end.