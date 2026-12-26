unit ZStudio.SiteClient;

{ Minimal WinHTTP client for zpascal.net community APIs (auth, IM, push
  submissions, contact). Unlike ZStudio.Online's fixed helpers this one
  supports request headers (Authorization: Bearer, Cookie, X-CSRF-Token),
  custom verbs and returns status code + Set-Cookie headers so Z-Studio can
  exchange a password login for a long-lived zsim_ application token. }

{$mode objfpc}{$H+}

interface

type
  TZHttpResult = record
    Ok: Boolean;
    Status: Integer;
    Body: string;
    Cookies: string;
    Error: string;
  end;

function ZHttpRequest(const Method, Url, Body, Headers: string;
  TimeoutMs: Integer = 15000): TZHttpResult;

implementation

{$IFDEF MSWINDOWS}
uses
  Classes, SysUtils, Windows;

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
  GWLib: HMODULE = 0;
  GWOpen: TWinHttpOpen = nil;
  GWConnect: TWinHttpConnect = nil;
  GWOpenRequest: TWinHttpOpenRequest = nil;
  GWSetTimeouts: TWinHttpSetTimeouts = nil;
  GWSend: TWinHttpSendRequest = nil;
  GWReceive: TWinHttpReceiveResponse = nil;
  GWQueryHeaders: TWinHttpQueryHeaders = nil;
  GWQueryAvail: TWinHttpQueryDataAvailable = nil;
  GWRead: TWinHttpReadData = nil;
  GWClose: TWinHttpCloseHandle = nil;

function LoadWinHttp: Boolean;
begin
  if GWLib <> 0 then
    Exit(True);
  GWLib := LoadLibrary('winhttp.dll');
  if GWLib = 0 then
    Exit(False);
  GWOpen := TWinHttpOpen(GetProcAddress(GWLib, 'WinHttpOpen'));
  GWConnect := TWinHttpConnect(GetProcAddress(GWLib, 'WinHttpConnect'));
  GWOpenRequest := TWinHttpOpenRequest(GetProcAddress(GWLib, 'WinHttpOpenRequest'));
  GWSetTimeouts := TWinHttpSetTimeouts(GetProcAddress(GWLib, 'WinHttpSetTimeouts'));
  GWSend := TWinHttpSendRequest(GetProcAddress(GWLib, 'WinHttpSendRequest'));
  GWReceive := TWinHttpReceiveResponse(GetProcAddress(GWLib, 'WinHttpReceiveResponse'));
  GWQueryHeaders := TWinHttpQueryHeaders(GetProcAddress(GWLib, 'WinHttpQueryHeaders'));
  GWQueryAvail := TWinHttpQueryDataAvailable(GetProcAddress(GWLib, 'WinHttpQueryDataAvailable'));
  GWRead := TWinHttpReadData(GetProcAddress(GWLib, 'WinHttpReadData'));
  GWClose := TWinHttpCloseHandle(GetProcAddress(GWLib, 'WinHttpCloseHandle'));
  Result := (@GWOpen <> nil) and (@GWConnect <> nil) and (@GWOpenRequest <> nil) and
    (@GWSend <> nil) and (@GWReceive <> nil) and (@GWQueryHeaders <> nil) and
    (@GWQueryAvail <> nil) and (@GWRead <> nil) and (@GWClose <> nil);
end;

function WideFromUtf8(const S: string): UnicodeString;
var
  N: Integer;
begin
  Result := '';
  if S = '' then
    Exit;
  N := MultiByteToWideChar(CP_UTF8, 0, PAnsiChar(S), Length(S), nil, 0);
  if N <= 0 then
    Exit;
  SetLength(Result, N);
  MultiByteToWideChar(CP_UTF8, 0, PAnsiChar(S), Length(S), PWideChar(Result), N);
end;

function ParseUrl(const Url: string; out Host, Path: string; out Port: Word;
  out IsHttps: Boolean): Boolean;
var
  Rest, HostPort, Tail, Scheme: string;
  P, Q, CPort: Integer;
