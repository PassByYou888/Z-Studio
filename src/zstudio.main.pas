unit ZStudio.Main;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, ExtCtrls, StdCtrls, Dialogs, Windows,
  fpjson, ZStudio.Catalog, ZStudio.Config, ZStudio.Util, ZStudio.Detail, ZStudio.Settings;

type
  TZStudioMainForm = class(TForm)
    pnlHeader: TPanel;
    lblBrand: TLabel;
    lblTagline: TLabel;
    lblScope: TLabel;
    lblSearch: TLabel;
    edtSearch: TEdit;
    lblCategory: TLabel;
    btnAll: TButton;
    btnCatTts: TButton;
    btnCatAsr: TButton;
    btnCatCaption: TButton;
    btnCatChart: TButton;
    btnCatVision: TButton;
    btnCatMedia: TButton;
    lblQuick: TLabel;
    btnQuickChart: TButton;
    btnQuickTts: TButton;
    btnQuickCaption: TButton;
    lblQuickHint: TLabel;
    lblEmpty: TLabel;
    scrCards: TScrollBox;
    pnlCard1: TPanel;
    imgCard1: TImage;
    lblShot1: TLabel;
    lblTitle1: TLabel;
    lblMeta1: TLabel;
    lblPurpose1: TLabel;
    lblClick1: TLabel;
    btnLaunch1: TButton;
    btnDetail1: TButton;
    btnRepo1: TButton;
    pnlCard2: TPanel;
    imgCard2: TImage;
    lblShot2: TLabel;
    lblTitle2: TLabel;
    lblMeta2: TLabel;
    lblPurpose2: TLabel;
    lblClick2: TLabel;
    btnLaunch2: TButton;
    btnDetail2: TButton;
    btnRepo2: TButton;
    pnlCard3: TPanel;
    imgCard3: TImage;
    lblShot3: TLabel;
    lblTitle3: TLabel;
    lblMeta3: TLabel;
    lblPurpose3: TLabel;
    lblClick3: TLabel;
    btnLaunch3: TButton;
    btnDetail3: TButton;
    btnRepo3: TButton;
    pnlCard4: TPanel;
    imgCard4: TImage;
    lblShot4: TLabel;
    lblTitle4: TLabel;
    lblMeta4: TLabel;
    lblPurpose4: TLabel;
    lblClick4: TLabel;
    btnLaunch4: TButton;
    btnDetail4: TButton;
    btnRepo4: TButton;
    pnlCard5: TPanel;
    imgCard5: TImage;
    lblShot5: TLabel;
    lblTitle5: TLabel;
    lblMeta5: TLabel;
    lblPurpose5: TLabel;
    lblClick5: TLabel;
    btnLaunch5: TButton;
    btnDetail5: TButton;
    btnRepo5: TButton;
    pnlCard6: TPanel;
    imgCard6: TImage;
    lblShot6: TLabel;
    lblTitle6: TLabel;
    lblMeta6: TLabel;
    lblPurpose6: TLabel;
    lblClick6: TLabel;
    btnLaunch6: TButton;
    btnDetail6: TButton;
    btnRepo6: TButton;
    tmrAuto: TTimer;
    pnlStatus: TPanel;
    lblStatus: TLabel;
    btnRoot: TButton;
    btnCheck: TButton;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure edtSearchChange(Sender: TObject);
    procedure btnCategoryClick(Sender: TObject);
    procedure btnQuickClick(Sender: TObject);
    procedure btnCardLaunchClick(Sender: TObject);
    procedure btnCardDetailClick(Sender: TObject);
    procedure btnCardRepoClick(Sender: TObject);
    procedure btnRootClick(Sender: TObject);
    procedure btnCheckClick(Sender: TObject);
    procedure tmrAutoTimer(Sender: TObject);
  private
    FCatalog: TZStudioCatalog;
    FCatalogFile: string;
    FDemoRoot: string;
    FActiveTag: Integer;
    FActiveCategory: string;
    FLoaded: Boolean;
    FReadyCount: Integer;
    FVisibleCount: Integer;
    FExeExists: array[0..5] of Boolean;
    FImageExists: array[0..5] of Boolean;
    FSmokeStarted: Boolean;
    FSmokeStep: Integer;
    FSmokeShotDir: string;
    FSmokeOutFile: string;
    FSmokeDetail: TZStudioDetailForm;
    FSmokeErrors: TStringList;
    FDefaultVisibleCount: Integer;
    FSearchVisibleCount: Integer;
    FAfterClearVisibleCount: Integer;
    FSmokeFinished: Boolean;
    FSmokeExitCode: Integer;
    FCategoryVisibleCount: Integer;
    procedure LoadCatalogAndSettings;
    procedure BindCardsToData;
    procedure RefreshReadiness;
    procedure ApplyFilter;
    procedure UpdateCategoryButtons;
    procedure UpdateStatusText;
    procedure OpenDetailByIndex(Index: Integer);
    procedure OpenDetailByKey(const Key: string);
    procedure LaunchItemByIndex(Index: Integer);
    procedure OpenRepoByIndex(Index: Integer);
    function CaptureWindowToFile(AHandle: HWND; const FileName: string): Boolean;
    procedure WriteSmokeResult;
  public
    procedure StartSmoke(const AShotDir, AOutFile: string);
    property SmokeFinished: Boolean read FSmokeFinished;
    property SmokeExitCode: Integer read FSmokeExitCode;
  end;

