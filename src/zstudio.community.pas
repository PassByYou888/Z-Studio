unit ZStudio.Community;

{ zpascal.net community integration for Z-Studio.
  - Password login exchanges a web session for a long-lived zsim_ token
    (or the user can paste an existing application token).
  - IM conversations / threads / message sending via /api/im/*.
  - Public announcements + community live feed, plus submission push to
    Z-Studio (/api/zstudio/submissions) and the public contact form
    (/api/contact, delivered to Lao Zhang's site inbox + mailbox).
  All network calls run on a single background worker so the rendered shell
  never freezes; results are applied on the main thread. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs, fpjson, jsonparser, ZStudio.SiteClient, ZStudio.Config;

const
  ZSiteBase = 'https://zpascal.net';

type
  TZCommunityFeedItem = record
    Tag: string;
    Title: string;
    Summary: string;
    Meta: string;
    Url: string;
  end;

  TZCommunityThread = record
    PeerId: Integer;
    Name: string;
    LastText: string;
    LastTime: string;
    Unread: Integer;
    Online: Boolean;
  end;

  TZCommunityMsg = record
    Id: Int64;
    Mine: Boolean;
    Body: string;
    TimeText: string;
  end;

  TZCommunityNotify = procedure of object;

  TZCommunity = class;

  TZCommunityWorker = class(TThread)
  public
    Owner: TZCommunity;
    Op, A1, A2, A3, A4: string;
    ROk: Boolean;
    RError, RInfo, RToken: string;
    RUserId: Integer;
    RUserName, RDisplayName, RIdentityStatus, RIdentityLabel: string;
    RLoggedIn: Boolean;
    RUnread: Integer;
    RFeed: array of TZCommunityFeedItem;
    RThreads: array of TZCommunityThread;
    RMessages: array of TZCommunityMsg;
    RActivePeer: Integer;
    RActivePeerName: string;
    RThreadLoaded: Boolean;
    RPushOk: Boolean;
    RPushResult: string;
    RContactOk: Boolean;
    RContactResult: string;
    RKeepFeed: Boolean;
    procedure Execute; override;
  end;

  TZCommunity = class
  private
    FCurrentWorker: TZCommunityWorker;
    FBusy: Boolean;
    FNotify: TZCommunityNotify;
    function TokenPath: string;
    procedure LoadStoredToken;
    procedure SaveStoredToken(const Value: string);
    procedure ClearStoredToken;
    procedure NotifyUI;
    function StartWorker(const Op, A1, A2, A3, A4: string): Boolean;
    procedure WorkDone;
    procedure ExecuteOp(W: TZCommunityWorker; WorkerOp, A1, A2, A3, A4: string);
    procedure ApplyResult;
    function ApiGet(const UrlPath, Token, Cookie, Csrf: string; out Res: TZHttpResult): Boolean;
    function ApiPost(const UrlPath, Token, Cookie, Csrf, JsonBody: string; out Res: TZHttpResult): Boolean;
  public
    Open: Boolean;
    Tab: Integer; // 0 messages, 1 push/feed, 2 contact
    TokenMode: Boolean;
    LoggedIn: Boolean;
    UserId: Integer;
    UserName: string;
    DisplayName: string;
    IdentityStatus: string;
    IdentityLabel: string;
    Busy: Boolean;
    BusyText: string;
    Error: string;
    Info: string;
    Feed: array of TZCommunityFeedItem;
    FeedLoaded: Boolean;
    Threads: array of TZCommunityThread;
    ActivePeer: Integer;
    ActivePeerName: string;
    Messages: array of TZCommunityMsg;
    ActiveThreadLoaded: Boolean;
    Unread: Integer;
    PushOk: Boolean;
    PushResult: string;
    ContactOk: Boolean;
    ContactResult: string;
    Token: string;
    LastBootstrapTick: QWord;
    constructor Create(ANotify: TZCommunityNotify);
    destructor Destroy; override;
    procedure OpenCenter;
    procedure CloseCenter;
    procedure EnsurePublicFeed;
    procedure RefreshBootstrap;
    procedure LoginPassword(const User, Pass: string);
    procedure LoginToken(const AToken: string);
    procedure Logout;
    procedure OpenThread(PeerId: Integer; const PeerName: string);
    procedure SendMessage(const Body: string);
    procedure SubmitPush(const Title, Text, L3: string);
    procedure SendContact(const AName, AEmail, ASubject, AMessage: string);
    function LoggedInWithToken: Boolean;
  end;

implementation

function JsonEsc(const S: string): string;
var
  I: Integer;
  C: Char;
begin
  Result := '';
  for I := 1 to Length(S) do
  begin
    C := S[I];
    case C of
      '"': Result := Result + '\"';
      '\': Result := Result + '\\';
      #8: Result := Result + '\b';
      #9: Result := Result + '\t';
      #10: Result := Result + '\n';
      #12: Result := Result + '\f';
      #13: Result := Result + '\r';
    else
      if Ord(C) < 32 then
        Result := Result + '\u' + IntToHex(Ord(C), 4)
      else
        Result := Result + C;
    end;
  end;
end;

function ParseJson(const S: string): TJSONData;
begin
  Result := nil;
  if Trim(S) = '' then
    Exit;
  try
    Result := GetJSON(S);
  except
    Result := nil;
  end;
end;

function JObj(D: TJSONData): TJSONObject;
begin
  if (D <> nil) and (D.JSONType = jtObject) then
    Result := TJSONObject(D)
  else
    Result := nil;
end;

function JArr(D: TJSONData): TJSONArray;
begin
  if (D <> nil) and (D.JSONType = jtArray) then
    Result := TJSONArray(D)
  else
    Result := nil;
end;

function JField(O: TJSONObject; const Key: string): TJSONData;
begin
  Result := nil;
  if O <> nil then
    Result := O.Find(Key);
end;

function JStr(O: TJSONObject; const Key, Default: string): string;
var
  D: TJSONData;
begin
  D := JField(O, Key);
  if (D = nil) or (D.JSONType = jtNull) then
    Exit(Default);
  Result := D.AsString;
end;

function JInt(O: TJSONObject; const Key: string; Default: Integer): Integer;
var
  D: TJSONData;
begin
  D := JField(O, Key);
  if D = nil then
    Exit(Default);
  try
    Result := D.AsInteger;
  except
    Result := Default;
  end;
end;

function JBool(O: TJSONObject; const Key: string; Default: Boolean): Boolean;
var
  D: TJSONData;
begin
  D := JField(O, Key);
  if D = nil then
    Exit(Default);
  try
    Result := D.AsBoolean;
  except
    Result := Default;
  end;
end;

function JsonErrorMessage(D: TJSONData; Status: Integer): string;
var
  O: TJSONObject;
  E, Msg: string;
begin
  E := '';
  Msg := '';
  O := JObj(D);
  if O <> nil then
  begin
    E := JStr(O, 'error', '');
    Msg := JStr(O, 'message', '');
  end;
  if Msg <> '' then
    Result := Msg
  else if E = 'identity_required' then
    Result := '请先在网站个人中心补全 QQ 或微信号完成社区身份，再使用该功能。'
  else if (E = 'login_required') or (Status = 401) then
    Result := '登录已失效，请重新登录。'
  else if E = 'bad_csrf' then
    Result := '登录会话校验失败，请改用应用令牌登录。'
  else if E = 'rate_limited' then
    Result := '操作过于频繁，请稍后再试。'
  else if E <> '' then
    Result := E
  else
    Result := '请求失败（HTTP ' + IntToStr(Status) + '）';
end;

function ShortIso(const S: string): string;
begin
  Result := S;
  if Length(Result) >= 16 then
  begin
    Result := Copy(Result, 1, 16);
    Result[11] := ' ';
  end
  else if Result = '' then
    Result := '刚刚';
end;

function ParseUnreadTotal(D: TJSONData): Integer;
var
  O: TJSONObject;
begin
  Result := 0;
  if D = nil then
    Exit;
  if D.JSONType = jtNumber then
  begin
    try
      Result := D.AsInteger;
    except
      Result := 0;
    end;
    Exit;
  end;
  O := JObj(D);
  if O <> nil then
    Result := JInt(O, 'total', 0);
end;

function ZCommunityHtmlUrl(const Base, Link: string): string;
var
  P: Integer;
begin
  Result := Trim(Link);
  if (Result = '') or (Result = '#') then
    Exit('');
  if (Copy(Result, 1, 7) = 'http://') or (Copy(Result, 1, 8) = 'https://') then
    Exit;
  if Result[1] = '/' then
    Exit(Base + Result);
  P := Pos(':', Result);
  if (P > 0) and (P < 40) then
    Exit;
  Result := Base + '/' + Result;
end;

function Zu(const S: string): UnicodeString;
begin
  Result := UTF8Decode(S);
end;

function LoadBootstrapInto(W: TZCommunityWorker; const Token: string; out Err: string): Boolean;
var
  Res: TZHttpResult;
  D: TJSONData;
  O, U, IdObj: TJSONObject;
  Arr: TJSONArray;
  I: Integer;
  It, LM: TJSONObject;
  TH: TZCommunityThread;
begin
  Result := False;
  Err := '';
  Res := ZHttpRequest('GET', ZSiteBase + '/api/im/bootstrap', '', 'Authorization: Bearer ' + Token);
  D := ParseJson(Res.Body);
  try
    O := JObj(D);
    if (O = nil) or (not JBool(O, 'ok', False)) then
    begin
      Err := JsonErrorMessage(D, Res.Status);
      Exit;
    end;
    W.RUserId := JInt(O, 'user', 0);
    U := JObj(JField(O, 'user'));
    if U <> nil then
    begin
      W.RUserId := JInt(U, 'id', W.RUserId);
      W.RUserName := JStr(U, 'username', '');
      W.RDisplayName := JStr(U, 'displayName', W.RUserName);
      IdObj := JObj(JField(U, 'identity'));
      if IdObj <> nil then
      begin
        W.RIdentityStatus := JStr(IdObj, 'status', '');
        W.RIdentityLabel := JStr(IdObj, 'label', W.RIdentityStatus);
      end;
    end;
    W.RUnread := ParseUnreadTotal(JField(O, 'unread'));
    SetLength(W.RThreads, 0);
    Arr := JArr(JField(O, 'conversations'));
    if Arr <> nil then
    begin
      SetLength(W.RThreads, Arr.Count);
      for I := 0 to Arr.Count - 1 do
      begin
        TH.PeerId := 0;
        TH.Name := '';
        TH.LastText := '';
        TH.LastTime := '';
        TH.Unread := 0;
        TH.Online := False;
        It := JObj(Arr.Items[I]);
        if It <> nil then
        begin
          TH.PeerId := JInt(It, 'id', 0);
          TH.Name := JStr(It, 'displayName', JStr(It, 'username', ''));
          TH.Unread := JInt(It, 'unread', 0);
          TH.Online := JBool(It, 'online', False);
          LM := JObj(JField(It, 'lastMessage'));
          if LM <> nil then
          begin
            TH.LastText := JStr(LM, 'body', '');
            TH.LastTime := ShortIso(JStr(LM, 'at', ''));
          end;
        end;
        W.RThreads[I] := TH;
      end;
    end;
    Result := True;
  finally
    if D <> nil then
      D.Free;
  end;
end;

procedure FetchThreadInto(W: TZCommunityWorker; const Token: string; PeerId: Integer;
  const PeerName: string; out Err: string; out Loaded: Boolean);
var
  Res: TZHttpResult;
  D: TJSONData;
  O: TJSONObject;
  Arr: TJSONArray;
  I: Integer;
  It: TJSONObject;
  M: TZCommunityMsg;
  LastId: Int64;
  PostBody: string;
  R2: TZHttpResult;
  D2: TJSONData;
  O2: TJSONObject;
begin
  Loaded := False;
  Err := '';
  Res := ZHttpRequest('GET', ZSiteBase + '/api/im/messages?peer=' + IntToStr(PeerId) + '&limit=100',
    '', 'Authorization: Bearer ' + Token);
  D := ParseJson(Res.Body);
  try
    O := JObj(D);
    if (O = nil) or (not JBool(O, 'ok', False)) then
    begin
      Err := JsonErrorMessage(D, Res.Status);
      Exit;
    end;
    W.RActivePeer := PeerId;
    W.RActivePeerName := PeerName;
    W.RThreadLoaded := True;
    SetLength(W.RMessages, 0);
    LastId := 0;
    Arr := JArr(JField(O, 'messages'));
    if Arr <> nil then
    begin
      SetLength(W.RMessages, Arr.Count);
      for I := 0 to Arr.Count - 1 do
      begin
        M.Id := 0;
        M.Mine := False;
        M.Body := '';
        M.TimeText := '';
        It := JObj(Arr.Items[I]);
        if It <> nil then
        begin
          M.Id := JInt(It, 'id', 0);
          M.Mine := JInt(It, 'from', 0) = W.RUserId;
          M.Body := JStr(It, 'body', '');
          M.TimeText := ShortIso(JStr(It, 'at', ''));
          if M.Id > LastId then
            LastId := M.Id;
        end;
        W.RMessages[I] := M;
      end;
    end;
    Loaded := True;
  finally
    if D <> nil then
      D.Free;
  end;
  if LastId > 0 then
  begin
    PostBody := '{"peer":' + IntToStr(PeerId) + ',"lastId":' + IntToStr(LastId) + '}';
    R2 := ZHttpRequest('POST', ZSiteBase + '/api/im/read', PostBody,
      'Authorization: Bearer ' + Token);
    D2 := ParseJson(R2.Body);
    try
      O2 := JObj(D2);
      if (O2 <> nil) and JBool(O2, 'ok', False) then
        W.RUnread := ParseUnreadTotal(JField(O2, 'unread'));
    finally
      if D2 <> nil then
        D2.Free;
    end;
  end;
end;

{ TZCommunityWorker }

procedure TZCommunityWorker.Execute;
begin
  try
    Owner.ExecuteOp(Self, Op, A1, A2, A3, A4);
    ROk := True;
  except
    on E: Exception do
    begin
      ROk := False;
      RError := E.Message;
    end;
  end;
  Synchronize(@Owner.WorkDone);
end;

{ TZCommunity }

constructor TZCommunity.Create(ANotify: TZCommunityNotify);
begin
  inherited Create;
  FNotify := ANotify;
  FCurrentWorker := nil;
  FBusy := False;
  LoadStoredToken;
end;

destructor TZCommunity.Destroy;
begin
  inherited Destroy;
end;

function TZCommunity.TokenPath: string;
begin
  Result := IncludeTrailingPathDelimiter(LocalAppDir) + 'community-token.txt';
end;

procedure TZCommunity.LoadStoredToken;
var
  SL: TStringList;
  T: string;
begin
  Token := '';
  if not FileExists(TokenPath) then
    Exit;
  SL := TStringList.Create;
  try
    try
      SL.LoadFromFile(TokenPath);
      T := Trim(SL.Text);
    except
      T := '';
    end;
  finally
    SL.Free;
  end;
  if (Copy(T, 1, 5) = 'zsim_') and (Length(T) >= 20) then
    Token := T;
end;

procedure TZCommunity.SaveStoredToken(const Value: string);
var
  SL: TStringList;
begin
  Token := Trim(Value);
  if Token = '' then
    Exit;
  if not ForceDirectories(LocalAppDir) then
    Exit;
  SL := TStringList.Create;
  try
    SL.Text := Token;
    try
      SL.SaveToFile(TokenPath);
    except
      { non-fatal: the current session still holds the token in memory }
    end;
  finally
    SL.Free;
  end;
end;

procedure TZCommunity.ClearStoredToken;
var
  P: string;
begin
  P := TokenPath;
  if FileExists(P) then
    DeleteFile(P);
  Token := '';
end;

function TZCommunity.LoggedInWithToken: Boolean;
begin
  Result := (Token <> '') and LoggedIn;
end;

procedure TZCommunity.Logout;
begin
  ClearStoredToken;
  LoggedIn := False;
  UserId := 0;
  UserName := '';
  DisplayName := '';
  IdentityStatus := '';
  IdentityLabel := '';
  Unread := 0;
  ActivePeer := 0;
  ActivePeerName := '';
  ActiveThreadLoaded := False;
  PushOk := False;
  PushResult := '';
  ContactOk := False;
  ContactResult := '';
  SetLength(Threads, 0);
  SetLength(Messages, 0);
  Error := '';
  Info := '已退出登录，本机保存的令牌已清除。';
  NotifyUI;
end;

procedure TZCommunity.NotifyUI;
begin
  if Assigned(FNotify) then
    FNotify();
end;

function TZCommunity.ApiGet(const UrlPath, Token, Cookie, Csrf: string;
  out Res: TZHttpResult): Boolean;
var
  H: string;
begin
  H := '';
  if Token <> '' then
    H := H + 'Authorization: Bearer ' + Token + #13#10;
  if Cookie <> '' then
    H := H + 'Cookie: ' + Cookie + #13#10;
  if Csrf <> '' then
    H := H + 'X-CSRF-Token: ' + Csrf + #13#10;
  Res := ZHttpRequest('GET', UrlPath, '', H, 15000);
  Result := Res.Ok;
end;

function TZCommunity.ApiPost(const UrlPath, Token, Cookie, Csrf, JsonBody: string;
  out Res: TZHttpResult): Boolean;
var
  H: string;
begin
  H := '';
  if Token <> '' then
    H := H + 'Authorization: Bearer ' + Token + #13#10;
  if Cookie <> '' then
    H := H + 'Cookie: ' + Cookie + #13#10;
  if Csrf <> '' then
    H := H + 'X-CSRF-Token: ' + Csrf + #13#10;
  Res := ZHttpRequest('POST', UrlPath, JsonBody, H, 20000);
  Result := Res.Ok;
end;

procedure TZCommunity.EnsurePublicFeed;
begin
  if FeedLoaded or FBusy then
    Exit;
  StartWorker('public', '', '', '', '');
end;

procedure TZCommunity.OpenCenter;
begin
  Open := True;
  EnsurePublicFeed;
  if (Token <> '') and (not LoggedIn) and (not FBusy) then
    StartWorker('token', Token, '', '', '');
  NotifyUI;
end;

procedure TZCommunity.CloseCenter;
begin
  Open := False;
  NotifyUI;
end;

procedure TZCommunity.RefreshBootstrap;
begin
  if (Token = '') or FBusy then
    Exit;
  StartWorker('bootstrap', Token, '', '', '');
end;

function TZCommunity.StartWorker(const Op, A1, A2, A3, A4: string): Boolean;
var
  W: TZCommunityWorker;
begin
  Result := False;
  if FBusy then
    Exit;
  FBusy := True;
  Busy := True;
  Error := '';
  Info := '';
  case Op of
    'public': BusyText := '正在读取网站公告与动态…';
    'token': BusyText := '正在验证网站令牌…';
    'login': BusyText := '正在登录网站并创建本机令牌…';
    'bootstrap': BusyText := '正在同步站内消息…';
    'thread': BusyText := '正在加载会话…';
    'send': BusyText := '正在发送消息…';
    'push': BusyText := '正在推送到 Z-Studio…';
    'contact': BusyText := '正在发送留言给老张…';
  else
    BusyText := '正在连接 zpascal.net…';
  end;
  NotifyUI;
  W := TZCommunityWorker.Create(True);
  W.Owner := Self;
  W.Op := Op;
  W.A1 := A1;
  W.A2 := A2;
  W.A3 := A3;
  W.A4 := A4;
  W.FreeOnTerminate := True;
  FCurrentWorker := W;
  W.Start;
  Result := True;
end;

procedure TZCommunity.LoginPassword(const User, Pass: string);
begin
  if FBusy then
    Exit;
  if (Trim(User) = '') or (Pass = '') then
  begin
    Error := '请输入网站账号和密码。';
    NotifyUI;
    Exit;
  end;
  StartWorker('login', Trim(User), Pass, '', '');
end;

procedure TZCommunity.LoginToken(const AToken: string);
var
  T: string;
begin
  if FBusy then
    Exit;
  T := Trim(AToken);
  if T = '' then
  begin
    Error := '请粘贴网站个人中心生成的应用令牌（zsim_ 开头）。';
    NotifyUI;
    Exit;
  end;
  if Copy(T, 1, 5) <> 'zsim_' then
  begin
    Error := '应用令牌应以 zsim_ 开头。';
    NotifyUI;
    Exit;
  end;
  StartWorker('token', T, '', '', '');
end;

procedure TZCommunity.OpenThread(PeerId: Integer; const PeerName: string);
begin
  ActivePeer := PeerId;
  ActivePeerName := PeerName;
  ActiveThreadLoaded := False;
  SetLength(Messages, 0);
  if Token = '' then
  begin
    Error := '请先登录网站账号再查看私信。';
    NotifyUI;
    Exit;
  end;
  StartWorker('thread', Token, IntToStr(PeerId), PeerName, '');
end;

procedure TZCommunity.SendMessage(const Body: string);
begin
  if ActivePeer <= 0 then
  begin
    Error := '请先在左侧选择一个会话。';
    NotifyUI;
    Exit;
  end;
  if Trim(Body) = '' then
  begin
    Error := '消息内容不能为空。';
    NotifyUI;
    Exit;
  end;
  StartWorker('send', Token, IntToStr(ActivePeer), Body, ActivePeerName);
end;

procedure TZCommunity.SubmitPush(const Title, Text, L3: string);
begin
  if not LoggedIn then
  begin
    PushOk := False;
    PushResult := '请先登录网站账号；推送需要完成社区身份核验。';
    NotifyUI;
    Exit;
  end;
  StartWorker('push', Token, Title, Text, L3);
end;

procedure TZCommunity.SendContact(const AName, AEmail, ASubject, AMessage: string);
begin
  StartWorker('contact', AName, AEmail, ASubject, AMessage);
end;

procedure TZCommunity.ExecuteOp(W: TZCommunityWorker; WorkerOp, A1, A2, A3, A4: string);
var
  Res, Res2: TZHttpResult;
  D, D2: TJSONData;
  O, U, IdObj, It, LM, Tk: TJSONObject;
  Arr: TJSONArray;
  I: Integer;
  CSRF, Cookie, TkToken, Err, RawUrl, Txt, Title, L3, IdStr: string;
  TH: TZCommunityThread;
  FI: TZCommunityFeedItem;
  OK: Boolean;
begin
  W.ROk := False;
  W.RError := '';
  W.RInfo := '';
  W.RLoggedIn := False;
  W.RPushOk := False;
  W.RContactOk := False;
  W.RKeepFeed := False;
  if WorkerOp = 'public' then
  begin
    SetLength(W.RFeed, 0);
    Res := ZHttpRequest('GET', ZSiteBase + '/api/site/announcements.json', '', '', 15000);
    D := ParseJson(Res.Body);
    try
      O := JObj(D);
      Arr := JArr(JField(O, 'items'));
      if Arr <> nil then
        for I := 0 to Arr.Count - 1 do
        begin
          It := JObj(Arr.Items[I]);
          if It = nil then
            Continue;
          Txt := Trim(JStr(It, 'text', ''));
          if Txt = '' then
            Continue;
          FI.Tag := '公告';
          FI.Title := Txt;
          FI.Summary := Txt;
          FI.Meta := JStr(It, 'link_label', '查看');
          FI.Url := ZCommunityHtmlUrl(ZSiteBase, JStr(It, 'href', ''));
          SetLength(W.RFeed, Length(W.RFeed) + 1);
          W.RFeed[High(W.RFeed)] := FI;
          if Length(W.RFeed) >= 8 then
            Break;
        end;
    finally
      if D <> nil then
        D.Free;
    end;
    Res2 := ZHttpRequest('GET', ZSiteBase + '/api/site/live.json', '', '', 15000);
    D2 := ParseJson(Res2.Body);
    try
      O := JObj(D2);
      Arr := JArr(JField(O, 'community'));
      if Arr <> nil then
        for I := 0 to Arr.Count - 1 do
        begin
          It := JObj(Arr.Items[I]);
          if It = nil then
            Continue;
          Title := Trim(JStr(It, 'title', ''));
          Txt := Trim(JStr(It, 'text', ''));
          if (Title = '') and (Txt = '') then
            Continue;
          FI.Tag := JStr(It, 'tag', '动态');
          if FI.Tag = '' then
            FI.Tag := '动态';
          FI.Title := Title;
          if FI.Title = '' then
            FI.Title := Txt;
          FI.Summary := Txt;
          FI.Meta := Trim(JStr(It, 'time', ''));
          FI.Url := ZCommunityHtmlUrl(ZSiteBase, JStr(It, 'link', ''));
          SetLength(W.RFeed, Length(W.RFeed) + 1);
          W.RFeed[High(W.RFeed)] := FI;
          if Length(W.RFeed) >= 18 then
            Break;
        end;
    finally
      if D2 <> nil then
        D2.Free;
    end;
    if Length(W.RFeed) = 0 then
      W.RError := '暂时无法读取网站公告与动态，请检查网络。'
    else
      W.RKeepFeed := True;
    W.ROk := True;
    Exit;
  end;

  if WorkerOp = 'login' then
  begin
    Res := ZHttpRequest('POST', ZSiteBase + '/api/auth/login',
      '{"username":"' + JsonEsc(A1) + '","password":"' + JsonEsc(A2) + '","rememberDays":7}', '');
    D := ParseJson(Res.Body);
    try
      O := JObj(D);
      if (O = nil) or (not JBool(O, 'ok', False)) then
      begin
        W.RError := JsonErrorMessage(D, Res.Status);
        Exit;
      end;
      CSRF := JStr(O, 'csrf', '');
    finally
      if D <> nil then
        D.Free;
    end;
    Cookie := Res.Cookies;
    if Cookie = '' then
    begin
      W.RError := '网站未返回登录会话 Cookie，请改用应用令牌登录。';
      Exit;
    end;
    Res2 := ZHttpRequest('POST', ZSiteBase + '/api/auth/tokens',
      '{"label":"Z-Studio Desktop"}',
      'Cookie: ' + Cookie + #13#10 + 'X-CSRF-Token: ' + CSRF);
    D2 := ParseJson(Res2.Body);
    try
      O := JObj(D2);
      if (O = nil) or (not JBool(O, 'ok', False)) then
      begin
        W.RError := '创建本机访问令牌失败：' + JsonErrorMessage(D2, Res2.Status);
        Exit;
      end;
      TkToken := JStr(O, 'token', '');
      if Copy(TkToken, 1, 5) <> 'zsim_' then
      begin
        W.RError := '网站返回的访问令牌格式异常。';
        Exit;
      end;
    finally
      if D2 <> nil then
        D2.Free;
    end;
    if not LoadBootstrapInto(W, TkToken, Err) then
    begin
      W.RError := Err;
      Exit;
    end;
    W.RToken := TkToken;
    W.RLoggedIn := True;
    W.RInfo := '登录成功，已创建并保存 Z-Studio 专用访问令牌。';
    W.ROk := True;
    Exit;
  end;

  if WorkerOp = 'token' then
  begin
    Res := ZHttpRequest('GET', ZSiteBase + '/api/auth/me', '', 'Authorization: Bearer ' + A1);
    D := ParseJson(Res.Body);
    try
      O := JObj(D);
      if (O = nil) or (not JBool(O, 'ok', False)) then
      begin
        W.RError := JsonErrorMessage(D, Res.Status);
        Exit;
      end;
    finally
      if D <> nil then
        D.Free;
    end;
    if not LoadBootstrapInto(W, A1, Err) then
    begin
      W.RError := Err;
      Exit;
    end;
    W.RToken := A1;
    W.RLoggedIn := True;
    W.RInfo := '已使用已保存的网站令牌登录。';
    W.ROk := True;
    Exit;
  end;

  if WorkerOp = 'bootstrap' then
  begin
    if not LoadBootstrapInto(W, A1, Err) then
    begin
      W.RError := Err;
      Exit;
    end;
    W.RToken := A1;
    W.RLoggedIn := True;
    W.ROk := True;
    Exit;
  end;

  if WorkerOp = 'thread' then
  begin
    FetchThreadInto(W, A1, StrToIntDef(A2, 0), A3, Err, OK);
    if not OK then
    begin
      W.RError := Err;
      Exit;
    end;
    W.ROk := True;
    Exit;
  end;

  if WorkerOp = 'send' then
  begin
    Txt := Trim(A3);
    if Length(Txt) > 4000 then
      Txt := Copy(Txt, 1, 4000);
    Res := ZHttpRequest('POST', ZSiteBase + '/api/im/messages',
      '{"to":' + IntToStr(StrToIntDef(A2, 0)) + ',"body":"' + JsonEsc(Txt) +
      '","clientId":"zs' + IntToStr(GetTickCount64) + '"}',
      'Authorization: Bearer ' + A1);
    D := ParseJson(Res.Body);
    try
      O := JObj(D);
      if (O = nil) or (not JBool(O, 'ok', False)) then
      begin
        W.RError := JsonErrorMessage(D, Res.Status);
        Exit;
      end;
    finally
      if D <> nil then
        D.Free;
    end;
    FetchThreadInto(W, A1, StrToIntDef(A2, 0), A4, Err, OK);
    if not OK then
    begin
      W.RError := Err;
      Exit;
    end;
    W.RInfo := '消息已发送。';
    W.ROk := True;
    Exit;
  end;

  if WorkerOp = 'push' then
  begin
    Title := Trim(A2);
    Txt := Trim(A3);
    L3 := Trim(A4);
    if Title = '' then
      Title := Copy(Txt, 1, 28);
    Res := ZHttpRequest('POST', ZSiteBase + '/api/zstudio/submissions',
      '{"title":"' + JsonEsc(Title) + '","text":"' + JsonEsc(Txt) +
      '","l3":"' + JsonEsc(L3) + '","images":[]}',
      'Authorization: Bearer ' + A1);
    D := ParseJson(Res.Body);
    try
      O := JObj(D);
      if (O = nil) or (not JBool(O, 'ok', False)) then
      begin
        W.RPushOk := False;
        W.RPushResult := JsonErrorMessage(D, Res.Status);
        W.ROk := True;
        Exit;
      end;
      IdStr := IntToStr(JInt(O, 'id', 0));
      RawUrl := JStr(O, 'url', '');
      if RawUrl = '' then
      begin
        RawUrl := JStr(O, 'slug', '');
        if RawUrl <> '' then
          RawUrl := ZSiteBase + '/zstudio/submission.html?id=' + RawUrl;
      end;
      W.RPushOk := True;
      W.RPushResult := '已推送到 Z-Studio（编号 #' + IdStr + '）。';
      if RawUrl <> '' then
        W.RPushResult := W.RPushResult + ' 查看：' + ZCommunityHtmlUrl(ZSiteBase, RawUrl);
      W.ROk := True;
    finally
      if D <> nil then
        D.Free;
    end;
    Exit;
  end;

  if WorkerOp = 'contact' then
  begin
    Res := ZHttpRequest('POST', ZSiteBase + '/api/contact',
      '{"name":"' + JsonEsc(Trim(A1)) + '","email":"' + JsonEsc(Trim(A2)) +
      '","subject":"' + JsonEsc(Trim(A3)) + '","message":"' + JsonEsc(Trim(A4)) +
      '","website":""}', '');
    D := ParseJson(Res.Body);
    try
      O := JObj(D);
      if (O = nil) or (not JBool(O, 'ok', False)) then
      begin
        W.RContactOk := False;
        W.RContactResult := JsonErrorMessage(D, Res.Status);
        W.ROk := True;
        Exit;
      end;
      IdStr := IntToStr(JInt(O, 'id', 0));
      W.RContactOk := True;
      W.RContactResult := '留言已送达老张（编号 #' + IdStr + '）。';
      if JBool(O, 'inbox', False) then
        W.RContactResult := W.RContactResult + ' 已直接投递到老张站内消息。';
      if JBool(O, 'receipt', False) then
        W.RContactResult := W.RContactResult + ' 回执邮件已发送。';
      W.ROk := True;
    finally
      if D <> nil then
        D.Free;
    end;
    Exit;
  end;

  W.RError := '未知操作：' + WorkerOp;
end;

procedure TZCommunity.WorkDone;
var
  W: TZCommunityWorker;
begin
  W := FCurrentWorker;
  if W = nil then
  begin
    FBusy := False;
    Busy := False;
    Exit;
  end;
  ApplyResult;
  W := nil;
  FCurrentWorker := nil;
  FBusy := False;
  Busy := False;
  BusyText := '';
  LastBootstrapTick := GetTickCount64;
  NotifyUI;
end;

procedure TZCommunity.ApplyResult;
var
  W: TZCommunityWorker;
  I: Integer;
begin
  W := FCurrentWorker;
  if W = nil then
    Exit;
  if W.ROk and (W.RError = '') then
    Error := ''
  else if W.RError <> '' then
    Error := W.RError;
  if W.RInfo <> '' then
    Info := W.RInfo
  else if W.RError = '' then
    Info := '';

  if W.Op = 'public' then
  begin
    if W.RKeepFeed and (Length(W.RFeed) > 0) then
    begin
      SetLength(Feed, Length(W.RFeed));
      for I := 0 to High(W.RFeed) do
        Feed[I] := W.RFeed[I];
      FeedLoaded := True;
    end;
    Exit;
  end;

  if W.RLoggedIn and (W.RToken <> '') then
  begin
    if W.RToken <> Token then
      SaveStoredToken(W.RToken)
    else if not FileExists(TokenPath) then
      SaveStoredToken(W.RToken);
    LoggedIn := True;
    UserId := W.RUserId;
    UserName := W.RUserName;
    DisplayName := W.RDisplayName;
    if DisplayName = '' then
      DisplayName := UserName;
    IdentityStatus := W.RIdentityStatus;
    IdentityLabel := W.RIdentityLabel;
    Unread := W.RUnread;
    SetLength(Threads, Length(W.RThreads));
    for I := 0 to High(W.RThreads) do
      Threads[I] := W.RThreads[I];
  end;

  if W.Op = 'login' then
  begin
    if W.RError <> '' then
    begin
      Error := W.RError;
      LoggedIn := False;
    end;
    Exit;
  end;

  if W.Op = 'token' then
  begin
    if W.RError <> '' then
    begin
      Error := '保存的网站令牌已失效：' + W.RError;
      LoggedIn := False;
    end;
    Exit;
  end;

  if W.Op = 'bootstrap' then
  begin
    if W.RError <> '' then
      Error := W.RError;
    Exit;
  end;

  if W.Op = 'thread' then
  begin
    if W.RError <> '' then
      Error := W.RError;
    if W.RThreadLoaded then
    begin
      ActivePeer := W.RActivePeer;
      ActivePeerName := W.RActivePeerName;
      ActiveThreadLoaded := True;
      SetLength(Messages, Length(W.RMessages));
      for I := 0 to High(W.RMessages) do
        Messages[I] := W.RMessages[I];
      Unread := W.RUnread;
      for I := 0 to High(Threads) do
        if Threads[I].PeerId = ActivePeer then
        begin
          Threads[I].Unread := 0;
          if Length(Messages) > 0 then
          begin
            Threads[I].LastText := Messages[High(Messages)].Body;
            Threads[I].LastTime := Messages[High(Messages)].TimeText;
          end;
        end;
    end;
    Exit;
  end;

  if W.Op = 'send' then
  begin
    if W.RError <> '' then
      Error := W.RError
    else if W.RThreadLoaded then
    begin
      SetLength(Messages, Length(W.RMessages));
      for I := 0 to High(W.RMessages) do
        Messages[I] := W.RMessages[I];
      for I := 0 to High(Threads) do
        if Threads[I].PeerId = ActivePeer then
        begin
          if Length(Messages) > 0 then
          begin
            Threads[I].LastText := Messages[High(Messages)].Body;
            Threads[I].LastTime := Messages[High(Messages)].TimeText;
          end;
        end;
    end;
    Exit;
  end;

  if W.Op = 'push' then
  begin
    PushOk := W.RPushOk;
    PushResult := W.RPushResult;
    if not PushOk then
      Error := W.RPushResult;
    Exit;
  end;

  if W.Op = 'contact' then
  begin
    ContactOk := W.RContactOk;
    ContactResult := W.RContactResult;
    if not ContactOk then
      Error := W.RContactResult;
    Exit;
  end;
end;

end.