begin
  Result := False;
  Host := '';
  Path := '/';
  Port := 0;
  IsHttps := False;
  Rest := Trim(Url);
  P := Pos('://', Rest);
  if P <= 0 then
    Exit;
  Scheme := LowerCase(Copy(Rest, 1, P - 1));
  if (Scheme <> 'http') and (Scheme <> 'https') then
    Exit;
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
    Exit;
  if Tail <> '' then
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
  if GWQueryHeaders(hReq, 19 or $20000000, nil, @Code, Len, Idx) then
    Result := Integer(Code)
  else
    Result := 0;
end;

function QuerySetCookies(hReq: THINTERNET): string;
var
  Idx, Len: DWORD;
  Buf: array of WideChar;
  WS: UnicodeString;
  Raw, Item, Pair: string;
  P, I, Start: Integer;
  OutPairs: array of string;
  Seen: Boolean;
  J: Integer;
begin
  Result := '';
  Idx := 0;
  SetLength(OutPairs, 0);
  repeat
    Len := 0;
    { WINHTTP_QUERY_SET_COOKIE = 14, first call gets required length }
    GWQueryHeaders(hReq, 14, nil, nil, Len, Idx);
    if Len = 0 then
      Break;
    SetLength(Buf, (Len div SizeOf(WideChar)) + 2);
    if not GWQueryHeaders(hReq, 14, nil, @Buf[0], Len, Idx) then
      Break;
    SetLength(WS, Len div SizeOf(WideChar));
    Move(Buf[0], WS[1], Len);
    while (Length(WS) > 0) and (WS[Length(WS)] = #0) do
      SetLength(WS, Length(WS) - 1);
    Raw := UTF8Encode(WS);
    Start := 1;
    for I := 1 to Length(Raw) + 1 do
      if (I > Length(Raw)) or ((Raw[I] = #13) or (Raw[I] = #10)) then
      begin
        if I > Start then
        begin
          Item := Trim(Copy(Raw, Start, I - Start));
          P := Pos(';', Item);
          if P > 0 then
            Pair := Trim(Copy(Item, 1, P - 1))
          else
            Pair := Item;
          if Pair <> '' then
          begin
            Seen := False;
            for J := 0 to High(OutPairs) do
              if OutPairs[J] = Pair then
                Seen := True;
            if not Seen then
            begin
              SetLength(OutPairs, Length(OutPairs) + 1);
              OutPairs[High(OutPairs)] := Pair;
            end;
          end;
        end;
        Start := I + 1;
      end;
    Inc(Idx);
  until Idx > 30;
  for J := 0 to High(OutPairs) do
  begin
    if Result <> '' then
      Result := Result + '; ';
    Result := Result + OutPairs[J];
  end;
end;

function HasHeaderLine(const Headers, HeaderName: string): Boolean;
var
  Lines: TStringList;
  I: Integer;
begin
  Result := False;
  if Trim(Headers) = '' then
    Exit;
  Lines := TStringList.Create;
  try
    Lines.Text := Headers;
    for I := 0 to Lines.Count - 1 do
      if LowerCase(Trim(Copy(Lines[I], 1, Length(HeaderName) + 1))) =
         LowerCase(HeaderName + ':') then
      begin
        Result := True;
        Break;
      end;
  finally
    Lines.Free;
  end;
end;

function ZHttpRequest(const Method, Url, Body, Headers: string;
  TimeoutMs: Integer): TZHttpResult;
var
  Host, Path, Tmp, HdrAll: string;
  Port: Word;
  IsHttps: Boolean;
  Session, Conn, Req: THINTERNET;
  WAgent, WHost, WPath, WVerb, WHeaders: UnicodeString;
  Flags: DWORD;
  Buf: array[0..16383] of Byte;
  Avail, Got: DWORD;
  BodyLen: Integer;
  PostPtr: Pointer;
  MethodU: string;
begin
  Result.Ok := False;
  Result.Status := 0;
  Result.Body := '';
  Result.Cookies := '';
  Result.Error := '';
  if not ParseUrl(Url, Host, Path, Port, IsHttps) then
  begin
    Result.Error := '无效网址：' + Url;
    Exit;
  end;
  if not LoadWinHttp then
  begin
    Result.Error := '无法加载 winhttp.dll';
    Exit;
  end;
  MethodU := UpperCase(Trim(Method));
  if MethodU = '' then
    MethodU := 'GET';
  Session := nil;
  Conn := nil;
  Req := nil;
  try
    WAgent := WideFromUtf8('Z-Studio/2.14 (+https://zpascal.net)');
    Session := GWOpen(PWideChar(WAgent), 0, nil, nil, 0);
    if Session = nil then
    begin
      Result.Error := 'WinHttpOpen 失败：' + IntToStr(GetLastError);
      Exit;
    end;
    if Assigned(GWSetTimeouts) then
      GWSetTimeouts(Session, TimeoutMs, TimeoutMs, TimeoutMs, TimeoutMs);
    WHost := WideFromUtf8(Host);
    Conn := GWConnect(Session, PWideChar(WHost), Port, 0);
    if Conn = nil then
    begin
      Result.Error := '无法连接服务器：' + Host;
      Exit;
    end;
    WVerb := WideFromUtf8(MethodU);
    WPath := WideFromUtf8(Path);
    Flags := 0;
    if IsHttps then
      Flags := $00800000;
    Req := GWOpenRequest(Conn, PWideChar(WVerb), PWideChar(WPath), nil, nil, nil, Flags);
    if Req = nil then
    begin
      Result.Error := 'WinHttpOpenRequest 失败：' + IntToStr(GetLastError);
      Exit;
    end;
    HdrAll := 'Accept: application/json'#13#10 + 'Accept-Language: zh-CN,zh;q=0.9'#13#10;
    if (Body <> '') and (not HasHeaderLine(Headers, 'Content-Type')) then
      HdrAll := HdrAll + 'Content-Type: application/json; charset=utf-8'#13#10;
    if Trim(Headers) <> '' then
      HdrAll := HdrAll + Headers + #13#10;
    WHeaders := WideFromUtf8(HdrAll);
    BodyLen := Length(Body);
    PostPtr := nil;
    if BodyLen > 0 then
      PostPtr := PAnsiChar(Body);
    if not GWSend(Req, PWideChar(WHeaders), DWORD(-1), PostPtr, DWORD(BodyLen),
      DWORD(BodyLen), 0) then
    begin
      Result.Error := '网络请求发送失败：' + IntToStr(GetLastError);
      Exit;
    end;
    if not GWReceive(Req, nil) then
    begin
      Result.Error := '等待服务器响应失败：' + IntToStr(GetLastError);
      Exit;
    end;
    Result.Status := QueryStatusCode(Req);
    Result.Cookies := QuerySetCookies(Req);
    repeat
      Avail := 0;
      if not GWQueryAvail(Req, Avail) then
      begin
        Result.Error := '读取响应失败：' + IntToStr(GetLastError);
        Exit;
      end;
      if Avail = 0 then
        Break;
      repeat
        Got := 0;
        if not GWRead(Req, @Buf[0], SizeOf(Buf), Got) then
        begin
          Result.Error := '读取响应数据失败：' + IntToStr(GetLastError);
          Exit;
        end;
        if Got = 0 then
          Break;
        SetLength(Tmp, Got);
        Move(Buf[0], Tmp[1], Got);
        Result.Body := Result.Body + Tmp;
      until Got < SizeOf(Buf);
    until False;
    Result.Ok := (Result.Status >= 200) and (Result.Status < 300);
    if not Result.Ok then
      Result.Error := 'HTTP ' + IntToStr(Result.Status);
  finally
    if Req <> nil then
      GWClose(Req);
    if Conn <> nil then
      GWClose(Conn);
    if Session <> nil then
      GWClose(Session);
  end;
end;

{$ELSE}

function ZHttpRequest(const Method, Url, Body, Headers: string;
  TimeoutMs: Integer): TZHttpResult;
begin
  Result.Ok := False;
  Result.Status := 0;
  Result.Body := '';
  Result.Cookies := '';
  Result.Error := '当前平台不支持 WinHTTP';
end;

{$ENDIF}

end.