program zstudio;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms,
  SysUtils, Classes,
  fpjson,
  ZStudio.Config, ZStudio.Catalog, ZStudio.Util, ZStudio.Main;

const
  ZSTUDIO_VERSION = '1.0.0';

procedure PrintUsage;
begin
  WriteLn('Z-Studio 1.0.0 - Z 系能力主入口（GitHub 入口版）');
  WriteLn('');
  WriteLn('Usage:');
  WriteLn('  ZStudio.exe                         启动图形界面');
  WriteLn('  ZStudio.exe --check [--out=FILE]    检查目录、截图与 6 个 Demo 路径');
  WriteLn('  ZStudio.exe --list  [--out=FILE]    列出目录条目（JSON）');
  WriteLn('  ZStudio.exe --launch <key>          启动指定 Demo');
  WriteLn('  ZStudio.exe --smoke [--shot-dir=DIR] [--out=FILE]');
  WriteLn('                                      自动冒烟：搜索、分类、详情与截图');
  WriteLn('  ZStudio.exe --demo-root=<dir>       临时覆盖本机 Demo 根目录');
  WriteLn('  ZStudio.exe --catalog=<file>        临时指定 catalog.json');
  WriteLn('  ZStudio.exe --version               显示版本');
end;

procedure EmitJson(Obj: TJSONObject; const OutFile: string);
var
  Text: string;
begin
  Text := U8ToStr(Obj.AsJSON);
  if Trim(OutFile) <> '' then
    WriteRawTextFile(OutFile, Text);
  try
    WriteLn(Text);
  except
  end;
end;

procedure EmitError(const Command, ErrorCode, ErrorMessage: string; const OutFile: string);
var
  Obj: TJSONObject;
begin
  Obj := TJSONObject.Create;
  try
    Obj.Add('ok', False);
    Obj.Add('command', StrToU8(Command));
    Obj.Add('error', StrToU8(ErrorCode));
    if ErrorMessage <> '' then
      Obj.Add('message', StrToU8(ErrorMessage));
    EmitJson(Obj, OutFile);
  finally
    Obj.Free;
  end;
end;

function ParseCommandLine: Integer;
var
  I: Integer;
  Arg, Value: string;
  Modes: Integer;
begin
  Result := 0;
  ResetOptions(GOptions);
  Modes := 0;
  I := 1;
  while I <= ParamCount do
  begin
    Arg := ParamStr(I);
    if Arg = '--help' then
    begin
      PrintUsage;
      Exit(0);
    end
    else if Arg = '--version' then
    begin
      WriteLn('Z-Studio ' + ZSTUDIO_VERSION);
      Exit(0);
    end
    else if Arg = '--check' then
    begin
      GOptions.Check := True;
      Inc(Modes);
    end
    else if Arg = '--list' then
    begin
      GOptions.ListMode := True;
      Inc(Modes);
    end
    else if Arg = '--smoke' then
    begin
      GOptions.Smoke := True;
      Inc(Modes);
    end
    else if Arg = '--launch' then
    begin
      GOptions.Launch := True;
      Inc(Modes);
      if (I < ParamCount) and (Copy(ParamStr(I + 1), 1, 2) <> '--') then
      begin
        Inc(I);
        GOptions.LaunchKey := ParamStr(I);
      end
      else
      begin
        EmitError('launch', 'argument_missing', '--launch requires a demo key', GOptions.OutFile);
        Exit(2);
      end;
    end
    else if Copy(Arg, 1, 9) = '--launch=' then
    begin
      GOptions.Launch := True;
      Inc(Modes);
      GOptions.LaunchKey := Copy(Arg, 10, MaxInt);
    end
    else if Copy(Arg, 1, 12) = '--demo-root=' then
      GOptions.DemoRootOverride := Copy(Arg, 13, MaxInt)
    else if Copy(Arg, 1, 10) = '--catalog=' then
      GOptions.CatalogOverride := Copy(Arg, 11, MaxInt)
    else if Copy(Arg, 1, 6) = '--out=' then
      GOptions.OutFile := Copy(Arg, 7, MaxInt)
    else if Copy(Arg, 1, 11) = '--shot-dir=' then
      GOptions.ShotDir := Copy(Arg, 12, MaxInt)
    else if Arg = '--demo-root' then
    begin
      if (I < ParamCount) and (Copy(ParamStr(I + 1), 1, 2) <> '--') then
      begin
        Inc(I);
        GOptions.DemoRootOverride := ParamStr(I);
      end
      else
      begin
        WriteLn('error: --demo-root requires a directory');
        Exit(2);
      end;
    end
    else if Arg = '--out' then
    begin
      if (I < ParamCount) and (Copy(ParamStr(I + 1), 1, 2) <> '--') then
      begin
        Inc(I);
        GOptions.OutFile := ParamStr(I);
      end
      else
      begin
        WriteLn('error: --out requires a file');
        Exit(2);
      end;
    end
    else if Arg = '--shot-dir' then
    begin
      if (I < ParamCount) and (Copy(ParamStr(I + 1), 1, 2) <> '--') then
      begin
        Inc(I);
        GOptions.ShotDir := ParamStr(I);
      end
      else
      begin
        WriteLn('error: --shot-dir requires a directory');
        Exit(2);
      end;
    end
    else
    begin
      WriteLn('error: unknown option: ' + Arg);
      Exit(2);
    end;
    Inc(I);
  end;
  if Modes > 1 then
  begin
    WriteLn('error: choose only one of --check, --list, --launch, --smoke');
    Exit(2);
  end;
