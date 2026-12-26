unit ZStudio.Share;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, ZStudio.Config, ZStudio.Util, ZStudio.Online;

const
  ZSTUDIO_PRODUCT_URL = 'https://zpascal.net/zstudio.html';
  ZSTUDIO_DOWNLOAD_URL = 'https://zpascal.net/download/ZStudio-Setup-2.13.0.exe';
  ZSTUDIO_UPDATES_URL = 'https://zpascal.net/updates.html';

type
  TZShareInfo = record
    Title: string;
    Summary: string;
    Kind: string;
    Id: string;
    SiteUrl: string;
    ProjectUrl: string;
  end;

  TZShareResult = record
    Ok: Boolean;
    Remote: Boolean;
    PageUrl: string;
    ImageUrl: string;
    ImageFile: string;
    Message: string;
    Error: string;
  end;

function ShareDirectory: string;
function ShareKindLabel(const Kind: string): string;
function BuildShareInfo(const Title, Summary, Kind, Id, Url, SiteBase: string): TZShareInfo;
function BuildShareMessage(const Info: TZShareInfo; const PageUrl, OpsHeadline, ZStudioUrl, OpsUrl: string): string;
function FetchLiveOpsHeadline(const SiteBase: string; TimeoutMs: Integer): string;
function CreateShare(const SiteBase: string; const Info: TZShareInfo;
  const ImageFile, OpsHeadline: string; TimeoutMs: Integer; out ShareResult: TZShareResult): Boolean;
function JsonExtractString(const Json, Key: string): string;

implementation

function BaseUrl(const SiteBase: string): string;
begin
  Result := Trim(SiteBase);
  if Result = '' then
    Result := DefaultSiteBase;
  while (Length(Result) > 0) and (Result[Length(Result)] = '/') do
    Delete(Result, Length(Result), 1);
end;

function ShareDirectory: string;
begin
  Result := IncludeTrailingPathDelimiter(LocalAppDir) + 'share';
end;

function ShareKindLabel(const Kind: string): string;
begin
  if Kind = 'demo' then Result := '演示项目'
  else if Kind = 'repo' then Result := '开源仓库'
  else if Kind = 'model' then Result := '模型'
  else if Kind = 'knowledge' then Result := '知识条目'
  else if Kind = 'project' then Result := '站点项目'
  else if Kind = 'update' then Result := '运营动态'
  else Result := 'Z 系项目';
end;

function IsHttpUrl(const Url: string): Boolean;
var
  S: string;
begin
  S := LowerCase(Trim(Url));
  Result := (Copy(S, 1, 7) = 'http://') or (Copy(S, 1, 8) = 'https://');
end;

function UrlEncodeUtf8(const S: string): string;
const
  HEX = '0123456789ABCDEF';
var
  I: Integer;
  B: Byte;
begin
  Result := '';
  for I := 1 to Length(S) do
  begin
    B := Byte(S[I]);
    if (B = Ord('A')) or (B = Ord('Z')) or (B = Ord('a')) or (B = Ord('z')) or
      (B = Ord('0')) or (B = Ord('9')) or (B = Ord('-')) or (B = Ord('_')) or
      (B = Ord('.')) or (B = Ord('~')) then
      Result := Result + Char(B)
    else
      Result := Result + '%' + HEX[(B shr 4) + 1] + HEX[(B and 15) + 1];
  end;
end;

function CleanLine(const Text: string): string;
var
  I: Integer;
  C: Char;
