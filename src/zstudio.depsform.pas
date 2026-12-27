unit ZStudio.DepsForm;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls, LCLType,
  ComCtrls, Grids, ZStudio.Config, ZStudio.Online, ZStudio.Theme, ZStudio.UiKit;

type
  TZDepsAssetEvent = procedure(AssetIndex: Integer; ToProject: Boolean; const ProjectDir: string) of object;
  TZDepsEnvEvent = procedure(const ProjectDir, PyVersion, TorchVariant: string; WithTorch: Boolean) of object;
  TZDepsUrlEvent = procedure(const Url: string; ToProject: Boolean; const ProjectDir: string) of object;

  TZDepsForm = class(TForm)
    PanelHeader: TZDialogHeader;
    BtnTabAssets: TZFlatButton;
    BtnTabPy: TZFlatButton;
    BtnTabUrl: TZFlatButton;
    PanelBottom: TPanel;
    LblDepsStatus: TLabel;
    ProgressDeps: TProgressBar;
    BtnCancelDeps: TZFlatButton;
    BtnCloseDeps: TZFlatButton;
    PageDeps: TPageControl;
    TabAssets: TTabSheet;
    GridDeps: TStringGrid;
    PanelAssetRight: TPanel;
    LblAssetDetail: TLabel;
    CardAssetDetail: TZCardPanel;
    MemoAssetDetail: TMemo;
    LblChannels: TLabel;
    LblAssetProject: TLabel;
    CardAssetProject: TZCardPanel;
    ComboAssetProject: TComboBox;
    BtnAssetBrowseProject: TZFlatButton;
    ChkAssetToProject: TCheckBox;
    BtnDownloadAsset: TZFlatButton;
    CardAssetResult: TZCardPanel;
    MemoAssetResult: TMemo;
    TabPython: TTabSheet;
    LblPyProject: TLabel;
    CardPyProject: TZCardPanel;
    ComboPyProject: TComboBox;
    BtnPyBrowse: TZFlatButton;
    LblPyHint: TLabel;
    LblPyVersion: TLabel;
    CardPyVersion: TZCardPanel;
    ComboPyVersion: TComboBox;
    LblTorch: TLabel;
    CardTorch: TZCardPanel;
    ComboTorch: TComboBox;
    ChkWithTorch: TCheckBox;
    LblPyNotes: TLabel;
    BtnCreateEnv: TZFlatButton;
    CardPyResult: TZCardPanel;
    MemoPyResult: TMemo;
    TabUrl: TTabSheet;
    LblUrlTitle: TLabel;
    CardUrl: TZCardPanel;
    MemoUrl: TMemo;
    LblUrlDestNote: TLabel;
    ChkUrlToProject: TCheckBox;
    CardUrlProject: TZCardPanel;
    ComboUrlProject: TComboBox;
    BtnUrlBrowseProject: TZFlatButton;
    BtnDownloadUrl: TZFlatButton;
    CardUrlResult: TZCardPanel;
    MemoUrlResult: TMemo;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure BtnCloseClick(Sender: TObject);
    procedure GridDepsClick(Sender: TObject);
    procedure GridDepsDrawCell(Sender: TObject; ACol, ARow: Integer; Rect: TRect; State: TGridDrawState);
    procedure BtnTabClick(Sender: TObject);
    procedure BtnAssetBrowseProjectClick(Sender: TObject);
    procedure BtnDownloadAssetClick(Sender: TObject);
    procedure BtnPyBrowseClick(Sender: TObject);
    procedure BtnCreateEnvClick(Sender: TObject);
    procedure BtnUrlBrowseProjectClick(Sender: TObject);
    procedure BtnDownloadUrlClick(Sender: TObject);
    procedure BtnCancelDepsClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    FBusy: Boolean;
    FSelectedAsset: Integer;
    FLastResultTab: Integer;
    procedure ApplyTheme;
    procedure SelectGridRow(Row: Integer);
    function ProjectDirFromCombo(ACombo: TComboBox): string;
    procedure BrowseIntoCombo(ACombo: TComboBox; const Title: string);
  public
    OnDownloadAsset: TZDepsAssetEvent;
    OnCreateEnv: TZDepsEnvEvent;
    OnDownloadUrl: TZDepsUrlEvent;
    OnCancelTask: TNotifyEvent;
    procedure RefreshTheme;
    procedure SetProjects(const Paths: TStrings);
    procedure SetCurrentProject(const Path: string);
    procedure SelectTab(Index: Integer);
    procedure RefreshAssetDetail;
    procedure SetBusy(ABusy: Boolean);
    procedure UpdateTaskProgress(APercent: Integer; const StageText: string);
    procedure ShowTabResult(TabIndex: Integer; Ok: Boolean; const Msg: string);
    procedure ShowErrorInActiveTab(const Msg: string);
    function AssetProjectDir: string;
    function PyProjectDir: string;
    function PyVersion: string;
    function TorchVariant: string;
    function WithTorch: Boolean;
    function UrlText: string;
    function UrlProjectDir: string;
  end;

