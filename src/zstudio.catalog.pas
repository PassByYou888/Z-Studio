unit ZStudio.Catalog;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, fpjson, jsonparser, ZStudio.Util;

type
  TZStudioItem = class
  private
    FScenarios: TStringList;
    FKeywords: TStringList;
  public
    Id: string;
    Slug: string;
    Domain: string;
    DomainName: string;
    Title: string;
    Product: string;
    Subtitle: string;
    Problem: string;
    InputOutput: string;
    ImagePath: string;
    ImageAlt: string;
    Repo: string;
    DetailPath: string;
    Dependencies: string;
    Status: string;
    StatusNote: string;
    ClickPath: string;
    LocalExe: string;
    RequiresLocalService: Boolean;
    constructor Create;
    destructor Destroy; override;
    procedure AddScenario(const Value: string);
    procedure AddKeyword(const Value: string);
    function ScenariosText: string;
    function KeywordsText: string;
    function SearchBlob: string;
  end;

  TZStudioCatalog = class
  private
    FItems: TList;
    FVersion: string;
    FUpdated: string;
    FSiteName: string;
    FSiteUrl: string;
    FTagline: string;
    FDescription: string;
    procedure ParseRoot(Root: TJSONData);
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function Count: Integer;
    function ItemAt(Index: Integer): TZStudioItem;
    function FindByKey(const Key: string): Integer;
    property Version: string read FVersion;
    property Updated: string read FUpdated;
    property SiteName: string read FSiteName;
    property SiteUrl: string read FSiteUrl;
    property Tagline: string read FTagline;
    property Description: string read FDescription;
  end;

implementation

function JsonString(Obj: TJSONObject; const Key: string; const Default: string = ''): string;
var
  Data: TJSONData;
begin
  Result := Default;
  if Obj = nil then
    Exit;
  Data := Obj.Find(Key);
  if (Data <> nil) and (Data.JSONType = jtString) then
    Result := U8ToStr(Data.AsString);
end;

function JsonBool(Obj: TJSONObject; const Key: string; const Default: Boolean = False): Boolean;
var
  Data: TJSONData;
begin
  Result := Default;
  if Obj = nil then
    Exit;
  Data := Obj.Find(Key);
  if (Data <> nil) and (Data.JSONType = jtBoolean) then
    Result := Data.AsBoolean;
end;

procedure ReadStringArray(Obj: TJSONObject; const Key: string; Target: TStringList);
var
  Data: TJSONData;
  Arr: TJSONArray;
  I: Integer;
begin
  if (Obj = nil) or (Target = nil) then
    Exit;
  Data := Obj.Find(Key);
  if (Data = nil) or not (Data is TJSONArray) then
    Exit;
  Arr := TJSONArray(Data);
  for I := 0 to Arr.Count - 1 do
    Target.Add(U8ToStr(Arr.Items[I].AsString));
end;

constructor TZStudioItem.Create;
begin
  inherited Create;
  FScenarios := TStringList.Create;
  FKeywords := TStringList.Create;
  RequiresLocalService := False;
end;

destructor TZStudioItem.Destroy;
begin
  FScenarios.Free;
  FKeywords.Free;
  inherited Destroy;
end;

procedure TZStudioItem.AddScenario(const Value: string);
begin
  FScenarios.Add(Value);
end;

procedure TZStudioItem.AddKeyword(const Value: string);
begin
  FKeywords.Add(Value);
end;

function TZStudioItem.ScenariosText: string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to FScenarios.Count - 1 do
  begin
    if I > 0 then
      Result := Result + #13#10;
    Result := Result + '- ' + FScenarios[I];
  end;
end;

function TZStudioItem.KeywordsText: string;
begin
  Result := FKeywords.Text;
end;

function TZStudioItem.SearchBlob: string;
begin
  Result := LowerCase(
    Title + ' ' + Product + ' ' + Subtitle + ' ' + Problem + ' ' +
    Domain + ' ' + DomainName + ' ' + InputOutput + ' ' + Dependencies + ' ' +
    Status + ' ' + ClickPath + ' ' + FScenarios.Text + ' ' + FKeywords.Text
  );
end;

constructor TZStudioCatalog.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TZStudioCatalog.Destroy;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TZStudioItem(FItems[I]).Free;
  FItems.Free;
  inherited Destroy;
end;

procedure TZStudioCatalog.LoadFromFile(const FileName: string);
var
  Raw: string;
  Root: TJSONData;
