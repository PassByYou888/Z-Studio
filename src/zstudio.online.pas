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

implementation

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
    Agent := WideFromUtf8('Z-Studio/2.5 (+https://zpascal.net)');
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