var
  ZDepsForm: TZDepsForm;

implementation

{$R *.lfm}

procedure TZDepsForm.ApplyTheme;
var
  I: Integer;

  procedure ThemeTree(C: TControl);
  var
    J: Integer;
  begin
    if C is TLabel then
    begin
      TLabel(C).Font.Name := 'Microsoft YaHei UI';
      TLabel(C).Font.Color := GZPalette.Text;
      if TLabel(C) <> LblAssetDetail then
        TLabel(C).Font.Size := 9
      else
        TLabel(C).Font.Size := 10;
    end
    else if C is TCheckBox then
    begin
      TCheckBox(C).Font.Name := 'Microsoft YaHei UI';
      TCheckBox(C).Font.Color := GZPalette.Text;
      TCheckBox(C).Font.Size := 9;
    end
    else if C is TPageControl then
    begin
      TPageControl(C).Font.Name := 'Microsoft YaHei UI';
      TPageControl(C).Font.Size := 9;
    end;
    if C is TWinControl then
      for J := 0 to TWinControl(C).ControlCount - 1 do
        ThemeTree(TWinControl(C).Controls[J]);
  end;
begin
  Color := GZPalette.Bg;
  PanelHeader.Color := GZPalette.Header;
  PanelHeader.Invalidate;
  PanelBottom.Color := GZPalette.Surface;
  LblDepsStatus.Font.Color := GZPalette.Text;
  CardAssetDetail.Color := GZPalette.Bg; CardAssetDetail.FillColor := GZPalette.SurfaceAlt; CardAssetDetail.BorderColor := GZPalette.Border; CardAssetDetail.Invalidate;
  CardAssetProject.Color := GZPalette.Bg; CardAssetProject.FillColor := GZPalette.InputBg; CardAssetProject.BorderColor := GZPalette.Border; CardAssetProject.Invalidate;
  CardAssetResult.Color := GZPalette.Bg; CardAssetResult.FillColor := GZPalette.SurfaceAlt; CardAssetResult.BorderColor := GZPalette.Border; CardAssetResult.Invalidate;
  CardPyProject.Color := GZPalette.Bg; CardPyProject.FillColor := GZPalette.InputBg; CardPyProject.BorderColor := GZPalette.Border; CardPyProject.Invalidate;
  CardPyVersion.Color := GZPalette.Bg; CardPyVersion.FillColor := GZPalette.InputBg; CardPyVersion.BorderColor := GZPalette.Border; CardPyVersion.Invalidate;
  CardTorch.Color := GZPalette.Bg; CardTorch.FillColor := GZPalette.InputBg; CardTorch.BorderColor := GZPalette.Border; CardTorch.Invalidate;
  CardPyResult.Color := GZPalette.Bg; CardPyResult.FillColor := GZPalette.SurfaceAlt; CardPyResult.BorderColor := GZPalette.Border; CardPyResult.Invalidate;
  CardUrl.Color := GZPalette.Bg; CardUrl.FillColor := GZPalette.SurfaceAlt; CardUrl.BorderColor := GZPalette.Border; CardUrl.Invalidate;
  CardUrlProject.Color := GZPalette.Bg; CardUrlProject.FillColor := GZPalette.InputBg; CardUrlProject.BorderColor := GZPalette.Border; CardUrlProject.Invalidate;
  CardUrlResult.Color := GZPalette.Bg; CardUrlResult.FillColor := GZPalette.SurfaceAlt; CardUrlResult.BorderColor := GZPalette.Border; CardUrlResult.Invalidate;
  StyleMemo(MemoAssetDetail, GZPalette.SurfaceAlt); MemoAssetDetail.Font.Size := ZFontSizeCaption;
  StyleMemo(MemoAssetResult, GZPalette.SurfaceAlt); MemoAssetResult.Font.Size := ZFontSizeCaption;
  StyleMemo(MemoPyResult, GZPalette.SurfaceAlt); MemoPyResult.Font.Size := ZFontSizeCaption;
  StyleMemo(MemoUrlResult, GZPalette.SurfaceAlt); MemoUrlResult.Font.Size := ZFontSizeCaption;
  StyleMemo(MemoUrl, GZPalette.SurfaceAlt); MemoUrl.BorderStyle := bsNone; MemoUrl.Font.Size := ZFontSizeCaption;
  StyleGrid(GridDeps, 1);
  ComboAssetProject.Color := GZPalette.InputBg;
  ComboAssetProject.Font.Color := GZPalette.Text;
  ComboAssetProject.Font.Size := ZFontSizeCaption;
  ComboPyProject.Color := GZPalette.InputBg;
  ComboPyProject.Font.Color := GZPalette.Text;
  ComboPyProject.Font.Size := ZFontSizeCaption;
  ComboUrlProject.Color := GZPalette.InputBg;
  ComboUrlProject.Font.Color := GZPalette.Text;
  ComboUrlProject.Font.Size := ZFontSizeCaption;
  ComboPyVersion.Color := GZPalette.InputBg;
  ComboPyVersion.Font.Color := GZPalette.Text;
  ComboPyVersion.Font.Size := ZFontSizeCaption;
  ComboTorch.Color := GZPalette.InputBg;
  ComboTorch.Font.Color := GZPalette.Text;
  ComboTorch.Font.Size := ZFontSizeCaption;
  for I := 0 to ControlCount - 1 do
    if Controls[I] is TLabel then
      TLabel(Controls[I]).Font.Color := GZPalette.Text;
  LblPyHint.Font.Color := GZPalette.Muted;
  LblPyNotes.Font.Color := GZPalette.Muted;
  LblChannels.Font.Color := GZPalette.Muted;
  LblAssetDetail.Font.Color := GZPalette.Text;
  LblAssetProject.Font.Color := GZPalette.Text;
  LblUrlDestNote.Font.Color := GZPalette.Muted;
  ChkAssetToProject.Font.Color := GZPalette.Text;
  ChkWithTorch.Font.Color := GZPalette.Text;
  ChkUrlToProject.Font.Color := GZPalette.Text;
  PanelAssetRight.Color := GZPalette.Bg;
  PageDeps.Font.Name := 'Microsoft YaHei UI';
  PageDeps.Font.Size := ZFontSizeCaption;
  PageDeps.ShowTabs := False;
  PageDeps.Color := GZPalette.Bg;
  TabAssets.Color := GZPalette.Bg;
  TabPython.Color := GZPalette.Bg;
  TabUrl.Color := GZPalette.Bg;
  GridDeps.BorderStyle := bsNone;
  GridDeps.Color := GZPalette.Surface;
  GridDeps.Options := [goRowSelect, goColSizing];
  GridDeps.RowHeights[0] := 38;
  GridDeps.DefaultRowHeight := 34;
  GridDeps.ColWidths[0] := 284;
  GridDeps.ColWidths[1] := 198;
  ProgressDeps.Visible := False;
  LblDepsStatus.Font.Color := GZPalette.Text;
  LblDepsStatus.Font.Name := 'Microsoft YaHei UI';
  LblDepsStatus.Font.Size := 9;
  ThemeTree(Self);
  BtnTabAssets.Invalidate;
  BtnTabPy.Invalidate;
  BtnTabUrl.Invalidate;
  SelectTab(PageDeps.ActivePageIndex);
  GridDeps.Invalidate;
  ZInvalidateTree(Self);