var
  frmMain: TZStudioMainForm;

implementation

{$R *.lfm}

const
  COLOR_WARNING = 7194367;
  COLOR_ACCENT_GREEN = 10540886;
  COLOR_ACCENT_BLUE = 16757855;
  COLOR_SECONDARY = 13876137;

procedure TZStudioMainForm.FormCreate(Sender: TObject);
begin
  FCatalog := TZStudioCatalog.Create;
  FSmokeErrors := TStringList.Create;
  FSmokeDetail := nil;
  FSmokeStarted := False;
  FSmokeStep := 0;
  FActiveTag := 0;
  FActiveCategory := '';
  FLoaded := False;
  LoadCatalogAndSettings;
end;

procedure TZStudioMainForm.FormDestroy(Sender: TObject);
begin
  if FSmokeDetail <> nil then
    FSmokeDetail.Hide;
  FCatalog.Free;
  FSmokeErrors.Free;
end;

procedure TZStudioMainForm.FormShow(Sender: TObject);
begin
  if GOptions.Smoke and (not FSmokeStarted) then
  begin
    FSmokeStarted := True;
    StartSmoke(GOptions.ShotDir, GOptions.OutFile);
  end;
end;

procedure TZStudioMainForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_ESCAPE) and (edtSearch.Text <> '') then
  begin
    edtSearch.Text := '';
    Key := 0;
  end;
end;

procedure TZStudioMainForm.LoadCatalogAndSettings;
begin
  try
    FCatalogFile := FindCatalogFile(GOptions.CatalogOverride);
    FCatalog.Free;
    FCatalog := TZStudioCatalog.Create;
    FCatalog.LoadFromFile(FCatalogFile);
    FDemoRoot := ResolveDemoRoot(GOptions.DemoRootOverride);
    FLoaded := True;
    BindCardsToData;
    RefreshReadiness;
    UpdateCategoryButtons;
    ApplyFilter;
  except
    on E: Exception do
    begin
      FLoaded := False;
      lblStatus.Caption := '目录加载失败：' + E.Message;
      scrCards.Visible := False;
      lblEmpty.Visible := True;
      lblEmpty.Caption := '目录加载失败：' + E.Message;
      MessageDlg('Z-Studio 无法加载目录：' + E.Message, mtError, [mbOK], 0);
    end;
  end;
end;

procedure TZStudioMainForm.BindCardsToData;
var
  Panels: array[0..5] of TPanel;
  Images: array[0..5] of TImage;
  Shots: array[0..5] of TLabel;
  Titles: array[0..5] of TLabel;
  Purposes: array[0..5] of TLabel;
  Clicks: array[0..5] of TLabel;
  BLaunch: array[0..5] of TButton;
  BDetail: array[0..5] of TButton;
  BRepo: array[0..5] of TButton;
  I: Integer;
  Item: TZStudioItem;
  ImagePath: string;