begin
  if not FileExists(FileName) then
    raise Exception.Create('找不到目录文件 data/catalog.json');
  Raw := ReadRawTextFile(FileName);
  Root := GetJSON(StrToU8(Raw));
  if Root = nil then
    raise Exception.Create('目录文件不是合法 JSON');
  try
    ParseRoot(Root);
  finally
    Root.Free;
  end;
end;

procedure TZStudioCatalog.ParseRoot(Root: TJSONData);
var
  Obj, SiteObj, ItemObj: TJSONObject;
  Data: TJSONData;
  Arr: TJSONArray;
  I: Integer;
  Item: TZStudioItem;
begin
  while FItems.Count > 0 do
  begin
    TZStudioItem(FItems[0]).Free;
    FItems.Delete(0);
  end;
  if not (Root is TJSONObject) then
    raise Exception.Create('目录 JSON 根节点必须是对象');
  Obj := TJSONObject(Root);
  FVersion := JsonString(Obj, 'version');
  FUpdated := JsonString(Obj, 'updated');
  Data := Obj.Find('site');
  if (Data <> nil) and (Data is TJSONObject) then
  begin
    SiteObj := TJSONObject(Data);
    FSiteName := JsonString(SiteObj, 'name');
    FSiteUrl := JsonString(SiteObj, 'url');
    FTagline := JsonString(SiteObj, 'tagline');
    FDescription := JsonString(SiteObj, 'description');
  end;
  Data := Obj.Find('items');
  if (Data = nil) or not (Data is TJSONArray) then
    raise Exception.Create('目录 JSON 缺少 items 数组');
  Arr := TJSONArray(Data);
  for I := 0 to Arr.Count - 1 do
  begin
    if not (Arr.Items[I] is TJSONObject) then
      Continue;
    ItemObj := TJSONObject(Arr.Items[I]);
    Item := TZStudioItem.Create;
    Item.Id := JsonString(ItemObj, 'id');
    Item.Slug := JsonString(ItemObj, 'slug');
    if Item.Slug = '' then
      Item.Slug := Item.Id;
    Item.Domain := LowerCase(JsonString(ItemObj, 'domain'));
    Item.DomainName := JsonString(ItemObj, 'domain_name');
    Item.Title := JsonString(ItemObj, 'title');
    Item.Product := JsonString(ItemObj, 'product');
    Item.Subtitle := JsonString(ItemObj, 'subtitle');
    Item.Problem := JsonString(ItemObj, 'problem');
    Item.InputOutput := JsonString(ItemObj, 'input_output');
    Item.ImagePath := JsonString(ItemObj, 'image');
    Item.ImageAlt := JsonString(ItemObj, 'image_alt');
    Item.Repo := JsonString(ItemObj, 'repo');
    Item.DetailPath := JsonString(ItemObj, 'detail_path');
    Item.Dependencies := JsonString(ItemObj, 'dependencies');
    Item.Status := JsonString(ItemObj, 'status');
    Item.StatusNote := JsonString(ItemObj, 'status_note');
    Item.ClickPath := JsonString(ItemObj, 'click_path');
    Item.LocalExe := JsonString(ItemObj, 'local_exe');
    Item.RequiresLocalService := JsonBool(ItemObj, 'requires_local_service', False);
    ReadStringArray(ItemObj, 'scenarios', Item.FScenarios);
    ReadStringArray(ItemObj, 'keywords', Item.FKeywords);
    FItems.Add(Item);
  end;
end;

function TZStudioCatalog.Count: Integer;
begin
  Result := FItems.Count;
end;

function TZStudioCatalog.ItemAt(Index: Integer): TZStudioItem;
begin
  if (Index < 0) or (Index >= FItems.Count) then
    Result := nil
  else
    Result := TZStudioItem(FItems[Index]);
end;

function TZStudioCatalog.FindByKey(const Key: string): Integer;
var
  Norm: string;
  I: Integer;
  Item: TZStudioItem;
begin
  Result := -1;
  Norm := LowerCase(StringReplace(Trim(Key), '_', '-', [rfReplaceAll]));
  for I := 0 to FItems.Count - 1 do
  begin
    Item := TZStudioItem(FItems[I]);
    if (LowerCase(Item.Id) = Norm) or (LowerCase(Item.Slug) = Norm) then
    begin
      Result := I;
      Exit;
    end;
  end;
end;

end.