end;

procedure TZDepsForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    BtnCloseClick(nil);
    Key := 0;
  end;
end;

procedure TZDepsForm.FormCreate(Sender: TObject);
begin
  KeyPreview := True;
  FSelectedAsset := -1;
  FLastResultTab := 0;
  FBusy := False;
  GridDeps.ColCount := 2;
  GridDeps.RowCount := 1;
  GridDeps.Cells[0, 0] := '资产';
  GridDeps.Cells[1, 0] := '平台';
  GridDeps.DefaultDrawing := False;
  GridDeps.OnDrawCell := @GridDepsDrawCell;
  GridDeps.BorderStyle := bsNone;
  GridDeps.Options := [goRowSelect, goColSizing];
  GridDeps.FixedRows := 1;
  GridDeps.FixedCols := 0;
  GridDeps.RowHeights[0] := 38;
  GridDeps.DefaultRowHeight := 34;
  GridDeps.ColWidths[0] := 284;
  GridDeps.ColWidths[1] := 198;
  ComboPyVersion.ItemIndex := 0;
  ComboTorch.ItemIndex := 0;
  ApplyTheme;
end;

procedure TZDepsForm.FormShow(Sender: TObject);
var
  I: Integer;
begin
  ApplyTheme;
  if GridDeps.RowCount <= 1 then
  begin
    GridDeps.RowCount := DependencyAssetCount + 1;
    GridDeps.Cells[0, 0] := '资产';
    GridDeps.Cells[1, 0] := '平台';
    GridDeps.ColWidths[0] := 300;
    GridDeps.ColWidths[1] := 190;
    for I := 0 to DependencyAssetCount - 1 do
    begin
      GridDeps.Cells[0, I + 1] := DependencyAssetAt(I).Title;
      GridDeps.Cells[1, I + 1] := DependencyAssetAt(I).Platform;
    end;
  end;
  if (FSelectedAsset < 0) and (DependencyAssetCount > 0) then
  begin
    FSelectedAsset := 0;
    GridDeps.Row := 1;
  end;
  RefreshAssetDetail;
