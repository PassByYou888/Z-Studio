unit ZStudio.Community;

{ zpascal.net community integration for Z-Studio 2.14.
  - Password login exchanges a web session for a long-lived zsim_ token
    (or the user can paste an existing application token).
  - Full site IM workspace: conversations, online users, user search,
    friend requests / accept / reject / remove, relay file upload and
    download, friend-to-friend push cards, push agreement acceptance.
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
  ZPushCardPrefix = '[Z 推送]';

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
    Username: string;
    LastText: string;
    LastTime: string;
    Relation: string;
    Bio: string;
    ActivityText: string;
    Unread: Integer;
    Online: Boolean;
  end;

  TZCommunityUser = record
    Id: Integer;
    Username: string;
    Name: string;
    Bio: string;
    Relation: string;
    Note: string;
    ActivityText: string;
    Persona: string;
    Online: Boolean;
    Unread: Integer;
  end;
  TZCommunityUserArray = array of TZCommunityUser;

  TZCommunityMsg = record
    Id: Int64;
    Mine: Boolean;
    Body: string;
    TimeText: string;
    Kind: string; // text | file | push
    FileId: string;
    FileName: string;
    FileExpiresAt: string;
    FileSize: Int64;
    PushTitle: string;
    PushText: string;
    PushUrl: string;
  end;

  TZCommunityNotify = procedure of object;

  TZCommunity = class;

  TZCommunityWorker = class(TThread)
  public
    Owner: TZCommunity;
    Op, A1, A2, A3, A4, A5: string;
    Quiet: Boolean;
    ROk: Boolean;
    RError, RInfo, RToken: string;
    RUserId: Integer;
    RUserName, RDisplayName, RIdentityStatus, RIdentityLabel: string;
    RLoggedIn: Boolean;
    RUnread, RFriendRequests: Integer;
    RFeed: array of TZCommunityFeedItem;
    RThreads: array of TZCommunityThread;
    RFriends, RIncoming, ROutgoing, ROnlineUsers, RSearchUsers: TZCommunityUserArray;
    ROnlineTotal, RSiteOnlineTotal: Integer;
    ROnlineUpdated: string;
    RSearchQuery: string;
    RSearchActive: Boolean;
    RPushAgreementAccepted: Boolean;
    RPushAgreementVersion, RPushAgreementTitle: string;
    RMessages: array of TZCommunityMsg;
    RActivePeer: Integer;
    RActivePeerName, RActivePeerUsername, RActiveRelation, RActivePeerBio: string;
    RActivePeerOnline: Boolean;
    RThreadLoaded: Boolean;
    RDownloadedPath: string;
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
    function StartWorker(const Op, A1, A2, A3, A4, A5: string;
      Quiet: Boolean = False): Boolean;
    procedure WorkDone;
    procedure ExecuteOp(W: TZCommunityWorker; WorkerOp, A1, A2, A3, A4, A5: string);
    procedure ApplyResult;
    procedure ApplyBootstrapFields(W: TZCommunityWorker);
  public
    Open: Boolean;
    Tab: Integer; // 0 messages, 1 friends, 2 online, 3 push/feed, 4 contact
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
    ActivePeerUsername: string;
    ActiveRelation: string;
    ActivePeerOnline: Boolean;
    ActivePeerBio: string;
    Messages: array of TZCommunityMsg;
    ActiveThreadLoaded: Boolean;
    Unread: Integer;
    FriendRequests: Integer;
    Friends, IncomingRequests, OutgoingRequests: TZCommunityUserArray;
    OnlineUsers: TZCommunityUserArray;
    OnlineTotal: Integer;
    SiteOnlineTotal: Integer;
    OnlineUpdatedText: string;
    OnlineLoaded: Boolean;
    SearchUsersArr: TZCommunityUserArray;
    SearchQuery: string;
    SearchActive: Boolean;
    SelectedUserId: Integer;
    PushCompose: Boolean;
    PushOk: Boolean;
    PushResult: string;
    ContactOk: Boolean;
    ContactResult: string;
    PushAgreementAccepted: Boolean;
    PushAgreementVersion: string;
    PushAgreementTitle: string;
    Token: string;
    LastBootstrapTick: QWord;
    constructor Create(ANotify: TZCommunityNotify);
    destructor Destroy; override;
    procedure OpenCenter;
    procedure RestoreSession;
    procedure CloseCenter;
    procedure EnsurePublicFeed;
    procedure RefreshBootstrap;
    procedure RefreshCurrent;
    procedure Poll;
    procedure LoginPassword(const User, Pass: string);
    procedure LoginToken(const AToken: string);
    procedure Logout;
    procedure OpenThread(PeerId: Integer; const PeerName: string);
    procedure OpenConversation(PeerId: Integer; const PeerName: string);
    procedure SendMessage(const Body: string);
    procedure SendPushCard(const Title, Summary, Url: string);
    procedure SendFile(const FilePath: string);
    procedure DownloadFile(const FileId, FileName: string);
    procedure SearchUsers(const Query: string);
    procedure ClearSearch;
    procedure RefreshOnline;
    procedure RequestFriend(Id: Integer);
    procedure RespondFriend(Id: Integer; Accept: Boolean);
    procedure RemoveFriend(Id: Integer);
    procedure SelectUser(Id: Integer);
    procedure AcceptPushAgreement;
    function FindUser(Id: Integer; out U: TZCommunityUser): Boolean;
    function FindThread(PeerId: Integer; out TH: TZCommunityThread): Boolean;
    procedure SubmitPush(const Title, Text, L3: string);
    procedure SendContact(const AName, AEmail, ASubject, AMessage: string);
    function LoggedInWithToken: Boolean;
  end;

function ZFormatPushCard(const Title, Summary, Url: string): string;
function ZParsePushBody(const Body: string; out Title, Summary, Url: string): Boolean;
function ZFormatFileSize(Bytes: Int64): string;

implementation

const
  MaxRelayFileBytes = 20 * 1024 * 1024;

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
  try
    Result := D.AsString;
  except
    Result := Default;
  end;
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

function JInt64(O: TJSONObject; const Key: string; Default: Int64): Int64;
var
  D: TJSONData;
begin
  D := JField(O, Key);
  if D = nil then
    Exit(Default);
  try
    Result := D.AsInt64;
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
  else if E = 'push_agreement_required' then
    Result := '请先阅读并同意《Z 系推送许可协议》，再推送到 Z-Studio。'
  else if E = 'file_expired' then
    Result := '文件中转已过期（站点仅保留 5 天）。'
  else if E = 'file_not_found' then
    Result := '文件不存在或已被清理。'
  else if E = 'forbidden' then
    Result := '没有权限访问该项内容。'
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

function ShortDate(const S: string): string;
begin
  Result := Trim(S);
  if Length(Result) >= 10 then
    Result := Copy(Result, 1, 10);
end;

function UrlEncodeUtf8(const S: string): string;
var
  I: Integer;
  C: Char;
const
  HexChars: array[0..15] of Char = '0123456789ABCDEF';
begin
  Result := '';
  for I := 1 to Length(S) do
  begin
    C := S[I];
    if ((C >= 'A') and (C <= 'Z')) or ((C >= 'a') and (C <= 'z')) or
       ((C >= '0') and (C <= '9')) or (C = '-') or (C = '_') or
       (C = '.') or (C = '~') then
      Result := Result + C
    else
      Result := Result + '%' + HexChars[Ord(C) shr 4] + HexChars[Ord(C) and 15];
  end;
end;

function CleanSingleLine(const S: string): string;
begin
  Result := Trim(S);
  Result := StringReplace(Result, #13#10, ' ', [rfReplaceAll]);
  Result := StringReplace(Result, #10, ' ', [rfReplaceAll]);
  Result := StringReplace(Result, #13, ' ', [rfReplaceAll]);
  Result := Trim(Result);
end;

function ZFormatPushCard(const Title, Summary, Url: string): string;
begin
  Result := ZPushCardPrefix + #10 + CleanSingleLine(Title) + #10 +
    CleanSingleLine(Summary) + #10 + Trim(Url);
end;

function ZParsePushBody(const Body: string; out Title, Summary, Url: string): Boolean;
var
  SL: TStringList;
  I: Integer;
  S: string;
begin
  Result := False;
  Title := '';
  Summary := '';
  Url := '';
  if Trim(Body) = '' then
    Exit;
  SL := TStringList.Create;
  try
    SL.Text := Body;
    if SL.Count = 0 then
      Exit;
    if Trim(SL[0]) <> ZPushCardPrefix then
      Exit;
    if SL.Count > 1 then
      Title := Trim(SL[1]);
    if SL.Count > 2 then
      Summary := Trim(SL[2]);
    for I := 3 to SL.Count - 1 do
    begin
      S := Trim(SL[I]);
      if S = '' then
        Continue;
      if Url = '' then
        Url := S
      else
        Summary := Trim(Summary + ' ' + S);
    end;
    Result := (Title <> '') or (Summary <> '') or (Url <> '');
  finally
    SL.Free;
  end;
end;

function ZFormatFileSize(Bytes: Int64): string;
begin
  if Bytes < 1024 then
    Result := IntToStr(Bytes) + ' B'
  else if Bytes < 1024 * 1024 then
    Result := FormatFloat('0.0', Bytes / 1024.0) + ' KB'
  else
    Result := FormatFloat('0.0', Bytes / (1024.0 * 1024.0)) + ' MB';
end;

function ParseUnreadSummary(D: TJSONData; out Total, FriendReq: Integer): Boolean;
var
  O: TJSONObject;
begin
  Total := 0;
  FriendReq := 0;
  Result := False;
  if D = nil then
    Exit;
  if D.JSONType = jtNumber then
  begin
    try
      Total := D.AsInteger;
      Result := True;
    except
      Total := 0;
    end;
    Exit;
  end;
  O := JObj(D);
  if O <> nil then
  begin
    Total := JInt(O, 'messages', JInt(O, 'total', 0));
    FriendReq := JInt(O, 'friend_requests', 0);
    Result := True;
  end;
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

function ParseUserObj(It: TJSONObject): TZCommunityUser;
var
  Act: TJSONObject;
  S: string;
begin
  Result.Id := 0;
  Result.Username := '';
  Result.Name := '';
  Result.Bio := '';
  Result.Relation := 'none';
  Result.Note := '';
  Result.ActivityText := '';
  Result.Persona := '';
  Result.Online := False;
  Result.Unread := 0;
  if It = nil then
    Exit;
  Result.Id := JInt(It, 'id', 0);
  Result.Username := JStr(It, 'username', '');
  Result.Name := JStr(It, 'displayName', Result.Username);
  if Result.Name = '' then
    Result.Name := Result.Username;
  Result.Bio := JStr(It, 'bio', '');
  Result.Relation := JStr(It, 'relation', 'none');
  Result.Note := JStr(It, 'note', '');
  Result.Persona := JStr(It, 'persona', '');
  Result.Online := JBool(It, 'online', False);
  Result.Unread := JInt(It, 'unread', 0);
  Act := JObj(JField(It, 'activity'));
  if Act <> nil then
  begin
    S := Trim(JStr(Act, 'label', ''));
    if S = '' then
      S := Trim(JStr(Act, 'title', ''));
    if S = '' then
      S := Trim(JStr(Act, 'page', ''));
    Result.ActivityText := S;
  end;
end;

function ParseUserArray(Arr: TJSONArray): TZCommunityUserArray;
var
  I: Integer;
begin
  SetLength(Result, 0);
  if Arr = nil then
    Exit;
  SetLength(Result, Arr.Count);
  for I := 0 to Arr.Count - 1 do
    Result[I] := ParseUserObj(JObj(Arr.Items[I]));
end;

procedure ParseMessageObj(It: TJSONObject; MyId: Integer; out M: TZCommunityMsg);
var
  FObj: TJSONObject;
  S: string;
begin
  M.Id := 0;
  M.Mine := False;
  M.Body := '';
  M.TimeText := '';
  M.Kind := 'text';
  M.FileId := '';
  M.FileName := '';
  M.FileExpiresAt := '';
  M.FileSize := 0;
  M.PushTitle := '';
  M.PushText := '';
  M.PushUrl := '';
  if It = nil then
    Exit;
  M.Id := JInt64(It, 'id', 0);
  M.Mine := JInt(It, 'from', 0) = MyId;
  M.Body := JStr(It, 'body', '');
  M.TimeText := ShortIso(JStr(It, 'at', ''));
  M.Kind := JStr(It, 'kind', 'text');
  if M.Kind = '' then
    M.Kind := 'text';
  if M.Kind = 'file' then
  begin
    FObj := JObj(JField(It, 'file'));
    if FObj <> nil then
    begin
      M.FileId := JStr(FObj, 'id', '');
      M.FileName := JStr(FObj, 'name', '');
      M.FileSize := JInt64(FObj, 'size', 0);
      M.FileExpiresAt := JStr(FObj, 'expiresAt', '');
    end;
    if M.FileName = '' then
      M.FileName := '文件';
  end
  else
  begin
    S := Trim(M.Body);
    if (Length(S) >= Length(ZPushCardPrefix)) and
       (Copy(S, 1, Length(ZPushCardPrefix)) = ZPushCardPrefix) and
       ZParsePushBody(M.Body, M.PushTitle, M.PushText, M.PushUrl) then
      M.Kind := 'push';
  end;
end;

function MessagePreview(const Body, Kind: string; FObj: TJSONObject): string;
var
  Title, Summary, Url: string;
begin
  Result := Trim(Body);
  if Result = '' then
    Result := '（空消息）';
  if Kind = 'file' then
  begin
    if FObj <> nil then
      Result := '[文件] ' + JStr(FObj, 'name', '文件');
  end
  else if (Length(Result) >= Length(ZPushCardPrefix)) and
          (Copy(Result, 1, Length(ZPushCardPrefix)) = ZPushCardPrefix) and
          ZParsePushBody(Body, Title, Summary, Url) then
    Result := '[推送] ' + Title;
  Result := StringReplace(Result, #13#10, ' ', [rfReplaceAll]);
  Result := StringReplace(Result, #10, ' ', [rfReplaceAll]);
  Result := StringReplace(Result, #13, ' ', [rfReplaceAll]);
end;

function ApiGet(const Path, Token: string; out Res: TZHttpResult): Boolean;
begin
  Res := ZHttpRequest('GET', ZSiteBase + Path, '',
    'Authorization: Bearer ' + Token, 20000);
  Result := Res.Ok;
end;

function ApiPost(const Path, Token, Body: string; TimeoutMs: Integer;
  out Res: TZHttpResult): Boolean;
begin
  Res := ZHttpRequest('POST', ZSiteBase + Path, Body,
    'Authorization: Bearer ' + Token, TimeoutMs);
  Result := Res.Ok;
end;

function LoadBootstrapInto(W: TZCommunityWorker; const Token: string; out Err: string): Boolean;
var
  Res: TZHttpResult;
  D: TJSONData;
  O, U, IdObj, It, LM, FObj, ReqO, PA: TJSONObject;
  Arr: TJSONArray;
  I: Integer;
  TH: TZCommunityThread;
  Kind: string;
begin
  Result := False;
  Err := '';
  Res := ZHttpRequest('GET', ZSiteBase + '/api/im/bootstrap', '',
    'Authorization: Bearer ' + Token);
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
      PA := JObj(JField(U, 'pushAgreement'));
      if PA <> nil then
      begin
        W.RPushAgreementAccepted := JBool(PA, 'accepted', False);
        W.RPushAgreementVersion := JStr(PA, 'requiredVersion', '');
        W.RPushAgreementTitle := JStr(PA, 'title', 'Z 系推送许可协议');
      end;
    end;
    ParseUnreadSummary(JField(O, 'unread'), W.RUnread, W.RFriendRequests);

    SetLength(W.RThreads, 0);
    Arr := JArr(JField(O, 'conversations'));
    if Arr <> nil then
    begin
      SetLength(W.RThreads, Arr.Count);
      for I := 0 to Arr.Count - 1 do
      begin
        TH.PeerId := 0;
        TH.Name := '';
        TH.Username := '';
        TH.LastText := '';
        TH.LastTime := '';
        TH.Relation := 'none';
        TH.Bio := '';
        TH.ActivityText := '';
        TH.Unread := 0;
        TH.Online := False;
        It := JObj(Arr.Items[I]);
        if It <> nil then
        begin
          TH.PeerId := JInt(It, 'id', 0);
          TH.Username := JStr(It, 'username', '');
          TH.Name := JStr(It, 'displayName', TH.Username);
          TH.Relation := JStr(It, 'relation', 'none');
          TH.Bio := JStr(It, 'bio', '');
          TH.Unread := JInt(It, 'unread', 0);
          TH.Online := JBool(It, 'online', False);
          LM := JObj(JField(It, 'lastMessage'));
          if LM <> nil then
          begin
            Kind := JStr(LM, 'kind', 'text');
            FObj := JObj(JField(LM, 'file'));
            TH.LastText := MessagePreview(JStr(LM, 'body', ''), Kind, FObj);
            TH.LastTime := ShortIso(JStr(LM, 'at', ''));
          end;
        end;
        W.RThreads[I] := TH;
      end;
    end;

    W.RFriends := ParseUserArray(JArr(JField(O, 'friends')));
    for I := 0 to High(W.RFriends) do
      W.RFriends[I].Relation := 'friends';

    W.RIncoming := nil;
    W.ROutgoing := nil;
    ReqO := JObj(JField(O, 'requests'));
    if ReqO <> nil then
    begin
      W.RIncoming := ParseUserArray(JArr(JField(ReqO, 'incoming')));
      for I := 0 to High(W.RIncoming) do
        W.RIncoming[I].Relation := 'incoming';
      W.ROutgoing := ParseUserArray(JArr(JField(ReqO, 'outgoing')));
      for I := 0 to High(W.ROutgoing) do
        W.ROutgoing[I].Relation := 'outgoing';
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
  O, PObj: TJSONObject;
  Arr: TJSONArray;
  I: Integer;
  It: TJSONObject;
  M: TZCommunityMsg;
  LastId: Int64;
  PostBody: string;
  R2: TZHttpResult;
  D2: TJSONData;
  O2: TJSONObject;
  PName: string;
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
    PName := PeerName;
    PObj := JObj(JField(O, 'peer'));
    if PObj <> nil then
    begin
      W.RActivePeerUsername := JStr(PObj, 'username', '');
      if JStr(PObj, 'displayName', '') <> '' then
        PName := JStr(PObj, 'displayName', '');
      W.RActivePeerBio := JStr(PObj, 'bio', '');
      W.RActivePeerOnline := JBool(PObj, 'online', False);
    end;
    W.RActivePeerName := PName;
    W.RActiveRelation := JStr(O, 'relation', 'none');
    W.RThreadLoaded := True;
    SetLength(W.RMessages, 0);
    LastId := 0;
    Arr := JArr(JField(O, 'messages'));
    if Arr <> nil then
    begin
      SetLength(W.RMessages, Arr.Count);
      for I := 0 to Arr.Count - 1 do
      begin
        It := JObj(Arr.Items[I]);
        ParseMessageObj(It, W.RUserId, M);
        if M.Id > LastId then
          LastId := M.Id;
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
    ApiPost('/api/im/read', Token, PostBody, 15000, R2);
    D2 := ParseJson(R2.Body);
    try
      O2 := JObj(D2);
      if (O2 <> nil) and JBool(O2, 'ok', False) then
        ParseUnreadSummary(JField(O2, 'unread'), W.RUnread, W.RFriendRequests);
    finally
      if D2 <> nil then
        D2.Free;
    end;
  end;
end;

procedure FetchOnlineInto(W: TZCommunityWorker; const Token: string; out Err: string);
var
  Res: TZHttpResult;
  D: TJSONData;
  O, OS: TJSONObject;
  Arr: TJSONArray;
  I: Integer;
begin
  Err := '';
  SetLength(W.ROnlineUsers, 0);
  Res := ZHttpRequest('GET', ZSiteBase + '/api/im/online?page=1&limit=40', '',
    'Authorization: Bearer ' + Token);
  D := ParseJson(Res.Body);
  try
    O := JObj(D);
    if (O = nil) or (not JBool(O, 'ok', False)) then
    begin
      Err := JsonErrorMessage(D, Res.Status);
      Exit;
    end;
    W.ROnlineTotal := JInt(O, 'total', 0);
    OS := JObj(JField(O, 'online'));
    if OS <> nil then
      W.RSiteOnlineTotal := JInt(OS, 'total', JInt(OS, 'users', 0))
    else
      W.RSiteOnlineTotal := W.ROnlineTotal;
    W.ROnlineUpdated := ShortIso(JStr(O, 'updated_at', ''));
    Arr := JArr(JField(O, 'items'));
    if Arr <> nil then
    begin
      SetLength(W.ROnlineUsers, Arr.Count);
      for I := 0 to Arr.Count - 1 do
      begin
        W.ROnlineUsers[I] := ParseUserObj(JObj(Arr.Items[I]));
        if W.ROnlineUsers[I].Relation = 'self' then
          W.ROnlineUsers[I].Id := 0
        else
          W.ROnlineUsers[I].Online := True;
      end;
    end;
  finally
    if D <> nil then
      D.Free;
  end;
end;

procedure FetchSearchInto(W: TZCommunityWorker; const Token, Query: string; out Err: string);
var
  Res: TZHttpResult;
  D: TJSONData;
  O: TJSONObject;
begin
  Err := '';
  SetLength(W.RSearchUsers, 0);
  Res := ZHttpRequest('GET', ZSiteBase + '/api/im/users/search?q=' + UrlEncodeUtf8(Query),
    '', 'Authorization: Bearer ' + Token);
  D := ParseJson(Res.Body);
  try
    O := JObj(D);
    if (O = nil) or (not JBool(O, 'ok', False)) then
    begin
      Err := JsonErrorMessage(D, Res.Status);
      Exit;
    end;
    W.RSearchQuery := Query;
    W.RSearchActive := True;
    W.RSearchUsers := ParseUserArray(JArr(JField(O, 'users')));
  finally
    if D <> nil then
      D.Free;
  end;
end;

function SaveDownloadedFile(const FileName, Data: string; out Path: string): Boolean;
var
  Dir, Base, Name, Candidate: string;
  FS: TFileStream;
  I, N: Integer;
begin
  Result := False;
  Path := '';
  Dir := IncludeTrailingPathDelimiter(LocalAppDir) + 'im-downloads';
  if not ForceDirectories(Dir) then
    Exit;
  Base := ExtractFileName(Trim(FileName));
  if Base = '' then
    Base := 'file';
  for I := 1 to Length(Base) do
    if Base[I] in ['\', '/', ':', '*', '?', '"', '<', '>', '|'] then
      Base[I] := '_';
  if Base = '' then
    Base := 'file';
  Name := Base;
  N := 2;
  while FileExists(IncludeTrailingPathDelimiter(Dir) + Name) do
  begin
    Candidate := ChangeFileExt(Base, '');
    if Candidate = '' then
      Candidate := 'file';
    Name := Candidate + ' (' + IntToStr(N) + ')' + ExtractFileExt(Base);
    Inc(N);
    if N > 1000 then
      Break;
  end;
  Path := IncludeTrailingPathDelimiter(Dir) + Name;
  try
    FS := TFileStream.Create(Path, fmCreate);
    try
      if Length(Data) > 0 then
        FS.WriteBuffer(Data[1], Length(Data));
    finally
      FS.Free;
    end;
    Result := True;
  except
    Result := False;
  end;
end;

{ TZCommunityWorker }

procedure TZCommunityWorker.Execute;
begin
  try
    Owner.ExecuteOp(Self, Op, A1, A2, A3, A4, A5);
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
  Tab := 0;
  ActiveRelation := 'none';
  PushAgreementTitle := 'Z 系推送许可协议';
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
  FriendRequests := 0;
  ActivePeer := 0;
  ActivePeerName := '';
  ActivePeerUsername := '';
  ActiveRelation := 'none';
  ActivePeerOnline := False;
  ActivePeerBio := '';
  ActiveThreadLoaded := False;
  PushOk := False;
  PushResult := '';
  ContactOk := False;
  ContactResult := '';
  PushCompose := False;
  PushAgreementAccepted := False;
  PushAgreementVersion := '';
  SelectedUserId := 0;
  OnlineLoaded := False;
  OnlineTotal := 0;
  SiteOnlineTotal := 0;
  OnlineUpdatedText := '';
  SearchActive := False;
  SearchQuery := '';
  SetLength(Threads, 0);
  SetLength(Messages, 0);
  SetLength(Friends, 0);
  SetLength(IncomingRequests, 0);
  SetLength(OutgoingRequests, 0);
  SetLength(OnlineUsers, 0);
  SetLength(SearchUsersArr, 0);
  Error := '';
  Info := '已退出登录，本机保存的令牌已清除。';
  NotifyUI;
end;

procedure TZCommunity.NotifyUI;
begin
  if Assigned(FNotify) then
    FNotify();
end;

procedure TZCommunity.EnsurePublicFeed;
begin
  if FeedLoaded or FBusy then
    Exit;
  StartWorker('public', '', '', '', '', '');
end;

procedure TZCommunity.OpenCenter;
begin
  Open := True;
  EnsurePublicFeed;
  if (Token <> '') and (not LoggedIn) and (not FBusy) then
    StartWorker('token', Token, '', '', '', '');
  if LoggedIn and (Tab = 2) and (not OnlineLoaded) and (not FBusy) then
    StartWorker('online', Token, '', '', '', '');
  NotifyUI;
end;

procedure TZCommunity.RestoreSession;
begin
  if (Token <> '') and (not LoggedIn) and (not FBusy) then
    StartWorker('token', Token, '', '', '', '');
end;

procedure TZCommunity.CloseCenter;
begin
  Open := False;
  PushCompose := False;
  NotifyUI;
end;

procedure TZCommunity.RefreshBootstrap;
begin
  if (Token = '') or FBusy then
    Exit;
  StartWorker('bootstrap', Token, '', '', '', '');
end;

procedure TZCommunity.RefreshCurrent;
begin
  if (Token = '') or FBusy then
    Exit;
  if Tab = 2 then
    StartWorker('online', Token, '', '', '', '')
  else
    StartWorker('poll', Token, IntToStr(ActivePeer), ActivePeerName, '', '');
end;

procedure TZCommunity.Poll;
begin
  if (Token = '') or (not LoggedIn) or FBusy then
    Exit;
  if (GetTickCount64 - LastBootstrapTick) < 7000 then
    Exit;
  if Tab = 2 then
    StartWorker('online', Token, '', '', '', '', True)
  else
    StartWorker('poll', Token, IntToStr(ActivePeer), ActivePeerName, '', '', True);
end;

function TZCommunity.StartWorker(const Op, A1, A2, A3, A4, A5: string;
  Quiet: Boolean): Boolean;
var
  W: TZCommunityWorker;
begin
  Result := False;
  if FBusy then
  begin
    if not Quiet then
    begin
      Info := '正在同步，请稍候再试。';
      NotifyUI;
    end;
    Exit;
  end;
  FBusy := True;
  Busy := not Quiet;
  if not Quiet then
  begin
    Error := '';
    Info := '';
    case Op of
      'public': BusyText := '正在读取网站公告与动态…';
      'token': BusyText := '正在验证网站令牌…';
      'login': BusyText := '正在登录网站并创建本机令牌…';
      'bootstrap': BusyText := '正在同步站内消息…';
      'poll': BusyText := '正在刷新会话与好友…';
      'thread': BusyText := '正在加载会话…';
      'send', 'sendpush': BusyText := '正在发送消息…';
      'sendfile': BusyText := '正在上传文件到好友中转…';
      'download': BusyText := '正在下载文件…';
      'online': BusyText := '正在读取在线用户…';
      'search': BusyText := '正在搜索用户…';
      'friendreq': BusyText := '正在发送好友请求…';
      'friendresp': BusyText := '正在处理好友请求…';
      'friendremove': BusyText := '正在移除好友…';
      'agree': BusyText := '正在记录推送许可协议同意状态…';
      'push': BusyText := '正在推送到 Z-Studio…';
      'contact': BusyText := '正在发送留言给老张…';
    else
      BusyText := '正在连接 zpascal.net…';
    end;
    NotifyUI;
  end;
  W := TZCommunityWorker.Create(True);
  W.Owner := Self;
  W.Op := Op;
  W.A1 := A1;
  W.A2 := A2;
  W.A3 := A3;
  W.A4 := A4;
  W.A5 := A5;
  W.Quiet := Quiet;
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
  StartWorker('login', Trim(User), Pass, '', '', '');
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
  StartWorker('token', T, '', '', '', '');
end;

procedure TZCommunity.OpenThread(PeerId: Integer; const PeerName: string);
var
  TH: TZCommunityThread;
begin
  ActivePeer := PeerId;
  ActivePeerName := PeerName;
  ActiveThreadLoaded := False;
  SetLength(Messages, 0);
  if FindThread(PeerId, TH) then
  begin
    if ActivePeerName = '' then
      ActivePeerName := TH.Name;
    ActivePeerUsername := TH.Username;
    ActiveRelation := TH.Relation;
    ActivePeerOnline := TH.Online;
    ActivePeerBio := TH.Bio;
  end;
  if Token = '' then
  begin
    Error := '请先登录网站账号再查看私信。';
    NotifyUI;
    Exit;
  end;
  StartWorker('thread', Token, IntToStr(PeerId), ActivePeerName, '', '');
end;

procedure TZCommunity.OpenConversation(PeerId: Integer; const PeerName: string);
begin
  if not LoggedIn then
  begin
    Tab := 0;
    NotifyUI;
    Exit;
  end;
  Tab := 0;
  PushCompose := False;
  OpenThread(PeerId, PeerName);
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
  if Token = '' then
  begin
    Error := '请先登录网站账号。';
    NotifyUI;
    Exit;
  end;
  StartWorker('send', Token, IntToStr(ActivePeer), Body, ActivePeerName, '');
end;

procedure TZCommunity.SendPushCard(const Title, Summary, Url: string);
var
  T, S, U: string;
begin
  if ActivePeer <= 0 then
  begin
    Error := '请先在左侧选择一个会话。';
    NotifyUI;
    Exit;
  end;
  if not LoggedIn then
  begin
    Error := '请先登录网站账号。';
    NotifyUI;
    Exit;
  end;
  T := CleanSingleLine(Title);
  S := CleanSingleLine(Summary);
  U := Trim(Url);
  if T = '' then
  begin
    Error := '推送卡片需要填写标题。';
    NotifyUI;
    Exit;
  end;
  if (U <> '') and (Copy(U, 1, 7) <> 'http://') and (Copy(U, 1, 8) <> 'https://') then
  begin
    Error := '推送链接需以 http:// 或 https:// 开头。';
    NotifyUI;
    Exit;
  end;
  StartWorker('sendpush', Token, IntToStr(ActivePeer), T, S, U);
end;

procedure TZCommunity.SendFile(const FilePath: string);
var
  Sz: Int64;
  FS: TFileStream;
begin
  if ActivePeer <= 0 then
  begin
    Error := '请先选择一个好友会话。';
    NotifyUI;
    Exit;
  end;
  if not LoggedIn then
  begin
    Error := '请先登录网站账号。';
    NotifyUI;
    Exit;
  end;
  if ActiveRelation <> 'friends' then
  begin
    Error := '只能给好友发送文件：请先添加对方为好友并等待通过。';
    NotifyUI;
    Exit;
  end;
  if not FileExists(FilePath) then
  begin
    Error := '要发送的文件不存在。';
    NotifyUI;
    Exit;
  end;
  Sz := 0;
  try
    FS := TFileStream.Create(FilePath, fmOpenRead or fmShareDenyWrite);
    try
      Sz := FS.Size;
    finally
      FS.Free;
    end;
  except
    Sz := -1;
  end;
  if Sz <= 0 then
  begin
    Error := '不能发送空文件。';
    NotifyUI;
    Exit;
  end;
  if Sz > MaxRelayFileBytes then
  begin
    Error := '文件过大，单个文件最大 20 MB。';
    NotifyUI;
    Exit;
  end;
  StartWorker('sendfile', Token, IntToStr(ActivePeer), FilePath, '', '');
end;

procedure TZCommunity.DownloadFile(const FileId, FileName: string);
begin
  if not LoggedIn then
  begin
    Error := '请先登录网站账号。';
    NotifyUI;
    Exit;
  end;
  if Trim(FileId) = '' then
  begin
    Error := '文件标识为空，无法下载。';
    NotifyUI;
    Exit;
  end;
  StartWorker('download', Token, Trim(FileId), FileName, '', '');
end;

procedure TZCommunity.SearchUsers(const Query: string);
var
  Q: string;
begin
  if not LoggedIn then
  begin
    Error := '请先登录网站账号。';
    NotifyUI;
    Exit;
  end;
  Q := Trim(Query);
  if Q = '' then
  begin
    Error := '请输入用户名或昵称关键词。';
    NotifyUI;
    Exit;
  end;
  StartWorker('search', Token, Q, '', '', '');
end;

procedure TZCommunity.ClearSearch;
begin
  SearchActive := False;
  SearchQuery := '';
  SetLength(SearchUsersArr, 0);
end;

procedure TZCommunity.RefreshOnline;
begin
  if not LoggedIn then
  begin
    Error := '请先登录网站账号。';
    NotifyUI;
    Exit;
  end;
  StartWorker('online', Token, '', '', '', '');
end;

procedure TZCommunity.RequestFriend(Id: Integer);
begin
  if not LoggedIn then
  begin
    Error := '请先登录网站账号。';
    NotifyUI;
    Exit;
  end;
  if Id <= 0 then
    Exit;
  StartWorker('friendreq', Token, IntToStr(Id), '', '', '');
end;

procedure TZCommunity.RespondFriend(Id: Integer; Accept: Boolean);
begin
  if not LoggedIn then
  begin
    Error := '请先登录网站账号。';
    NotifyUI;
    Exit;
  end;
  if Id <= 0 then
    Exit;
  if Accept then
    StartWorker('friendresp', Token, IntToStr(Id), '1', '', '')
  else
    StartWorker('friendresp', Token, IntToStr(Id), '0', '', '');
end;

procedure TZCommunity.RemoveFriend(Id: Integer);
begin
  if not LoggedIn then
  begin
    Error := '请先登录网站账号。';
    NotifyUI;
    Exit;
  end;
  if Id <= 0 then
    Exit;
  StartWorker('friendremove', Token, IntToStr(Id), '', '', '');
end;

procedure TZCommunity.SelectUser(Id: Integer);
begin
  SelectedUserId := Id;
  NotifyUI;
end;

procedure TZCommunity.AcceptPushAgreement;
var
  V: string;
begin
  if not LoggedIn then
  begin
    Error := '请先登录网站账号。';
    NotifyUI;
    Exit;
  end;
  V := PushAgreementVersion;
  if V = '' then
    V := '2026-12-26-v1';
  StartWorker('agree', Token, V, '', '', '');
end;

function TZCommunity.FindUser(Id: Integer; out U: TZCommunityUser): Boolean;
var
  I: Integer;
  procedure CheckArr(const A: TZCommunityUserArray);
  var
    K: Integer;
  begin
    for K := 0 to High(A) do
      if A[K].Id = Id then
      begin
        U := A[K];
        Result := True;
        Exit;
      end;
  end;
begin
  Result := False;
  U.Id := 0;
  U.Username := '';
  U.Name := '';
  U.Bio := '';
  U.Relation := 'none';
  U.Note := '';
  U.ActivityText := '';
  U.Persona := '';
  U.Online := False;
  U.Unread := 0;
  if Id <= 0 then
    Exit;
  CheckArr(Friends);
  if Result then
    Exit;
  CheckArr(IncomingRequests);
  if Result then
    Exit;
  CheckArr(OutgoingRequests);
  if Result then
    Exit;
  CheckArr(OnlineUsers);
  if Result then
    Exit;
  for I := 0 to High(SearchUsersArr) do
    if SearchUsersArr[I].Id = Id then
    begin
      U := SearchUsersArr[I];
      Result := True;
      Exit;
    end;
  for I := 0 to High(Threads) do
    if Threads[I].PeerId = Id then
    begin
      U.Id := Threads[I].PeerId;
      U.Username := Threads[I].Username;
      U.Name := Threads[I].Name;
      U.Bio := Threads[I].Bio;
      U.Relation := Threads[I].Relation;
      U.Online := Threads[I].Online;
      U.Unread := Threads[I].Unread;
      Result := True;
      Exit;
    end;
end;

function TZCommunity.FindThread(PeerId: Integer; out TH: TZCommunityThread): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to High(Threads) do
    if Threads[I].PeerId = PeerId then
    begin
      TH := Threads[I];
      Result := True;
      Exit;
    end;
end;

procedure TZCommunity.SubmitPush(const Title, Text, L3: string);
begin
  if not LoggedIn then
  begin
    PushOk := False;
    PushResult := '请先登录网站账号，再推送内容到 Z-Studio。';
    NotifyUI;
    Exit;
  end;
  if not PushAgreementAccepted then
  begin
    PushOk := False;
    PushResult := '请先阅读并同意《' + PushAgreementTitle + '》，再推送到 Z-Studio。';
    NotifyUI;
    Exit;
  end;
  StartWorker('push', Token, Title, Text, L3, '');
end;

procedure TZCommunity.SendContact(const AName, AEmail, ASubject, AMessage: string);
begin
  StartWorker('contact', AName, AEmail, ASubject, AMessage, '');
end;

procedure TZCommunity.ApplyBootstrapFields(W: TZCommunityWorker);
var
  I: Integer;
begin
  if W.RToken <> '' then
  begin
    if W.RToken <> Token then
      SaveStoredToken(W.RToken)
    else if not FileExists(TokenPath) then
      SaveStoredToken(W.RToken);
  end;
  LoggedIn := True;
  UserId := W.RUserId;
  UserName := W.RUserName;
  DisplayName := W.RDisplayName;
  if DisplayName = '' then
    DisplayName := UserName;
  IdentityStatus := W.RIdentityStatus;
  IdentityLabel := W.RIdentityLabel;
  Unread := W.RUnread;
  FriendRequests := W.RFriendRequests;
  PushAgreementAccepted := W.RPushAgreementAccepted;
  PushAgreementVersion := W.RPushAgreementVersion;
  if W.RPushAgreementTitle <> '' then
    PushAgreementTitle := W.RPushAgreementTitle;
  SetLength(Threads, Length(W.RThreads));
  for I := 0 to High(W.RThreads) do
    Threads[I] := W.RThreads[I];
  SetLength(Friends, Length(W.RFriends));
  for I := 0 to High(W.RFriends) do
    Friends[I] := W.RFriends[I];
  SetLength(IncomingRequests, Length(W.RIncoming));
  for I := 0 to High(W.RIncoming) do
    IncomingRequests[I] := W.RIncoming[I];
  SetLength(OutgoingRequests, Length(W.ROutgoing));
  for I := 0 to High(W.ROutgoing) do
    OutgoingRequests[I] := W.ROutgoing[I];
end;

procedure TZCommunity.ExecuteOp(W: TZCommunityWorker; WorkerOp, A1, A2, A3, A4, A5: string);
var
  Res, Res2: TZHttpResult;
  D, D2: TJSONData;
  O, U, IdObj, It, LM, PA, ReqO: TJSONObject;
  Arr: TJSONArray;
  I, PeerId, TargetId: Integer;
  CSRF, Cookie, TkToken, Err, Err2, RawUrl, Txt, Title, L3, IdStr: string;
  FI: TZCommunityFeedItem;
  TH: TZCommunityThread;
  OK: Boolean;
  Data: string;
  FS: TFileStream;
  Hdr, FileName, UrlPath, SavedPath: string;
  SubTitle, SubSummary, SubUrl: string;
begin
  W.ROk := False;
  W.RError := '';
  W.RInfo := '';
  W.RLoggedIn := False;
  W.RPushOk := False;
  W.RContactOk := False;
  W.RKeepFeed := False;
  W.RThreadLoaded := False;
  W.RSearchActive := False;
  W.RDownloadedPath := '';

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

  if (WorkerOp = 'bootstrap') or (WorkerOp = 'poll') then
  begin
    if not LoadBootstrapInto(W, A1, Err) then
    begin
      W.RError := Err;
      Exit;
    end;
    W.RToken := A1;
    W.RLoggedIn := True;
    PeerId := StrToIntDef(A2, 0);
    if PeerId > 0 then
    begin
      FetchThreadInto(W, A1, PeerId, A3, Err, OK);
      if (not OK) and (WorkerOp = 'bootstrap') then
        W.RInfo := '已刷新会话与好友；当前会话加载失败：' + Err;
    end;
    if WorkerOp = 'bootstrap' then
      W.RInfo := '已刷新会话、好友与站内消息。';
    W.ROk := True;
    Exit;
  end;

  if WorkerOp = 'agree' then
  begin
    Res := ZHttpRequest('POST', ZSiteBase + '/api/auth/push-agreement',
      '{"accepted":true,"version":"' + JsonEsc(A2) + '"}',
      'Authorization: Bearer ' + A1);
    D := ParseJson(Res.Body);
    try
      O := JObj(D);
      if (O = nil) or (not JBool(O, 'ok', False)) then
      begin
        W.RError := JsonErrorMessage(D, Res.Status);
        Exit;
      end;
      PA := JObj(JField(O, 'pushAgreement'));
      if PA <> nil then
      begin
        W.RPushAgreementAccepted := JBool(PA, 'accepted', False);
        W.RPushAgreementVersion := JStr(PA, 'requiredVersion', A2);
        W.RPushAgreementTitle := JStr(PA, 'title', 'Z 系推送许可协议');
      end
      else
        W.RPushAgreementAccepted := True;
      Txt := Trim(JStr(O, 'message', ''));
      if Txt = '' then
        Txt := '已同意推送许可协议，可以开始推送。';
    finally
      if D <> nil then
        D.Free;
    end;
    if LoadBootstrapInto(W, A1, Err2) then
    begin
      W.RToken := A1;
      W.RLoggedIn := True;
    end
    else
    begin
      W.RPushAgreementAccepted := True;
      W.RToken := A1;
      W.RUserId := W.RUserId;
    end;
    W.RInfo := Txt;
    W.ROk := True;
    Exit;
  end;

  if WorkerOp = 'thread' then
  begin
    if not LoadBootstrapInto(W, A1, Err) then
    begin
      { a thread can still be read even if bootstrap shape changes; continue }
      Err := '';
    end
    else
    begin
      W.RToken := A1;
      W.RLoggedIn := True;
    end;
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
    if LoadBootstrapInto(W, A1, Err) then
    begin
      W.RToken := A1;
      W.RLoggedIn := True;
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

  if WorkerOp = 'sendpush' then
  begin
    SubTitle := CleanSingleLine(A3);
    SubSummary := CleanSingleLine(A4);
    SubUrl := Trim(A5);
    Txt := ZFormatPushCard(SubTitle, SubSummary, SubUrl);
    if Length(Txt) > 4000 then
      Txt := Copy(Txt, 1, 4000);
    Res := ZHttpRequest('POST', ZSiteBase + '/api/im/messages',
      '{"to":' + IntToStr(StrToIntDef(A2, 0)) + ',"body":"' + JsonEsc(Txt) +
      '","clientId":"zsp' + IntToStr(GetTickCount64) + '"}',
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
    if LoadBootstrapInto(W, A1, Err) then
    begin
      W.RToken := A1;
      W.RLoggedIn := True;
    end;
    FetchThreadInto(W, A1, StrToIntDef(A2, 0), '', Err, OK);
    if not OK then
    begin
      W.RError := Err;
      Exit;
    end;
    W.RInfo := '推送卡片已发送给好友。';
    W.ROk := True;
    Exit;
  end;

  if WorkerOp = 'sendfile' then
  begin
    PeerId := StrToIntDef(A2, 0);
    FileName := ExtractFileName(A3);
    if not FileExists(A3) then
    begin
      W.RError := '要发送的文件不存在。';
      Exit;
    end;
    Data := '';
    try
      FS := TFileStream.Create(A3, fmOpenRead or fmShareDenyWrite);
      try
        if FS.Size <= 0 then
        begin
          W.RError := '不能发送空文件。';
          Exit;
        end;
        if FS.Size > MaxRelayFileBytes then
        begin
          W.RError := '文件过大，单个文件最大 20 MB。';
          Exit;
        end;
        SetLength(Data, FS.Size);
        FS.ReadBuffer(Data[1], FS.Size);
      finally
        FS.Free;
      end;
    except
      on E: Exception do
      begin
        W.RError := '读取文件失败：' + E.Message;
        Exit;
      end;
    end;
    UrlPath := '/api/im/files?to=' + IntToStr(PeerId) + '&name=' + UrlEncodeUtf8(FileName) +
      '&clientId=zsf' + IntToStr(GetTickCount64);
    Hdr := 'Authorization: Bearer ' + A1 + #13#10 +
      'Content-Type: application/octet-stream'#13#10 +
      'Accept: application/json';
    Res := ZHttpRequest('POST', ZSiteBase + UrlPath, Data, Hdr, 120000);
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
    if LoadBootstrapInto(W, A1, Err) then
    begin
      W.RToken := A1;
      W.RLoggedIn := True;
    end;
    FetchThreadInto(W, A1, PeerId, '', Err, OK);
    if not OK then
    begin
      W.RError := Err;
      Exit;
    end;
    W.RInfo := '文件已发送：' + FileName + '（' + ZFormatFileSize(Length(Data)) + '）。';
    W.ROk := True;
    Exit;
  end;

  if WorkerOp = 'download' then
  begin
    Res := ZHttpRequest('GET', ZSiteBase + '/api/im/files/' + A2, '',
      'Authorization: Bearer ' + A1 + #13#10 + 'Accept: application/octet-stream', 120000);
    if not Res.Ok then
    begin
      D := ParseJson(Res.Body);
      try
        W.RError := JsonErrorMessage(D, Res.Status);
      finally
        if D <> nil then
          D.Free;
      end;
      if Res.Status = 410 then
        W.RError := '文件中转已过期（站点仅保留 5 天）。'
      else if Res.Status = 404 then
        W.RError := '文件不存在或已被清理。'
      else if Res.Status = 403 then
        W.RError := '没有权限下载该文件。';
      Exit;
    end;
    if not SaveDownloadedFile(A3, Res.Body, SavedPath) then
    begin
      W.RError := '文件已下载，但保存到本机失败（请检查磁盘权限）。';
      Exit;
    end;
    W.RDownloadedPath := SavedPath;
    W.RInfo := '文件已保存：' + SavedPath;
    W.ROk := True;
    Exit;
  end;

  if WorkerOp = 'online' then
  begin
    FetchOnlineInto(W, A1, Err);
    if Err <> '' then
    begin
      W.RError := Err;
      Exit;
    end;
    W.RInfo := '在线用户已刷新。';
    W.ROk := True;
    Exit;
  end;

  if WorkerOp = 'search' then
  begin
    FetchSearchInto(W, A1, A2, Err);
    if Err <> '' then
    begin
      W.RError := Err;
      Exit;
    end;
    W.RInfo := '找到 ' + IntToStr(Length(W.RSearchUsers)) + ' 位用户。';
    W.ROk := True;
    Exit;
  end;

  if WorkerOp = 'friendreq' then
  begin
    TargetId := StrToIntDef(A2, 0);
    Res := ZHttpRequest('POST', ZSiteBase + '/api/im/friends/request',
      '{"userId":' + IntToStr(TargetId) + ',"note":""}',
      'Authorization: Bearer ' + A1);
    D := ParseJson(Res.Body);
    try
      O := JObj(D);
      if (O = nil) or (not JBool(O, 'ok', False)) then
      begin
        W.RError := JsonErrorMessage(D, Res.Status);
        Exit;
      end;
      if JStr(O, 'status', 'pending') = 'accepted' then
        Txt := '已通过对方的好友请求，你们现在是好友了。'
      else
        Txt := '好友请求已发送，等待对方通过。';
    finally
      if D <> nil then
        D.Free;
    end;
    if LoadBootstrapInto(W, A1, Err) then
    begin
      W.RToken := A1;
      W.RLoggedIn := True;
    end;
    W.RInfo := Txt;
    W.ROk := True;
    Exit;
  end;

  if WorkerOp = 'friendresp' then
  begin
    TargetId := StrToIntDef(A2, 0);
    if A3 = '1' then
      Txt := 'true'
    else
      Txt := 'false';
    Res := ZHttpRequest('POST', ZSiteBase + '/api/im/friends/respond',
      '{"userId":' + IntToStr(TargetId) + ',"accept":' + Txt + '}',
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
    if LoadBootstrapInto(W, A1, Err) then
    begin
      W.RToken := A1;
      W.RLoggedIn := True;
    end;
    if A3 = '1' then
      W.RInfo := '已接受好友请求，现在可以发文件和推送卡片。'
    else
      W.RInfo := '已拒绝好友请求。';
    W.ROk := True;
    Exit;
  end;

  if WorkerOp = 'friendremove' then
  begin
    TargetId := StrToIntDef(A2, 0);
    Res := ZHttpRequest('POST', ZSiteBase + '/api/im/friends/remove',
      '{"userId":' + IntToStr(TargetId) + '}',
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
    if LoadBootstrapInto(W, A1, Err) then
    begin
      W.RToken := A1;
      W.RLoggedIn := True;
    end;
    W.RInfo := '已移除好友。';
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
  if W.Quiet and (W.RError <> '') then
    Exit;
  if W.ROk and (W.RError = '') then
    Error := ''
  else if W.RError <> '' then
    Error := W.RError;
  if (not W.Quiet) then
  begin
    if W.RInfo <> '' then
      Info := W.RInfo
    else if W.RError = '' then
      Info := '';
  end;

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

  if W.RLoggedIn then
    ApplyBootstrapFields(W);

  if W.Op = 'agree' then
  begin
    PushAgreementAccepted := W.RPushAgreementAccepted;
    if W.RPushAgreementVersion <> '' then
      PushAgreementVersion := W.RPushAgreementVersion;
    if W.RPushAgreementTitle <> '' then
      PushAgreementTitle := W.RPushAgreementTitle;
    if W.RError <> '' then
      Exit;
    Exit;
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

  if (W.Op = 'bootstrap') or (W.Op = 'poll') then
  begin
    if W.Op = 'bootstrap' then
      Exit;
    if W.RThreadLoaded and (W.RActivePeer > 0) then
    begin
      ActivePeer := W.RActivePeer;
      ActivePeerName := W.RActivePeerName;
      ActivePeerUsername := W.RActivePeerUsername;
      ActiveRelation := W.RActiveRelation;
      ActivePeerOnline := W.RActivePeerOnline;
      ActivePeerBio := W.RActivePeerBio;
      ActiveThreadLoaded := True;
      SetLength(Messages, Length(W.RMessages));
      for I := 0 to High(W.RMessages) do
        Messages[I] := W.RMessages[I];
      for I := 0 to High(Threads) do
        if Threads[I].PeerId = ActivePeer then
        begin
          Threads[I].Relation := ActiveRelation;
          Threads[I].Online := ActivePeerOnline;
          Threads[I].Unread := 0;
          if Length(Messages) > 0 then
          begin
            if Messages[High(Messages)].Kind = 'file' then
              Threads[I].LastText := '[文件] ' + Messages[High(Messages)].FileName
            else if Messages[High(Messages)].Kind = 'push' then
              Threads[I].LastText := '[推送] ' + Messages[High(Messages)].PushTitle
            else
              Threads[I].LastText := Messages[High(Messages)].Body;
            Threads[I].LastTime := Messages[High(Messages)].TimeText;
          end;
        end;
    end;
    Exit;
  end;

  if W.Op = 'online' then
  begin
    OnlineTotal := W.ROnlineTotal;
    SiteOnlineTotal := W.ROnlineTotal;
    if W.RSiteOnlineTotal > 0 then
      SiteOnlineTotal := W.RSiteOnlineTotal;
    OnlineUpdatedText := W.ROnlineUpdated;
    OnlineLoaded := True;
    SetLength(OnlineUsers, Length(W.ROnlineUsers));
    for I := 0 to High(W.ROnlineUsers) do
      OnlineUsers[I] := W.ROnlineUsers[I];
    Exit;
  end;

  if W.Op = 'search' then
  begin
    if W.RError = '' then
    begin
      SearchActive := True;
      SearchQuery := W.RSearchQuery;
      SetLength(SearchUsersArr, Length(W.RSearchUsers));
      for I := 0 to High(W.RSearchUsers) do
        SearchUsersArr[I] := W.RSearchUsers[I];
    end;
    Exit;
  end;

  if (W.Op = 'send') or (W.Op = 'sendpush') or (W.Op = 'sendfile') then
  begin
    if W.RError <> '' then
      Exit;
    if W.RThreadLoaded then
    begin
      ActivePeer := W.RActivePeer;
      if W.RActivePeerName <> '' then
        ActivePeerName := W.RActivePeerName;
      ActivePeerUsername := W.RActivePeerUsername;
      ActiveRelation := W.RActiveRelation;
      ActivePeerOnline := W.RActivePeerOnline;
      ActivePeerBio := W.RActivePeerBio;
      ActiveThreadLoaded := True;
      SetLength(Messages, Length(W.RMessages));
      for I := 0 to High(W.RMessages) do
        Messages[I] := W.RMessages[I];
      for I := 0 to High(Threads) do
        if Threads[I].PeerId = ActivePeer then
        begin
          if Length(Messages) > 0 then
          begin
            if Messages[High(Messages)].Kind = 'file' then
              Threads[I].LastText := '[文件] ' + Messages[High(Messages)].FileName
            else if Messages[High(Messages)].Kind = 'push' then
              Threads[I].LastText := '[推送] ' + Messages[High(Messages)].PushTitle
            else
              Threads[I].LastText := Messages[High(Messages)].Body;
            Threads[I].LastTime := Messages[High(Messages)].TimeText;
          end;
        end;
    end;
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
      ActivePeerUsername := W.RActivePeerUsername;
      ActiveRelation := W.RActiveRelation;
      ActivePeerOnline := W.RActivePeerOnline;
      ActivePeerBio := W.RActivePeerBio;
      ActiveThreadLoaded := True;
      SetLength(Messages, Length(W.RMessages));
      for I := 0 to High(W.RMessages) do
        Messages[I] := W.RMessages[I];
      for I := 0 to High(Threads) do
        if Threads[I].PeerId = ActivePeer then
        begin
          Threads[I].Relation := ActiveRelation;
          Threads[I].Online := ActivePeerOnline;
          Threads[I].Unread := 0;
          if Length(Messages) > 0 then
          begin
            if Messages[High(Messages)].Kind = 'file' then
              Threads[I].LastText := '[文件] ' + Messages[High(Messages)].FileName
            else if Messages[High(Messages)].Kind = 'push' then
              Threads[I].LastText := '[推送] ' + Messages[High(Messages)].PushTitle
            else
              Threads[I].LastText := Messages[High(Messages)].Body;
            Threads[I].LastTime := Messages[High(Messages)].TimeText;
          end;
        end;
    end;
    Exit;
  end;

  if W.Op = 'download' then
  begin
    { Info already carries the saved path from worker }
    Exit;
  end;

  if W.Op = 'friendremove' then
  begin
    if (W.RError = '') and (ActivePeer = StrToIntDef(W.A2, 0)) then
      ActiveRelation := 'none';
    Exit;
  end;

  if (W.Op = 'friendreq') or (W.Op = 'friendresp') then
    Exit;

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