end;

function CatalogHasImages(const Catalog: TZStudioCatalog; const CatalogFile: string): Integer;
var
  I: Integer;
  Path: string;
begin
  Result := 0;
  for I := 0 to Catalog.Count - 1 do
  begin
    Path := AssetPathFor(CatalogFile, Catalog.ItemAt(I).ImagePath);
    if (Path <> '') and FileExists(Path) then
      Inc(Result);
  end;
end;

function RunCheck: Integer;
var
  Catalog: TZStudioCatalog;
  CatalogFile, DemoRoot, ExePath: string;
  Obj, ItemObj: TJSONObject;
  Items: TJSONArray;
  I, ReadyCount, ImageCount, ServiceCount: Integer;
  ExeOk, ImgOk, Ok: Boolean;
  Item: TZStudioItem;
begin
  Catalog := TZStudioCatalog.Create;
  try
    CatalogFile := FindCatalogFile(GOptions.CatalogOverride);
    try
      Catalog.LoadFromFile(CatalogFile);
    except
      on E: Exception do
      begin
        EmitError('check', 'catalog_load_failed', E.Message, GOptions.OutFile);
        Exit(1);
      end;
    end;
    DemoRoot := ResolveDemoRoot(GOptions.DemoRootOverride);
    Obj := TJSONObject.Create;
    try
      Items := TJSONArray.Create;
      ReadyCount := 0;
      ImageCount := 0;
      ServiceCount := 0;
      for I := 0 to Catalog.Count - 1 do
      begin
        Item := Catalog.ItemAt(I);
        ExePath := ExePathFor(DemoRoot, Item.LocalExe);
        ExeOk := (ExePath <> '') and FileExists(ExePath);
        ImgOk := (AssetPathFor(CatalogFile, Item.ImagePath) <> '') and
          FileExists(AssetPathFor(CatalogFile, Item.ImagePath));
        if ExeOk then
          Inc(ReadyCount);
        if ImgOk then
          Inc(ImageCount);
        if Item.RequiresLocalService then
          Inc(ServiceCount);
        ItemObj := TJSONObject.Create;
        ItemObj.Add('id', StrToU8(Item.Id));
        ItemObj.Add('product', StrToU8(Item.Product));
        ItemObj.Add('domain', StrToU8(Item.Domain));
        ItemObj.Add('exe_exists', ExeOk);
        ItemObj.Add('image_exists', ImgOk);
        ItemObj.Add('requires_local_service', Item.RequiresLocalService);
        ItemObj.Add('ready', ExeOk and ImgOk);
        Items.Add(ItemObj);
      end;
      Ok := (Catalog.Count > 0) and (ReadyCount = Catalog.Count) and (ImageCount = Catalog.Count);
      Obj.Add('ok', Ok);
      Obj.Add('command', 'check');
      Obj.Add('catalog_version', StrToU8(Catalog.Version));
      Obj.Add('demo_root_configured', Trim(DemoRoot) <> '');
      Obj.Add('count', Catalog.Count);
      Obj.Add('ready_count', ReadyCount);
      Obj.Add('image_count', ImageCount);
      Obj.Add('requires_local_service_count', ServiceCount);
      Obj.Add('items', Items);
      EmitJson(Obj, GOptions.OutFile);
    finally
      Obj.Free;
    end;
    if Ok then
      Result := 0
    else
      Result := 1;
  finally
    Catalog.Free;
  end;
end;

function RunList: Integer;
var
  Catalog: TZStudioCatalog;
  CatalogFile, DemoRoot, ExePath: string;
  Obj, ItemObj: TJSONObject;
  Items: TJSONArray;
  I: Integer;
  Item: TZStudioItem;
  ExeOk, ImgOk: Boolean;