begin
  Panels[0] := pnlCard1; Panels[1] := pnlCard2; Panels[2] := pnlCard3;
  Panels[3] := pnlCard4; Panels[4] := pnlCard5; Panels[5] := pnlCard6;
  Images[0] := imgCard1; Images[1] := imgCard2; Images[2] := imgCard3;
  Images[3] := imgCard4; Images[4] := imgCard5; Images[5] := imgCard6;
  Shots[0] := lblShot1; Shots[1] := lblShot2; Shots[2] := lblShot3;
  Shots[3] := lblShot4; Shots[4] := lblShot5; Shots[5] := lblShot6;
  Titles[0] := lblTitle1; Titles[1] := lblTitle2; Titles[2] := lblTitle3;
  Titles[3] := lblTitle4; Titles[4] := lblTitle5; Titles[5] := lblTitle6;
  Purposes[0] := lblPurpose1; Purposes[1] := lblPurpose2; Purposes[2] := lblPurpose3;
  Purposes[3] := lblPurpose4; Purposes[4] := lblPurpose5; Purposes[5] := lblPurpose6;
  Clicks[0] := lblClick1; Clicks[1] := lblClick2; Clicks[2] := lblClick3;
  Clicks[3] := lblClick4; Clicks[4] := lblClick5; Clicks[5] := lblClick6;
  BLaunch[0] := btnLaunch1; BLaunch[1] := btnLaunch2; BLaunch[2] := btnLaunch3;
  BLaunch[3] := btnLaunch4; BLaunch[4] := btnLaunch5; BLaunch[5] := btnLaunch6;
  BDetail[0] := btnDetail1; BDetail[1] := btnDetail2; BDetail[2] := btnDetail3;
  BDetail[3] := btnDetail4; BDetail[4] := btnDetail5; BDetail[5] := btnDetail6;
  BRepo[0] := btnRepo1; BRepo[1] := btnRepo2; BRepo[2] := btnRepo3;
  BRepo[3] := btnRepo4; BRepo[4] := btnRepo5; BRepo[5] := btnRepo6;

  for I := 0 to 5 do
  begin
    FImageExists[I] := False;
    if I < FCatalog.Count then
    begin
      Item := FCatalog.ItemAt(I);
      Panels[I].Visible := True;
      Titles[I].Caption := Item.Title;
      Purposes[I].Caption := '用途：' + Item.Problem;
      Clicks[I].Caption := '点击路径：' + Item.ClickPath;
      BLaunch[I].Tag := I;
      BDetail[I].Tag := I;
      BRepo[I].Tag := I;

      ImagePath := AssetPathFor(FCatalogFile, Item.ImagePath);
      if (ImagePath <> '') and FileExists(ImagePath) then
      begin
        try
          Images[I].Picture.LoadFromFile(ImagePath);
          FImageExists[I] := True;
        except
          Images[I].Picture.Clear;
          FImageExists[I] := False;
        end;
      end
      else
        Images[I].Picture.Clear;

      if FImageExists[I] then
      begin
        Shots[I].Caption := '真实运行截图（非概念图）';
        Shots[I].Font.Color := COLOR_SECONDARY;
      end
      else
      begin
        Shots[I].Caption := '截图文件缺失';
        Shots[I].Font.Color := COLOR_WARNING;
      end;
    end
    else
      Panels[I].Visible := False;
  end;
end;

procedure TZStudioMainForm.RefreshReadiness;
var
  Metas: array[0..5] of TLabel;
  I: Integer;
  Item: TZStudioItem;
  ExePath, Suffix: string;
begin
  Metas[0] := lblMeta1; Metas[1] := lblMeta2; Metas[2] := lblMeta3;
  Metas[3] := lblMeta4; Metas[4] := lblMeta5; Metas[5] := lblMeta6;
  FReadyCount := 0;
  for I := 0 to 5 do
  begin
    FExeExists[I] := False;
    if (not FLoaded) or (I >= FCatalog.Count) then
      Continue;
    Item := FCatalog.ItemAt(I);
    ExePath := ExePathFor(FDemoRoot, Item.LocalExe);
    FExeExists[I] := (ExePath <> '') and FileExists(ExePath);
    if FExeExists[I] then
      Inc(FReadyCount);

    if not FExeExists[I] then
      Suffix := '本机未就绪'
    else if Item.RequiresLocalService then
      Suffix := '需要本地服务'
    else
      Suffix := '可直接启动';

    Metas[I].Caption := Item.Product + ' · ' + Item.Status + ' · ' + Suffix;
    if (not FExeExists[I]) or Item.RequiresLocalService then
      Metas[I].Font.Color := COLOR_WARNING
    else
      Metas[I].Font.Color := COLOR_ACCENT_BLUE;
  end;
end;

procedure TZStudioMainForm.UpdateStatusText;
var
  Shown, Total: Integer;