end;

procedure TZDepsForm.BtnCloseClick(Sender: TObject);
begin
  Hide;
end;

procedure TZDepsForm.SelectGridRow(Row: Integer);
begin
  if (Row >= 1) and (Row < GridDeps.RowCount) then
  begin
    FSelectedAsset := Row - 1;
    RefreshAssetDetail;
  end;
end;

procedure TZDepsForm.GridDepsClick(Sender: TObject);
begin
  SelectGridRow(GridDeps.Row);
end;

procedure TZDepsForm.GridDepsDrawCell(Sender: TObject; ACol, ARow: Integer; Rect: TRect; State: TGridDrawState);
var
  C: TCanvas;
  S: string;
  Selected: Boolean;
begin
  C := GridDeps.Canvas;
  C.Brush.Style := bsSolid;
  C.Font.Name := 'Microsoft YaHei UI';
  C.Font.Size := 9;
  C.Pen.Style := psClear;
  if ARow = 0 then
  begin
    C.Brush.Color := GZPalette.SurfaceAlt;
    C.FillRect(Rect);
    C.Font.Style := [fsBold];
    C.Font.Color := GZPalette.Muted;
    C.Pen.Style := psSolid;
    C.Pen.Color := GZPalette.BorderSoft;
    C.MoveTo(Rect.Left, Rect.Bottom - 1);
    C.LineTo(Rect.Right, Rect.Bottom - 1);
    C.Pen.Style := psClear;
  end
  else
  begin
    Selected := ARow = GridDeps.Row;
    if Selected then
    begin
      C.Brush.Color := GZPalette.AccentSoft;
      C.FillRect(Rect);
      C.Brush.Color := GZPalette.Accent;
      C.FillRect(Rect.Left, Rect.Top + 5, Rect.Left + 3, Rect.Bottom - 5);
    end
    else
    begin
      C.Brush.Color := GZPalette.Surface;
      C.FillRect(Rect);
      C.Pen.Style := psSolid;
      C.Pen.Color := GZPalette.BorderSoft;
      C.MoveTo(Rect.Left + 10, Rect.Bottom - 1);
      C.LineTo(Rect.Right - 10, Rect.Bottom - 1);
      C.Pen.Style := psClear;
    end;
    C.Font.Style := [];
    if ACol = 0 then
    begin
      C.Font.Color := GZPalette.Text;
      if Selected then
      begin
        C.Font.Color := GZPalette.Accent;
        C.Font.Style := [fsBold];
      end;
    end
    else
      C.Font.Color := GZPalette.Muted;
    if Selected and (ACol = 1) then
      C.Font.Color := GZPalette.Accent;
  end;
  S := GridDeps.Cells[ACol, ARow];
  C.Brush.Style := bsClear;
  C.TextRect(Rect, Rect.Left + 12, Rect.Top + (Rect.Height - C.TextHeight('国')) div 2, S);
  C.Brush.Style := bsSolid;