begin
  Catalog := TZStudioCatalog.Create;
  try
    CatalogFile := FindCatalogFile(GOptions.CatalogOverride);
    try
      Catalog.LoadFromFile(CatalogFile);
    except
      on E: Exception do
      begin
        EmitError('list', 'catalog_load_failed', E.Message, GOptions.OutFile);
        Exit(1);
      end;
    end;
    DemoRoot := ResolveDemoRoot(GOptions.DemoRootOverride);
    Obj := TJSONObject.Create;
    try
      Items := TJSONArray.Create;
      for I := 0 to Catalog.Count - 1 do
      begin
        Item := Catalog.ItemAt(I);
        ExePath := ExePathFor(DemoRoot, Item.LocalExe);
        ExeOk := (ExePath <> '') and FileExists(ExePath);
        ImgOk := (AssetPathFor(CatalogFile, Item.ImagePath) <> '') and
          FileExists(AssetPathFor(CatalogFile, Item.ImagePath));
        ItemObj := TJSONObject.Create;
        ItemObj.Add('id', StrToU8(Item.Id));
        ItemObj.Add('title', StrToU8(Item.Title));
        ItemObj.Add('product', StrToU8(Item.Product));
        ItemObj.Add('domain', StrToU8(Item.Domain));
        ItemObj.Add('domain_name', StrToU8(Item.DomainName));
        ItemObj.Add('status', StrToU8(Item.Status));
        ItemObj.Add('requires_local_service', Item.RequiresLocalService);
        ItemObj.Add('repo', StrToU8(Item.Repo));
        ItemObj.Add('exe_exists', ExeOk);
        ItemObj.Add('image_exists', ImgOk);
        Items.Add(ItemObj);
      end;
      Obj.Add('ok', True);
      Obj.Add('command', 'list');
      Obj.Add('count', Catalog.Count);
      Obj.Add('items', Items);
      EmitJson(Obj, GOptions.OutFile);
    finally
      Obj.Free;
    end;
    Result := 0;
  finally
    Catalog.Free;
  end;
end;

function RunLaunch: Integer;
var
  Catalog: TZStudioCatalog;
  CatalogFile, DemoRoot, ExePath, ErrMsg: string;
  Idx, PID: Integer;
  Item: TZStudioItem;
  Obj: TJSONObject;
  Ok: Boolean;
begin
  Catalog := TZStudioCatalog.Create;
  try
    CatalogFile := FindCatalogFile(GOptions.CatalogOverride);
    try
      Catalog.LoadFromFile(CatalogFile);
    except
      on E: Exception do
      begin
        EmitError('launch', 'catalog_load_failed', E.Message, GOptions.OutFile);
        Exit(1);
      end;
    end;
    Idx := Catalog.FindByKey(GOptions.LaunchKey);
    if Idx < 0 then
    begin
      EmitError('launch', 'unknown_demo_key', 'unknown key: ' + GOptions.LaunchKey, GOptions.OutFile);
      Exit(2);
    end;
    Item := Catalog.ItemAt(Idx);
    DemoRoot := ResolveDemoRoot(GOptions.DemoRootOverride);
    ExePath := ExePathFor(DemoRoot, Item.LocalExe);
    if (ExePath = '') or (not FileExists(ExePath)) then
    begin
      EmitError('launch', 'exe_missing', 'demo executable not found for key: ' + Item.Id, GOptions.OutFile);
      Exit(2);
    end;
    Ok := LaunchProcess(ExePath, PID, ErrMsg);
    Obj := TJSONObject.Create;
    try
      Obj.Add('ok', Ok);
      Obj.Add('command', 'launch');
      Obj.Add('key', StrToU8(Item.Id));
      Obj.Add('product', StrToU8(Item.Product));
      Obj.Add('requires_local_service', Item.RequiresLocalService);
      if Ok then
        Obj.Add('pid', PID)
      else
      begin
        Obj.Add('error', 'launch_failed');
        Obj.Add('message', StrToU8(ErrMsg));
      end;
      EmitJson(Obj, GOptions.OutFile);
    finally
      Obj.Free;
    end;
    if Ok then
      Result := 0
    else
      Result := 1;
  finally
    Catalog.Free;
  end;
end;

function ValidateBeforeSmoke: Boolean;
var
  Catalog: TZStudioCatalog;
  CatalogFile: string;
begin
  Result := False;
  CatalogFile := FindCatalogFile(GOptions.CatalogOverride);
  Catalog := TZStudioCatalog.Create;
  try
    try
      Catalog.LoadFromFile(CatalogFile);
    except
      on E: Exception do
      begin
        EmitError('smoke', 'catalog_load_failed', E.Message, GOptions.OutFile);
        Exit(False);
      end;
    end;
    if Catalog.Count <= 0 then
    begin
      EmitError('smoke', 'catalog_empty', 'catalog has no items', GOptions.OutFile);
      Exit(False);
    end;
    Result := True;
  finally
    Catalog.Free;
  end;
end;

var
  ParseResult: Integer;
begin
  ParseResult := ParseCommandLine;
  if ParseResult <> 0 then
    Halt(ParseResult);

  if GOptions.Check then
    Halt(RunCheck);
  if GOptions.ListMode then
    Halt(RunList);
  if GOptions.Launch then
    Halt(RunLaunch);
  if GOptions.Smoke then
  begin
    if not ValidateBeforeSmoke then
      Halt(1);
  end;

  RequireDerivedFormResource := True;
  Application.Scaled := False;
  Application.Initialize;
  Application.Title := 'Z-Studio';
  Application.CreateForm(TZStudioMainForm, frmMain);
  Application.Run;
  if GOptions.Smoke and frmMain.SmokeFinished then
    Halt(frmMain.SmokeExitCode);
end.