begin
  if (not FLoaded) or (FCatalog = nil) then
    Exit;
  Total := FCatalog.Count;
  Shown := FVisibleCount;
  if Trim(FDemoRoot) = '' then
    lblStatus.Caption := Format('本机就绪 %d/%d · 当前显示 %d/%d · 尚未设置 Demo 目录，点右侧 [设置 Demo 目录]',
      [FReadyCount, Total, Shown, Total])
  else
    lblStatus.Caption := Format('本机就绪 %d/%d · 当前显示 %d/%d · 入口范围：GitHub · TTS/ASR/Caption 需本地服务',
      [FReadyCount, Total, Shown, Total]);
end;

procedure TZStudioMainForm.ApplyFilter;
var
  Panels: array[0..5] of TPanel;
  I, Count: Integer;
  Item: TZStudioItem;
  Query: string;
  MatchCat, MatchQuery, ShowCard: Boolean;
begin
  Panels[0] := pnlCard1; Panels[1] := pnlCard2; Panels[2] := pnlCard3;
  Panels[3] := pnlCard4; Panels[4] := pnlCard5; Panels[5] := pnlCard6;
  if not FLoaded then
    Exit;
  Query := LowerCase(Trim(edtSearch.Text));
  Count := 0;
  for I := 0 to 5 do
  begin
    ShowCard := False;
    if I < FCatalog.Count then
    begin
      Item := FCatalog.ItemAt(I);
      MatchCat := (FActiveCategory = '') or (Item.Domain = FActiveCategory);
      MatchQuery := (Query = '') or (Pos(Query, Item.SearchBlob) > 0);
      ShowCard := MatchCat and MatchQuery;
    end;
    Panels[I].Visible := ShowCard;
    if ShowCard then
      Inc(Count);
  end;
  FVisibleCount := Count;
  lblEmpty.Visible := Count = 0;
  if Count = 0 then
    lblEmpty.Caption := '没有匹配的入口。换个关键词，或点“全部”查看 ' + IntToStr(FCatalog.Count) + ' 个真实 Demo。'
  else
    lblEmpty.Caption := '';
  scrCards.Visible := Count > 0;
  UpdateStatusText;
end;

procedure TZStudioMainForm.UpdateCategoryButtons;
var
  Buttons: array[0..6] of TButton;
  I: Integer;
begin
  Buttons[0] := btnAll; Buttons[1] := btnCatTts; Buttons[2] := btnCatAsr;
  Buttons[3] := btnCatCaption; Buttons[4] := btnCatChart; Buttons[5] := btnCatVision;
  Buttons[6] := btnCatMedia;
  for I := 0 to 6 do
  begin
    if Buttons[I].Tag = FActiveTag then
      Buttons[I].Font.Style := [fsBold]
    else
      Buttons[I].Font.Style := [];
  end;
end;

procedure TZStudioMainForm.edtSearchChange(Sender: TObject);
begin
  ApplyFilter;
end;

procedure TZStudioMainForm.btnCategoryClick(Sender: TObject);
begin
  FActiveTag := TComponent(Sender).Tag;
  case FActiveTag of
    1: FActiveCategory := 'tts';
    2: FActiveCategory := 'asr';
    3: FActiveCategory := 'caption';
    4: FActiveCategory := 'chart';
    5: FActiveCategory := 'vision';
    6: FActiveCategory := 'media';
  else
    FActiveCategory := '';
  end;
  UpdateCategoryButtons;
  ApplyFilter;
end;

procedure TZStudioMainForm.btnQuickClick(Sender: TObject);
begin
  case TComponent(Sender).Tag of
    0: OpenDetailByKey('chart-overview');
    1: OpenDetailByKey('tts-studio');
    2: OpenDetailByKey('caption-studio');
  end;
end;

procedure TZStudioMainForm.btnCardLaunchClick(Sender: TObject);
begin
  LaunchItemByIndex(TComponent(Sender).Tag);
end;

procedure TZStudioMainForm.btnCardDetailClick(Sender: TObject);
begin
  OpenDetailByIndex(TComponent(Sender).Tag);
end;

procedure TZStudioMainForm.btnCardRepoClick(Sender: TObject);
begin
  OpenRepoByIndex(TComponent(Sender).Tag);
end;