begin
  Result := '';
  for I := 1 to Length(Text) do
  begin
    C := Text[I];
    if (C = #13) or (C = #10) or (C = #9) then
      Result := Result + ' '
    else
      Result := Result + C;
  end;
  while Pos('  ', Result) > 0 do
    Result := StringReplace(Result, '  ', ' ', [rfReplaceAll]);
  Result := Trim(Result);
end;

function BuildShareInfo(const Title, Summary, Kind, Id, Url, SiteBase: string): TZShareInfo;
var
  Base: string;
begin
  Base := BaseUrl(SiteBase);
  Result.Title := Trim(CleanLine(Title));
  if Result.Title = '' then
    Result.Title := Id;
  Result.Summary := CleanLine(Summary);
  if Length(Result.Summary) > 520 then
    Result.Summary := Copy(Result.Summary, 1, 520);
  Result.Kind := Kind;
  Result.Id := Id;
  Result.ProjectUrl := '';
  if IsHttpUrl(Url) then
    Result.ProjectUrl := Trim(Url);
  if Kind = 'demo' then
    Result.SiteUrl := Base + '/gallery.html?q=' + UrlEncodeUtf8(Result.Title)
  else if (Kind = 'repo') or (Kind = 'project') then
    Result.SiteUrl := Base + '/projects.html'
  else if (Kind = 'model') or (Kind = 'knowledge') then
    Result.SiteUrl := Base + '/capabilities.html'
  else if (Kind = 'update') and IsHttpUrl(Url) then
    Result.SiteUrl := Trim(Url)
  else
    Result.SiteUrl := Base + '/updates.html';
end;

function BuildShareMessage(const Info: TZShareInfo; const PageUrl, OpsHeadline, ZStudioUrl, OpsUrl: string): string;
var
  S: string;
begin
  S := '【Z-Studio 推荐】' + Info.Title + #13#10;
  if Info.Summary <> '' then
    S := S + Info.Summary + #13#10;
  S := S + '看截图与方案：' + PageUrl + #13#10;
  if OpsHeadline <> '' then
  begin
    S := S + '网站实时动态：' + OpsHeadline + #13#10;
    if OpsUrl <> '' then
      S := S + OpsUrl + #13#10;
  end;
  S := S + '一键下载 Z-Studio 安装包：' + ZStudioUrl + #13#10;
  S := S + '官网了解全部：' + ZSTUDIO_PRODUCT_URL + #13#10;
  if Info.ProjectUrl <> '' then
    S := S + '项目地址：' + Info.ProjectUrl;
  Result := Trim(S);
end;

function JsonEscape(const S: string): string;
const
  HEX = '0123456789ABCDEF';
var
  I: Integer;
  B: Byte;
begin
  Result := '';
  for I := 1 to Length(S) do
  begin
    B := Byte(S[I]);
    case B of
      Ord('"'): Result := Result + '\"';
      Ord('\'): Result := Result + '\\';
      8: Result := Result + '\b';
      9: Result := Result + '\t';
      10: Result := Result + '\n';
      12: Result := Result + '\f';
      13: Result := Result + '\r';
    else
      if B < 32 then
        Result := Result + '\u00' + HEX[(B shr 4) + 1] + HEX[(B and 15) + 1]
      else
        Result := Result + Char(B);
    end;
  end;
end;

function Utf8CodePoint(CP: Cardinal): string;
begin
  Result := '';
  if CP <= $7F then
    Result := Chr(CP)
  else if CP <= $7FF then
    Result := Chr($C0 or (CP shr 6)) + Chr($80 or (CP and $3F))
  else if CP <= $FFFF then
    Result := Chr($E0 or (CP shr 12)) + Chr($80 or ((CP shr 6) and $3F)) + Chr($80 or (CP and $3F))
  else if CP <= $10FFFF then
    Result := Chr($F0 or (CP shr 18)) + Chr($80 or ((CP shr 12) and $3F)) +
      Chr($80 or ((CP shr 6) and $3F)) + Chr($80 or (CP and $3F));
end;

function JsonExtractString(const Json, Key: string): string;
var
  Marker, P, I, N, StartPos: Integer;
  CP: Cardinal;
  Done: Boolean;
  C: Char;
begin
  Result := '';
  Marker := Pos('"' + Key + '"', Json);
  if Marker <= 0 then
    Exit;
  P := Marker + Length(Key) + 2;
  N := Length(Json);
  while (P <= N) and (Json[P] <> ':') do
    Inc(P);
  if P > N then
    Exit;
  Inc(P);
  while (P <= N) and (Json[P] in [' ', #9, #13, #10]) do
    Inc(P);
  if (P > N) or (Json[P] <> '"') then
    Exit;
  Inc(P);
  StartPos := P;
  while P <= N do
  begin
    C := Json[P];
    if C = '"' then
    begin
      Result := Copy(Json, StartPos, P - StartPos);
      Exit;
    end;
    if C = '\' then
    begin
      if P + 1 > N then
        Break;
      Inc(P);
      C := Json[P];
      case C of
        'n': Result := Result + #10;
        'r': Result := Result + #13;
        't': Result := Result + #9;
        'b': Result := Result + #8;
        'f': Result := Result + #12;
        '"': Result := Result + '"';
        '\': Result := Result + '\';
        '/': Result := Result + '/';
        'u':
          begin
            Done := False;
            if P + 4 <= N then
            begin
              CP := StrToIntDef('$' + Copy(Json, P + 1, 4), 0);
              if CP > 0 then
              begin
                Result := Result + Utf8CodePoint(CP);
                Inc(P, 4);
                Done := True;
              end;
            end;
            if not Done then
              Result := Result + '\u';
          end;
      else
        Result := Result + C;
      end;
    end
    else
      Result := Result + C;
    Inc(P);
  end;
end;

function FetchLiveOpsHeadline(const SiteBase: string; TimeoutMs: Integer): string;
var
  Url, Body, Err, ItemsAt, Slice: string;
  P: Integer;
begin
  Result := '';
  Url := BaseUrl(SiteBase) + '/api/site/live.json';
  if not FetchTextUrl(Url, TimeoutMs, Body, Err) then
    Exit;
  ItemsAt := '"items"';
  P := Pos(ItemsAt, Body);
  if P > 0 then
    Slice := Copy(Body, P, Length(Body))
  else
    Slice := Body;
  Result := CleanLine(JsonExtractString(Slice, 'title'));
  if Length(Result) > 110 then
    Result := Copy(Result, 1, 110) + '…';
end;

function Base64Encode(const Data: string): string;
const
  TABLE = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
var
  I, N, OutLen: Integer;
  A, B, C: Byte;
begin
  Result := '';
  N := Length(Data);
  if N = 0 then
    Exit;
  SetLength(Result, ((N + 2) div 3) * 4);
  OutLen := 0;
  I := 1;
  while I <= N do
  begin
    A := Byte(Data[I]);
    if I + 1 <= N then B := Byte(Data[I + 1]) else B := 0;
    if I + 2 <= N then C := Byte(Data[I + 2]) else C := 0;
    Inc(OutLen);
    Result[OutLen] := TABLE[((A shr 2) and 63) + 1];
    Inc(OutLen);
    Result[OutLen] := TABLE[(((A and 3) shl 4) or (B shr 4)) + 1];
    Inc(OutLen);
    if I + 1 <= N then
      Result[OutLen] := TABLE[(((B and 15) shl 2) or (C shr 6)) + 1]
    else
      Result[OutLen] := '=';
    Inc(OutLen);
    if I + 2 <= N then
      Result[OutLen] := TABLE[(C and 63) + 1]
    else
      Result[OutLen] := '=';
    Inc(I, 3);
  end;
end;

function CreateShare(const SiteBase: string; const Info: TZShareInfo;
  const ImageFile, OpsHeadline: string; TimeoutMs: Integer; out ShareResult: TZShareResult): Boolean;
var
  Base, Payload, Resp, Err, ImageB64: string;
  OkFlag: Boolean;
begin
  ShareResult.Ok := False;
  ShareResult.Remote := False;
  ShareResult.PageUrl := '';
  ShareResult.ImageUrl := '';
  ShareResult.ImageFile := ImageFile;
  ShareResult.Message := '';
  ShareResult.Error := '';
  Result := False;
  Base := BaseUrl(SiteBase);
  ImageB64 := '';
  if (ImageFile <> '') and FileExists(ImageFile) then
  begin
    try
      ImageB64 := Base64Encode(ReadRawTextFile(ImageFile));
    except
      ImageB64 := '';
    end;
  end;
  Payload := '{' +
    '"title":"' + JsonEscape(Info.Title) + '",' +
    '"summary":"' + JsonEscape(Info.Summary) + '",' +
    '"kind":"' + JsonEscape(Info.Kind) + '",' +
    '"kindLabel":"' + JsonEscape(ShareKindLabel(Info.Kind)) + '",' +
    '"id":"' + JsonEscape(Info.Id) + '",' +
    '"siteUrl":"' + JsonEscape(Info.SiteUrl) + '",' +
    '"projectUrl":"' + JsonEscape(Info.ProjectUrl) + '",' +
    '"opsHeadline":"' + JsonEscape(OpsHeadline) + '",' +
    '"zstudioUrl":"' + ZSTUDIO_DOWNLOAD_URL + '",' +
    '"opsUrl":"' + ZSTUDIO_UPDATES_URL + '"';
  if ImageB64 <> '' then
    Payload := Payload + ',"imageBase64":"' + ImageB64 + '"';
  Payload := Payload + '}';
  if not PostJsonUrl(Base + '/api/share/create', Payload, TimeoutMs, Resp, Err) then
  begin
    ShareResult.Error := Err;
    Exit;
  end;
  OkFlag := Pos('"ok":true', StringReplace(Resp, ' ', '', [rfReplaceAll])) > 0;
  ShareResult.PageUrl := JsonExtractString(Resp, 'pageUrl');
  ShareResult.ImageUrl := JsonExtractString(Resp, 'imageUrl');
  if not OkFlag or (ShareResult.PageUrl = '') then
  begin
    Err := JsonExtractString(Resp, 'message');
    if Err = '' then
      Err := 'share service returned an invalid response';
    ShareResult.Error := Err;
    Exit;
  end;
  ShareResult.Remote := True;
  ShareResult.Ok := True;
  ShareResult.Message := BuildShareMessage(Info, ShareResult.PageUrl, OpsHeadline,
    ZSTUDIO_DOWNLOAD_URL, ZSTUDIO_UPDATES_URL);
  Result := True;
end;

end.