end;

procedure TZDepsForm.BtnTabClick(Sender: TObject);
begin
  if Sender is TControl then
    SelectTab(TControl(Sender).Tag);
end;

procedure TZDepsForm.RefreshAssetDetail;
var
  Spec: TZDependencyAsset;
  Channels: TZDownloadChannels;
  SiteBase, DestText: string;
  L: TStringList;
  I: Integer;
begin
  if (FSelectedAsset < 0) or (FSelectedAsset >= DependencyAssetCount) then
  begin
    MemoAssetDetail.Text := '请选择左侧依赖资产。';
    Exit;
  end;
  Spec := DependencyAssetAt(FSelectedAsset);
  SiteBase := Trim(GOptions.SiteBase);
  if SiteBase = '' then
    SiteBase := 'https://zpascal.net';
  Channels := ResolveDependencyChannels(Spec, SiteBase);
  if ChkAssetToProject.Checked and (Trim(ComboAssetProject.Text) <> '') then
    DestText := IncludeTrailingPathDelimiter(Trim(ComboAssetProject.Text)) + '.zstudio\deps'
  else
    DestText := IncludeTrailingPathDelimiter(LocalAppDir) + 'deps\' + Spec.Category + '\' + Spec.Platform;
  L := TStringList.Create;
  try
    L.Add(Spec.Title);
    L.Add('类别：' + Spec.Category);
    L.Add('平台：' + Spec.Platform);
    L.Add('说明：' + Spec.Detail);
    L.Add('仓库：' + Spec.RepoSlug + '  ·  Tag：' + Spec.Tag);
    L.Add('资产文件：' + Spec.Asset);
    L.Add('');
    L.Add('保存位置：' + DestText);
    L.Add('下载通道（自动回退）：');
    for I := 0 to High(Channels) do
      L.Add('  ' + IntToStr(I + 1) + '. ' + Channels[I].Caption + '  ' + Channels[I].Url);
    MemoAssetDetail.Text := L.Text;
  finally
    L.Free;
  end;
end;

procedure TZDepsForm.BrowseIntoCombo(ACombo: TComboBox; const Title: string);
var
  Dlg: TSelectDirectoryDialog;
begin
  Dlg := TSelectDirectoryDialog.Create(Self);
  try
    Dlg.Title := Title;
    if DirectoryExists(Trim(ACombo.Text)) then
      Dlg.InitialDir := Trim(ACombo.Text)
    else
      Dlg.InitialDir := IncludeTrailingPathDelimiter(LocalAppDir);
    if Dlg.Execute then
      ACombo.Text := ExcludeTrailingPathDelimiter(Dlg.FileName);
  finally
    Dlg.Free;
  end;
end;

procedure TZDepsForm.BtnAssetBrowseProjectClick(Sender: TObject);
begin
  BrowseIntoCombo(ComboAssetProject, '选择项目目录（依赖将保存到 .zstudio\deps）');
  RefreshAssetDetail;
end;

procedure TZDepsForm.BtnPyBrowseClick(Sender: TObject);
begin
  BrowseIntoCombo(ComboPyProject, '选择已下载到本机的项目目录');
end;