procedure TZStudioMainForm.OpenDetailByKey(const Key: string);
begin
  if not FLoaded then
    Exit;
  OpenDetailByIndex(FCatalog.FindByKey(Key));
end;

procedure TZStudioMainForm.OpenDetailByIndex(Index: Integer);
var
  Item: TZStudioItem;
  Dlg: TZStudioDetailForm;
begin
  if (not FLoaded) or (Index < 0) or (Index >= FCatalog.Count) then
    Exit;
  Item := FCatalog.ItemAt(Index);
  Dlg := TZStudioDetailForm.Create(nil);
  try
    Dlg.BindItem(
      Item,
      AssetPathFor(FCatalogFile, Item.ImagePath),
      ExePathFor(FDemoRoot, Item.LocalExe),
      FDemoRoot,
      FExeExists[Index]
    );
    Dlg.ShowModal;
  finally
    Dlg.Free;
  end;
end;

procedure TZStudioMainForm.LaunchItemByIndex(Index: Integer);
var
  Item: TZStudioItem;
  ExePath, ErrMsg: string;
  PID: Integer;
begin
  if (not FLoaded) or (Index < 0) or (Index >= FCatalog.Count) then
    Exit;
  Item := FCatalog.ItemAt(Index);
  ExePath := ExePathFor(FDemoRoot, Item.LocalExe);
  if (ExePath = '') or (not FileExists(ExePath)) then
  begin
    MessageDlg(
      '“' + Item.Product + '”在本机尚未就绪。'#13#10 +
      '请点击右下角 [设置 Demo 目录]，选择包含 6 个 Demo 的本机根目录。',
      mtInformation, [mbOK], 0);
    Exit;
  end;
  if Item.RequiresLocalService then
  begin
    if MessageDlg(
      '“' + Item.Product + '”需要先启动对应的本地服务。'#13#10 +
      'Z-Studio 只负责唤起 Demo，不会自动拉起模型服务。仍然打开吗？',
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    begin
      lblStatus.Caption := '已取消启动：请先启动本地服务，再点击 [启动 Demo]。';
      Exit;
    end;
  end;
  if LaunchProcess(ExePath, PID, ErrMsg) then
    lblStatus.Caption := '已启动：' + Item.Product + '（PID ' + IntToStr(PID) + '）'
  else
  begin
    lblStatus.Caption := '启动失败：' + ErrMsg;
    MessageDlg('启动失败：' + ErrMsg, mtError, [mbOK], 0);
  end;
end;

procedure TZStudioMainForm.OpenRepoByIndex(Index: Integer);
var
  Item: TZStudioItem;
begin
  if (not FLoaded) or (Index < 0) or (Index >= FCatalog.Count) then
    Exit;
  Item := FCatalog.ItemAt(Index);
  if OpenExternalUrl(Item.Repo) then
    lblStatus.Caption := '已请求打开系统浏览器：' + Item.Repo
  else
    MessageDlg('无法打开系统浏览器，请手动访问：' + Item.Repo, mtError, [mbOK], 0);
end;

procedure TZStudioMainForm.btnRootClick(Sender: TObject);
var
  Dlg: TZStudioSettingsForm;
  NewRoot: string;
begin
  Dlg := TZStudioSettingsForm.Create(nil);
  try
    Dlg.BindRoot(FDemoRoot);
    if Dlg.ShowModal = mrOk then
    begin
      NewRoot := Dlg.SelectedRoot;
      if not SaveSettingsDemoRoot(NewRoot) then
      begin
        MessageDlg('无法保存设置，请检查当前用户配置目录是否可写。', mtError, [mbOK], 0);
        Exit;
      end;
      FDemoRoot := ResolveDemoRoot('');
      RefreshReadiness;
      ApplyFilter;
      if Trim(FDemoRoot) = '' then
        lblStatus.Caption := '已清空 Demo 目录设置。点击 [设置 Demo 目录] 重新选择。'
      else
        lblStatus.Caption := Format('已保存 Demo 目录设置，本机就绪 %d/%d。', [FReadyCount, FCatalog.Count]);
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TZStudioMainForm.btnCheckClick(Sender: TObject);
begin
  if not FLoaded then
    Exit;
  RefreshReadiness;
  ApplyFilter;
  MessageDlg(
    Format('本机就绪 %d/%d。'#13#10 +
      'TTS / ASR / Caption 需要先启动对应本地服务；Z-Studio 不自动拉起服务。', [FReadyCount, FCatalog.Count]),
    mtInformation, [mbOK], 0);
end;

function TZStudioMainForm.CaptureWindowToFile(AHandle: HWND; const FileName: string): Boolean;
var
  R: TRect;
  P: TPoint;
  W, H: Integer;
  Bmp: Graphics.TBitmap;
  Png: TPortableNetworkGraphic;
  Jpg: TJpegImage;
  DC: HDC;
  Ext: string;
begin
  Result := False;
  if AHandle = 0 then
    Exit;
  if not Windows.GetClientRect(AHandle, R) then
    Exit;
  W := R.Right - R.Left;
  H := R.Bottom - R.Top;
  if (W <= 0) or (H <= 0) then
    Exit;
  P.X := 0;
  P.Y := 0;
  if not Windows.ClientToScreen(AHandle, P) then
    Exit;
  ForceDirectories(ExtractFileDir(FileName));
  Bmp := Graphics.TBitmap.Create;
  try
    Bmp.SetSize(W, H);
    Bmp.Canvas.Brush.Color := clBlack;
    Bmp.Canvas.FillRect(0, 0, W, H);
    { LCL 窗口下 PrintWindow 会返回全黑，改为桌面 DC 直接抓客户区，避免桌面上其他窗口边缘入镜。 }
    DC := GetDC(0);
    try
      BitBlt(Bmp.Canvas.Handle, 0, 0, W, H, DC, P.X, P.Y, SRCCOPY);
    finally
      ReleaseDC(0, DC);
    end;
    Ext := LowerCase(ExtractFileExt(FileName));
    if Ext = '.jpg' then
    begin
      Jpg := TJpegImage.Create;
      try
        Jpg.Assign(Bmp);
        Jpg.CompressionQuality := 85;
        Jpg.SaveToFile(FileName);
      finally
        Jpg.Free;
      end;
    end
    else
    begin
      Png := TPortableNetworkGraphic.Create;
      try
        Png.Assign(Bmp);
        Png.SaveToFile(FileName);
      finally
        Png.Free;
      end;
    end;
    Result := FileExists(FileName);
  except
    Result := False;
  end;
  Bmp.Free;
end;

procedure TZStudioMainForm.StartSmoke(const AShotDir, AOutFile: string);
begin
  FSmokeShotDir := AShotDir;
  FSmokeOutFile := AOutFile;
  if FSmokeShotDir <> '' then
    ForceDirectories(FSmokeShotDir);
  FSmokeStep := 0;
  FDefaultVisibleCount := -1;
  FSearchVisibleCount := -1;
  FAfterClearVisibleCount := -1;
  FCategoryVisibleCount := -1;
  tmrAuto.Interval := 700;
  tmrAuto.Enabled := True;
end;

procedure TZStudioMainForm.WriteSmokeResult;
var
  Obj: TJSONObject;
  Arr: TJSONArray;
  Ok: Boolean;
  OutPath, JsonText: string;
  I: Integer;
begin
  Ok := FSmokeErrors.Count = 0;
  Obj := TJSONObject.Create;
  try
    Obj.Add('ok', Ok);
    Obj.Add('command', 'smoke');
    if FLoaded and (FCatalog <> nil) then
      Obj.Add('count', FCatalog.Count)
    else
      Obj.Add('count', 0);
    Obj.Add('ready_count', FReadyCount);
    Obj.Add('visible_default', FDefaultVisibleCount);
    Obj.Add('visible_search_voice', FSearchVisibleCount);
    Obj.Add('visible_after_clear', FAfterClearVisibleCount);
    Obj.Add('visible_category_chart', FCategoryVisibleCount);
    Obj.Add('detail_opened', FSmokeStep >= 3);

    Arr := TJSONArray.Create;
    if FSmokeShotDir <> '' then
    begin
      Arr.Add('zstudio_main.jpg');
      Arr.Add('zstudio_filtered.jpg');
      Arr.Add('zstudio_detail.jpg');
    end;
    Obj.Add('screenshots', Arr);

    Arr := TJSONArray.Create;
    for I := 0 to FSmokeErrors.Count - 1 do
      Arr.Add(StrToU8(FSmokeErrors[I]));
    Obj.Add('errors', Arr);

    JsonText := U8ToStr(Obj.AsJSON);
  finally
    Obj.Free;
  end;

  OutPath := FSmokeOutFile;
  if Trim(OutPath) = '' then
    OutPath := IncludeTrailingPathDelimiter(ExtractFileDir(ParamStr(0))) + 'zstudio_smoke.json';
  try
    WriteRawTextFile(OutPath, JsonText);
  except
    // Result file failure is reported by the absence of the output file.
  end;
end;

procedure TZStudioMainForm.tmrAutoTimer(Sender: TObject);
var
  ShotPath: string;
  ChartIndex: Integer;
  Item: TZStudioItem;
begin
  case FSmokeStep of
    0:
      begin
        Application.ProcessMessages;
        BringToFront;
        Application.ProcessMessages;
        FDefaultVisibleCount := FVisibleCount;
        if (FDefaultVisibleCount <> FCatalog.Count) and FLoaded then
          FSmokeErrors.Add('default visible count mismatch');
        if FSmokeShotDir <> '' then
        begin
          ShotPath := IncludeTrailingPathDelimiter(FSmokeShotDir) + 'zstudio_main.jpg';
          if not CaptureWindowToFile(Handle, ShotPath) then
            FSmokeErrors.Add('main screenshot failed');
        end;
        edtSearch.Text := '语音';
        Application.ProcessMessages;
        FSearchVisibleCount := FVisibleCount;
        FSmokeStep := 1;
        tmrAuto.Interval := 600;
      end;
    1:
      begin
        if FSmokeShotDir <> '' then
        begin
          ShotPath := IncludeTrailingPathDelimiter(FSmokeShotDir) + 'zstudio_filtered.jpg';
          if not CaptureWindowToFile(Handle, ShotPath) then
            FSmokeErrors.Add('filtered screenshot failed');
        end;
        if FSearchVisibleCount <> 2 then
          FSmokeErrors.Add('search visible count mismatch');
        edtSearch.Text := '';
        Application.ProcessMessages;
        FAfterClearVisibleCount := FVisibleCount;
        FActiveTag := 4;
        FActiveCategory := 'chart';
        UpdateCategoryButtons;
        ApplyFilter;
        Application.ProcessMessages;
        FCategoryVisibleCount := FVisibleCount;
        FActiveTag := 0;
        FActiveCategory := '';
        UpdateCategoryButtons;
        ApplyFilter;
        Application.ProcessMessages;
        if FLoaded then
        begin
          ChartIndex := FCatalog.FindByKey('chart-overview');
          if ChartIndex >= 0 then
          begin
            Item := FCatalog.ItemAt(ChartIndex);
            FSmokeDetail := TZStudioDetailForm.Create(nil);
            FSmokeDetail.BindItem(
              Item,
              AssetPathFor(FCatalogFile, Item.ImagePath),
              ExePathFor(FDemoRoot, Item.LocalExe),
              FDemoRoot,
              FExeExists[ChartIndex]
            );
            FSmokeDetail.Show;
            FSmokeDetail.BringToFront;
            Application.ProcessMessages;
          end
          else
            FSmokeErrors.Add('chart-overview item missing');
        end;
        FSmokeStep := 2;
        tmrAuto.Interval := 600;
      end;
    2:
      begin
        Application.ProcessMessages;
        if FSmokeDetail <> nil then
        begin
          FSmokeDetail.BringToFront;
          Application.ProcessMessages;
          if FSmokeShotDir <> '' then
          begin
            ShotPath := IncludeTrailingPathDelimiter(FSmokeShotDir) + 'zstudio_detail.jpg';
            if not CaptureWindowToFile(FSmokeDetail.Handle, ShotPath) then
              FSmokeErrors.Add('detail screenshot failed');
          end;
          FSmokeDetail.Hide;
          Application.ProcessMessages;
        end
        else
          FSmokeErrors.Add('detail form missing');
        FSmokeStep := 3;
        tmrAuto.Interval := 300;
      end;
    3:
      begin
        tmrAuto.Enabled := False;
        if FAfterClearVisibleCount <> FCatalog.Count then
          FSmokeErrors.Add('clear search visible count mismatch');
        if FCategoryVisibleCount <> 1 then
          FSmokeErrors.Add('category chart visible count mismatch');
        WriteSmokeResult;
        Hide;
        Application.ProcessMessages;
        FSmokeFinished := True;
        if FSmokeErrors.Count = 0 then
          FSmokeExitCode := 0
        else
          FSmokeExitCode := 1;
        Application.Terminate;
      end;
  end;
end;

end.