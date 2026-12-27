unit ZToolBox.Main;

{ Z-Studio Tools Collection launcher (ZToolBox).
  Single unified entry for all Z-series finished tools. Uses the exact
  Z-Studio 2.15 Flux Workbench theme tokens and LCL UI kit. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  ComCtrls, Buttons, Windows, ShellApi, WinSock2, Process,
  fpjson, jsonparser,
  ZStudio.Theme, ZStudio.UiKit, ZToolBox.Grid;

type
  TZProcessEntry32W = record
    dwSize: DWORD;
    cntUsage: DWORD;
    th32ProcessID: DWORD;
    th32DefaultHeapID: ULONG_PTR;
    th32ModuleID: DWORD;
    cntThreads: DWORD;
    th32ParentProcessID: DWORD;
    pcPriClassBase: LONG;
    dwFlags: DWORD;
    szExeFile: array[0..MAX_PATH - 1] of WideChar;
  end;

const
  TH32CS_SNAPPROCESS = $00000002;

function CreateToolhelp32Snapshot(dwFlags, th32ProcessID: DWORD): THandle; stdcall; external 'kernel32.dll';
function Process32FirstW(hSnapshot: THandle; var lppe: TZProcessEntry32W): BOOL; stdcall; external 'kernel32.dll';
function Process32NextW(hSnapshot: THandle; var lppe: TZProcessEntry32W): BOOL; stdcall; external 'kernel32.dll';

type
  TZToolBoxForm = class(TForm)
    Header: TZDialogHeader;
    CardSide: TZCardPanel;
    LblEditionCaption: TLabel;
    LblEdition: TLabel;
    LblSummary: TLabel;
    LblHint: TLabel;
    BtnRefresh: TZFlatButton;
    BtnTheme: TZFlatButton;
    BtnUpdateCenter: TZFlatButton;
    CardToolbar: TZCardPanel;
    BtnImageChain: TZFlatButton;
    BtnAgentChain: TZFlatButton;
    BtnAllStart: TZFlatButton;
    LblToolbarHint: TLabel;
    ToolGrid: TZToolGrid;
    CardDetail: TZCardPanel;
    LblToolName: TLabel;
    LblToolMeta: TLabel;
    LblRoleCaption: TLabel;
    MemoRole: TMemo;
    LblPathCaption: TLabel;
    MemoPath: TMemo;
    LblDepsCaption: TLabel;
    MemoDeps: TMemo;
    BtnLaunch: TZFlatButton;
    BtnStop: TZFlatButton;
    BtnInstall: TZFlatButton;
    BtnOpenDir: TZFlatButton;
    StatusBar: TPanel;
    LblStatus: TLabel;
    Timer: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure GridSelect(Sender: TObject);
    procedure GridActivate(Sender: TObject);
    procedure BtnRefreshClick(Sender: TObject);
    procedure BtnThemeClick(Sender: TObject);
    procedure BtnUpdateCenterClick(Sender: TObject);
    procedure BtnImageChainClick(Sender: TObject);
    procedure BtnAgentChainClick(Sender: TObject);
    procedure BtnAllStartClick(Sender: TObject);
    procedure BtnLaunchClick(Sender: TObject);
    procedure BtnStopClick(Sender: TObject);
    procedure BtnInstallClick(Sender: TObject);
    procedure BtnOpenDirClick(Sender: TObject);
    procedure TimerTimer(Sender: TObject);
  private
    FItems: TList;
    FCatalogPath: string;
    FSuiteDir: string;
    FEdition: string;
    FLight: Boolean;
    FLastSummary: string;
    function ExpandPath(const P: string): string;
    function FindCatalog: string;
    procedure LoadCatalog;
    procedure ClearItems;
    procedure UpdateStatuses(ForceSelect: Boolean);
    procedure RefreshSummary;
    procedure UpdateDetail;
    function SelectedItem: TZToolItem;
    function FindItem(const AId: string): TZToolItem;
    function IsActive(AItem: TZToolItem): Boolean;
    function ProcessExists(const ExeName: string): Boolean;
    function PortOpen(const Host: string; APort: Integer): Boolean;
    function DownloadUrlFor(AItem: TZToolItem): string;
    procedure ApplyTheme;
    procedure SetStatus(const S: string);
    procedure StartTool(AItem: TZToolItem; Depth: Integer; out Note: string);
    function LaunchProcess(AItem: TZToolItem): Boolean;
    procedure OpenUrl(const Url: string);
    procedure StopTool(AItem: TZToolItem);
  end;

var
  ZToolBoxForm: TZToolBoxForm;

implementation

{$R *.lfm}

function JStr(O: TJSONObject; const Key, Def: string): string;
var
  D: TJSONData;
begin
  Result := Def;
  if O = nil then
    Exit;
  D := O.Find(Key);
  if (D <> nil) and not (D is TJSONNull) then
    Result := D.AsString;
end;

function EnvStr(const Name: string): string;
var
  Buf: array[0..4095] of AnsiChar;
  N: DWORD;
begin
  N := Windows.GetEnvironmentVariable(PChar(Name), @Buf[0], SizeOf(Buf));
  if N >= SizeOf(Buf) then
    N := SizeOf(Buf) - 1;
  SetString(Result, @Buf[0], N);
end;

procedure DbgLog(const Text: string);
var
  P: string;
  SL: TStringList;
begin
  try
    ForceDirectories(ExtractFileDir(ParamStr(0)) + '\Temp');
    P := ExtractFileDir(ParamStr(0)) + '\Temp\ztoolbox.debug.log';
    SL := TStringList.Create;
    try
      if FileExists(P) then
        SL.LoadFromFile(P);
      SL.Add(Text);
      SL.SaveToFile(P);
    finally
      SL.Free;
    end;
  except
  end;
end;

function JInt(O: TJSONObject; const Key: string; Def: Integer): Integer;
var
  D: TJSONData;
begin
  Result := Def;
  if O = nil then
    Exit;
  D := O.Find(Key);
  if (D <> nil) and not (D is TJSONNull) then
    Result := D.AsInteger;
end;

procedure TZToolBoxForm.FormCreate(Sender: TObject);
var
  I: Integer;
  SL: TStringList;
begin
  FItems := TList.Create;
  FSuiteDir := ExtractFileDir(ParamStr(0));
  FEdition := 'cpu';
  for I := 1 to ParamCount do
  begin
    if Pos('--edition=', LowerCase(ParamStr(I))) = 1 then
      FEdition := LowerCase(Copy(ParamStr(I), 11, MaxInt));
  end;
  if FileExists(FSuiteDir + '\edition.txt') then
  begin
    SL := TStringList.Create;
    try
      SL.LoadFromFile(FSuiteDir + '\edition.txt');
      if SL.Count > 0 then
        FEdition := LowerCase(Trim(SL[0]));
    finally
      SL.Free;
    end;
  end;
  if FEdition = '' then
    FEdition := 'cpu';
  FLight := False;
  ToolGrid.OnSelect := @GridSelect;
  ToolGrid.OnActivate := @GridActivate;
  LoadCatalog;
  ApplyTheme;
  UpdateStatuses(False);
  if FItems.Count > 0 then
    ToolGrid.SetSelected(0, True);
  UpdateDetail;
  Timer.Interval := 1500;
  Timer.Enabled := True;
  SetStatus('就绪：' + IntToStr(FItems.Count) + ' 个工具 · ' + UpperCase(FEdition) + ' 版本');
end;

procedure TZToolBoxForm.FormShow(Sender: TObject);
begin
  ApplyTheme;
  ToolGrid.Invalidate;
end;

procedure TZToolBoxForm.FormDestroy(Sender: TObject);
begin
  ClearItems;
  FItems.Free;
end;

function TZToolBoxForm.ExpandPath(const P: string): string;
var
  S: string;
begin
  S := P;
  S := StringReplace(S, '{suite}', FSuiteDir, [rfReplaceAll, rfIgnoreCase]);
  S := StringReplace(S, '{localappdata}', EnvStr('LOCALAPPDATA'), [rfReplaceAll, rfIgnoreCase]);
  S := StringReplace(S, '{autopf}', EnvStr('ProgramFiles'), [rfReplaceAll, rfIgnoreCase]);
  S := StringReplace(S, '%LOCALAPPDATA%', EnvStr('LOCALAPPDATA'), [rfReplaceAll, rfIgnoreCase]);
  Result := S;
end;

function TZToolBoxForm.FindCatalog: string;
var
  Candidates: array[0..5] of string;
  I: string;
begin
  Candidates[0] := FSuiteDir + '\tools_catalog.json';
  Candidates[1] := FSuiteDir + '\manifest\tools_catalog.json';
  Candidates[2] := FSuiteDir + '\..\manifest\tools_catalog.json';
  Candidates[3] := FSuiteDir + '\..\..\manifest\tools_catalog.json';
  Candidates[4] := FSuiteDir + '\..\..\suite\manifest\tools_catalog.json';
  Candidates[5] := GetCurrentDir + '\manifest\tools_catalog.json';
  Result := '';
  for I in Candidates do
    if FileExists(I) then
      Exit(I);
end;

procedure TZToolBoxForm.ClearItems;
var
  I: Integer;
begin
  if FItems = nil then
    Exit;
  for I := 0 to FItems.Count - 1 do
    TZToolItem(FItems[I]).Free;
  FItems.Clear;
end;

procedure TZToolBoxForm.LoadCatalog;
var
  Data: TJSONData;
  Root, TObj, DObj: TJSONObject;
  Arr, PA, PrA, DepA: TJSONArray;
  I, J: Integer;
  Item: TZToolItem;
  P, FirstPath: string;
  Found: Boolean;
  FS: TFileStream;
begin
  ClearItems;
  FCatalogPath := FindCatalog;
  DbgLog('catalog path=[' + FCatalogPath + '] suite=[' + FSuiteDir + ']');
  if FCatalogPath = '' then
  begin
    SetStatus('未找到 tools_catalog.json，请检查安装是否完整。');
    Exit;
  end;
  try
    Data := nil;
  FS := TFileStream.Create(FCatalogPath, fmOpenRead or fmShareDenyNone);
  try
    Data := GetJSON(FS);
  finally
    FS.Free;
  end;
  except
    on E: Exception do
    begin
      DbgLog('getjson error: ' + E.Message);
      SetStatus('读取工具清单失败：' + E.Message);
      Exit;
    end;
  end;
  try
    DbgLog('data class=' + Data.ClassName);
    if not (Data is TJSONObject) then
      Exit;
    Root := TJSONObject(Data);
    Arr := Root.Find('tools') as TJSONArray;
    DbgLog('root count=' + IntToStr(Root.Count) + ' arr=' + IntToStr(Ord(Arr <> nil)));
    if Arr = nil then
      Exit;
    DbgLog('tools count=' + IntToStr(Arr.Count));
    for I := 0 to Arr.Count - 1 do
    begin
      if not (Arr.Items[I] is TJSONObject) then
        Continue;
      TObj := TJSONObject(Arr.Items[I]);
      Item := TZToolItem.Create;
      Item.Id := JStr(TObj, 'id', '');
      Item.Name := JStr(TObj, 'name', Item.Id);
      Item.Version := JStr(TObj, 'version', '0.0.0');
      Item.Category := JStr(TObj, 'category', '工具');
      Item.Role := JStr(TObj, 'role', '');
      Item.Glyph := JStr(TObj, 'glyph', 'grid');
      Item.Args := JStr(TObj, 'args', '');
      Item.Port := JInt(TObj, 'port', 0);

      FirstPath := '';
      Found := False;
      PA := TObj.Find('paths') as TJSONArray;
      if PA <> nil then
      begin
        for J := 0 to PA.Count - 1 do
        begin
          P := ExpandPath(PA.Strings[J]);
          if FirstPath = '' then
            FirstPath := P;
          if FileExists(P) then
          begin
            Item.ExePath := P;
            Found := True;
            Break;
          end;
        end;
      end;
      if not Found then
        Item.ExePath := FirstPath;
      Item.Installed := Found;

      if TObj.Find('workdir') <> nil then
        Item.WorkDir := ExpandPath(JStr(TObj, 'workdir', ''))
      else
        Item.WorkDir := ExtractFileDir(Item.ExePath);
      DepA := TObj.Find('workdirs') as TJSONArray;
      if DepA <> nil then
      begin
        Item.WorkDir := '';
        for J := 0 to DepA.Count - 1 do
        begin
          P := ExpandPath(DepA.Strings[J]);
          if DirectoryExists(P) then
          begin
            Item.WorkDir := P;
            Break;
          end;
        end;
      end;
      if (Item.WorkDir = '') or not DirectoryExists(Item.WorkDir) then
        Item.WorkDir := ExtractFileDir(Item.ExePath);

      PrA := TObj.Find('processes') as TJSONArray;
      if PrA <> nil then
        for J := 0 to PrA.Count - 1 do
          Item.Processes.Add(PrA.Strings[J]);

      DepA := TObj.Find('deps') as TJSONArray;
      if DepA <> nil then
        for J := 0 to DepA.Count - 1 do
          Item.Deps.Add(DepA.Strings[J]);

      DObj := TObj.Find('download') as TJSONObject;
      if DObj <> nil then
      begin
        Item.DownloadKind := JStr(DObj, 'kind', 'zip');
        Item.DownloadUrl := JStr(DObj, 'url', '');
        Item.DownloadCpu := JStr(DObj, 'cpu', '');
        Item.DownloadCuda := JStr(DObj, 'cuda', '');
      end;

      FItems.Add(Item);
    end;
  finally
    Data.Free;
  end;
  ToolGrid.SetItems(FItems);
end;

function TZToolBoxForm.ProcessExists(const ExeName: string): Boolean;
var
  Snap: THandle;
  PE: TZProcessEntry32W;
  Target: string;
begin
  Result := False;
  if Trim(ExeName) = '' then
    Exit;
  Target := LowerCase(Trim(ExeName));
  Snap := CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
  if Snap = INVALID_HANDLE_VALUE then
    Exit;
  try
    PE.dwSize := SizeOf(PE);
    if Process32FirstW(Snap, PE) then
    begin
      repeat
        if LowerCase(UTF8Encode(WideString(PWideChar(@PE.szExeFile[0])))) = Target then
          Exit(True);
      until not Process32NextW(Snap, PE);
    end;
  finally
    CloseHandle(Snap);
  end;
end;

function TZToolBoxForm.PortOpen(const Host: string; APort: Integer): Boolean;
var
  WSA: TWSAData;
  S: TSocket;
  Addr: TSockAddr;
  NB: u_long;
  FD: TFDSet;
  TV: TTimeVal;
begin
  Result := False;
  if APort <= 0 then
    Exit;
  if WSAStartup($0202, WSA) <> 0 then
    Exit;
  try
    S := socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
    if S = INVALID_SOCKET then
      Exit;
    try
      FillChar(Addr, SizeOf(Addr), 0);
      Addr.sin_family := AF_INET;
      Addr.sin_port := htons(APort);
      Addr.sin_addr.s_addr := inet_addr(PChar(Host));
      NB := 1;
      ioctlsocket(S, FIONBIO, NB);
      if connect(S, @Addr, SizeOf(Addr)) = 0 then
        Exit(True);
      if WSAGetLastError <> WSAEWOULDBLOCK then
        Exit(False);
      FD_ZERO(FD);
      FD_SET(S, FD);
      TV.tv_sec := 0;
      TV.tv_usec := 60000;
      try
        Result := select(0, nil, @FD, nil, @TV) > 0;
      except
        Result := False;
      end;
    finally
      closesocket(S);
    end;
  finally
    WSACleanup;
  end;
end;

function TZToolBoxForm.IsActive(AItem: TZToolItem): Boolean;
var
  I: Integer;
begin
  Result := False;
  if (AItem = nil) or (not AItem.Installed) then
    Exit;
  if AItem.Port > 0 then
    Result := PortOpen('127.0.0.1', AItem.Port);
  if not Result then
    for I := 0 to AItem.Processes.Count - 1 do
      if ProcessExists(AItem.Processes[I]) then
        Exit(True);
end;

procedure TZToolBoxForm.UpdateStatuses(ForceSelect: Boolean);
var
  I, Act, Ready, Missing: Integer;
  Item: TZToolItem;
  St: TZToolState;
  AnyChanged: Boolean;
begin
  Act := 0;
  Ready := 0;
  Missing := 0;
  AnyChanged := False;
  for I := 0 to FItems.Count - 1 do
  begin
    Item := TZToolItem(FItems[I]);
    if not Item.Installed then
      St := ztsMissing
    else if IsActive(Item) then
      St := ztsActive
    else
      St := ztsReady;
    if St <> Item.State then
    begin
      Item.State := St;
      AnyChanged := True;
    end;
    case St of
      ztsActive: Inc(Act);
      ztsReady: Inc(Ready);
      ztsMissing: Inc(Missing);
    end;
  end;
  if AnyChanged or ForceSelect then
  begin
    ToolGrid.Refresh;
    UpdateDetail;
  end;
  FLastSummary := Format('%d 个工具 · %d 已激活 · %d 已安装 · %d 未安装', [FItems.Count, Act, Ready, Missing]);
  LblSummary.Caption := FLastSummary;
  LblEdition.Caption := UpperCase(FEdition);
end;

procedure TZToolBoxForm.RefreshSummary;
begin
  if FLastSummary <> '' then
    LblSummary.Caption := FLastSummary;
end;

function TZToolBoxForm.SelectedItem: TZToolItem;
var
  I: Integer;
begin
  I := ToolGrid.SelectedIndex;
  if (I >= 0) and (I < FItems.Count) then
    Result := TZToolItem(FItems[I])
  else
    Result := nil;
end;

function TZToolBoxForm.FindItem(const AId: string): TZToolItem;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to FItems.Count - 1 do
    if SameText(TZToolItem(FItems[I]).Id, AId) then
      Exit(TZToolItem(FItems[I]));
end;

function TZToolBoxForm.DownloadUrlFor(AItem: TZToolItem): string;
begin
  Result := AItem.DownloadUrl;
  if SameText(FEdition, 'cuda') and (AItem.DownloadCuda <> '') then
    Result := AItem.DownloadCuda
  else if (AItem.DownloadCpu <> '') and (AItem.DownloadUrl = '') then
    Result := AItem.DownloadCpu;
end;

procedure TZToolBoxForm.UpdateDetail;
var
  Item, Dep: TZToolItem;
  I: Integer;
  S: string;
begin
  Item := SelectedItem;
  if Item = nil then
  begin
    LblToolName.Caption := '请选择一个工具';
    LblToolMeta.Caption := '';
    MemoRole.Text := '从左侧工具卡片中选择一个工具，查看用途、状态与协作依赖。';
    MemoPath.Text := '';
    MemoDeps.Text := '';
    BtnLaunch.Enabled := False;
    BtnStop.Enabled := False;
    BtnInstall.Enabled := False;
    BtnOpenDir.Enabled := False;
    Exit;
  end;
  LblToolName.Caption := Item.Name;
  case Item.State of
    ztsActive: S := '已激活';
    ztsReady: S := '已安装 · 待启动';
  else
    S := '未安装';
  end;
  LblToolMeta.Caption := 'v' + Item.Version + ' · ' + Item.Category + ' · ' + S;
  MemoRole.Text := Item.Role;
  if Item.Installed then
  begin
    if Item.Args <> '' then
      MemoPath.Text := Item.ExePath + #13#10 + Item.Args
    else
      MemoPath.Text := Item.ExePath;
  end
  else
    MemoPath.Text := '尚未安装。点击「安装 / 下载」获取官方安装包。' + #13#10 + Item.ExePath;
  MemoDeps.Lines.BeginUpdate;
  try
    MemoDeps.Lines.Clear;
    if Item.Deps.Count = 0 then
      MemoDeps.Lines.Add('独立运行，无外部工具依赖')
    else
      for I := 0 to Item.Deps.Count - 1 do
      begin
        Dep := FindItem(Item.Deps[I]);
        if Dep = nil then
          MemoDeps.Lines.Add('○ ' + Item.Deps[I] + ' · 未登记')
        else if Dep.State = ztsActive then
          MemoDeps.Lines.Add('● ' + Dep.Name + ' · 已激活（可直接协作）')
        else if Dep.State = ztsReady then
          MemoDeps.Lines.Add('◐ ' + Dep.Name + ' · 已安装（启动时自动拉起）')
        else
          MemoDeps.Lines.Add('○ ' + Dep.Name + ' · 未安装（降级运行）');
      end;
  finally
    MemoDeps.Lines.EndUpdate;
  end;
  BtnLaunch.Enabled := Item.Installed and (Item.State <> ztsActive);
  BtnStop.Enabled := Item.Installed and (Item.State = ztsActive);
  BtnInstall.Enabled := not Item.Installed;
  BtnOpenDir.Enabled := Item.Installed;
end;

procedure TZToolBoxForm.ApplyTheme;
begin
  SetZTheme(not FLight);
  Self.Color := GZPalette.Bg;
  CardSide.Color := GZPalette.Bg;
  CardToolbar.Color := GZPalette.Bg;
  CardDetail.Color := GZPalette.Bg;
  StatusBar.Color := GZPalette.StatusBg;
  LblStatus.Font.Color := GZPalette.StatusText;
  LblEditionCaption.Font.Color := GZPalette.Muted;
  LblEdition.Font.Color := GZPalette.Accent;
  LblSummary.Font.Color := GZPalette.Muted;
  LblHint.Font.Color := GZPalette.Muted;
  LblToolName.Font.Color := GZPalette.Text;
  LblToolMeta.Font.Color := GZPalette.Muted;
  LblRoleCaption.Font.Color := GZPalette.Text;
  LblPathCaption.Font.Color := GZPalette.Text;
  LblDepsCaption.Font.Color := GZPalette.Text;
  LblToolbarHint.Font.Color := GZPalette.Muted;
  MemoRole.Color := GZPalette.SurfaceAlt;
  MemoRole.Font.Color := GZPalette.Text;
  MemoPath.Color := GZPalette.SurfaceAlt;
  MemoPath.Font.Color := GZPalette.Text;
  MemoDeps.Color := GZPalette.SurfaceAlt;
  MemoDeps.Font.Color := GZPalette.Text;
  BtnTheme.Caption := '切换亮色';
  if not FLight then
    BtnTheme.Caption := '切换亮色'
  else
    BtnTheme.Caption := '切换暗色';
  ZInvalidateTree(Self);
end;

procedure TZToolBoxForm.SetStatus(const S: string);
begin
  LblStatus.Caption := S;
end;

procedure TZToolBoxForm.GridSelect(Sender: TObject);
begin
  UpdateDetail;
end;

procedure TZToolBoxForm.GridActivate(Sender: TObject);
begin
  BtnLaunchClick(nil);
end;

procedure TZToolBoxForm.BtnRefreshClick(Sender: TObject);
begin
  LoadCatalog;
  UpdateStatuses(True);
  SetStatus('已重新探测工具安装与运行状态。');
end;

procedure TZToolBoxForm.BtnThemeClick(Sender: TObject);
begin
  FLight := not FLight;
  ApplyTheme;
  UpdateDetail;
end;

procedure TZToolBoxForm.OpenUrl(const Url: string);
begin
  if Url = '' then
  begin
    SetStatus('该工具尚未登记下载地址。');
    Exit;
  end;
  ShellExecute(Self.Handle, 'open', PChar(Url), nil, nil, SW_SHOWNORMAL);
end;

function TZToolBoxForm.LaunchProcess(AItem: TZToolItem): Boolean;
var
  P: TProcess;
  ArgsList: TStringList;
  I: Integer;
  Wd: string;
begin
  Result := False;
  try
    P := TProcess.Create(nil);
    try
      P.Executable := AItem.ExePath;
      if Trim(AItem.Args) <> '' then
      begin
        ArgsList := TStringList.Create;
        try
          ArgsList.Delimiter := ' ';
          ArgsList.StrictDelimiter := True;
          ArgsList.DelimitedText := AItem.Args;
          for I := 0 to ArgsList.Count - 1 do
            if ArgsList[I] <> '' then
              P.Parameters.Add(ArgsList[I]);
        finally
          ArgsList.Free;
        end;
      end;
      Wd := AItem.WorkDir;
      if (Wd = '') or not DirectoryExists(Wd) then
        Wd := ExtractFileDir(AItem.ExePath);
      if DirectoryExists(Wd) then
        P.CurrentDirectory := Wd;
      P.Options := [poNoConsole, poNewProcessGroup];
      P.Execute;
      Result := True;
    finally
      P.Free;
    end;
  except
    on E: Exception do
      SetStatus('启动失败：' + E.Message);
  end;
end;

procedure TZToolBoxForm.StartTool(AItem: TZToolItem; Depth: Integer; out Note: string);
var
  I: Integer;
  Dep: TZToolItem;
  SubNote: string;
  FontCli, SdApi: string;
  FontItem: TZToolItem;
begin
  Note := '';
  if (AItem = nil) or (Depth > 6) then
    Exit;
  if not AItem.Installed then
  begin
    Note := AItem.Name + ' 未安装，已跳过。';
    Exit;
  end;
  if IsActive(AItem) then
  begin
    AItem.State := ztsActive;
    Exit;
  end;
  for I := 0 to AItem.Deps.Count - 1 do
  begin
    Dep := FindItem(AItem.Deps[I]);
    if Dep = nil then
      Continue;
    if not Dep.Installed then
    begin
      if Note = '' then
        Note := '降级模式：未找到 ' + Dep.Name + '，' + AItem.Name + ' 仍可独立打开。';
      Continue;
    end;
    if not IsActive(Dep) then
    begin
      StartTool(Dep, Depth + 1, SubNote);
      if (SubNote <> '') and (Note = '') then
        Note := SubNote;
    end;
  end;

  { 把上游工具的实际路径注入环境变量，让下游无需人工配置即可协作。 }
  if AItem.Id = 'z-imlang' then
  begin
    FontItem := FindItem('z-fontstudio');
    if (FontItem <> nil) and FontItem.Installed then
    begin
      FontCli := ExtractFileDir(FontItem.ExePath) + '\zfontstudio-cli.exe';
      if FileExists(FontCli) then
        SetEnvironmentVariable('Z_FONTSTUDIO_CLI', PChar(FontCli));
    end;
    if FindItem('zsd-studio') <> nil then
      SetEnvironmentVariable('Z_SD_API_URL', PChar('http://127.0.0.1:8795'));
  end;
  if AItem.Id = 'zsearch-studio' then
    SetEnvironmentVariable('ZWIKI_URL', PChar('http://127.0.0.1:8790'));

  if LaunchProcess(AItem) then
  begin
    Sleep(300);
    AItem.State := ztsReady;
    if IsActive(AItem) then
      AItem.State := ztsActive;
    if Note = '' then
      SetStatus('已启动：' + AItem.Name)
    else
      SetStatus('已启动：' + AItem.Name + ' · ' + Note);
  end;
  UpdateStatuses(False);
end;

procedure TZToolBoxForm.BtnLaunchClick(Sender: TObject);
var
  Item: TZToolItem;
  Note: string;
begin
  Item := SelectedItem;
  if Item = nil then
    Exit;
  if not Item.Installed then
  begin
    BtnInstallClick(nil);
    Exit;
  end;
  StartTool(Item, 0, Note);
  UpdateStatuses(True);
end;

procedure TZToolBoxForm.StopTool(AItem: TZToolItem);
var
  Exe, Params: string;
  I: Integer;
begin
  if (AItem = nil) or (not AItem.Installed) then
    Exit;
  if AItem.Processes.Count = 0 then
  begin
    SetStatus(AItem.Name + ' 是本地服务，请在对应控制台停止它。');
    Exit;
  end;
  for I := 0 to AItem.Processes.Count - 1 do
  begin
    Exe := AItem.Processes[I];
    if ProcessExists(Exe) then
    begin
      Params := '/IM "' + Exe + '" /T /F';
      ShellExecute(Self.Handle, 'open', 'taskkill.exe', PChar(Params), nil, SW_HIDE);
    end;
  end;
  Sleep(250);
  UpdateStatuses(False);
  SetStatus('已请求停止：' + AItem.Name);
end;

procedure TZToolBoxForm.BtnStopClick(Sender: TObject);
begin
  StopTool(SelectedItem);
end;

procedure TZToolBoxForm.BtnInstallClick(Sender: TObject);
var
  Item: TZToolItem;
  Script, Params: string;
begin
  Item := SelectedItem;
  if Item = nil then
    Exit;
  Script := FSuiteDir + '\tools\fetch_tool.ps1';
  if FileExists(Script) then
  begin
    Params := '-NoProfile -ExecutionPolicy Bypass -File "' + Script + '" -Id ' + Item.Id +
      ' -Edition ' + FEdition + ' -Catalog "' + FCatalogPath + '"';
    ShellExecute(Self.Handle, 'open', 'powershell.exe', PChar(Params), nil, SW_SHOWNORMAL);
    SetStatus('已打开安装窗口：' + Item.Name + '，完成后请点击刷新。');
  end
  else
    OpenUrl(DownloadUrlFor(Item));
end;

procedure TZToolBoxForm.BtnOpenDirClick(Sender: TObject);
var
  Item: TZToolItem;
  Dir: string;
begin
  Item := SelectedItem;
  if (Item = nil) or not Item.Installed then
    Exit;
  Dir := ExtractFileDir(Item.ExePath);
  if DirectoryExists(Dir) then
    ShellExecute(Self.Handle, 'open', PChar(Dir), nil, nil, SW_SHOWNORMAL);
end;

procedure TZToolBoxForm.BtnUpdateCenterClick(Sender: TObject);
var
  Item: TZToolItem;
  Note: string;
begin
  Item := FindItem('z-updatecenter');
  if (Item <> nil) and Item.Installed then
  begin
    StartTool(Item, 0, Note);
    ToolGrid.SetSelected(FItems.IndexOf(Item), True);
  end
  else
    SetStatus('Z-UpdateCenter 尚未安装，可先在工具卡片中安装。');
end;

procedure TZToolBoxForm.BtnImageChainClick(Sender: TObject);
var
  Item: TZToolItem;
  Note: string;
begin
  { 图像生成链：zSD 后端 → FontStudio（字体）→ Z.ImLang Workbench }
  Item := FindItem('zsd-studio');
  if (Item <> nil) and Item.Installed then
    StartTool(Item, 0, Note);
  Item := FindItem('z-fontstudio');
  if (Item <> nil) and Item.Installed then
    StartTool(Item, 0, Note);
  Item := FindItem('z-imlang');
  if Item <> nil then
  begin
    if Item.Installed then
    begin
      StartTool(Item, 0, Note);
      ToolGrid.SetSelected(FItems.IndexOf(Item), True);
      if Pos('降级', Note) > 0 then
        SetStatus('图像链路已启动（降级模式）：ImLang 可独立编辑，但未检测到完整生成底座。')
      else
        SetStatus('图像链路已启动：zSD → Z.ImLang（FontStudio 字体协作已注入）。');
    end
    else
      SetStatus('图像链路：Z.ImLang 未安装，请先安装后重试。');
  end;
end;

procedure TZToolBoxForm.BtnAgentChainClick(Sender: TObject);
var
  Item: TZToolItem;
  Note: string;
begin
  { 智能体链：zWiki → ZSearch → Z-AgentHub → Z-AgentChat }
  Item := FindItem('zwiki-lf');
  if (Item <> nil) and Item.Installed then
    StartTool(Item, 0, Note);
  Item := FindItem('zsearch-studio');
  if (Item <> nil) and Item.Installed then
    StartTool(Item, 0, Note);
  Item := FindItem('z-agenthub');
  if (Item <> nil) and Item.Installed then
    StartTool(Item, 0, Note);
  Item := FindItem('z-agentchat');
  if (Item <> nil) and Item.Installed then
  begin
    StartTool(Item, 0, Note);
    ToolGrid.SetSelected(FItems.IndexOf(Item), True);
    SetStatus('智能体链路已启动：zWiki → ZSearch → Z-AgentHub → Z-AgentChat。');
  end
  else
    SetStatus('智能体链路：Z-AgentChat 未安装，可只启动 Hub 或搜索工具。');
end;

procedure TZToolBoxForm.BtnAllStartClick(Sender: TObject);
var
  I: Integer;
  Item: TZToolItem;
  Note: string;
  Started: Integer;
begin
  Started := 0;
  for I := 0 to FItems.Count - 1 do
  begin
    Item := TZToolItem(FItems[I]);
    if Item.Installed and (Item.State <> ztsActive) then
    begin
      StartTool(Item, 0, Note);
      Inc(Started);
    end;
  end;
  UpdateStatuses(True);
  SetStatus('已执行一键协同启动，共处理 ' + IntToStr(Started) + ' 个可用工具。');
end;

procedure TZToolBoxForm.TimerTimer(Sender: TObject);
begin
  UpdateStatuses(False);
end;

end.