procedure TZDepsForm.BtnUrlBrowseProjectClick(Sender: TObject);
begin
  BrowseIntoCombo(ComboUrlProject, '选择项目目录（下载文件将保存到 .zstudio\deps）');
end;

function TZDepsForm.ProjectDirFromCombo(ACombo: TComboBox): string;
begin
  Result := Trim(ACombo.Text);
end;

function TZDepsForm.AssetProjectDir: string;
begin
  Result := ProjectDirFromCombo(ComboAssetProject);
end;

function TZDepsForm.PyProjectDir: string;
begin
  Result := ProjectDirFromCombo(ComboPyProject);
end;

function TZDepsForm.PyVersion: string;
begin
  Result := Trim(ComboPyVersion.Text);
end;

function TZDepsForm.TorchVariant: string;
begin
  Result := Trim(ComboTorch.Text);
  if Result = '' then
    Result := 'auto';
end;

function TZDepsForm.WithTorch: Boolean;
begin
  Result := ChkWithTorch.Checked;
end;

function TZDepsForm.UrlText: string;
begin
  Result := Trim(MemoUrl.Lines.Text);
end;

function TZDepsForm.UrlProjectDir: string;
begin
  Result := ProjectDirFromCombo(ComboUrlProject);
end;

procedure TZDepsForm.BtnDownloadAssetClick(Sender: TObject);
var
  Idx: Integer;
begin
  if FBusy then
    Exit;
  Idx := FSelectedAsset;
  if GridDeps.Row >= 1 then
    Idx := GridDeps.Row - 1;
  if (Idx < 0) or (Idx >= DependencyAssetCount) then
  begin
    ShowErrorInActiveTab('请先在左侧选择一个依赖库资产。');
    Exit;
  end;
  if ChkAssetToProject.Checked and (AssetProjectDir = '') then
  begin
    ShowErrorInActiveTab('已勾选保存到项目：请先填写或选择项目目录。');
    Exit;
  end;
  FLastResultTab := 0;
  MemoAssetResult.Text := '正在准备下载…';
  if Assigned(OnDownloadAsset) then
    OnDownloadAsset(Idx, ChkAssetToProject.Checked, AssetProjectDir);
end;

procedure TZDepsForm.BtnCreateEnvClick(Sender: TObject);
begin
  if FBusy then
    Exit;
  if (PyProjectDir = '') or (not DirectoryExists(PyProjectDir)) then
  begin
    ShowErrorInActiveTab('请先选择或粘贴一个已下载到本机的项目目录。');
    Exit;
  end;
  FLastResultTab := 1;
  MemoPyResult.Text := '正在准备项目独立环境…';
  if Assigned(OnCreateEnv) then
    OnCreateEnv(PyProjectDir, PyVersion, TorchVariant, WithTorch);
end;

procedure TZDepsForm.BtnDownloadUrlClick(Sender: TObject);
begin
  if FBusy then
    Exit;
  if UrlText = '' then
  begin
    ShowErrorInActiveTab('请先粘贴要下载的 URL（多个备用直链用 | 分隔）。');
    Exit;
  end;
  if ChkUrlToProject.Checked and (UrlProjectDir = '') then
  begin
    ShowErrorInActiveTab('已勾选保存到项目：请先选择项目目录。');
    Exit;
  end;
  FLastResultTab := 2;
  MemoUrlResult.Text := '正在准备下载…';
  if Assigned(OnDownloadUrl) then
    OnDownloadUrl(UrlText, ChkUrlToProject.Checked, UrlProjectDir);
end;

procedure TZDepsForm.BtnCancelDepsClick(Sender: TObject);
begin
  if Assigned(OnCancelTask) then
    OnCancelTask(Self);
end;

procedure TZDepsForm.RefreshTheme;
begin
  ApplyTheme;
  Invalidate;
end;

procedure TZDepsForm.SetProjects(const Paths: TStrings);
var
  I: Integer;
begin
  if Paths = nil then
    Exit;
  ComboAssetProject.Items.BeginUpdate;
  ComboPyProject.Items.BeginUpdate;
  ComboUrlProject.Items.BeginUpdate;
  try
    ComboAssetProject.Items.Clear;
    ComboPyProject.Items.Clear;
    ComboUrlProject.Items.Clear;
    for I := 0 to Paths.Count - 1 do
      if Trim(Paths.Strings[I]) <> '' then
      begin
        ComboAssetProject.Items.Add(Trim(Paths.Strings[I]));
        ComboPyProject.Items.Add(Trim(Paths.Strings[I]));
        ComboUrlProject.Items.Add(Trim(Paths.Strings[I]));
      end;
  finally
    ComboAssetProject.Items.EndUpdate;
    ComboPyProject.Items.EndUpdate;
    ComboUrlProject.Items.EndUpdate;
  end;
end;

procedure TZDepsForm.SetCurrentProject(const Path: string);
begin
  if Trim(Path) <> '' then
  begin
    ComboAssetProject.Text := Trim(Path);
    ComboPyProject.Text := Trim(Path);
    ComboUrlProject.Text := Trim(Path);
    RefreshAssetDetail;
  end
  else
  begin
    if (ComboAssetProject.Text = '') and (ComboAssetProject.Items.Count > 0) then
      ComboAssetProject.ItemIndex := 0;
    if (ComboPyProject.Text = '') and (ComboPyProject.Items.Count > 0) then
      ComboPyProject.ItemIndex := 0;
    if (ComboUrlProject.Text = '') and (ComboUrlProject.Items.Count > 0) then
      ComboUrlProject.ItemIndex := 0;
  end;
end;

procedure TZDepsForm.SelectTab(Index: Integer);
begin
  if (Index >= 0) and (Index < PageDeps.PageCount) then
    PageDeps.ActivePageIndex := Index;
  if BtnTabAssets <> nil then
  begin
    BtnTabAssets.Kind := zbkSecondary;
    BtnTabPy.Kind := zbkSecondary;
    BtnTabUrl.Kind := zbkSecondary;
    if Index = 0 then BtnTabAssets.Kind := zbkPrimary
    else if Index = 1 then BtnTabPy.Kind := zbkPrimary
    else if Index = 2 then BtnTabUrl.Kind := zbkPrimary;
    BtnTabAssets.Invalidate;
    BtnTabPy.Invalidate;
    BtnTabUrl.Invalidate;
  end;
end;

procedure TZDepsForm.SetBusy(ABusy: Boolean);
begin
  FBusy := ABusy;
  BtnDownloadAsset.Enabled := not ABusy;
  BtnCreateEnv.Enabled := not ABusy;
  BtnDownloadUrl.Enabled := not ABusy;
  BtnAssetBrowseProject.Enabled := not ABusy;
  BtnPyBrowse.Enabled := not ABusy;
  BtnUrlBrowseProject.Enabled := not ABusy;
  BtnCancelDeps.Enabled := ABusy;
  ProgressDeps.Visible := ABusy;
  if not ABusy then
    ProgressDeps.Position := 0;
end;

procedure TZDepsForm.UpdateTaskProgress(APercent: Integer; const StageText: string);
begin
  if APercent < 0 then
    APercent := 0;
  if APercent > 100 then
    APercent := 100;
  ProgressDeps.Position := APercent;
  if APercent > 0 then
    ProgressDeps.Visible := True;
  if Trim(StageText) <> '' then
    LblDepsStatus.Caption := StageText;
end;

procedure TZDepsForm.ShowTabResult(TabIndex: Integer; Ok: Boolean; const Msg: string);
begin
  FLastResultTab := TabIndex;
  case TabIndex of
    0: MemoAssetResult.Text := Msg;
    1: MemoPyResult.Text := Msg;
    2: MemoUrlResult.Text := Msg;
  end;
  LblDepsStatus.Caption := Msg;
  if Ok then
    LblDepsStatus.Font.Color := GZPalette.Success
  else
    LblDepsStatus.Font.Color := GZPalette.Danger;
end;

procedure TZDepsForm.ShowErrorInActiveTab(const Msg: string);
var
  TabIdx: Integer;
begin
  TabIdx := PageDeps.ActivePageIndex;
  ShowTabResult(TabIdx, False, Msg);
end;

end.